# Deploying Karuba Setup to a Synology NAS

Karuba Setup runs as a Phoenix release container managed by Synology Container Manager. The primary deployment path builds the image directly on the NAS from this Git checkout, matching the Great Museum Caper workflow.

## Defaults

- Project, container, and image name: `karuba-setup`
- Host port: `4041`
- Container port: `4000`
- Reverse-proxy path: `/karuba-setup`
- Compose project on the NAS: `/volume1/docker/karuba-setup`

## Prerequisites

On the Synology NAS:

- DSM 7.x with Container Manager installed from Package Center.
- A shared folder such as `/volume1/docker`.
- Git, Docker, and Docker Buildx available to the SSH user.
- SSH enabled at Control Panel > Terminal & SNMP > Enable SSH service.

Confirm the NAS architecture:

```sh
uname -m
```

Use `PLATFORM=linux/amd64` for `x86_64` Synology models, or `PLATFORM=linux/arm64` for `aarch64` and ARM64 models.

## Build Directly on the NAS

This is the normal deploy and update workflow. Run these commands in an SSH session on the NAS. Do not use `scripts/synology-deploy-ssh.sh` for this path; that script is only for builds made on another machine.

### 1. Verify Docker Buildx

```sh
docker --version
docker buildx version
```

If Buildx is unavailable, install the CLI plugin before continuing:

```sh
VERSION=v0.34.1

case "$(uname -m)" in
  x86_64) BUILDX_ARCH=amd64 ;;
  aarch64|arm64) BUILDX_ARCH=arm64 ;;
  armv7l) BUILDX_ARCH=arm-v7 ;;
  *) echo "Unsupported arch: $(uname -m)" && exit 1 ;;
esac

sudo mkdir -p /usr/local/lib/docker/cli-plugins
sudo curl -fL \
  "https://github.com/docker/buildx/releases/download/${VERSION}/buildx-${VERSION}.linux-${BUILDX_ARCH}" \
  -o /usr/local/lib/docker/cli-plugins/docker-buildx
sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-buildx

docker buildx version
```

### 2. Clone or update the checkout

Choose a durable checkout location on the NAS, such as `~/Projects/karuba-setup`:

```sh
mkdir -p ~/Projects
git clone https://github.com/dallinf/karuba-setup.git ~/Projects/karuba-setup
cd ~/Projects/karuba-setup
```

For later deployments, update the existing checkout instead:

```sh
cd ~/Projects/karuba-setup
git pull --ff-only
```

### 3. Build the image on the NAS

Set the public host and reverse-proxy values to the URL people actually use. This example serves the app behind HTTPS at `/karuba-setup`:

```sh
cd ~/Projects/karuba-setup

PLATFORM=linux/amd64 \
PHX_HOST=YOUR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_SCHEME=https \
PHX_URL_PORT=443 \
PHX_URL_PATH=/karuba-setup \
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN \
scripts/synology-build-image.sh
```

Use the matching `PLATFORM` value from the architecture check. The script builds and loads `karuba-setup:<tag>` into the NAS Docker daemon, then writes these generated Compose files:

```txt
deploy/synology/dist/
  docker-compose.yml
  .env
```

It also creates a compressed image bundle in that directory. The direct NAS path does not need that bundle, but it is useful for backup or manual import.

### 4. Install the Compose project

Copy the generated Compose definition and environment file into Container Manager's project folder:

```sh
sudo mkdir -p /volume1/docker/karuba-setup
sudo cp deploy/synology/dist/docker-compose.yml /volume1/docker/karuba-setup/
sudo cp deploy/synology/dist/.env /volume1/docker/karuba-setup/
```

### 5. Start or update the app

```sh
cd /volume1/docker/karuba-setup
sudo docker compose --env-file .env up -d
```

If the NAS uses the legacy Compose command:

```sh
sudo docker-compose --env-file .env up -d
```

Check the container logs:

```sh
sudo docker logs --tail=100 karuba-setup
```

For direct LAN access, open:

```txt
http://YOUR_NAS_OR_IP:4041
```

For the path-based reverse proxy, open:

```txt
https://YOUR_DOMAIN/karuba-setup
```

## Updating Later

On the NAS, pull, rebuild, copy the regenerated Compose files, and restart the project:

```sh
cd ~/Projects/karuba-setup
git pull --ff-only

PLATFORM=linux/amd64 \
PHX_HOST=YOUR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_SCHEME=https \
PHX_URL_PORT=443 \
PHX_URL_PATH=/karuba-setup \
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN \
scripts/synology-build-image.sh

sudo cp deploy/synology/dist/docker-compose.yml /volume1/docker/karuba-setup/
sudo cp deploy/synology/dist/.env /volume1/docker/karuba-setup/

cd /volume1/docker/karuba-setup
sudo docker compose --env-file .env up -d
```

## Reverse Proxy Settings

When serving the app at `/karuba-setup`, retain these generated `.env` values:

```dotenv
PHX_URL_SCHEME=https
PHX_URL_PORT=443
PHX_URL_PATH=/karuba-setup
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN
```

Configure the reverse proxy to forward `/karuba-setup` to the NAS container endpoint on port `4041`. Phoenix emits prefixed asset and LiveView socket URLs, so browser requests use `/karuba-setup/assets/...` and `/karuba-setup/live`.

## Optional: Build on Another Machine

The existing scripts still support a local build followed by SSH deployment. Use this only when you cannot build on the NAS:

```sh
PLATFORM=linux/amd64 \
PHX_HOST=YOUR_NAS_OR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_SCHEME=https \
PHX_URL_PORT=443 \
PHX_URL_PATH=/karuba-setup \
scripts/synology-build-image.sh

NAS_HOST=YOUR_NAS_OR_DOMAIN \
NAS_USER=YOUR_USER \
NAS_PATH=/volume1/docker/karuba-setup \
scripts/synology-deploy-ssh.sh
```
