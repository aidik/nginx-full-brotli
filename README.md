# nginx-full-brotli

Minimal Docker image with Debian **trixie-slim**, **nginx-full**, and the official Debian **Brotli modules** (`libnginx-mod-http-brotli-static` and `libnginx-mod-http-brotli-filter`).

This image targets people who want:

- A stock Debian nginx build (no custom compilation)
- Brotli compression support (on-the-fly + static)
- A small, transparent base (debian:trixie-slim)
- Automated, regularly updated builds

---

## What this image is

This image is built on top of:

- `debian:trixie-slim` as base
- `nginx-full` from [Debian’s `trixie` repository](https://packages.debian.org/trixie/nginx-full), which includes the standard and selected third‑party modules packaged by the Debian nginx team
- `libnginx-mod-http-brotli-static` and `libnginx-mod-http-brotli-filter` from Debian, providing the Brotli static and filter modules

There is **no custom nginx compilation** and **no extra modules** beyond what these Debian packages provide. All security updates and bug fixes come from the Debian repositories.

---

## How it is built

The Dockerfile is intentionally simple:

- Start from `debian:trixie-slim`
- `apt-get install`:
  - `nginx-full`
  - `libnginx-mod-http-brotli-static`
  - `libnginx-mod-http-brotli-filter`
- Configure nginx logs to go to Docker stdout/stderr
- Run `nginx` in the foreground with `daemon off;`

Builds are automated via GitHub Actions:

- Triggered:
  - On every push to `main`
  - On manual `workflow_dispatch`
  - On a weekly cron schedule (Sunday 02:19 UTC)
- Use `docker/setup-buildx-action` and `docker/build-push-action` to build and push the image
- Tag images as:
  - `aidik/nginx-full-brotli:latest`
  - `aidik/nginx-full-brotli:trixie`

You can reproduce the image locally with:

```bash
docker build -t nginx-full-brotli:local .
```

---

## Enabling Brotli in nginx

The Debian Brotli modules are installed and available, but you still need to enable and configure them in your nginx configuration.

A typical pattern:

1. Ensure the modules are loaded (if not already handled by Debian’s include files):

```nginx
load_module modules/ngx_http_brotli_filter_module.so;
load_module modules/ngx_http_brotli_static_module.so;
```

2. In the `http` block, add Brotli settings, for example:

```nginx
brotli on;
brotli_static on;
brotli_comp_level 6;
brotli_types text/plain text/css text/javascript application/javascript application/json application/xml image/svg+xml;
```

3. Reload nginx after updating the config:

```bash
nginx -t && nginx -s reload
```

You can verify Brotli is used via:

```bash
curl -s -I -H 'Accept-Encoding: br,gzip' http://your-nginx/ | grep -i content-encoding
```

If everything is correct, you should see `content-encoding: br` for eligible responses.

---

## Usage examples

Basic run (serve default nginx content):

```bash
docker run --rm -p 8080:80 aidik/nginx-full-brotli
```

Mount your own config:

```bash
docker run --rm -p 80:80 \
  -v $(pwd)/nginx.conf:/etc/nginx/nginx.conf:ro \
  aidik/nginx-full-brotli
```

Mount a config directory:

```bash
docker run --rm -p 80:80 \
  -v $(pwd)/conf.d:/etc/nginx/conf.d:ro \
  aidik/nginx-full-brotli
```

You can combine this image with your own derived images as well:

```dockerfile
FROM aidik/nginx-full-brotli

COPY nginx.conf /etc/nginx/nginx.conf
COPY conf.d/*.conf /etc/nginx/conf.d/
COPY html/ /usr/share/nginx/html/
```

---

## Log handling

To integrate with Docker logging, the image:

- Symlinks `/var/log/nginx/access.log` to `/dev/stdout`
- Symlinks `/var/log/nginx/error.log` to `/dev/stderr`

So you can monitor logs with:

```bash
docker logs -f <container-id>
```

---

## Why Debian nginx-full + Brotli?

- **Debian‑packaged modules**: Brotli is provided as official Debian packages (`libnginx-mod-http-brotli-*`), maintained by the Debian nginx team.
- **Standard nginx configuration**: `nginx-full` is a metapackage that pulls in the stock nginx binary plus a set of optional and third‑party modules; configuration follows Debian’s layout under `/etc/nginx`.
- **Security and updates**: You benefit from Debian’s security and stable update channels without running your own nginx compile pipeline.

If you need more modules (Lua, headers-more, etc.), consider starting from a different base (for example `nginx-extras` on Debian) and extending this approach.

---

## Tags

Planned Docker Hub tags:

- `latest` – current build on Debian trixie
- `trixie` – explicitly pinned to Debian trixie

---

## Transparency and limitations

- Built entirely from Debian packages (`nginx-full` and `libnginx-mod-http-brotli-*`), no custom patches.
- No default Brotli configuration shipped beyond what Debian packages provide; you must enable and tune it yourself.
- No TLS certificates bundled; you need to provide your own (via volume mount or derived image).
- No attempt to be a “kitchen sink” reverse-proxy solution; this is a **building block** image.

If you need additional behavior (Let’s Encrypt automation, upstream discovery, dashboards, etc.), you will likely layer another project or your own logic on top.

---

## Contributing

Issues and pull requests are welcome, especially for:

- Documentation improvements
- Additional usage examples
- Reasonable new tags or variants where they stay close to the “Debian nginx + Brotli” scope

---

## License

This repository (Dockerfile, workflow, and documentation) is licensed under the MIT License.

The image includes Debian packages which are licensed under their respective upstream and Debian licenses.
