module seeders

import laravelv.laravel

// seed_posts inserts the welcome post.
//
// NOTE: stock V 0.5.2 monomorphizes each generic `sql` query only once per
// model type per binary, so the second persisted model (Post) is written with
// `exec_raw` instead of `orm.save[Post]` (Task keeps the generic `save[T]`).
// Reads use the `count` helper for the same reason (see `StatsService`).
pub fn seed_posts(mut orm laravel.ORM) ! {
	s := 'Hello from the Laravel V seeder.'.replace("'", "''")
	orm.exec_raw("insert into posts (title, body) values ('Hello, Laravel V', '${s}')")!
}
