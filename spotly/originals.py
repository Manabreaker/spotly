import argparse
import sys
import tarfile
from contextlib import closing
from urllib.parse import quote

import boto3
from botocore.config import Config

from .config import Settings


class OriginalStore:
    def __init__(self, settings, *, public=False):
        endpoint = settings.s3_public_endpoint if public else settings.s3_endpoint
        if not settings.s3_bucket or not endpoint:
            raise ValueError("S3 bucket and endpoint are required")
        self.bucket = settings.s3_bucket
        self.prefix = f"s3://{self.bucket}/"
        self.client = boto3.client(
            "s3",
            endpoint_url=endpoint,
            region_name="us-east-1",
            config=Config(
                signature_version="s3v4",
                s3={"addressing_style": "path"},
                connect_timeout=3,
                read_timeout=10,
                retries={"total_max_attempts": 2},
            ),
        )

    def key(self, uri):
        if not uri.startswith(self.prefix + "originals/"):
            raise ValueError("unexpected S3 original location")
        return uri.removeprefix(self.prefix)

    def upload(self, job, source, media_type):
        # A late worker can only clean up its own attempt.
        key = f"originals/{job.id}/{job.claim_token}/{source.name}"
        with source.open("rb") as body:
            self.client.put_object(
                Bucket=self.bucket,
                Key=key,
                Body=body,
                ContentLength=job.size,
                ContentType=media_type,
            )
        return self.prefix + key

    def delete(self, uri):
        self.client.delete_object(Bucket=self.bucket, Key=self.key(uri))

    def download_url(self, uri, name):
        return self.client.generate_presigned_url(
            "get_object",
            Params={
                "Bucket": self.bucket,
                "Key": self.key(uri),
                "ResponseContentDisposition": f"attachment; filename*=UTF-8''{quote(name, safe='')}",
            },
            ExpiresIn=300,
        )

    def backup(self, locations, output):
        with tarfile.open(fileobj=output, mode="w|") as archive:
            for uri in locations:
                key = self.key(uri.strip())
                result = self.client.get_object(Bucket=self.bucket, Key=key)
                with closing(result["Body"]) as body:
                    entry = tarfile.TarInfo(key)
                    entry.size = result["ContentLength"]
                    entry.pax_headers["spotly.content-type"] = result["ContentType"]
                    archive.addfile(entry, body)

    def restore(self, source):
        with tarfile.open(fileobj=source, mode="r|") as archive:
            for entry in archive:
                if not entry.isfile() or not entry.name.startswith("originals/"):
                    raise ValueError("invalid original in archive")
                with archive.extractfile(entry) as body:
                    self.client.put_object(
                        Bucket=self.bucket,
                        Key=entry.name,
                        Body=body.read(),
                        ContentType=entry.pax_headers["spotly.content-type"],
                        IfNoneMatch="*",
                    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["backup", "restore"])
    args = parser.parse_args()
    store = OriginalStore(Settings())
    if args.command == "backup":
        store.backup(sys.stdin, sys.stdout.buffer)
    else:
        store.restore(sys.stdin.buffer)
