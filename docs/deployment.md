# Deployment

Ship Laravel V behind a reverse proxy with migrations, seeds, and workers wired up. Ready-to-use files live in `deploy/` (Dockerfile, docker-compose with app/worker/Caddy, Caddyfile with TLS + security headers).

## Build

```sh
v -prod .
```

## Checklist

1. **Build** with `v -prod .` (or `deploy/Dockerfile`).
2. **Configure** env: `APP_ENV=production`, `LARAVEL_V_AUTH_SECRET` (required),
   `LARAVEL_V_DB_PATH=/data/database.sqlite`, frontend `S3_*`/`SMTP` as needed.
3. **Diagnose** before going live: `./laravel diagnose` (fails non-zero on any FAIL).
4. **Migrate** schema: `./laravel migrate` (compiled + tracked `database/migrations-sql/`).
5. **Seed** baseline data: `./laravel db:seed` (skip or scope to safe seeds in production).
6. **Start workers**: `./laravel queue:work` (in-memory drain) plus `./laravel schedule:run` every minute via host cron; durable work goes through `DbQueue`.
7. **Serve** behind Caddy/nginx with TLS (`deploy/Caddyfile`), proxying to `:8080`.
8. **Persist** SQLite to a durable path (`LARAVEL_V_DB_PATH`, not `:memory:`) or move to a server database.
9. **Tune** build parallelism with `VJOBS` for the host.

## Notes

- The default provider uses `':memory:'` SQLite unless `LARAVEL_V_DB_PATH` is set — ideal for tests, wrong for production.
- Queue drivers are in-memory; restarts drop pending jobs. Use `DbQueue` for durable work, or track status in the [Database](database.md) or [Workflows](workflows.md).
- Re-run `benchmarks/suite.v` after changing build flags so [Benchmarks](benchmarks.md) stay honest.

Next: [Benchmarks](benchmarks.md) · [Artisan CLI](artisan.md)
