module routes

import laravelv.laravel
import handlers.broadcast

// channels registers the broadcasting authorization routes, mirroring
// Laravel Go's routes/channels.go. Private channels require a valid Bearer
// token; guests receive 403 automatically.
pub fn channels(mut r &laravel.Router, cfg &laravel.Config) {
	_ = cfg
	r.post('/broadcasting/auth', broadcast.auth)
}
