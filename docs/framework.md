# Framework Dependency

The reusable `laravel` module lives in
[`laravelv/laravel`](https://github.com/laravelv/laravel) (analogous to
Laravel Go's `go.laravel.com`). This repo — the application skeleton — holds
no framework code: `main.v`, `bootstrap/`, `routes/`, `models/`,
providers, commands, handlers, jobs, listeners, events, services,
`database/`, `resources/`, `tests/`, `benchmarks/`, `tools/`, docs.

V resolves `import laravelv.laravel` from `~/.vmodules/laravelv/laravel` (this toolchain does
not search `./.vmodules`). Install and pin a version next to the checkout:

```sh
mkdir -p ~/.vmodules
git clone https://github.com/laravelv/laravel ~/.vmodules/laravelv/laravel
git -C ~/.vmodules/laravelv/laravel checkout v0.7.0
```

CI does exactly this on every run (see `.github/workflows/ci.yml`).

## Versioning

- Framework tags are `vX.Y.Z` (`v0.7.0` now). The skeleton pins the tag in
  CI; bump the pin when adopting a new framework release.
- Framework changes must keep the skeleton green: run the skeleton loop
  (`v -check`, `v vet`, `v test tests/`, `v -prod` build + boot smoke) against
  the framework commit before tagging.
- Breaking framework changes bump the minor version and are listed in the
  skeleton `CHANGELOG.md` under Unreleased with the new pin. Skipped/yanked
  tags (v0.2.0's stored-`RouteSet` and v0.3.0's `mut`-on-`&Application`
  parameter both crash on stock 0.5.3) are documented in the skeleton
  changelog — never pin them.

## What lives where

| Concern | Repo |
| ------- | ---- |
| Container, router, HTTP kernel, options, config, events, testing, views, ORM, validation, cache, session, auth, queue, workflows, mail, notifications, filesystem, broadcasting, inertia, scheduler | `laravelv/laravel` |
| App wiring, routes, handlers, models, jobs, listeners, commands, seeders, tests, docs, benchmarks | `laravelv/laravel` (this repo) |
| Head-to-head load benchmarks | `laravelv/benchmark` (see `docs/benchmarks.md`) |
