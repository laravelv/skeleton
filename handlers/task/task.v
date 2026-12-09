module task

import veb
import laravelv.laravel
import models

// Task handlers are plain module functions — no controller struct, no
// instantiation in route files, mirroring Laravel Go's `handlers/`
// packages. Each takes the request context and returns a result:
//
// ```v
// r.get_named('/tasks', task.index, 'tasks.index')
// ```
//
// Handler signatures are compile-time checked: anything that is not
// `fn (mut laravel.Context) veb.Result` fails the build at the route line.

pub fn index(mut ctx laravel.Context) veb.Result {
	tasks := ctx.orm().all[models.Task]()
	return ctx.json(tasks)
}

pub fn store(mut ctx laravel.Context) veb.Result {
	validator := ctx.validator()
	data := validator.validate({
		'title': ctx.req.data
	}, {
		'title': 'required|max:255'
	}) or {
		return ctx.text(err.msg())
	}
	task := models.Task{
		title: data['title'] or { '' }
	}
	// Domain invariants are checked by the model itself (compile-time
	// `Validatable` interface), independent of the request rule strings.
	task.validate() or {
		return ctx.text(err.msg())
	}
	mut orm := ctx.orm()
	orm.save[models.Task](task) or {
		return ctx.server_error(err.msg())
	}
	return ctx.json(task)
}

pub fn show(mut ctx laravel.Context) veb.Result {
	id := (ctx.param('id') or { return ctx.not_found() }).int()
	task := ctx.orm().find[models.Task](id) or {
		return ctx.not_found()
	}
	return ctx.json(task)
}

pub fn update(mut ctx laravel.Context) veb.Result {
	id := (ctx.param('id') or { return ctx.not_found() }).int()
	orm := ctx.orm()
	orm.find[models.Task](id) or {
		return ctx.not_found()
	}
	validator := ctx.validator()
	data := validator.validate({
		'title': ctx.req.data
	}, {
		'title': 'required|max:255'
	}) or {
		return ctx.text(err.msg())
	}
	title := (data['title'] or { '' }).replace("'", "''")
	orm.exec_raw("update tasks set title = '${title}' where id = ${id}") or {
		return ctx.server_error(err.msg())
	}
	updated := orm.find[models.Task](id) or {
		return ctx.server_error(err.msg())
	}
	return ctx.json(updated)
}

pub fn destroy(mut ctx laravel.Context) veb.Result {
	id := (ctx.param('id') or { return ctx.not_found() }).int()
	orm := ctx.orm()
	orm.find[models.Task](id) or {
		return ctx.not_found()
	}
	orm.exec_raw('delete from tasks where id = ${id}') or {
		return ctx.server_error(err.msg())
	}
	return ctx.text('deleted')
}
