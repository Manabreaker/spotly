BEGIN;

INSERT INTO events (
    id, invitation_key, attempt_id, title, description, starts_at, timezone,
    duration_minutes, price_kopecks, details, created_at
)
VALUES
    (
        '35993fed-69a6-42c6-a77a-1cf18e03033c',
        'spotly-prototype-frame-up', '6629bbc4-cebe-44d8-9606-79aa13945164',
        'Frame Up на Арбате', 'Тестовое занятие. Базовые шаги и короткая связка.',
        TIMESTAMPTZ '2026-12-12 18:00:00+03', 'Europe/Moscow', 60, 120000,
        '{"format":"offline","address":"Учебная студия на Арбате","registration_url":"https://example.org/?event=frame-up-demo"}',
        now()
    ),
    (
        '3da8adc6-677f-4121-b094-ad220a051206',
        'spotly-prototype-house', 'a8548ffb-a86f-4efb-890a-c16426caa09a',
        'Хаус на Лиговском', 'Тестовое занятие. Практика базовых шагов хауса.',
        TIMESTAMPTZ '2026-12-13 15:00:00+03', 'Europe/Moscow', 90, 90000,
        '{"format":"offline","address":"Учебная студия на Лиговском","registration_url":"https://example.org/?event=house-demo"}',
        now()
    )
ON CONFLICT (id) DO NOTHING;

INSERT INTO catalog_publications (event_id, city, direction, published_at)
VALUES
    ('35993fed-69a6-42c6-a77a-1cf18e03033c', 'Москва', 'Frame Up', now()),
    ('3da8adc6-677f-4121-b094-ad220a051206', 'Санкт-Петербург', 'Хаус', now())
ON CONFLICT (event_id) DO NOTHING;

COMMIT;
