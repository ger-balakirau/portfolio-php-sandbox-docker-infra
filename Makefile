SHELL := /bin/bash

.PHONY: init up down build logs ps php-shell mysql-shell python-shell config

init:
	./scripts/init-env.sh

up:
	./scripts/init-env.sh
	docker compose up -d --build

down:
	docker compose down

build:
	./scripts/init-env.sh
	docker compose build

logs:
	docker compose logs -f --tail=200

ps:
	docker compose ps

php-shell:
	./scripts/init-env.sh
	docker compose exec php bash

mysql-shell:
	./scripts/init-env.sh
	docker compose exec mysql mysql -u$${MYSQL_USER:-app} -p$${MYSQL_PASSWORD:-dev-password} $${MYSQL_DATABASE:-app}

python-shell:
	./scripts/init-env.sh
	docker compose run --rm --profile tools python bash

config:
	./scripts/init-env.sh
	docker compose config
