# Karuba Setup

A small Phoenix LiveView app for generating Karuba explorer and temple setup positions.

## Local Development

Install dependencies and build assets:

```sh
mix setup
```

Start the server:

```sh
mix phx.server
```

Open:

```txt
http://localhost:4000
```

Run tests:

```sh
mix test
```

Run the full precommit check:

```sh
mix precommit
```

## Synology Deployment

Karuba Setup is designed to build directly on the Synology NAS, then run as a Container Manager Compose project. Its defaults are:

- Host port: `4041`
- Container port: `4000`
- Image name: `karuba-setup`
- Container name: `karuba-setup`
- Reverse-proxy path: `/karuba-setup`

The full NAS checkout, Buildx, image-build, Compose, update, and reverse-proxy instructions are in [the Synology deployment guide](docs/deployment/synology-nas.md).

The normal on-NAS update sequence is:

```sh
cd ~/Projects/karuba-setup
git pull --ff-only

PLATFORM=linux/amd64 PHX_HOST=YOUR_DOMAIN HOST_PORT=4041 \
PHX_URL_SCHEME=https PHX_URL_PORT=443 PHX_URL_PATH=/karuba-setup \
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN scripts/synology-build-image.sh

sudo cp deploy/synology/dist/docker-compose.yml /volume1/docker/karuba-setup/
sudo cp deploy/synology/dist/.env /volume1/docker/karuba-setup/
cd /volume1/docker/karuba-setup
sudo docker compose --env-file .env up -d
```
