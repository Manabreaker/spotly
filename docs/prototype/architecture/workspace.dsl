workspace "Spotly" "Архитектура прототипа танцевальной афиши" {
    !impliedRelationships false

    model {
        dancer = person "Танцор" "Ищет опубликованное мероприятие по дате, городу и направлению."
        organizer = person "Организатор" "Подаёт заявку по персональной ссылке и указывает ссылку на запись или контакт."
        team = person "Команда Spotly" "Публикует заявки в афише и снимает карточки с публикации."
        organizerPage = softwareSystem "Страница организатора" "Внешний сайт регистрации или страница контакта, указанные в заявке." "Внешняя система"

        spotly = softwareSystem "Spotly" "Принимает заявки организаторов и показывает танцорам опубликованные события." {
            app = container "Веб-приложение" "Формирует HTML афиши, карточек и формы. Принимает заявки, ставит фото в очередь и отдаёт готовые обложки." "Python · FastAPI · Jinja · SQLAlchemy"
            db = container "База данных" "Хранит заявки, события, публикации, данные фото и очередь photo_jobs." "PostgreSQL 18" "Хранилище"
            photos = container "Файлы фотографий" "Хранит оригиналы, WebP-превью и миниатюры, доступные приложению и воркеру." "Общий том Docker Compose" "Хранилище"
            photoWorker = container "Обработчик фотографий" "Забирает фоновые задания и создаёт превью и миниатюры." "Python · Pillow · сервис photo-worker"
            caddy = container "HTTPS-прокси" "Принимает публичный трафик и проксирует запросы к приложению." "Caddy 2 · сервис caddy"
        }

        dancer -> spotly "Открывает афишу, фильтрует события и смотрит карточку" "HTTP(S)"
        dancer -> organizerPage "Открывает ссылку из карточки" "HTTP(S)"
        organizer -> spotly "Подаёт заявку с внешней ссылкой" "HTTP(S)"
        team -> spotly "Управляет публикациями" "CLI"

        dancer -> caddy "Открывает афишу и карточки, применяет фильтры" "HTTPS"
        organizer -> caddy "Заполняет и отправляет заявку" "HTTPS"
        caddy -> app "Передаёт запросы приложения" "HTTP · app:8000"

        dancer -> app "Открывает афишу и карточки, применяет фильтры" "HTTP · localhost"
        organizer -> app "Заполняет и отправляет заявку" "HTTP · localhost"
        team -> app "Публикует и снимает карточки" "Docker Compose exec · catalog_admin"
        app -> db "Читает афишу, пишет заявки и задания" "Протокол PostgreSQL · psycopg"
        app -> photos "Пишет оригиналы, читает превью" "Файловая система" "Фотографии"
        photoWorker -> db "Берёт задания, пишет результат" "PostgreSQL" "Фотографии"
        photoWorker -> photos "Читает оригиналы, пишет WebP" "Файловая система" "Фотографии"
    }

    views {
        systemContext spotly "1-context" {
            title "C4 Context — Spotly"
            description "Участники афиши, граница Spotly и внешний переход для регистрации или связи."
            include dancer organizer team spotly organizerPage
            autoLayout lr 340 140
        }

        container spotly "2-container" {
            title "C4 Container — Spotly в production"
            description "Публичный контур из compose.yaml с Caddy и bind mount ./data/photos."
            include dancer organizer team organizerPage caddy app db photoWorker photos
            exclude "relationship==dancer->app"
            exclude "relationship==organizer->app"
            autoLayout lr 430 225
        }

        container spotly "2-container-rehearsal" {
            title "C4 Container — локальный стенд защиты Spotly"
            description "Прямой доступ через localhost. Приложение и воркер используют именованный том prototype-photos."
            include dancer organizer team organizerPage app db photoWorker photos
            autoLayout lr 430 225
        }

        terminology {
            person "Человек"
            softwareSystem "Программная система"
            container "Контейнер"
        }

        styles {
            element "Person" {
                shape Person
                background #173654
                color #FFFFFF
            }
            element "Software System" {
                shape RoundedBox
                background #286796
                color #FFFFFF
            }
            element "Container" {
                background #286796
                color #FFFFFF
            }
            element "Внешняя система" {
                background #595959
                color #FFFFFF
            }
            element "Хранилище" {
                shape Cylinder
            }
            element "Boundary" {
                color #64717D
            }
            relationship "Relationship" {
                style solid
                width 260
            }
            relationship "Фотографии" {
                position 25
                width 230
                style dashed
            }
        }
    }
}
