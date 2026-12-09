# Scheduling

Run closures on a cron-like interval without a system crontab. The scheduler is in-process: call `run_due()` from a loop, a worker, or `schedule:run`.

## Defining Tasks

```v
mut sched := laravel.new_scheduler()
app.bind[laravel.Scheduler](sched)

mut sched := app.make[laravel.Scheduler]()
sched.every_minute('prune-tokens', fn (mut app laravel.Application) {
    // ... delete expired tokens
})
sched.hourly('queue-retry', fn (mut app laravel.Application) {
    mut q := app.make[laravel.Queue]()
    q.work(mut app)
})
sched.daily('report', fn (mut app laravel.Application) {
    // ... send daily digest
})
sched.cron('nightly', '0 2 * * *', fn (mut app laravel.Application) {
    // ... 02:00 every day (UTC unless in_timezone is set)
})!
```

| Helper | Schedule |
| ------ | -------- |
| `call(name, seconds, task)` | Custom interval |
| `every_minute(name, task)` | 60 s |
| `hourly(name, task)` | 3600 s |
| `daily(name, task)` | 86400 s |
| `cron(name, expr!, task)` | 5-field cron (`min hour dom month dow`; `*`, `*/n`, `a,b`, `a-b`, `a-b/n`; dow 0/7 = Sunday) |
| `in_timezone(hours)` | Shift wall-clock matching (documented limitation: no DST rules) |

```sh
v run . schedule:run          # run due tasks (registers commands.register_schedules)
v run . schedule:run --force  # run everything (tests, catch-up)
```

## Running Due Tasks

```v
ran := sched.run_due(mut app, false) // only elapsed tasks
ran := sched.run_due(mut app, true)  // force all (useful in tests)

sched.names() // sorted task names, e.g. for route:list-style listings
```

## Distributed Overlap

`run_due_locked(mut app, force, acquire, release)` runs a sweep only while
`acquire()` holds. Back it with `RedisLock` in multi-instance deployments
(atomic `SET NX PX` acquire, Lua compare-and-delete release) so two
schedulers never double-run. Keep the callbacks non-capturing plain
functions (stock V 0.5.2 is strict about cross-module fn values — see
`Options` docs); hold shared state in container-bound services, not in
closure captures.

Cron tasks re-fire at most once per minute per sweep (`last_run` guard).

> [!TIP]
> Pair with `queue:work`: schedule an `hourly` task that works the queue, then run one long-lived process instead of cron + workers.

Next: [Queues](queues.md) · [Artisan CLI](artisan.md)
