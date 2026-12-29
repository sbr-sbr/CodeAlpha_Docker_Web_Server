# =============================================================
#  Dockerfile — CodeAlpha Docker Web Server
#  Base: nginx:alpine  (small, secure, production-ready)
#
#  Build:  docker build -t codealpha-web .
#  Run:    docker run -d -p 8081:80 --name codealpha-web codealpha-web
# =============================================================

# ---- Stage 1: asset validation (optional lint step) ----------
# Using a plain Alpine stage so we can verify files exist
# before the final image is assembled.
FROM alpine:3.20 AS validator

WORKDIR /validate

# Copy application assets
COPY app/ ./

# Verify required files are present — build fails fast if missing
RUN test -f index.html  || (echo "ERROR: index.html missing"  && exit 1) && \
    test -f styles.css  || (echo "ERROR: styles.css missing"  && exit 1) && \
    echo "Asset validation passed."

# ---- Stage 2: production Nginx image ------------------------
FROM nginx:1.27-alpine AS production

# Labels (OCI image spec)
LABEL org.opencontainers.image.title="CodeAlpha Docker Web Server" \
      org.opencontainers.image.description="Nginx static web server - CodeAlpha Task 4" \
      org.opencontainers.image.version="1.0.0" \
      org.opencontainers.image.authors="CodeAlpha Intern"

# Remove default Nginx config and content
RUN rm -f /etc/nginx/conf.d/default.conf && \
    rm -rf /usr/share/nginx/html/*

# Copy custom Nginx configuration
COPY nginx/nginx.conf /etc/nginx/nginx.conf

# Copy validated static assets from the validator stage
COPY --from=validator /validate /usr/share/nginx/html

# Expose container port 80 (host maps 8081 → 80)
EXPOSE 80

# Health check: curl the /health endpoint every 10 s
# Marks the container unhealthy if it fails 3 times in a row.
HEALTHCHECK --interval=10s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://localhost/health || exit 1

# Start Nginx in the foreground so Docker can manage the process
CMD ["nginx", "-g", "daemon off;"]
