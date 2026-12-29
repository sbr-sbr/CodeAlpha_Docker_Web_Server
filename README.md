# CodeAlpha Docker Web Server

**CodeAlpha DevOps Internship — Task 4**

A production-style static web server running inside a Docker container. The project demonstrates container fundamentals: image building, Nginx configuration, health checks, restart policies, container lifecycle management, and developer-ergonomics tooling.

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Prerequisites](#prerequisites)
3. [Project Structure](#project-structure)
4. [Quick Start](#quick-start)
5. [Architecture](#architecture)
6. [Files Explained](#files-explained)
7. [All Commands](#all-commands)
8. [Port Mapping](#port-mapping)
9. [Health Checks](#health-checks)
10. [Container Lifecycle Script](#container-lifecycle-script)
11. [Learning Objectives](#learning-objectives)

---

## Project Overview

| Property | Value |
|---|---|
| Web server | Nginx 1.27 (Alpine Linux) |
| Host port | **8081** (8080 is in use on the host) |
| Container port | 80 |
| Health endpoint | `GET /health` → `200 OK` |
| Restart policy | `unless-stopped` |
| Image size | ~40 MB (nginx:alpine base) |

---

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) ≥ 24
- [Docker Compose](https://docs.docker.com/compose/install/) v2 (bundled with Docker Desktop)
- `make` (optional, pre-installed on Linux/macOS)
- `curl` or a browser (to test the server)

Verify your installation:

```bash
docker --version        # Docker version 24+
docker compose version  # Docker Compose version v2+
```

---

## Project Structure

```
CodeAlpha_Docker_Web_Server/
├── app/
│   ├── index.html          # Static web application
│   └── styles.css          # Dark GitHub-style stylesheet
├── nginx/
│   └── nginx.conf          # Custom Nginx server block
├── Dockerfile              # Multi-stage build definition
├── docker-compose.yml      # Compose config with health check + resource limits
├── Makefile                # Developer shortcuts (build, run, logs, clean, ...)
├── lifecycle.sh            # Interactive 9-step container lifecycle demo
└── README.md               # This file
```

---

## Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/<your-username>/CodeAlpha_Docker_Web_Server.git
cd CodeAlpha_Docker_Web_Server

# 2. Build the image
make build

# 3. Start the container
make run

# 4. Open in browser
open http://localhost:8081          # macOS
xdg-open http://localhost:8081      # Linux

# 5. Check container health
make health
```

---

## Architecture

```
┌─────────────────────────────────────────────────────┐
│  Host Machine                                       │
│                                                     │
│  Browser / curl → localhost:8081                    │
│                        │                            │
│          Port Mapping  │  8081 (host) → 80 (ctr)   │
│                        ▼                            │
│  ┌─────────────────────────────────────────────┐   │
│  │  Docker Container: codealpha-web            │   │
│  │                                             │   │
│  │  Nginx 1.27 (alpine) — port 80             │   │
│  │  ├── /              → index.html            │   │
│  │  ├── /styles.css    → styles.css            │   │
│  │  └── /health        → 200 OK "healthy"      │   │
│  │                                             │   │
│  │  Assets: /usr/share/nginx/html/             │   │
│  │  Logs:   /var/log/nginx/  (named volume)    │   │
│  └─────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
```

**Multi-stage build** — the Dockerfile has two stages:

| Stage | Base image | Purpose |
|---|---|---|
| `validator` | `alpine:3.20` | Verifies that `index.html` and `styles.css` exist — build fails fast if they're missing |
| `production` | `nginx:1.27-alpine` | Copies validated assets and serves them; this is the final image |

Only the `production` stage ends up in the pushed image.

---

## Files Explained

### `Dockerfile`

```
FROM alpine:3.20 AS validator     ← stage 1: check assets exist
FROM nginx:1.27-alpine AS production  ← stage 2: final image
```

Key instructions:
- `COPY app/ /validate` — brings in the web assets for validation
- `RUN test -f index.html` — build fails immediately if assets are missing
- `COPY nginx/nginx.conf` — replaces the default Nginx configuration
- `HEALTHCHECK` — Docker marks the container unhealthy after 3 failures
- `CMD ["nginx", "-g", "daemon off;"]` — Nginx runs in the foreground

### `nginx/nginx.conf`

- Listens on port 80
- Serves files from `/usr/share/nginx/html`
- `/health` returns `200 OK` with no logging (clean health-check traffic)
- Gzip compression for CSS, JS, JSON, SVG
- Security headers: `X-Frame-Options`, `X-Content-Type-Options`, `X-XSS-Protection`
- 7-day cache headers for static assets
- Hides the Nginx version (`server_tokens off`)

### `docker-compose.yml`

```yaml
healthcheck:
  test: ["CMD", "wget", "-qO-", "http://localhost/health"]
  interval: 10s
  timeout: 5s
  retries: 3
  start_period: 10s

restart: unless-stopped

deploy:
  resources:
    limits:
      cpus: "0.5"
      memory: 128M
```

### `Makefile`

Wraps Docker Compose commands so you don't need to remember long flags.

### `lifecycle.sh`

A self-contained Bash script that walks through 9 lifecycle stages with explanatory output — suitable for demos and learning.

---

## All Commands

### Via `make`

| Command | Description |
|---|---|
| `make build` | Build the Docker image |
| `make pull` | Pull base images from Docker Hub |
| `make run` | Start the container (detached) |
| `make stop` | Stop the container |
| `make restart` | Stop then start |
| `make down` | Stop and remove the container |
| `make logs` | Follow logs (Ctrl-C to exit) |
| `make health` | Show Docker + HTTP health status |
| `make status` | List running containers |
| `make inspect` | Full container JSON details |
| `make stats` | Live CPU/memory stats |
| `make shell` | Interactive shell inside the container |
| `make clean` | Remove container and image |
| `make purge` | Remove container, image, and volumes |
| `make lint` | Lint the Dockerfile (requires hadolint) |
| `make help` | Print the list above |

### Via Docker directly

```bash
# Build
docker build -t codealpha-web .

# Run
docker run -d --name codealpha-web -p 8081:80 --restart unless-stopped codealpha-web

# Check status
docker ps

# View logs
docker logs -f codealpha-web

# Open a shell
docker exec -it codealpha-web sh

# Health check
curl http://localhost:8081/health

# Stop and remove
docker stop codealpha-web
docker rm codealpha-web
docker rmi codealpha-web
```

### Via Docker Compose

```bash
docker compose up -d        # start
docker compose down         # stop and remove
docker compose logs -f      # stream logs
docker compose ps           # status and health
docker compose build        # rebuild image
```

---

## Port Mapping

Port 8080 is occupied on this host. The project uses **8081** instead.

```
Host:8081  →  Container:80  →  Nginx
```

To change the port, edit `docker-compose.yml`:

```yaml
ports:
  - "9090:80"   # use any free port on the left side
```

---

## Health Checks

Docker monitors the container by calling:

```
wget -qO- http://localhost/health
```

every 10 seconds. The status progresses:

```
starting  →  healthy  (3 consecutive 200 responses)
            or
starting  →  unhealthy  (3 consecutive failures)
```

Check health from the host:

```bash
# Docker-reported status
docker inspect codealpha-web --format '{{ .State.Health.Status }}'

# Direct HTTP check
curl -I http://localhost:8081/health
```

---

## Container Lifecycle Script

`lifecycle.sh` demonstrates every Docker command hands-on:

```bash
chmod +x lifecycle.sh
./lifecycle.sh             # interactive (pauses between steps)
./lifecycle.sh --no-pause  # automated (great for CI demos)
```

Steps covered:

| # | Stage | Command |
|---|---|---|
| 1 | Pull base images | `docker pull` |
| 2 | Build image | `docker build` |
| 3 | Inspect image | `docker image inspect` |
| 4 | Run container | `docker run` |
| 5 | Inspect container | `docker inspect` |
| 6 | Exec into container | `docker exec` |
| 7 | Health check | `curl /health` + inspect |
| 8 | View logs | `docker logs` |
| 9 | Stop and remove | `docker stop` + `docker rm` |

---

## Learning Objectives

This project covers all five Task 4 objectives:

| Objective | Covered by |
|---|---|
| Docker containerization basics | Dockerfile, `lifecycle.sh` steps 1–4 |
| Deploy and manage a web server | Nginx config, `docker-compose.yml`, `make run` |
| Container lifecycle and commands | `lifecycle.sh`, Makefile targets |
| Monitor health and troubleshoot | HEALTHCHECK, `/health` endpoint, `make health`, `make logs` |
| Container-based deployment best practices | Multi-stage build, restart policy, resource limits, named volumes, security headers |

---

## Author

Built for the **CodeAlpha DevOps Internship** — Task 4.  
GitHub: [CodeAlpha_Docker_Web_Server](https://github.com/riles1670/CodeAlpha_Docker_Web_Server)
