# syntax=docker/dockerfile:1

# Multi-stage build for the Binnacle monitoring service.
# Supports linux/amd64 and linux/arm64 via buildx.

FROM node:26-trixie@sha256:6d0ae40489ede3f88e546051a5cfb39e4f84390909f8966590da1956b37ad65c AS web
WORKDIR /src
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY web/package.json web/package.json
RUN npm i -g pnpm@11.12.0 && pnpm --dir web install --frozen-lockfile
COPY web/ web/
RUN pnpm --dir web build

FROM golang:1.27.4-trixie@sha256:0265811751813d84b20ece57dc7af6c2f9832595c5e8dc3d138f05aca9f9bf28 AS build
ARG VERSION=dev
WORKDIR /src
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc libc6-dev \
 && rm -rf /var/lib/apt/lists/*
COPY go.mod go.sum ./
RUN go mod download
COPY . .
COPY --from=web /src/internal/webembed/dist internal/webembed/dist
RUN CGO_ENABLED=1 go build -ldflags="-s -w -X main.version=${VERSION}" -o /binnacle ./cmd/binnacle
# The runtime image has no shell, so its user and data directory are prepared
# here. The "binnacle" user keeps UID/GID 999 from earlier images: existing
# volumes keep their ownership and Compose files that say `user: binnacle:…`
# keep working.
COPY --from=gcr.io/distroless/base-nossl-debian13@sha256:f21fdfe4ede467d9ea8a6caaec1f8381ea4502243a3e8bb1c43df80c6fbaaeae /etc/passwd /etc/group /out/etc/
RUN echo 'binnacle:x:999:999:binnacle:/var/lib/binnacle:/sbin/nologin' >> /out/etc/passwd \
 && echo 'binnacle:x:999:' >> /out/etc/group \
 && mkdir -p /out/var/lib/binnacle \
 && chmod 700 /out/var/lib/binnacle

# Runtime: distroless glibc base (C library, CA certificates, tzdata; no shell,
# no package manager). The binary links only libc and bundles its own SQLite.
FROM gcr.io/distroless/base-nossl-debian13@sha256:f21fdfe4ede467d9ea8a6caaec1f8381ea4502243a3e8bb1c43df80c6fbaaeae

COPY --from=build /binnacle /usr/local/bin/binnacle
COPY --from=build /out/etc/passwd /out/etc/group /etc/
COPY --from=build --chown=999:999 /out/var/lib/binnacle /var/lib/binnacle

USER binnacle
WORKDIR /var/lib/binnacle
VOLUME /var/lib/binnacle
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD ["/usr/local/bin/binnacle", "--healthcheck"]

ENTRYPOINT ["/usr/local/bin/binnacle"]
