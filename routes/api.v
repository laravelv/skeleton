module routes

import laravelv.laravel
import handlers.task

// api registers the stateless JSON routes under `/api`, mirroring Laravel
// Go's routes/api.go. No session middleware runs here; callers authenticate
// with a Bearer token (see docs/tutorial-api-auth.md).
pub fn api(mut r &laravel.Router, cfg &laravel.Config) {
	_ = cfg
	r.group('/api', fn (mut g laravel.RouterGroup) {
		g.get('/tasks', task.index)
		g.post('/tasks', task.store)
	})
}
