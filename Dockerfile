FROM mcr.microsoft.com/dotnet/sdk:10.0

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl socat ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY docker/xdg-open /usr/local/bin/xdg-open
COPY docker/canvas-authoring-entrypoint /usr/local/bin/canvas-authoring-entrypoint
RUN chmod +x /usr/local/bin/xdg-open /usr/local/bin/canvas-authoring-entrypoint

EXPOSE 1234

ENTRYPOINT ["canvas-authoring-entrypoint"]
