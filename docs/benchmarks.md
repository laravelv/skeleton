# Benchmarks

Throughput comparison between Laravel V and the official [Laravel Go](https://github.com/laravel/go) framework, measured on the same machine. Methodology follows the [2026 framework benchmarking](https://github.com/laravel/laravel-framework-benchmarking-2026): same route, same load, same host.

## Head-to-Head (Laravel V vs Laravel Go)

Numbers live in [laravelv/benchmark](https://github.com/laravelv/benchmark): CI re-runs `GET /` and `GET /tasks` (20,000 requests, concurrency 200, 1,000 warmup requests) against the latest `main` on every push to either repo and publishes requests/sec, duration, p50/p95/p99 latency, RAM, and failed counts there. The Go reference is `go.laravel.com v0.2.0` (see the bench repo for re-pinning).

## In-Process Suite (microbenchmarks)

`v run benchmarks/suite.v` measures framework internals without a network listener: router dispatch, container resolution, validation, ORM inserts, authenticated JSON dispatch, Inertia page JSON, escaped views. Baseline on Windows 11, V 0.5.3:

| Benchmark | Ops/s |
| --------- | ----: |
| `router.dispatch` exact (20k dispatches) | ~35,336 |
| `container.make` (200k resolves) | ~3,921,569 |
| `validation` required/email/min/max (50k) | ~197,628 |
| `orm.exec_raw` insert `:memory:` (2k) | ~200,000 |
| `auth json api` (5k authed requests) | (measure locally) |
| `inertia.page_json` (20k renders) | (measure locally) |
| `view.render` escaped (20k renders) | (measure locally) |

Re-run after touching the router, container, validation, or ORM and paste the new table here with before/after deltas.

## Reproducing

```sh
v run .                                  # Laravel V on :8080
PORT=8000 go run ./benchmarks/go-server  # Laravel Go bench server on :8000
v run benchmarks/bench.v                 # HTTP: GET / 20k reqs, concurrency 200, both servers
v run benchmarks/suite.v                 # in-process: no servers needed
```

`benchmarks/go-server/` is the same minimal `go.laravel.com` app the
[bench repo](https://github.com/laravelv/benchmark) builds in CI
(`CGO_ENABLED=0 go build`), kept here so the head-to-head can be reproduced
without cloning another repo. Port selection is via `PORT` (Go side) and the
app default (V side, 8080).

Re-run the suite on each commit that touches the router, container, validation, or ORM, and update the table above with before/after deltas. HTTP numbers are published by bench CI, not here.

> [!NOTE]
> Numbers vary by host and toolchain. Treat them as a smoke signal for regressions, not absolute rankings.

Next: [Deployment](deployment.md)
