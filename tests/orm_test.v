module main

import laravelv.laravel
import models

fn test_orm() {
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	orm.create_table[models.Task]() or { panic(err) }
	orm.save[models.Task](models.Task{ title: 'task1' }) or { panic(err) }
	tasks := orm.all[models.Task]()
	assert tasks.len == 1
	assert tasks[0].title == 'task1'
}
