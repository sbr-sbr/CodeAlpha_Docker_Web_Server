#!/usr/bin/env bash
# =============================================================
#  lifecycle.sh — Container Lifecycle Demonstration
#  CodeAlpha DevOps Internship — Task 4
#
#  Walks through every stage of a Docker container's lifecycle:
#    pull → build → run → inspect → exec → health → logs → stop → rm
#
#  Run:  chmod +x lifecycle.sh && ./lifecycle.sh
#        ./lifecycle.sh --no-pause   (skip pauses, good for CI)
# =============================================================

set -euo pipefail

# ---- configuration -------------------------------------------
IMAGE_NAME="codealpha-web"
IMAGE_TAG="latest"
CONTAINER_NAME="codealpha-web-demo"
HOST_PORT=8081
COMPOSE_FILE="docker-compose.yml"

# ANSI colours
GREEN="\033[0;32m"
BLUE="\033[0;34m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
RESET="\033[0m"
BOLD="\033[1m"

# ---- helpers -------------------------------------------------
step() { echo -e "\n${BLUE}${BOLD}==> $*${RESET}"; }
info() { echo -e "    ${GREEN}$*${RESET}"; }
warn() { echo -e "    ${YELLOW}WARNING: $*${RESET}"; }
die()  { echo -e "    ${RED}ERROR: $*${RESET}" >&2; exit 1; }

pause() {
  if [[ "${NO_PAUSE:-false}" == "true" ]]; then return; fi
  echo -e "\n    ${YELLOW}Press Enter to continue...${RESET}"
  read -r
}

check_deps() {
  for cmd in docker curl; do
    command -v "$cmd" >/dev/null 2>&1 || die "$cmd is required but not installed."
  done
}

# Parse flags
NO_PAUSE=false
for arg in "$@"; do
  [[ "$arg" == "--no-pause" ]] && NO_PAUSE=true
done

# ==============================================================
#  MAIN LIFECYCLE
# ==============================================================

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║   CodeAlpha — Docker Container Lifecycle Demo    ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
echo ""

check_deps

# --------------------------------------------------------------
# STEP 1: Pull base images
# --------------------------------------------------------------
step "1 / 9 — Pull base images"
info "Docker Hub hosts official images. We pull before building to cache the layers."
docker pull nginx:1.27-alpine
docker pull alpine:3.20
pause

# --------------------------------------------------------------
# STEP 2: Build the image
# --------------------------------------------------------------
step "2 / 9 — Build the image from Dockerfile"
info "docker build reads every instruction in the Dockerfile and creates a layered image."
info "Our Dockerfile uses two stages: 'validator' (Alpine) and 'production' (Nginx)."
docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" .
info "Build complete."

echo ""
info "=== Local images ==="
docker images "${IMAGE_NAME}"
pause

# --------------------------------------------------------------
# STEP 3: Inspect the image
# --------------------------------------------------------------
step "3 / 9 — Inspect the image"
info "docker image inspect shows metadata: layers, entrypoint, exposed ports, labels."
docker image inspect "${IMAGE_NAME}:${IMAGE_TAG}" \
  --format "Name:        {{ .RepoTags }}
Created:     {{ .Created }}
OS/Arch:     {{ .Os }}/{{ .Architecture }}
Size:        {{ .Size }} bytes
Entrypoint:  {{ .Config.Entrypoint }}
Cmd:         {{ .Config.Cmd }}
Exposed:     {{ .Config.ExposedPorts }}"
pause

# --------------------------------------------------------------
# STEP 4: Run the container
# --------------------------------------------------------------
step "4 / 9 — Run the container"
info "Flags used:"
info "  -d           run detached (in background)"
info "  --name       give it a predictable name"
info "  -p 8081:80   map host port 8081 → container port 80"
info "  --restart    policy: unless-stopped"

# Remove any stale container with the same name
docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true

docker run -d \
  --name "${CONTAINER_NAME}" \
  -p "${HOST_PORT}:80" \
  --restart unless-stopped \
  "${IMAGE_NAME}:${IMAGE_TAG}"

info "Container started. Waiting 5 s for Nginx to initialise ..."
sleep 5

docker ps --filter "name=${CONTAINER_NAME}"
pause

