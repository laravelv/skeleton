# Migrations & Seeding

Evolve your schema with compiled builders or versioned `.sql` files. Tracked SQL files run pending-only, one transaction per file, recorded in `schema_migrations`; rollbacks reverse the latest batch.

## Tracked SQL Migrations (recommended)

```text
database/migrations-sql/
  1720000000_add_teams.sql
  1720000000_add_teams.down.sql
```

```v
mut orm := app.make[laravel.ORM]()
applied := laravel.run_migrations_tracked(mut orm, 'database/migrations-sql')!  // pending only
status := laravel.migration_status(mut orm, 'database/migrations-sql')          // applied/pending + batch
rolled := laravel.migrate_rollback_batch(mut orm, 'database/migrations-sql', laravel.latest_migration_batch(mut orm))!
```

Via the CLI (`LARAVEL_V_DB_PATH` selects the file database; `:memory:` by default):

```sh
v run . make:migration add_teams   # scaffold timestamped up/down pair
v run . migrate                    # compiled + tracked
v run . migrate:status
v run . migrate:rollback
v run . migrate:fresh              # roll back all, re-run everything
```

## Legacy Untracked Runner

`run_migrations()` executes every `*.sql` except `*.down.sql` in sorted order (no bookkeeping — re-runs everything). `run_rollback()` executes every `*.down.sql` in reverse. `run_seeds()` reuses the runner against a seeds directory:

```v
laravel.run_migrations(mut orm, 'database/migrations')!
laravel.run_rollback(mut orm, 'database/migrations')!
laravel.run_seeds(mut orm, 'database/seeds')!
```

Via the CLI:

```sh
v run . migrate  # compiled create_table + tracked dir
v run . seed     # insert a sample task
```

The example `bootstrap/app.v` implements both with the ORM directly; point them at your own migration directory as you grow.

## Writing Migrations

```sql
-- 1720000000_add_teams.sql
CREATE TABLE IF NOT EXISTS teams (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL
);
```

```sql
-- 1720000000_add_teams.down.sql
DROP TABLE IF EXISTS teams;
```

> [!TIP]
> Keep migrations additive after release: prefer `002_*.sql` altering tables over editing `001_*`. Rollbacks are for local iteration, not production data recovery.

Next: [Database](database.md) · [Artisan CLI](artisan.md) · [Deployment](deployment.md)
