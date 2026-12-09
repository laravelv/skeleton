module welcome

import veb
import laravelv.laravel

// show renders the welcome page, mirroring Laravel Go's starter
// `handlers/welcome` package. It answers `GET /` with the Inertia `Welcome`
// page; non-Inertia clients receive the same payload as JSON.
pub fn show(mut ctx laravel.Context) veb.Result {
	return laravel.inertia_response(mut ctx, 'Welcome', {
		'name': 'Laravel V'
	}, ctx.req.url)
}
