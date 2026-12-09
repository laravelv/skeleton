# Workflows

Durable, file-backed key/value state for long-running processes. Each workflow persists to `storage/workflows/<id>.json` (atomic temp-file + rename writes).

## Basic Usage

```v
mut wf := laravel.new_workflow('order-42')
wf.set_saved('status', 'paid') or { panic(err) }
wf.set_saved('step', 'ship') or { panic(err) }

status := wf.get('status') or { 'unknown' }
wf.has('status')   // true
wf.keys()          // ['status', 'step']
wf.delete('step')
wf.save() or { panic(err) }
wf.exists()        // true once saved
wf.reset()         // clear staged state; save() to persist
```

`set`/`delete`/`reset` stage in memory; `save`/`load` return `!` and report I/O failures:

```v
mut wf := laravel.new_workflow('order-42')
wf.load() or { panic(err) }
```

Every `save` bumps a persisted `revision` and appends a history line (`history()`). Concurrent workers sharing one id should use `save_if_revision(expected)` for optimistic concurrency:

```v
wf.save_if_revision(known_rev) or {
    // another worker advanced the file — reload and retry
}
```

> [!WARNING]
> IDs containing `..`, `/`, or `\` are replaced with `invalid` to prevent path traversal. Use slugs like `order-42`, not paths.

Next: [Queues](queues.md) · [Cache](cache.md)
