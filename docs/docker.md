# Docker

The image `ghcr.io/quite-frasmotic/sockseek-server` runs the Sockseek daemon on Alpine Linux. It supports linux x86/ARM and includes `ffmpeg` and `yt-dlp`.

## Setup

Save [`compose.yaml`](../compose.yaml) in an empty directory, then create the host directories and a `.env` file next to it:

```shell
mkdir -p config sockseek
cat >> .env <<EOF
PUID=$(id -u)
PGID=$(id -g)
SLSK_USER=your-soulseek-username
SLSK_PASS=your-soulseek-password
EOF
chmod 600 .env
```

Compose passes `SLSK_USER` and `SLSK_PASS` to Sockseek as environment variables, so the login stays out of the container's command line and config file. `PUID` and `PGID` set the user the container runs as. Use the account that owns the `config` and `sockseek` directories to avoid [docker file permission problems](https://ikriv.com/blog/?p=4698).

Put any further settings in `./config/sockseek.conf`, then start the daemon:

```shell
docker compose up -d
docker compose logs -f sockseek
```

The compose stack mounts two directories relative to `compose.yaml`:

* `/config` (at `./config` on host) - `sockseek.conf` and other configuration
* `/data` (at `./sockseek` on host) - the default download directory

The example publishes no ports. The daemon API listens on port **5030** and Soulseek peers connect on **49998**; add a `ports:` section to reach them from outside the Docker network.

## CLI use

Run one-off commands against the same configuration with:

```shell
docker compose run --rm sockseek sockseek --help
```

To run commands on a schedule, invoke them from the host's scheduler (cron or a systemd timer).
