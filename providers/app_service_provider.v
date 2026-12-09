module providers

import os
import veb
import laravelv.laravel
import models

pub struct AppServiceProvider {}

// register binds every service the routes, handlers, jobs, and listeners
// need. Binding is declaration-only: no requests run here.
//
// The database path comes from `LARAVEL_V_DB_PATH` (a file for persistent
// deploys and CLI, `:memory:` when unset). Tests never set it, so every
// `boot()` keeps an isolated database.
pub fn (p AppServiceProvider) register(mut app laravel.Application) {
	db_path := os.getenv('LARAVEL_V_DB_PATH')
	path := if db_path == '' { ':memory:' } else { db_path }
	mut orm := laravel.new_orm(path) or { panic(err) }
	orm.create_table[models.Task]() or { panic(err) }

	app.bind[laravel.ORM](orm)
	mut veb_app := laravel.new_app(app)
	app.bind[laravel.Cache](laravel.new_cache())
	app.bind[laravel.Validator](laravel.new_validator())
	app.bind[laravel.Events](laravel.new_events())
	app.bind[laravel.Queue](laravel.new_queue())
	app.bind[laravel.Auth](new_app_auth())
	_ = veb_app
}

// new_app_auth builds the Auth value from the environment so every instance
// shares one persistent secret in production. `LARAVEL_V_AUTH_SECRET` is
// required in production; when unset (local dev/tests) a random
// per-process secret is used and tokens do not survive restarts.
pub fn new_app_auth() laravel.Auth {
	secret := os.getenv('LARAVEL_V_AUTH_SECRET')
	if secret == '' {
		return laravel.new_auth()
	}
	return laravel.new_auth_with_secret(secret, os.getenv('LARAVEL_V_AUTH_ISSUER'), os.getenv('LARAVEL_V_AUTH_AUDIENCE'),
		os.getenv('LARAVEL_V_AUTH_TTL').int())
}

// boot runs after every provider has registered. Middleware and listeners
// are wired explicitly in `bootstrap.options()` / `bootstrap.boot()` —
// not here — so the full request pipeline is visible in one place.
pub fn (p AppServiceProvider) boot(mut app laravel.Application) {
	_ = app
}

// middleware_defs lists this app's middleware for `Options.middleware`.
// Services needed by middleware are passed explicitly at construction;
// the function values are stored, never resolved from a container.
pub fn middleware_defs() []laravel.MiddlewareDef {
	mut out := []laravel.MiddlewareDef{}
	out << laravel.MiddlewareDef{
		name: 'auth'
		mw:   auth_middleware
	}
	return out
}

pub fn auth_middleware(mut ctx laravel.Context) (bool, veb.Result) {
	// Brute-force throttle: 600 authenticated attempts per minute per IP
	// (single-process Cache; production multi-instance uses Redis — see
	// `Throttle`). Failed attempts count the same as successful ones so
	// credential stuffing is slowed before crypto even runs.
	throttle := laravel.new_throttle(600, 60)
	if !throttle.check(ctx.cache(), 'auth:' + ctx.ip()) {
		return false, laravel.too_many_requests(mut ctx, 60)
	}
	mut token := ctx.get_custom_header('Authorization') or { '' }
	if token.starts_with('Bearer ') {
		token = token.all_after('Bearer ')
	}
	auth := ctx.auth()
	user := auth.verify_token(token) or {
		return false, ctx.text('Unauthorized')
	}
	ctx.user = user
	return true, veb.no_result()
}
