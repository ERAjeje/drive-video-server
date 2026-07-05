SHELL := /bin/bash

.PHONY: bootstrap issue-device revoke-device up down logs reload-caddy

bootstrap:
	mkdir -p config/rclone cache/rclone logs/caddy pki/clients/allowed pki/generated/devices caddy_data caddy_config
	cp --update=none .env.example .env || true
	cp --update=none config/rclone/rclone.conf.example config/rclone/rclone.conf || true
	cp --update=none config/rclone/include.txt.example config/rclone/include.txt || true
	./scripts/rebuild-trust-bundle.sh

issue-device:
	@test -n "$(DEVICE)" || (echo "Uso: make issue-device DEVICE=nome PASSWORD=senha" && exit 1)
	@test -n "$(PASSWORD)" || (echo "Uso: make issue-device DEVICE=nome PASSWORD=senha" && exit 1)
	./scripts/issue-device-cert.sh "$(DEVICE)" "$(PASSWORD)"

revoke-device:
	@test -n "$(DEVICE)" || (echo "Uso: make revoke-device DEVICE=nome" && exit 1)
	./scripts/revoke-device-cert.sh "$(DEVICE)"

up:
	docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -f --tail=200

reload-caddy:
	docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile
