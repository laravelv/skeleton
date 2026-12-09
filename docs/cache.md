# Cache

An in-memory, per-process cache with TTL support. Bind one instance in your provider and share it through the container. `FileCache` persists to disk; `RedisCache` shares across processes (server required).

## Basic Usage

```v
mut cache := laravel.new_cache()
app.bind[laravel.Cache](cache)

// Later, in a handler — typed accessor, no container lookup:
cache := ctx.cache()
cache.put('greeting', 'hello', 60) // 60s TTL; <= 0 means no expiry

greeting := cache.get[string]('greeting') or { 'fallback' }
```

## API

| Method | Description |
| ------ | ----------- |
| `put(key, value string, seconds int)` | Store a value. `seconds <= 0` never expires |
| `get[T](key) ?T` | `string`, `int`, `bool`, `f64`. Returns `none` on miss, expiry, or type mismatch |
| `has(key) bool` | `false` for missing or expired keys |
| `forget(key)` | Remove one key |
| `flush()` | Remove all keys |
| `keys() []string` | List stored keys (including expired ones until read) |

```v
cache.put('attempts', '3', 300)
attempts := cache.get[int]('attempts') or { 0 }
if cache.has('flag') {
    // ...
}
```

## Redis (Distributed)

```v
mut rc := laravel.new_redis_cache('127.0.0.1', 6379)
rc.connect()!                       // fails closed without a server
rc.put('k', 'v', 60)!
rc.add('once', '1', 60)!            // atomic set-if-absent
rc.increment('hits')!
```

Locks are ownership-token based (a worker can never release another's lock) with TTLs against crashed holders. Use the Redis primitives — never `CacheLock` — for cross-process exclusion and throttling.

```v
mut lock := rc.new_lock('deploy', 60, '')!
if lock.acquire()! {
    // ... exclusive work ...
    lock.release()!
}
rc.throttle_hit('login:1.2.3.4', 10, 60)!
```

> [!NOTE]
> The in-memory cache is process-local and not shared between workers or restarts. For durable state, use [Workflows](workflows.md) or the [Database](database.md); for background work, use [Queues](queues.md).

Next: [Events](events.md) · [Sessions](sessions.md) · [Architecture](architecture.md)
