# Portfolio PHP Sandbox Docker Infra

Обезличенный пример Docker-инфраструктуры для локальной разработки PHP-сайта.

Репозиторий содержит только инфраструктурный слой: Docker Compose, nginx, Apache, PHP-FPM, MySQL, Python tools profile, Makefile и bootstrap-скрипт. Код приложения может лежать в `site/public` как отдельный репозиторий, но для быстрого запуска здесь есть минимальная demo-страница.

## Стек

- Nginx `1.21.1` как внешний reverse proxy.
- Apache `2.4.63` для `.htaccess`/legacy-compatible routing.
- PHP-FPM `8.4` с Composer и типовыми расширениями.
- MySQL `8.0.34`.
- Python `3.10.12` в отдельном Compose profile для сервисных скриптов.

## Структура

```text
docker-compose.yml       # сервисы и volumes
docker/nginx/            # конфиг edge reverse proxy
docker/apache/           # Apache config и vhost
docker/php/              # PHP-FPM image и runtime config
docker/mysql/            # MySQL config
site/public/             # заменяемый web root приложения
scripts/                 # init и smoke helpers
```

## Быстрый Старт

```bash
cp .env.example .env
make init
make up
```

После запуска:

- app: `http://localhost:8088`
- MySQL: `127.0.0.1:33068`

## Команды

```bash
make init
make up
make down
make build
make logs
make ps
make php-shell
make mysql-shell
make python-shell
make config
```

## Bootstrap-Скрипт

`bootstrap.sh` может клонировать этот infra-репозиторий на новую машину, подготовить `.env`, создать demo web root, если репозиторий приложения не указан, и опционально запустить контейнеры.

```bash
bash bootstrap.sh
```

Использовать отдельный репозиторий приложения:

```bash
SITE_REPO=https://github.com/example/example-php-app.git bash bootstrap.sh
```

Подготовить окружение без запуска контейнеров:

```bash
NO_START=1 bash bootstrap.sh
```

## Что Демонстрирует Проект

- Воспроизводимый локальный PHP stack, разделенный на web, runtime, database и tools services.
- Read-only mounts для web-сервера и writable PHP-FPM bind mount для dev workflows.
- Проброс host UID/GID, чтобы сгенерированные файлы не принадлежали root.
- Паттерн отдельного infrastructure repository, подходящий для приватного app code.
- Generic configs без production-доменов, secrets, dumps или client assets.
