# Database

Laravel V uses V's built-in SQL ORM over SQLite. One `ORM` wraps one connection; use the `Database` manager for multiple connections.

## Opening a Connection

```v
mut orm := laravel.new_orm(':memory:') or { panic(err) }         // tests / ephemeral
mut orm := laravel.new_orm('storage/app.sqlite') or { panic(err) } // file-backed
app.bind[laravel.ORM](orm)
```

## Defining Models

Models are structs with table tags:

```v
module models

@[table: 'tasks']
pub struct Task {
pub mut:
    id        int    @[primary; sql: serial]
    title     string
    completed bool
    user_id   int
}
```

## Creating Tables

```v
orm.create_table[models.Task]() or { panic(err) }
```

## Reading & Writing

```v
orm.save[models.Task](models.Task{ title: 'Ship it' }) or { panic(err) }

tasks := orm.all[models.Task]()              // []Task
task  := orm.find[models.Task](1) or {       // !Task
    return ctx.text('not found')
}
```

`find` errors with `orm: record not found` when no row matches.

## Raw SQL

```v
orm.exec_raw('DELETE FROM tasks WHERE completed = 1') or { panic(err) }
```

## Transactions

```v
mut orm := app.make[laravel.ORM]()
orm.transaction(fn (mut tx laravel.ORM) ! {
    tx.exec_raw("INSERT INTO users (name) VALUES ('amina')")!
    tx.transaction(fn (mut inner laravel.ORM) ! {
        inner.exec_raw("INSERT INTO audit (msg) VALUES ('signup')")!
    })!
})!
```

Any `!` aborts the unit (nested units use savepoints, so an inner failure rolls back only the inner unit). SQLite DDL is transactional, so schema changes inside `transaction` roll back too.

## Multiple Connections

```v
mut db := laravel.new_database()
db.add('primary', primary_orm)
db.add('analytics', analytics_orm)

orm := db.connection('primary') or { panic('missing connection') }
db.has('primary') // true
```

Bind either the `ORM` or the `Database` manager — whichever your app resolves more often.

Postgres/MySQL connection descriptors (`PostgresConfig`/`MysqlConfig` with DSN builders and `validate`) are available for planning multi-backend deployments; the ORM driver constructors for those backends are API-only until client-library builds and live integration land (see [Postgres target](database-postgres.md) and the workspace compatibility notes).

Next: [Migrations](migrations.md) · [Testing](testing.md)
