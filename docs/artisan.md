# Artisan CLI & MCP

`main.v` is both the HTTP entry point and an artisan-style CLI. The same actions are exposed as MCP tools for AI agents (`v run . mcp`).

## CLI Commands

| Command | Description |
| ------- | ----------- |
| `v run .` | Serve on `:8080` |
| `v run . serve [port]` | Serve (default `:8080`) |
| `v run . migrate` | Compiled + tracked migrations (`database/migrations-sql/`) |
| `v run . migrate:status` | Tracked migration status (applied/pending per batch) |
| `v run . migrate:rollback` | Reverse the latest tracked batch |
| `v run . migrate:fresh` | Roll back all tracked batches, re-run everything |
| `v run . seed` / `v run . db:seed` | Insert sample data (`bootstrap.seed()`) |
| `v run . make:handler Name` | Scaffold `handlers/name/name.v` |
| `v run . make:controller Name` | Scaffold resource handler set `handlers/name/` |
| `v run . make:model Name` | Scaffold `models/name.v` |
| `v run . make:migration Name` | Scaffold tracked up/down SQL pair |
| `v run . make:middleware Name` | Scaffold `providers/middleware/name.v` |
| `v run . make:request Name` | Scaffold `requests/name.v` (`Validatable`) |
| `v run . make:job Name` | Scaffold `jobs/name.v` |
| `v run . make:event Name` | Scaffold `events/name.v` |
| `v run . make:listener Name` | Scaffold `listeners/name.v` |
| `v run . make:seeder Name` | Scaffold `database/seeders/name_seeder.v` |
| `v run . queue:work` | Run all pending in-memory jobs |
| `v run . queue:failed` | Count dead-lettered durable jobs |
| `v run . queue:retry <id>` | Re-queue one failed durable job |
| `v run . schedule:run [--force]` | Run due scheduled tasks |
| `v run . cache:clear` | Flush the application cache |
| `v run . diagnose` | Config/storage/DB/routes/environment checks |
| `v run . route:list` | Print sorted `METHOD path [middleware]` rows |
| `v run . route:cache` | Write `storage/routes.cache` table snapshot |
| `v run . route:clear` | Remove `storage/routes.cache` |
| `v run . config:cache` | Write `storage/config.cache` defaults |
| `v run . config:clear` | Remove `storage/config.cache` |
| `v run . new my-app` | Scaffold a new project directory |
| `v run . mcp` | Start the MCP server on stdio |

```sh
v run . make:handler Task
v run . make:model Task
v run . migrate && v run . seed
```

## MCP Tools

For agents, `v run . mcp` serves these tools over stdio:

| Tool | Description |
| ---- | ----------- |
| `migrate` / `seed` | Same as CLI |
| `make_handler` / `make_model` | Args: `{"name": "Task"}` |
| `queue_work` | Process jobs |
| `route_list` | `METHOD path` per line |
| `app_info` | Version string |
| `model_list` / `controller_list` / `view_list` / `workflow_list` | Directory listings (`models/`, `handlers/`, `resources/views/`, `storage/workflows/`) |
| `queue_status` | `jobs: N` |

## Adding Commands

Implement `laravel.ConsoleCommand` in `commands/` and list it in `all()`
— commands are registered explicitly, never discovered:

```v
pub struct CacheClearCommand {}

pub fn (c CacheClearCommand) name() string {
    return 'cache:clear'
}

pub fn (c CacheClearCommand) description() string {
    return 'Flush the cache.'
}

pub fn (c CacheClearCommand) handle(mut app laravel.Application, args []string) {
    _ = args
    mut cache := app.make[laravel.Cache]()
    cache.flush()
    println('cache cleared')
}
```

`handle` receives the application explicitly (a composition root like
providers and `boot()`), so container use here is declaration, not magic.

Next: [Testing](testing.md) · [Deployment](deployment.md)
