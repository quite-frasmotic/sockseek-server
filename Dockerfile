FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:11.0-alpine AS build

ARG TARGETARCH

RUN apk add --no-cache nodejs npm

WORKDIR /src

COPY . .

RUN case "$TARGETARCH" in \
      amd64) rid=linux-musl-x64 ;; \
      arm64) rid=linux-musl-arm64 ;; \
      *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac \
    && dotnet publish Sockseek.Cli/Sockseek.Cli.csproj -c Release -r "$rid" --self-contained \
      -p:PublishSingleFile=true -p:PublishTrimmed=false -p:DebugType=none \
      -p:SkipNixSettingsGeneration=true -p:OpenApiGenerateDocuments=false \
      -o /app

FROM alpine:3.25

RUN apk add --no-cache \
      ca-certificates \
      ffmpeg \
      icu-libs \
      libgcc \
      libssl3 \
      libstdc++ \
      tzdata \
      yt-dlp \
      zlib \
    && mkdir -p /config /data \
    && chmod 777 /config /data

ENV HOME=/config \
    XDG_CONFIG_HOME=/config \
    XDG_DATA_HOME=/config \
    PATH="/app:${PATH}"

COPY --from=build /app/ /app/

WORKDIR /data
EXPOSE 5030/tcp 49998/tcp
CMD ["sockseek", "daemon", "--server-ip", "0.0.0.0"]