# --------------------------------------------------------------
# STEP 5: Inspect the running container
# --------------------------------------------------------------
step "5 / 9 — Inspect the running container"
info "docker inspect reveals the full runtime state: networking, mounts, env, health."
docker inspect "${CONTAINER_NAME}" --format \
  "ID:        {{ .Id | printf \"%.12s\" }}
Status:    {{ .State.Status }}
PID:       {{ .State.Pid }}
IP Addr:   {{ .NetworkSettings.IPAddress }}
Port Map:  {{ .NetworkSettings.Ports }}
Restart:   {{ .HostConfig.RestartPolicy.Name }}"
pause

# --------------------------------------------------------------
# STEP 6: exec into the container
# --------------------------------------------------------------
step "6 / 9 — Execute commands inside the container"
info "docker exec runs a one-off command inside the already-running container."
info "Listing files served by Nginx:"
docker exec "${CONTAINER_NAME}" ls -lh /usr/share/nginx/html
echo ""
info "Nginx version:"
docker exec "${CONTAINER_NAME}" nginx -v
echo ""
info "Process list inside the container:"
docker exec "${CONTAINER_NAME}" ps aux
pause

# --------------------------------------------------------------
# STEP 7: Health check
# --------------------------------------------------------------
step "7 / 9 — Health check"
info "Docker runs the HEALTHCHECK instruction every 10 s."
info "Polling the /health endpoint directly:"
HTTP_CODE=$(curl -so /dev/null -w "%{http_code}" "http://localhost:${HOST_PORT}/health")
if [[ "${HTTP_CODE}" == "200" ]]; then
  info "HTTP ${HTTP_CODE} — Server is healthy ✔"
else
  warn "HTTP ${HTTP_CODE} — Server may not be ready yet."
fi

echo ""
info "Docker-reported health status (may show 'starting' if < 30 s):"
docker inspect "${CONTAINER_NAME}" \
  --format "Health status: {{ .State.Health.Status }}"
pause

# --------------------------------------------------------------
# STEP 8: View logs
# --------------------------------------------------------------
step "8 / 9 — View logs"
info "docker logs shows stdout/stderr of the container process."
info "Options: --follow (stream), --tail N (last N lines), --timestamps."
echo ""
info "--- Last 20 log lines ---"
docker logs --tail 20 --timestamps "${CONTAINER_NAME}"
pause

# --------------------------------------------------------------
# STEP 9: Stop and remove the container
# --------------------------------------------------------------
step "9 / 9 — Stop and remove the container"
info "docker stop sends SIGTERM, waits 10 s, then SIGKILL if needed."
docker stop "${CONTAINER_NAME}"
info "Container stopped."

echo ""
info "docker rm removes the stopped container (the image is kept)."
docker rm "${CONTAINER_NAME}"
info "Container removed."

echo ""
info "To also remove the image:"
info "  docker rmi ${IMAGE_NAME}:${IMAGE_TAG}"

# --------------------------------------------------------------
# Summary
# --------------------------------------------------------------
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║                 Lifecycle Complete                ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
echo ""
echo -e "  Stage        Command"
echo -e "  ─────────────────────────────────────────────────"
echo -e "  Pull         docker pull nginx:1.27-alpine"
echo -e "  Build        docker build -t ${IMAGE_NAME} ."
echo -e "  Inspect img  docker image inspect ${IMAGE_NAME}"
echo -e "  Run          docker run -d -p ${HOST_PORT}:80 ${IMAGE_NAME}"
echo -e "  Inspect ctr  docker inspect ${CONTAINER_NAME}"
echo -e "  Exec         docker exec ${CONTAINER_NAME} <cmd>"
echo -e "  Health       docker inspect --format '{{ .State.Health.Status }}' ${CONTAINER_NAME}"
echo -e "  Logs         docker logs --tail 20 ${CONTAINER_NAME}"
echo -e "  Stop         docker stop ${CONTAINER_NAME}"
echo -e "  Remove       docker rm ${CONTAINER_NAME}"
echo ""
echo -e "  To use Docker Compose instead:"
echo -e "  ${GREEN}make build && make run${RESET}   — build and start"
echo -e "  ${GREEN}make health${RESET}              — check status"
echo -e "  ${GREEN}make logs${RESET}                — follow logs"
echo -e "  ${GREEN}make clean${RESET}               — full cleanup"
echo ""
