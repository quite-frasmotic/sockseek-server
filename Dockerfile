FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0-alpine AS build

ARG TARGETPLATFORM
ARG DOCKER_ARCH

WORKDIR /app

COPY --chown=root:root . /app

RUN if [ "$DOCKER_ARCH" = "amd64" ] || [ "$TARGETPLATFORM" = "linux/amd64" ]; then export DN_RUNTIME=linux-musl-x64; echo 'Building x64'; fi \
    && if [ "$DOCKER_ARCH" = "arm64" ] || [ "$TARGETPLATFORM" = "linux/arm64" ]; then export DN_RUNTIME=linux-musl-arm64; echo 'Build ARM'; fi \
    && dotnet restore /app/Sockseek.HelpGenerator/Sockseek.HelpGenerator.csproj \
    && dotnet publish /app/Sockseek.Cli/Sockseek.Cli.csproj -c Release -r "$DN_RUNTIME" -p:PublishSingleFile=true -p:PublishTrimmed=false -p:OpenApiGenerateDocuments=false --self-contained=true -o build \
    && rm -f build/*.pdb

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
    XDG_CONFIG_HOME=/config

COPY --from=build /app/build/* /usr/bin/

WORKDIR /data
EXPOSE 5030/tcp 49998/tcp
CMD ["sockseek", "daemon", "--server-ip", "0.0.0.0"]
