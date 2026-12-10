# PostgreSQL as a Production Target

SQLite carries development, tests, and lightweight deploys. PostgreSQL is
the production target for shared-database, multi-process deployments.

## Connection

```v
cfg := laravel.postgres_from_env() // PGHOST/PGPORT/PGUSER/PGPASSWORD/PGDATABASE/PGSSLMODE
cfg.validate() or { panic(err) }
dsn := cfg.dsn()  // libpq connection string (password from env, never logs)
```

`MysqlConfig` / `mysql_from_env()` / `dsn()` mirror this for MySQL/MariaDB
(`MYSQL_HOST/PORT/USER/PASSWORD/DATABASE/TLS`).

## What Works Today

- **Schema discipline**: the `Schema` builder emits portable `CREATE TABLE`
  (`INTEGER PRIMARY KEY AUTOINCREMENT` works on SQLite; for Postgres use
  `SERIAL`/`BIGSERIAL` via raw SQL migrations — see below).
- **Tracked migrations**: `run_migrations_tracked` / status / rollback /
  fresh are SQL-portable; write `.up`/`.down` pairs per backend where
  dialects differ (`001_add_teams.pg.sql` + `.down.sql` convention).
- **Transactions**: the `transaction` / savepoint semantics map 1:1 to
  Postgres (`BEGIN`/`SAVEPOINT`/`RELEASE`); `backoff_for` retry windows and
  `DbQueue` claim logic are backend-agnostic SQL.
- **Durable queue / sessions / notifications**: table layouts are plain SQL
  and port to Postgres with `SERIAL` keys and `ON CONFLICT` upserts.

## Explicit Blocker

The pinned toolchain (V 0.5.3) ships **no linkable libpq import library**,
so `db.pg`-backed ORM constructors cannot compile anywhere in this repo's
CI — importing `db.pg` fails the whole build. Until the toolchain restores
its `thirdparty/pg` native library (or a pure-V wire client lands), the ORM
driver constructors stay API-only and Postgres integration tests cannot run.

The `services` integration job pins this state: it proves Redis/SMTP/S3
live, and runs a pg-driver probe that reports the blocker instead of
pretending. Do not mark Postgres "integration tested" until that probe
compiles, connects, and runs the migration + transaction + queue suites
against a real server.

Next: [Database](database.md) · [Migrations](migrations.md) · [Deployment](deployment.md)
