# =============================================================
#  Makefile — CodeAlpha Docker Web Server
#  Wraps common Docker and Docker Compose commands.
#
#  Usage: make <target>
#    make build     — build the Docker image
#    make run       — start the container (detached)
#    make stop      — stop the container
#    make restart   — stop then start
#    make logs      — follow container logs
#    make health    — show health status
#    make shell     — open a shell inside the container
#    make clean     — stop, remove container and image
#    make purge     — full cleanup including volumes
#    make status    — show running containers
#    make help      — print this list
# =============================================================

IMAGE_NAME     := codealpha-web
CONTAINER_NAME := codealpha-web
HOST_PORT      := 8081
CONTAINER_PORT := 80

.DEFAULT_GOAL := help

# ---- Build -------------------------------------------------------

## build: Build (or rebuild) the Docker image via Docker Compose
.PHONY: build
build:
	@echo "==> Building $(IMAGE_NAME) ..."
	docker compose build --no-cache

## pull: Pull the base images used in the Dockerfile
.PHONY: pull
pull:
	@echo "==> Pulling base images ..."
	docker pull nginx:1.27-alpine
	docker pull alpine:3.20

# ---- Lifecycle ---------------------------------------------------

## run: Start the container in detached mode
.PHONY: run
run:
	@echo "==> Starting $(CONTAINER_NAME) on host port $(HOST_PORT) ..."
	docker compose up -d
	@echo "==> Server: http://localhost:$(HOST_PORT)"

## stop: Stop the running container (keeps it for restart)
.PHONY: stop
stop:
	@echo "==> Stopping $(CONTAINER_NAME) ..."
	docker compose stop

## restart: Stop then start the container
.PHONY: restart
restart: stop run

## up: Alias for run
.PHONY: up
up: run

## down: Stop and remove the container (image is kept)
.PHONY: down
down:
	@echo "==> Removing $(CONTAINER_NAME) ..."
	docker compose down

# ---- Observability -----------------------------------------------

## logs: Follow the container logs (Ctrl-C to exit)
.PHONY: logs
logs:
	docker compose logs -f

## health: Show health status of the container
.PHONY: health
health:
	@echo "==> Container health status:"
	@docker inspect --format '{{ .Name }}  status={{ .State.Status }}  health={{ .State.Health.Status }}' \
		$(CONTAINER_NAME) 2>/dev/null || echo "Container not running."
	@echo ""
	@echo "==> HTTP /health endpoint:"
	@curl -sf http://localhost:$(HOST_PORT)/health && echo " — OK" || echo " — UNREACHABLE"

## status: List all running containers
.PHONY: status
status:
	docker compose ps

## inspect: Show low-level container details
.PHONY: inspect
inspect:
	docker inspect $(CONTAINER_NAME)

## stats: Live CPU / memory stats (Ctrl-C to exit)
.PHONY: stats
stats:
	docker stats $(CONTAINER_NAME)

# ---- Shell -------------------------------------------------------

## shell: Open an interactive sh session inside the container
.PHONY: shell
shell:
	docker exec -it $(CONTAINER_NAME) sh

# ---- Cleanup -----------------------------------------------------

## clean: Stop container, remove it and the built image
.PHONY: clean
clean:
	@echo "==> Cleaning up container and image ..."
	docker compose down --rmi local 2>/dev/null || true
	docker rmi $(IMAGE_NAME):latest 2>/dev/null || true
	@echo "==> Done."

## purge: Full cleanup — container, image, and named volumes
.PHONY: purge
purge:
	@echo "==> Purging all project resources (including volumes) ..."
	docker compose down --rmi all --volumes --remove-orphans 2>/dev/null || true
	@echo "==> Done."

# ---- Misc --------------------------------------------------------

## lint: Validate the Dockerfile with hadolint (if installed)
.PHONY: lint
lint:
	@which hadolint > /dev/null 2>&1 && hadolint Dockerfile || \
		echo "hadolint not installed — skipping."

## help: Print available targets
.PHONY: help
help:
	@echo ""
	@echo "  CodeAlpha Docker Web Server — Makefile targets"
	@echo "  -----------------------------------------------"
	@grep -E '^## ' Makefile | sed 's/^## /  /'
	@echo ""
