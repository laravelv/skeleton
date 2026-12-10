# CLAUDE.md — Laravel V

This is the Claude-specific companion to `AGENTS.md` (the normative agent
guide — follow it). This file adds workflow preferences for Claude-based
agents working in this repo.

## Working Agreement

- **Laravel Go first**: when unsure about a Laravel V API, check the
  [Laravel Go docs](https://laravel.com/go/docs) for the intended behavior,
  then adapt to V (explicit container, `Option`/`Result`, no globals). The
  mapping table in `AGENTS.md` plus `docs/laravel-go-parity.md` records where
  we intentionally diverge (e.g. `laravel.run(bootstrap.options())` is
  lowercase because V bans uppercase function names).
- **Verify on the pinned toolchain**: CI uses stock V 0.5.3.
  After any framework change, run at minimum `v -check main.v` and
  `v test tests/` locally, and mirror the CI loop in WSL
  (`~/vlang/v/v -check / vet / test / -prod build`) before pushing.
- **Small, compiling increments**: land one package or feature at a time with
  its test and its docs. Prefer extending existing modules over new
  top-level directories; new directories need an entry in
  `docs/directory-structure.md` and a skill pointer if they add a workflow.
- **No speculative refactors**: match sibling-file patterns, keep handlers
  lean and resource-oriented (`index/show/store/update/destroy`), and do not
  introduce abstraction layers (repositories, wrappers) the codebase does not
  already use.

## V 0.5.3 Landmines (do not rediscover)

- `m2 := m1` on maps is a compile error — use `.clone()`.
- `import x.json2` (not `json2`), with explicit `DecoderOptions{}` args.
- Never name a variable `sql`; `Database.connection` needs `or {}`.
- Pass bound method values directly as call arguments (`r.get(p, c.index)`);
  never store them in variables first (C backend mis-compile on 0.5.3).
- Build interface slices with append (`mut out := []Iface{}; out << C{}`),
  never `[]Iface{C{}}` literals.
- `unsafe { nil }` defaults only where the codebase already uses them;
  prefer no-op default functions for optional `fn` fields.

## Definition of Done (per change)

1. `v -check main.v` clean, `v test tests/` green (11 files, incl. feature).
2. `v fmt -w` applied to touched files; `v vet .` clean.
3. Docs updated (`docs/` page + `docs/api.md` entry for public API).
4. `CHANGELOG.md` entry under Unreleased.
5. WSL stock-compiler loop green before push; CI watched to green after push.
