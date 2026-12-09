module routes

import laravelv.laravel
import handlers.task
import handlers.welcome

// web registers the browser routes (session, CSRF), mirroring Laravel Go's
// routes/web.go. The router and config arrive as explicit parameters —
// constructed once in `bootstrap.options()` / `commands.boot_app` — so
// this file only declares routes and never touches the container.
pub fn web(mut r &laravel.Router, cfg &laravel.Config) {
	_ = cfg
	r.get('/', welcome.show)
	r.get_named('/tasks', task.index, 'tasks.index')
	r.get_named('/tasks/:id', task.show, 'tasks.show')
	r.post('/tasks', task.store)
	r.put('/tasks/:id', task.update)
	r.patch('/tasks/:id', task.update)
	r.delete('/tasks/:id', task.destroy)
	r.group('/admin', fn (mut g laravel.RouterGroup) {
		g.middleware('auth')
		g.get('/tasks', task.index)
	})
	r.fallback(laravel.not_found_handler)
}
