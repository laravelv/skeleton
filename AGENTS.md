# Laravel V Agent Guide

Laravel V is a Laravel-inspired full-stack web framework for the
[V programming language](https://vlang.io), modeled on the official
[Laravel Go](https://github.com/laravel/go) framework. Batteries included:
routing, validation, ORM, migrations, seeders, factories, queues, workflows,
events, listeners, auth, policies, broadcasting, mail, notifications, cache,
sessions, filesystem, Inertia, testing, and an artisan-style CLI.

V constraints shape every API: **no global variables**, static typing,
`Option`/`Result` types (`or {}` handling), and `v fmt` canonical style.
Pinned toolchain for CI: stock V 0.5.3 prebuilt.

## Build and Test

```sh
v -check main.v        # type check the whole app
v vet .                # vet framework + app
v test tests/          # full suite (includes tests/feature/)
v run .                # serve on $PORT or 8080
v run . <command>      # migrate | seed | queue:work | route:list | ... (see commands/)
```

Run `v fmt -w .` before committing. CI gates: `fmt -l` clean, `vet`, `-check`,
`v test tests/`, in-process benchmarks, docs build.

## Project Layout (Laravel Go adapted for V)

Go's root packages map 1:1 to V directories (V file names are `snake_case`,
types stay `CamelCase`):

| Laravel Go | Laravel V | Notes |
| ---------- | --------- | ----- |
| `main.go` | `main.v` | Thin: only `laravel.run(bootstrap.options())` |
| `bootstrap/app.go` (`Options()`) | `bootstrap/app.v` (`options()`) | Lowercase: V bans uppercase fn names |
| `routes/web.go, api.go, channels.go` | `routes/web.v, api.v, channels.v` | Same split |
| `handlers/<res>/` | `handlers/<res>/` | Plain handler fns, e.g. `welcome.show`, `task.index` |
| `models/` | `models/` | Plain ORM structs in one `models` module |
| `jobs/` | `jobs/` | Structs with `handle(mut app)` implementing `laravel.Job` |
| `events/`, `listeners/` | `events/`, `listeners/` | Typed events; `listeners.register(mut app)` in provider boot |
| `commands/` | `commands/` | Structs implementing `laravel.ConsoleCommand`; listed in `commands.all()` |
| `database/migrations, seeders, factories` | `database/migrations, seeders, factories` | Compiled into the binary; `run_all()` |
| `resources/js/pages/` | `resources/js/pages/` | Inertia pages (`.tsx`) |
| `tests/feature/` | `tests/feature/` | Full-stack tests through real routes |
| `services/` | `services/` | Plain structs, `services.new(app)` — no container magic |

Rule: only `bootstrap/` and `commands/` compose providers and routes
(`commands.boot_app` is the single composition root). Nothing else imports
`bootstrap`. Framework code (`laravel/`) never imports app code.

## How To (copy these patterns)

**Routes** (`routes/web.v`): route files are `pub fn web(mut r &laravel.Router, cfg &laravel.Config)` — router and config arrive as parameters, never via `app.mut_router()`. Verbs: `r.get/post/put/patch/delete(path, handler)`, named variants `r.get_named(path, handler, 'name')` (+ `put/post/patch/delete_named`), `r.group('/prefix', fn (mut g laravel.RouterGroup) {...})`, `r.fallback(laravel.not_found_handler)`. URL generation: `r.url_for('tasks.show', {'id': '7'})`. API routes in `routes/api.v` under `/api`; channel auth in `routes/channels.v`. Handlers: `fn (mut ctx laravel.Context) veb.Result` (compile-time checked at the route line).

**Handlers** (`handlers/<res>/`): plain functions per resource — page-level
(`welcome.show`) and resource verbs (`task.index`, `task.show`,
`task.store`, `task.update`, `task.destroy`). No structs, no instantiation
in route files. Generate a new set with `v run . make:handler Name`
(writes `handlers/<name>/`).

**Models** (`models/`): plain structs with `@[table: 'x']` and field
attributes. Query via `app.make[laravel.ORM]()` (`all[T]`, `find[T]`,
`save[T]`, `exec_raw`). Schema changes go in `database/migrations/` via the
`Schema` builder (`new_schema` → `increments/string/boolean/timestamps` →
`create(mut orm)`); seed data in `database/seeders/`; test objects via
`database/factories/` constructors.

**Container**: services are shared heap references bound once in provider
`register()` (composition root). App code never calls `app.make` — handlers
and middleware use typed accessors (`ctx.orm()`, `ctx.cache()`,
`ctx.validator()`, `ctx.events()`, `ctx.queue()`, `ctx.auth()`,
`ctx.config()`, `ctx.router()`); app services via `services.from(ctx)`.
`app.make[T]()` / `mut_router()` appear only in `bootstrap/`, `commands/`,
providers, and test setup. Facades (`app_cache(app)`, ...) return the same
shared references. No globals, no singletons-by-magic.

**Events/listeners/jobs**: define event struct in `events/`; subscribe in
`listeners/*.v` via `evts.listen[MyEvent](on_my_event)` inside
`pub fn register(mut app laravel.Application)`; `bootstrap.boot()` (and
console boot) calls `listeners.register(mut app)` explicitly. Jobs are
structs with dependencies set at dispatch
(`jobs.SendWelcomeEmail{email: ..., cache: ctx.cache()}`) and
`handle(mut app laravel.Application)`; push with `ctx.queue().push(...)`.

**Validation**: pipe rules via `ctx.validator().validate(data, rules)`
(`required|max:255|email|...`); domain invariants via `Validatable`
(`fn (t Task) validate() !`) implemented on the model — compile-time
checked, no rule strings.

**Testing** (`tests/feature/`): boot with `bootstrap.boot()`, run migrations
for non-provider tables, dispatch with
`laravel.test_request(app, method, url, data)` /
`test_request_with_headers(...)` — no network listener. Assert with
`assert_status` / `assert_see`. Queue/event behavior: push/dispatch, then read
back container state.

## Common Pitfalls

- V 0.5.3 is stricter than newer toolchains: no map copies
  (`m2 := m1` fails — use `.clone()`), `json2` lives in `x.json2` with explicit
  options args, `sql` is a reserved identifier, `Database.connection` needs
  `or {}`, bound method values must be passed directly as call args (storing
  `f := c.index` then calling mis-compiles on 0.5.3).
- Interface slices: build with `mut out := []Iface{}; out << Concrete{}` —
  `[]Iface{Concrete{}}` literals do not parse on 0.5.3.
- Function names are `snake_case` (`laravel.run`, `bootstrap.options`); only
  types are `CamelCase`.
- `v fmt` on newer toolchains re-sorts attributes; CI uses 0.5.3 output.
  Keep edits formatted with the pinned toolchain when possible.
- `resources/` output created by tests is git-ignored; never commit it.
- Benchmark numbers live in `laravelv/benchmark`, not in READMEs.

## Skills

Focused guides live under `.agents/skills/`:

- `writing-laravel-v-apps` — app structure, Options wiring, handlers, style
- `database-and-models` — models, queries, migrations, seeders, factories
- `validation-and-input` — rules, custom rules, nested validation
- `auth-and-authorization` — session/token guards, abilities, policies
- `queues-and-workflows` — jobs, durable workflows, events, schedule
- `testing-laravel-v-apps` — feature tests, fakes, database refresh, mocks
- `inertia-frontend` — Inertia pages, shared props, forms, Vite assets
