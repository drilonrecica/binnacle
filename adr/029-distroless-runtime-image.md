# ADR 029: Distroless runtime image

Status: accepted (2026-12-02)

## Context

The container image ran on `debian:bookworm-slim` and installed
`ca-certificates` and `libsqlite3-0`. Trivy reported about 290 findings
against it, including two critical and 44 high, almost all in Debian packages
(perl, pam, util-linux, systemd libraries, the system SQLite) that Binnacle
never loads. Moving to `debian:trixie-slim` removed the criticals but still
left 53 high findings with no fixed package.

The Binnacle binary links only `libc.so.6`. `mattn/go-sqlite3` compiles its
bundled SQLite into the binary, so the system `libsqlite3-0` was unused. The
health check is the binary itself (`binnacle --healthcheck`), and operator
commands such as `binnacle reset-password` run through `docker exec` without
a shell.

## Decision

The runtime stage is `gcr.io/distroless/base-nossl-debian13`, pinned by
digest: glibc, CA certificates and tzdata, with no shell and no package
manager. The build stages move to Debian 13 (`golang:1.27-trixie`,
`node:24-trixie`) so the binary is built against the same glibc it runs on.

The process runs as the `binnacle` user with UID/GID 999, as in earlier
images. Its `/etc/passwd` and `/etc/group` entries are appended to the
distroless defaults in the build stage, and `/var/lib/binnacle` is created
there with that owner. Existing volumes keep working without a `chown`, and
Compose files that set `user: "binnacle:65532"` keep resolving the name.

## Consequences

- Trivy reports no high or critical findings for the image; what remains are
  low and medium glibc findings with no fixed package.
- The image is about 47 MB instead of 150 MB.
- `docker exec <container> sh` no longer works. `docker exec <container>
  binnacle …` does, and debugging needs `docker cp` or a sidecar with a shell.
