# Queues

Run deferred work via a `Job` interface. The default driver is in-memory (tests/dev); `DbQueue` is the durable SQLite-backed driver (at-least-once, survives restarts); Redis/SQS structs keep compatible API surfaces for future drivers.

## Defining Jobs

```v
struct SendWelcomeEmail {
    user_id int
pub mut:
    mail &laravel.MailerService = unsafe { nil }
}

fn (j SendWelcomeEmail) handle(mut app laravel.Application) {
    _ = app
    // ... send the email via j.mail (set explicitly at dispatch)
}
```

Any struct implementing `handle(mut app Application)` is a `Job`.
Dependencies travel on the struct — never `app.make` inside `handle`.
Handlers MUST be idempotent on the durable driver (at-least-once delivery).

## Pushing & Working

```v
mut queue := laravel.new_queue()
app.bind[laravel.Queue](queue)

mut queue := app.make[laravel.Queue]()
queue.push(SendWelcomeEmail{ user_id: 1, mail: app.make[laravel.MailerService]() })
queue.work(mut app) // runs all jobs, then empties the queue
```

Process pending jobs from the CLI:

```sh
v run . queue:work
# → "queue processed"
```

The same call is exposed to agents as the `queue_work` [MCP tool](artisan.md).

## Durable Queue (`DbQueue`)

```v
mut reg := laravel.new_job_registry()
reg.register('welcome', fn (payload string, mut app laravel.Application) ! {
    // decode payload JSON, send mail — must be idempotent
})
mut dq := laravel.new_db_queue(mut orm, reg)!
dq.dispatch('default', 'welcome', '{"to":"a@x.io"}', 0, 5)!  // delay_secs, max_attempts
dq.work('default', 'worker-1', mut app, 100)!                 // atomic claim per job
dq.reclaim_stuck('default', 300)                              // crashed workers, from scheduler
```

Failures retry with exponential backoff (`backoff_for`) then dead-letter to `failed_jobs` (`queue:failed`, `queue:retry <id>`).

## Queue Drivers

| Type | Constructor | Notes |
| ---- | ----------- | ----- |
| In-memory (default) | `laravel.new_queue()` | Synchronous, emptied by `work()`. Ideal for tests and local dev |
| Durable SQLite | `laravel.new_db_queue(mut orm, registry)` | Atomic claims, delays, retries, dead-letter; at-least-once |
| Redis | `laravel.new_redis_cache(...)` + `RedisLock`/`redis_throttle_hit` | Real client (`db.redis`); server required — see [Cache](cache.md) |
| Redis-compatible (shape) | `laravel.new_redis_queue()` | `host` / `port` fields, `connect()`, `is_connected()` |
| SQS | EXPLICITLY UNSUPPORTED (`is_supported() == false`) — no transport exists; use `DbQueue` or `RedisJobQueue` |

```v
mut rq := laravel.new_redis_queue()
rq.host = '127.0.0.1'
rq.connect() or { panic(err) }
rq.push(SendWelcomeEmail{ user_id: 2 })
```

> [!WARNING]
> The in-memory, Redis-shape, and SQS-shape drivers execute in-process. Rely on `DbQueue` (or Redis primitives) for durability — track status in the [Database](database.md) or [Workflows](workflows.md) if a restart must not lose work.

Next: [Events](events.md) · [Artisan CLI](artisan.md)
