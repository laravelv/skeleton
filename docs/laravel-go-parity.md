# Laravel Go Parity

What Laravel V took from the official [Laravel Go](https://github.com/laravel/go)
framework, what was deliberately adapted, and what is still missing. Kept
current: update this file with every change that moves a row.

## Adopted 1:1

| Laravel Go | Laravel V | Where |
| ---------- | --------- | ----- |
| `laravel.Run(bootstrap.Options())` | `boot()` + `laravel.run(app, options())` | `laravel/options.v`, `bootstrap/app.v`, `main.v` |
| `Routes{Web, API, Channels, Health}` | `Options{providers, commands}` + direct `routes.web/api/channels(mut r, cfg)` calls | Same split/files/signatures; direct calls (stock 0.5.3 vs stored fns) |
| `routes/web.go, api.go, channels.go` (`Web(route, cfg)`) | `routes/web.v, api.v, channels.v` (`web(mut r, cfg)`) | Same split, same injected signatures (+ `/up` health route) |
| `handlers/<res>/` packages | `handlers/<res>/` modules | `handlers/welcome/show.v`, `handlers/task/task.v` |
| `models/` package | `models/` module | `models/task.v`, `models/post.v`, `models/user.v` |
| Plain-struct jobs with `handle` | `laravel.Job` + `handle(mut app)` | `jobs/`, `laravel/queue.v` |
| Typed events + listeners | `listen[T]` / `dispatch` + `listeners.register` | `events/`, `listeners/`, `laravel/events.v` |
| `commands/` + artisan registry | `ConsoleCommand` + `commands.all()` | `commands/`, `laravel/contracts.v` |
| Forward-only compiled migrations | `run_all()` schema builders | `database/migrations/` |
| Seeders + factories | `run_all()` seeders, pure factory fns | `database/seeders/`, `database/factories/` |
| Feature tests through real routes | `test_request` (no listener) | `tests/feature/` |
| Inertia pages in `resources/js/pages` | Same | `resources/js/pages/Welcome.tsx` |
| `AGENTS.md`, `CLAUDE.md`, `.agents/skills/` | Same | repo root, `.agents/skills/` |
| Benchmarks in CI | `bench.yml` + `benchmarks/suite.v` | `benchmark`, `benchmarks/` |

## Deliberately Adapted (V Constraints)

| Area | Laravel Go | Laravel V | Why |
| ---- | ---------- | --------- | --- |
| Entry casing | `laravel.Run(bootstrap.Options())` | `laravel.run(bootstrap.options())` | V bans uppercase fn names |
| Service access | `services.From(ctx)` | `services.from(ctx)` + `ctx.orm()/cache()/...` accessors | No globals; typed, compile-time checked, no string keys |
| Resource routes | `Route::resource` magic | explicit five routes; `r.resource(...)` kept for scaffolds | No hidden registration in app code; scaffold helper documents its table |
| Interface slices | `[]iface{c{}}` literals | append-built (`mut out := []Iface{}; out << C{}`) | 0.5.3 parser rejects interface literals |
| Fallback | framework default 404 | `r.fallback(laravel.not_found_handler)` opt-in | Explicit over implicit; no closure, no `veb` import |
| ORM writes | generic `save[T]` per model | `save[Task]` + `exec_raw` for other models | Stock 0.5.3 instantiates generic `sql insert` once per binary; `select` (`all`/`find`) is unaffected |

## Still Missing

Execution gaps where the API surface exists but the backend is not yet real
(see also [Roadmap](roadmap.md)):

- **Queue drivers**: database/Redis/SQS descriptors exist; execution is
  in-memory. Durable cross-process execution is the next milestone.
- **SMTP delivery**: validates + logs; no live send yet.
- **S3 filesystem**: local-backed mirror; no HTTP backend yet.
- **Broadcasting**: channel auth + in-process dispatch exist; no Reverb-style
  WebSocket server yet.
- **Inertia SSR / deferred / live props**: payload + versioning exist;
  server-side rendering pipeline is future work.
- **Repository split**: done — `laravelv/laravel` holds the reusable
  `laravel` module (pinned via `~/.vmodules`), this repo is the application
  skeleton (see [Framework](framework.md)).

## Verification

Parity is enforced by `tests/feature/app_boot_test.v` (Options boot, health,
welcome, resource CRUD, API, channel auth allow/deny, 404 fallback, job +
listener delivery, services, factories) and the CI loop pinned to stock V
0.5.3. When adding a Laravel Go feature, add its row here, its test in
`tests/feature/`, and its guide under `.agents/skills/`.
