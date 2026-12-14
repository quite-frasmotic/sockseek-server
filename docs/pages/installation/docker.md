# Install with Docker Compose

The image `ghcr.io/quite-frasmotic/sockseek-server` runs the Sockseek daemon on Alpine Linux. It supports linux x86/ARM and includes `ffmpeg` and `yt-dlp`. It has no WebUI: use the API or the [remote CLI](../using-sockseek/daemon.md#remote-cli).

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

The daemon runs with `--no-auth`, so anyone who can reach the API on port 5030 controls Sockseek. Only publish that port on a trusted network or behind your own access control. Put any further settings in `./config/sockseek.conf`, then start the daemon:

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

The example publishes port **49998/TCP**, the Soulseek peer listener. To accept incoming peer connections behind a router, forward that port to the Docker host. The daemon API on port **5030** is not published; add it to `ports:` to reach it from outside the Docker network.

## Updates and CLI use

To update, run `docker compose pull`, then `docker compose up -d`.

Run one-off commands against the same configuration with:

```sh
docker compose run --rm sockseek sockseek --help
```

To run commands on a schedule, invoke them from the host's scheduler (cron or a systemd timer).
