FROM debian:trixie-slim

# Install nginx-full and the specific static Brotli module
RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx-full \
    libnginx-mod-http-brotli-static \
    libnginx-mod-http-brotli-filter \
    && rm -rf /var/lib/apt/lists/*

# Forward request and error logs to the Docker log collector
RUN ln -sf /dev/stdout /var/log/nginx/access.log \
    && ln -sf /dev/stderr /var/log/nginx/error.log

# Run Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]
