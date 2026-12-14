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
EOF
chmod 600 .env
```

Compose passes `SLSK_USER` and `SLSK_PASS` to Sockseek as environment variables, so the login stays out of the container's command line and config file. `PUID` and `PGID` set the user the container runs as. Use the account that owns the `config` and `sockseek` directories.

The daemon API requires sign-in. Generate a password hash and add it to `./config/sockseek.conf`, along with any further settings:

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

The example publishes no ports. The daemon API listens on port **5030** and Soulseek peers connect on **49998**; add a `ports:` section to reach them from outside the Docker network.

## Updates and CLI use

To update, run `docker compose pull`, then `docker compose up -d`.

Run one-off commands against the same configuration with:

```sh
docker compose run --rm sockseek sockseek --help
```

To run commands on a schedule, invoke them from the host's scheduler (cron or a systemd timer).
