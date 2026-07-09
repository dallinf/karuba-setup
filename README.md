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

## Synology Defaults

The Synology deployment files default to:

- Host port: `4041`
- Container port: `4000`
- Image name: `karuba-setup`
- Container name: `karuba-setup`
- Reverse-proxy path: `/karuba-setup`

Build a NAS-ready bundle:

```sh
PLATFORM=linux/amd64 \
PHX_HOST=YOUR_NAS_OR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_PATH=/karuba-setup \
scripts/synology-build-image.sh
```

Deploy over SSH:

```sh
NAS_HOST=YOUR_NAS_OR_DOMAIN \
NAS_USER=YOUR_USER \
NAS_PATH=/volume1/docker/karuba-setup \
scripts/synology-deploy-ssh.sh
```
