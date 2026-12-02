# Changelog

All notable changes to Binnacle are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.1] - 2026-12-03

1.3.0 was tagged but never published: its release gate failed on the
write-rate benchmark (see Fixed below). 1.3.1 contains everything listed here.

### Security

- Go 1.27.4 and patched `golang.org/x/crypto` (v0.59.0) and OpenTelemetry
  (v1.47.0): fixes 13 standard-library vulnerabilities reachable from
  Binnacle's HTTP server and clients, and the x/crypto and OpenTelemetry
  advisories reported by govulncheck.
- The image now runs on a distroless Debian 13 base (ADR 029) instead of
  Debian 12 slim. Trivy reports no high or critical findings against it, down
  from 2 critical and 44 high, and the image is 47 MB instead of 150 MB.
- The bundled Docker socket proxy moves to `wollomatic/socket-proxy` 1.14.0,
  which hardens bind-mount restrictions and label handling.
- Web build tooling: `cross-spawn` 7.1.2 and `minimatch` 11.0.10.

### Changed

- The container has no shell. `docker exec <container> binnacle …` commands,
  such as `reset-password`, work as before; `docker exec <container> sh` does
  not. The process still runs as the `binnacle` user (UID/GID 999), so
  existing data volumes and Compose files need no change.

### Added

- Domain sweep (ADR 028): a list of the operator's public domains, independent
  of Docker resources, probed on an interval (10 minutes to 24 hours, one hour
  by default) for NS and A/AAAA records, the final status of
  `GET https://<domain>/`, certificate issuer and expiry, the
  `Strict-Transport-Security` and `Content-Security-Policy` headers, the SPF
  record and the DMARC policy. A fingerprint change between two runs writes a
  `domain_change` event to the Changes page.
- Five alert families for swept domains: `domain_unreachable`,
  `domain_cert_expiring` (14 days), `domain_dns_missing`,
  `domain_mail_auth_missing` and `domain_headers_missing`.
- `/api/v1/sweep/domains` routes, a Domains card under Settings › Alerting,
  the `[sweep]` settings section (`BINNACLE_SWEEP_ENABLED`,
  `BINNACLE_SWEEP_MAX_CONCURRENCY`, `BINNACLE_SWEEP_DEFAULT_INTERVAL`) and
  seven demo domains.

### Fixed

- A firing alert rewrote its row on every 10-second evaluation even when the
  observed value had not changed. With the domain alert families, whose values
  hold for hours, this raised the write rate to 1.4 transactions per second
  (target 1.0). The row is now rewritten only when the value changes, and at
  least every five minutes to keep `lastObservedAt` current.
- Alert resolution failed on every tick with a duplicate `events.id`, because
  the `alert_triggered` and `alert_resolved` events of one alert shared an id;
  a firing alert never resolved.
