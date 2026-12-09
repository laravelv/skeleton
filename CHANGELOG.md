# Changelog

## Unreleased

- Import path is now `import laravelv.laravel` (framework installed at
  `~/.vmodules/laravelv/laravel`); `v.mod` lists it as a dependency and the
  installer fetches it. The module name stays `laravel`.
- `laravelv.session` is canonical for the session value and cookie codec;
  the framework aliases them in `session_compat.v`.

- Fuse (circuit breaker for queue jobs): `JobMiddleware` hook on the queue
  drivers with release-without-attempt, `FuseMiddleware`, `fuse:*` commands,
  the `/fuse` status page, and circuit-breaker events. New `laravelv/fuse`
  package mirrors the core. `Throttle.check` now takes `&Cache` instead of
  `mut &Cache` (stock V miscompiled the double pointer).

## v0.6.0 - 2026-12-04

Breaking security + infrastructure release. Every `laravelv/*` repo tagged
`v0.6.0`; all checkout pins and `v.mod` versions set to `0.6.0`.

- Security (framework): HMAC-SHA256 expiring access tokens replace the
  forgeable static-secret format (old tokens rejected — re-issue on login);
  opaque single-use refresh rotation with revocation; random digest-stored
  reset/verify/remember tokens; session-bound CSRF; signed cookie transport
  (`SessionCodec`) with sid rotation; escaped-by-default views; throttled
  auth middleware (600/min/IP); env-based auth secret
  (`LARAVEL_V_AUTH_SECRET`). `Auth.issue_refresh_token`/`refresh` are now
  `mut`; `Workflow.set/delete/reset` no longer persist (use `save()!`);
  legacy token format rejected — see `SECURITY.md`.
- Real drivers (framework): SMTP via `net.smtp` (no log fallback;
  `new_smtp_mailer(config)`), S3 via `net.s3` (no local mirror;
  `new_s3_filesystem(config)` returns `&S3Filesystem`), Redis cache +
  atomic locks + distributed throttle, durable `DbQueue`, DB notifications,
  cron expressions + locked scheduler runs, ORM transactions, tracked
  migrations (status/rollback/fresh), workflow revision CAS + history.
- Inertia v3 adapter (detection, 409/version, 303/409 redirects, partials,
  422, HTML shell) with `INERTIA_MATRIX.md` (browser passes pending);
  templates (layout/partial/each/conditional); API envelopes.
- CLI: `migrate:status/rollback/fresh`, `db:seed`, `cache:clear`,
  `queue:failed/retry`, `schedule:run`, `diagnose`, `make:{controller,
  migration,middleware,request,job,event,listener}`; provider honors
  `LARAVEL_V_DB_PATH`; reference suites (web session, Inertia, API).
- Live-integration evidence (Redis/SMTP/S3 servers, browser adapters) and
  metrics/tracing remain open — see `RELEASE_READINESS.md`.

## v0.5.0 - 2026-12-04

Unified org-wide release: every `laravelv/*` repo tagged `v0.5.0`.
Standalone packages import as `laravelv.<pkg>` (dotted `v.mod` names,
`.vmodules/laravelv/<pkg>` installs); `broadcasting` module aligned to its
repo name. All checkout pins and `v.mod` versions set to `0.5.0`.

- Go-parity layout (Laravel Go has no `app/`): `app/models/` →
  top-level `models/`, `app/controllers/` → `handlers/task/` (plain
  `task.index/show/store/update/destroy` fns), `app/providers/` →
  top-level `providers/`; `bootstrap/providers.v` stub and `app/app.v`
  removed. `make:controller` → `make:handler` (writes
  `handlers/<name>/`), generators/MCP tools scan the new paths.
  `public/favicon.ico` + `storage/` skeleton (`.gitignore` stubs) added.
  Org rename fallout fixed everywhere: `laravel-v/*` → `laravelv/*`,
  bench repo `laravel-go-bench` → `benchmark`, CI pins
  `laravelv/laravel@v0.5.0`. All gates green: `fmt -l`, `vet`,
  `-check`, 11/11 `tests/`, in-process bench, docs build.
- Explicit dependencies over container reach-in: typed `ctx` accessors
  (`ctx.orm()/.cache()/.validator()/.events()/.queue()/.auth()/.config()/.router()`),
  `ctx.param()` returns `?string`, middleware declared in `Options.middleware`
  and applied at boot, listeners registered explicitly in `boot()`, jobs
  carry dependencies on the struct (set at dispatch), `Validatable` models,
  `services.from(ctx)` + `Services` struct, new [Request Lifecycle](docs/lifecycle.md)
  and [Services](docs/services.md) guides. `app.make`/`mut_router` remain only
  in composition roots (`bootstrap/`, `commands/`, providers, test setup).
- Routing refactor (Laravel Go clarity, V-correct mechanics): route files are
  `pub fn web(mut r &laravel.Router, cfg &laravel.Config)` — router and config
  injected, no `app.mut_router()` in route files (`&Router`, not a value copy,
  because appends must propagate). Handlers are plain functions
  (`controllers.tasks_index`, ...); no controller structs or instantiation.
  Named routes via `r.get_named(...)` (+ put/post/patch/delete) with
  `r.url_for(name, params)`; declarative `r.fallback(laravel.not_found_handler)`
  with no `veb` import in route files. Composition is `laravel.base_app()` +
  direct route calls + `laravel.register_core()`, shared by `boot()`,
  console boot, and `laravel.run(app, opts)`. Route functions are never
  stored as values: stock V 0.5.2 miscompiles stored cross-module
  `fn (mut &Router, ...)` (runtime crash; direct calls are fine). Requires
  framework v0.3.1 (v0.2.0's stored-`RouteSet` and v0.3.0's `mut`-on-`&`
  parameter both crash at runtime on stock 0.5.2 — do not use).
- Laravel Go alignment: `laravel.run()` entry point with explicit `Options`
  (`laravel/options.v`); `main.v` boots then runs.
- Router: `resource()` CRUD registration and `fallback()` handler.
- App layout: `handlers/`, `jobs/`, `events/`, `listeners/`, `commands/`,
  `services/`, `database/{migrations,seeders,factories}`,
  `resources/js/pages/`, `tests/feature/` (+ `Post`, `CurrentUser` models).
- Console: commands moved to `commands/` (`ConsoleCommand` + `all()` registry,
  single `boot_app` composition root); `make:seeder` emits seeder stubs.
- Channel auth routes (`routes/channels.v`), `/up` health route, welcome handler.
- Agent support: rewritten `AGENTS.md`, new `CLAUDE.md`, 7 `.agents/skills/`.
- Docs: new [Laravel Go Parity](docs/laravel-go-parity.md) checklist.

## 0.2.0

- Added CLI commands.
- Added views, sessions, password hashing, workflows, migrations,
  and OpenAPI helpers.
- Added auth gates and additional tests.

## 0.1.0

- Initial Laravel V framework implementation.
- Service container and providers.
- Runtime router, groups, and middleware.
- SQLite ORM helpers.
- Cache, validation, events, queues, and auth.
- Example application and tests.