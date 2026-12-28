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

- Use a Linux host with Docker or Podman and a Compose provider that supports `include`. The commands below use `docker compose`.
- Jellyfin and Ollama require NVIDIA GPUs exposed as `nvidia.com/gpu=all` through the [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/cdi-support.html).
- Home Assistant uses host networking for local device discovery. Reserve TCP port 8123 and restrict access to localhost and HAProxy using the host firewall.

## Upgrading an existing installation

Before recreating containers, back up any Home Assistant files in `/media` and any Karakeep data stored outside `/data`. The `hass_media_data` volume now mounts at `/media` instead of `/config/media`. Restore any missing files there. Karakeep now always uses `/data`; migrate any custom `SELFHOSTED_HOARDER_DATA_DIR` contents into `hoarder_app_data` first.

If you use a USB adapter or `/dev/dri` with Home Assistant, add the device mappings below before restarting. Home Assistant now uses the image's default startup command. Read its logs with `docker compose -f Composefile logs hass`.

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

3. **Optional: configure Home Assistant hardware.** Add only the devices you use under `services.hass` in [hass/Composefile](hass/Composefile). Replace `<adapter-id>` with the name from `ls /dev/serial/by-id/`.

   ```yaml
   devices:
     - /dev/serial/by-id/<adapter-id>:/dev/ttyACM0
     - /dev/dri:/dev/dri
   ```

4. **Create the files Home Assistant includes (first install only):**

   ```sh
   docker compose -f Composefile run --rm --no-deps --entrypoint touch hass /config/automations.yaml /config/scripts.yaml /config/scenes.yaml
   ```

5. **Start all services:**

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

1. On your computer, run `ssh -L 8123:127.0.0.1:8123 <server>`, open `http://localhost:8123`, and finish the setup.
2. On the server, get HAProxy's IP address:

   ```sh
   docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' haproxy-web-service
   ```

3. Under **Settings > System > Network > HTTP server**, turn on **Trust X-Forwarded-For** and add HAProxy's IP address to **Trusted proxies**.
4. After the restart, confirm the new settings within 5 minutes, or Home Assistant reverts them. Update the trusted address if HAProxy's IP changes when you recreate the stack.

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

Set `WorkingDirectory` to the cloned repository containing your `.env` file. If you already use a custom Compose project name, keep it in both commands.

```
[Unit]
Description=Selfhosted Applications
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=true
WorkingDirectory=/etc/selfhosted-compose
ExecStartPre=/usr/bin/mkdir -p /var/run/haproxy
ExecStart=/usr/bin/docker compose -f Composefile up --remove-orphans -d
ExecStop=/usr/bin/docker compose -f Composefile down -t 120
TimeoutStopSec=180

[Install]
WantedBy=multi-user.target
```

## License

This project is licensed under the [MIT License](LICENSE).
