# Install with Docker Compose

The image `ghcr.io/quite-frasmotic/sockseek-server` runs the Sockseek daemon on Alpine Linux. It supports linux x86/ARM and includes the WebUI, `ffmpeg` and `yt-dlp`.

## Setup

Save [`compose.yaml`](https://github.com/quite-frasmotic/sockseek-server/blob/v4/compose.yaml) in an empty directory, then create the host directories and a `.env` file next to it:

```sh
mkdir -p config sockseek
cat >> .env <<EOF
PUID=$(id -u)
PGID=$(id -g)
SLSK_USER=your-soulseek-username
SLSK_PASS=your-soulseek-password
SHARE_DIR=/path/to/your/music
EOF
chmod 600 .env
```

Compose passes `SLSK_USER` and `SLSK_PASS` to Sockseek as environment variables, so the login stays out of the container's command line and config file. `PUID` and `PGID` set the user the container runs as. Use the account that owns the `config` and `sockseek` directories. `SHARE_DIR` is the music library Sockseek shares on Soulseek; it is mounted read-only, and the account needs read access to it.

The WebUI and API require sign-in. Generate a password hash and add it to `./config/sockseek.conf`, along with any further settings:

```sh
docker compose run --rm sockseek sockseek auth hash-password
echo "web-password-hash = paste-the-hash-here" >> config/sockseek.conf
```

Then start the daemon:

```sh
docker compose up -d
docker compose logs -f sockseek
```

## Storage and ports

| Host directory | Container path | Contents |
| --- | --- | --- |
| `./config` | `/config` | `sockseek.conf`, plus the daemon database and other state in `sockseek/` |
| `./sockseek` | `/data` | Default download directory |
| `$SHARE_DIR` | `/shares` | Music library shared on Soulseek, mounted read-only |

The example publishes port **49998/TCP**, the Soulseek peer listener. To accept incoming peer connections behind a router, forward that port to the Docker host. The WebUI and daemon API on port **5030** are not published. To reach them from outside the Docker network, add the port to `ports:` or use a [reverse proxy](#reverse-proxy).

## Reverse proxy

The daemon serves the WebUI and the API it calls on the same port, 5030, so a reverse proxy that serves the WebUI also serves the API. The proxy's sign-in protects both, in front of Sockseek's own. The Docker host does not need to publish port 5030: the proxy connects to the container over a shared Docker network.

This example uses [Traefik](https://doc.traefik.io/traefik/) with [Authelia](https://www.authelia.com/) forward auth. It assumes both already run in Compose on an external network named `proxy`, and that Traefik has a `websecure` entry point and a `letsencrypt` certificate resolver.

1. Define the Authelia middleware, for example as labels on the Authelia container:

   ```yaml
   labels:
     traefik.http.middlewares.authelia.forwardAuth.address: http://authelia:9091/api/authz/forward-auth
     traefik.http.middlewares.authelia.forwardAuth.trustForwardHeader: "true"
     traefik.http.middlewares.authelia.forwardAuth.authResponseHeaders: Remote-User,Remote-Groups,Remote-Email,Remote-Name
   ```

   Then add a rule for Sockseek's hostname to Authelia's `configuration.yml`:

   ```yaml
   access_control:
     rules:
       - domain: sockseek.example.com
         policy: two_factor
   ```

2. Add the `proxy` network and Traefik labels to Sockseek's `compose.yaml`, then run `docker compose up -d`:

   ```yaml
   services:
     sockseek:
       # ...
       networks:
         - default
         - proxy
       labels:
         traefik.enable: "true"
         traefik.docker.network: proxy
         traefik.http.routers.sockseek.rule: Host(`sockseek.example.com`)
         traefik.http.routers.sockseek.entrypoints: websecure
         traefik.http.routers.sockseek.tls.certresolver: letsencrypt
         traefik.http.routers.sockseek.middlewares: authelia@docker
         traefik.http.services.sockseek.loadbalancer.server.port: "5030"
   networks:
     proxy:
       external: true
   ```

Traefik passes the browser's original `Host` header on to Sockseek by default. Keep it that way: Sockseek rejects WebUI requests whose host differs from the address in the browser.

Authelia's sign-in page works only in a browser, so the [remote CLI](../using-sockseek/daemon.md#remote-cli) cannot connect through the proxy. Run it from inside the daemon's container instead. Create an API key in **System → API**, save it as `./config/api-key`, then run:

```sh
docker compose exec sockseek sockseek "Artist - Album Title" \
  --remote http://127.0.0.1:5030 --remote-api-key-file /config/api-key
```

## Updates and CLI use

To update, run `docker compose pull`, then `docker compose up -d`.

Run one-off commands against the same configuration with:

```sh
docker compose run --rm sockseek sockseek --help
```

To run commands on a schedule, invoke them from the host's scheduler (cron or a systemd timer).
