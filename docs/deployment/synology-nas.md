# Deploying Karuba Setup to a Synology NAS

Karuba Setup deploys as a Phoenix release container managed by Synology Container Manager.

## Defaults

- Project/container/image name: `karuba-setup`
- Host port: `4041`
- Container port: `4000`
- Reverse-proxy path: `/karuba-setup`
- Compose path on NAS: `/volume1/docker/karuba-setup`

## Build A Bundle

From the project root:

```sh
PLATFORM=linux/amd64 \
PHX_HOST=YOUR_NAS_OR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_SCHEME=http \
PHX_URL_PORT=4041 \
PHX_URL_PATH=/karuba-setup \
scripts/synology-build-image.sh
```

Use `PLATFORM=linux/arm64` for ARM64 Synology models.

The script writes:

```txt
deploy/synology/dist/
  karuba-setup-<tag>-linux-<arch>.tar.gz
  docker-compose.yml
  .env
```

## Deploy Over SSH

```sh
NAS_HOST=YOUR_NAS_OR_DOMAIN \
NAS_USER=YOUR_USER \
NAS_PATH=/volume1/docker/karuba-setup \
scripts/synology-deploy-ssh.sh
```

The script copies the bundle, loads the Docker image, and starts the Compose project.

## Reverse Proxy

When serving the app at `/karuba-setup`, set:

```dotenv
PHX_URL_PATH=/karuba-setup
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN
```

Configure the reverse proxy to forward `/karuba-setup` to the container endpoint. The Phoenix app emits prefixed asset and LiveView socket URLs, so the browser requests `/karuba-setup/assets/...` and `/karuba-setup/live`.
