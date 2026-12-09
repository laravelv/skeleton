# Introduction

Laravel V is a Laravel-inspired full-stack web framework for the [V programming language](https://vlang.io). It pairs V's fast compilation, memory safety, and `veb` web server with familiar Laravel concepts: routing, middleware, controllers, an Eloquent-like ORM, validation, caching, events, queues, authentication, and testing.

It is modeled on the official [Laravel Go](https://github.com/laravel/go) framework: explicit `bootstrap.options()` wiring consumed by `laravel.run()`, `routes/web|api|channels` splits, `handlers/`, `jobs/`, `listeners/`, `commands/`, compiled-in migrations, and feature tests. See [Laravel Go Parity](laravel-go-parity.md) for the adoption checklist and deliberate V adaptations.

If you know Laravel, you already know Laravel V. If you know V, you can be productive in minutes.

```v
// routes/web.v
pub fn web(mut r &laravel.Router, cfg &laravel.Config) {
    r.get_named('/tasks', task.index, 'tasks.index')
    r.post('/tasks', task.store)
}
```

```v
// handlers/task/task.v
pub fn index(mut ctx laravel.Context) veb.Result {
    tasks := ctx.orm().all[models.Task]()
    return ctx.json(tasks)
}
```

## Why Laravel V?

- **Familiar structure** — `models/`, `handlers/`, `providers/`, `bootstrap/`, `routes/`, `tests/` with service providers, facades, and artisan-style CLI.
- **Explicit, not magical** — No globals. Services are bound once in providers and read through typed accessors (`ctx.orm()`, `ctx.cache()`, ...) — no string keys, no runtime lookups in app code.
- **Batteries included** — Router, SQLite ORM, migrations, validation, cache, events, queues, auth tokens, sessions, gates, views, workflows, OpenAPI, and WebSockets out of the box.
- **Fast and safe** — Static typing, no hidden runtime, `-prod` builds serving ~9k req/s in benchmarks.

> [!NOTE]
> Laravel V is inspired by Laravel, not a port of it. PHP APIs are adapted to V's static typing and `veb` request lifecycle. See [Roadmap](roadmap.md) for parity status.

## Feature Overview

| Area | What you get |
| ---- | ------------ |
| [Routing](routing.md) | `GET/POST/PUT/PATCH/DELETE`, `:params`, wildcards, groups |
| [Middleware](middleware.md) | Named, group, and global middleware |
| [Controllers](controllers.md) | Plain structs with `mut ctx laravel.Context` handlers |
| [Validation](validation.md) | `required|min|max|email|numeric|in` rules |
| [Database](database.md) | SQLite ORM, [migrations](migrations.md), multi-connection manager, [Postgres target](database-postgres.md) |
| [Cache / Events / Queues](cache.md) | Memory/file/tagged cache, typed + named events, batches, chains, failed jobs, rate limiting |
| [Auth](authentication.md) | Tokens, refresh, password resets, verification, remember-me, bcrypt, sessions, [gates](authorization.md) |
| [Mail / Filesystem / Notifications](mail.md) | Log/SMTP mail, local/S3 files, multi-channel notifications, [scheduler](scheduling.md) |
| [Testing](testing.md) | `test_request()` dispatch without a network listener |
| [Request Lifecycle](lifecycle.md) | Boot → dispatch → handler → response, all explicit |
| [Services](services.md) | `Services` struct, `services.from(ctx)`, explicit job dependencies |
| [Artisan CLI](artisan.md) | `migrate`, `seed`, `make:*`, `queue:work`, MCP tools |
| [Frontend](frontend.md) | Views, `asset()` / `mix()` / Vite helpers, Inertia, [Broadcasting](broadcasting.md) |
| [Framework](framework.md) | The reusable `laravel` module (`laravelv/laravel`): install, pin, versioning |

## Next Steps

- New here? Start with [Installation](installation.md).
- Want the big picture? Read [Architecture](architecture.md) and [Directory Structure](directory-structure.md).
- Building an API? See [Routing](routing.md), [Controllers](controllers.md), and [OpenAPI](openapi.md).
- Going live? See [Deployment](deployment.md) and [Benchmarks](benchmarks.md).
