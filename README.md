# Laravel V

[![CI](https://github.com/laravelv/skeleton/actions/workflows/ci.yml/badge.svg)](https://github.com/laravelv/skeleton/actions/workflows/ci.yml) [![Version](https://img.shields.io/github/v/tag/laravelv/skeleton)](https://github.com/laravelv/skeleton/releases)

A Laravel-inspired web framework for the V programming language — familiar structure, explicit container, no globals.

```sh
# Requires V (https://vlang.io) — one cross-platform installer for all OSes
curl -fsSL https://raw.githubusercontent.com/laravelv/laravel/main/installer.vsh -o installer.vsh
v run installer.vsh my-app
cd my-app && v run .
```

```v
// routes/web.v
import handlers.task

pub fn web(mut r &laravel.Router, cfg &laravel.Config) {
    r.get('/tasks', task.index)
    r.post('/tasks', task.store)
}
```

Open `http://localhost:8080`. Run tests with `v test tests/`.

## Documentation

**Browse the docs site: <https://laravelv.github.io/docs>** — same guides in Laravel Go structure with search, dark mode, and versioning.

Start with [Introduction](docs/index.md), then [Installation](docs/installation.md) and [Architecture](docs/architecture.md). The bundled `docs/*.md` files are the version-matched source of the site.

| Section | Pages |
| ------- | ----- |
| Getting Started | [Installation](docs/installation.md) · [Directory Structure](docs/directory-structure.md) · [Deployment](docs/deployment.md) |
| Architecture | [Architecture](docs/architecture.md) — lifecycle, container, providers, facades |
| Basics | [Routing](docs/routing.md) · [Middleware](docs/middleware.md) · [Controllers](docs/controllers.md) · [Requests & Responses](docs/requests-responses.md) · [Views](docs/views.md) · [Validation](docs/validation.md) |
| Digging Deeper | [Cache](docs/cache.md) · [Events](docs/events.md) · [Queues](docs/queues.md) · [Sessions](docs/sessions.md) · [Workflows](docs/workflows.md) · [Scheduling](docs/scheduling.md) · [Mail](docs/mail.md) · [Filesystem](docs/filesystem.md) · [Notifications](docs/notifications.md) · [Frontend](docs/frontend.md) · [OpenAPI](docs/openapi.md) |
| Security | [Authentication](docs/authentication.md) · [Authorization](docs/authorization.md) |
| Database | [Database](docs/database.md) · [Migrations](docs/migrations.md) |
| Tutorials | [Blog in 30 Min](docs/tutorial-blog.md) · [API + Auth](docs/tutorial-api-auth.md) · [Jobs & Queues](docs/tutorial-queues.md) · [Testing Guide](docs/tutorial-testing.md) |
| Architecture | [Packages](docs/packages.md) · [PHP → V Migration](docs/migration-guide.md) · [Gap Analysis](docs/gap-analysis.md) |
| Tools | [Testing](docs/testing.md) · [Artisan CLI](docs/artisan.md) · [API Reference](docs/api.md) · [Benchmarks](docs/benchmarks.md) · [Laravel Go Parity](docs/laravel-go-parity.md) |
| Project | [Roadmap](docs/roadmap.md) · [Contributing](docs/contributing.md) |

Docs site: `v run tools/gen_docs.v` → `site/*.html`

## Performance

Tracked continuously in [laravelv/benchmark](https://github.com/laravelv/benchmark) — CI re-runs `GET /` (20k requests, concurrency 200) against the latest `main` on every push and publishes requests/sec, duration, and RAM there. The Go side runs the official [Laravel Go](https://github.com/laravel/go) framework (`go.laravel.com`); methodology follows the [2026 framework benchmarking](https://github.com/laravel/laravel-framework-benchmarking-2026) (same route, same load, same machine).

To measure locally: start the V app (`v run .`, port 8080) and the Laravel Go bench server (`PORT=8000 go run ./benchmarks/go-server`), then run `v run benchmarks/bench.v`.

## Project Structure

```text
laravelv/
  bootstrap/      options() wiring + boot
  commands/       Artisan commands + composition root
  database/       Migrations, seeders, factories
  docs/           Laravel-style guides + API reference
  events/         Typed events
  handlers/       Function handlers (welcome, task, broadcast)
  jobs/           Queued jobs
  listeners/      Event listeners
  models/         ORM models (Task, Post, CurrentUser)
  providers/      App service providers
  routes/         web.v, api.v, channels.v
  services/       Application services
  tests/          V tests (incl. feature/)
  tools/          Docs site generator
  main.v          Thin entry: laravel.run(bootstrap.options())
```

Repository: https://github.com/laravelv/skeleton

## License

MIT — see [LICENSE](LICENSE).
