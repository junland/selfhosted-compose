# selfhosted-compose

A collection of Docker Compose files for managing self-hosted services. Each service is organized into its own directory with a dedicated `Composefile`, and a top-level `Composefile` ties them all together using the Compose `include` directive.

## Services

| Service | Description |
|:-------:|:-----------:|
| [gitd](gitd/) | Self-hosted Git forge (Forgejo) for repository management |
| [grafana](grafana/) | Monitoring and visualization platform for metrics and dashboards |
| [haproxy](haproxy/) | Reverse proxy and load balancer for routing HTTP/HTTPS traffic |
| [hass](hass/) | Home automation system (Home Assistant) |
| [hoarder](hoarder/) | Bookmark and web hoarding service with full-text search (MeiliSearch) |
| [jellyfin](jellyfin/) | Media server for streaming movies, TV shows, and music |
| [ollama](ollama/) | Local LLM inference engine with GPU acceleration |

## Prerequisites

- Install `docker` or `podman`.
- Install `docker-compose`.

## Getting Started

1. **Clone the repository:**

   ```sh
   git clone https://github.com/junland/selfhosted-compose.git
   cd selfhosted-compose
   ```

2. **Configure environment variables:**

   Copy the default environment file and edit it with your own values:

   ```sh
   cp default.env .env
   ```

   See [`default.env`](default.env) for available configuration keys. All variables are prefixed with `SELFHOSTED_` and are organized by service. Compose refuses to start until every key marked `REQUIRED` is set.

3. **Create the files Home Assistant includes (first install only):**

   ```sh
   docker compose -f Composefile run --rm --no-deps --entrypoint touch hass /config/automations.yaml /config/scripts.yaml /config/scenes.yaml
   ```

4. **Start all services:**

   ```sh
   docker compose -f Composefile up -d
   ```

   To start a single service, name it:

   ```sh
   docker compose -f Composefile up -d ollama
   ```

## First-Time Setup

**Hoarder:** Set `SELFHOSTED_HOARDER_DISABLE_SIGNUPS="false"`, start the service, and create your account. Then set it back to `"true"` and run `docker compose -f Composefile up -d hoarder`.

Download the models used for tagging:

```sh
docker exec ollama-app-service ollama pull qwen:7b
docker exec ollama-app-service ollama pull llava:7b
```

**Home Assistant:** It rejects requests from HAProxy until you trust the proxy, so the first visit has to bypass it.

1. On the server, get the container's IP address and prefix length:

   ```sh
   docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}/{{.IPPrefixLen}}{{end}}' hass-app-service
   ```

2. On your computer, run `ssh -L 8123:<container-ip>:8123 <server>`, open `http://localhost:8123`, and finish the setup.
3. Under **Settings > System > Network > HTTP server**, turn on **Trust X-Forwarded-For** and add the container network's subnet to **Trusted proxies** (for a container at `172.18.0.5/16`, that is `172.18.0.0/16`).
4. After the restart, confirm the new settings within 5 minutes, or Home Assistant reverts them.

## Directory Structure

```
.
├── Composefile          # Top-level Compose include file
├── default.env          # Default environment variable definitions
├── gitd/                # Forgejo Git forge
├── grafana/             # Grafana dashboards
├── haproxy/             # HAProxy reverse proxy (includes config)
├── hass/                # Home Assistant
├── hoarder/             # Karakeep bookmarking service
├── jellyfin/            # Jellyfin media server
└── ollama/              # Ollama LLM inference engine
```

## Example Systemd Service File

Below is a example of a systemd file if you want to put this as a service:

```
[Unit]
Description=Selfhosted Applications
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=true
WorkingDirectory=/etc/selfhosted-ng
ExecStartPre=/usr/bin/mkdir -p /var/run/haproxy
ExecStart=/usr/bin/docker compose -p selfhosted -f Composefile --env-file ./default_override.env up --remove-orphans -d
ExecStop=/usr/bin/docker compose -p selfhosted -f Composefile --env-file ./default_override.env down -t 120
TimeoutStopSec=180

[Install]
WantedBy=multi-user.target
```

## License

This project is licensed under the [MIT License](LICENSE).
