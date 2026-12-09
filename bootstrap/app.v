module bootstrap

import laravelv.laravel
import providers
import commands
import routes
import listeners
import database.migrations
import database.seeders

// Options wires the application explicitly — providers, middleware, commands —
// mirroring Laravel Go's `bootstrap.Options()`. Route files are plain
// functions (`pub fn web(mut r &laravel.Router, cfg &laravel.Config)`)
// called directly by `boot()` below: stock V 0.5.2 miscompiles stored
// cross-module function values, so no indirection is used. There are no
// globals.
//
// ```v
// // routes/web.v
// pub fn web(mut r &laravel.Router, cfg &laravel.Config) {
//     r.get('/', welcome.show)
// }
// ```
pub fn options() laravel.Options {
	mut providers_list := []laravel.ServiceProvider{}
	providers_list << providers.AppServiceProvider{}
	providers_list << providers.FuseProvider{}
	return laravel.Options{
		providers:  providers_list
		middleware: providers.middleware_defs()
		commands:   commands.all()
	}
}

// boot builds a fully wired application for tests and the console: providers,
// config, middleware (from `options()`), route files (direct calls), core
// routes, then event listeners. It shares `laravel.base_app` +
// `laravel.register_core` with every other boot path, so HTTP, console, and
// tests can never drift apart.
pub fn boot() &laravel.Application {
	mut app := laravel.base_app(options())
	mut cfg := app.make[laravel.Config]()
	mut r := app.mut_router()
	routes.web(mut r, cfg)
	routes.api(mut r, cfg)
	routes.channels(mut r, cfg)
	laravel.register_core(mut app, '/up')
	mut status_router := app.mut_router()
	laravel.register_fuse_status_routes(mut app, mut status_router)
	listeners.register(mut app)
	return app
}

// migrate runs the compiled-in migrations (see database/migrations/).
pub fn migrate() {
	mut app := boot()
	mut orm := app.make[laravel.ORM]()
	migrations.run_all(mut orm) or { panic(err) }
	println('migrated')
}

// seed inserts starter records (see database/seeders/).
pub fn seed() {
	mut app := boot()
	mut orm := app.make[laravel.ORM]()
	seeders.run_all(mut orm) or { panic(err) }
	println('seeded')
}
