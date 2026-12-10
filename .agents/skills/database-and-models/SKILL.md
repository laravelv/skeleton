# Database and Models

Models, queries, relationships, migrations, seeders, and factories
(adapted from Laravel Go's `database-and-models` skill).

## Models

Plain structs in `models/` — no base class:

```v
@[table: 'posts']
pub struct Post {
pub mut:
    id    int    @[primary; sql: serial]
    title string
    body  string
}
```

`CurrentUser` (`models/user.v`) is the authenticated user carried by the
session guard; `is_guest()` reports signed-out state.

## Queries

```v
mut orm := app.make[laravel.ORM]()      // shared heap reference
all   := orm.all[models.Task]()
one   := orm.find[models.Task](id)!    // error when missing
orm.save[models.Task](task)!           // stock 0.5.3: ONE save[T] type per binary
orm.exec_raw("update tasks set title = '${title}' where id = ${id}")!
```

> Stock V 0.5.3 instantiates each generic `sql` query only once per model
> type per binary (insert AND select). The app's canonical persisted model
> uses `save[T]` / `all[T]` / `find[T]`; every additional model reads and
> writes through `exec_raw` and the `count` helper (see `database/seeders/`
> and `services/stats.v`).

Escape single quotes in interpolated values (`.replace("'", "''")`) and
`.int()` route params before interpolating ids. `filter_items` /
`paginate` shape in-memory results; `ModelHooks` observe table events.

## Migrations (compiled into the binary)

Forward-only functions in `database/migrations/`, executed in order by
`run_all()`; statements are `IF NOT EXISTS`, so re-running is safe:

```v
pub fn create_posts_table(mut orm laravel.ORM) ! {
    mut s := laravel.new_schema('posts')
    s.increments('id')
    s.string('title')
    s.string('body')
    s.timestamps()
    s.create(mut orm)!
}
```

Run with `v run . migrate`. The provider's `register()` creates baseline
tables for boot; migrations own the full schema for deploys.

## Seeders and Factories

Seeders (`database/seeders/`, one file per table, `seed_*` + `run_all`)
insert starter data; run with `v run . seed`. Factories
(`database/factories/`) are pure constructors (`new_task(title)`,
`new_post(title, body)`) for tests and seeders — no DB access, so they stay
fast and deterministic.
