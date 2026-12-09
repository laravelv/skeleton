module seeders

import laravelv.laravel
import models

// seed_tasks inserts the starter task. Seeders run from the `seed` command
// and from tests via `seeders.seed_tasks(mut orm)`.
pub fn seed_tasks(mut orm laravel.ORM) ! {
	orm.save[models.Task](models.Task{
		title: 'Sample task'
	})!
}

// run_all executes every seeder in order.
pub fn run_all(mut orm laravel.ORM) ! {
	seed_tasks(mut orm)!
	seed_posts(mut orm)!
}
