module migrations

import laravelv.laravel

// create_tasks_table builds the `tasks` table with the database-agnostic
// schema builder. Statements are `IF NOT EXISTS`, so migrations are safe to
// re-run and are compiled into the binary (no external migrate tool).
pub fn create_tasks_table(mut orm laravel.ORM) ! {
	mut s := laravel.new_schema('tasks')
	s.increments('id')
	s.string('title')
	s.boolean('completed')
	s.timestamps()
	s.create(mut orm)!
}

// create_posts_table builds the `posts` table.
pub fn create_posts_table(mut orm laravel.ORM) ! {
	mut s := laravel.new_schema('posts')
	s.increments('id')
	s.string('title')
	s.string('body')
	s.timestamps()
	s.create(mut orm)!
}

// run_all executes every migration in dependency order.
pub fn run_all(mut orm laravel.ORM) ! {
	create_tasks_table(mut orm)!
	create_posts_table(mut orm)!
}
