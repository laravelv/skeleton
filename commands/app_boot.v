module commands

import laravelv.laravel
import providers
import routes
import listeners

// boot_app composes the application for console commands: providers, config,
// middleware, route files (direct calls — never stored function values, see
// the note on `laravel.Options`), core routes, listeners. It mirrors
// `bootstrap.boot()` step for step so CLI and HTTP always share one wiring.
// (Only `commands/` and `bootstrap/` compose providers; nothing else may,
// which keeps the dependency direction acyclic.)
pub fn boot_app() &laravel.Application {
	mut providers_list := []laravel.ServiceProvider{}
	providers_list << providers.AppServiceProvider{}
	providers_list << providers.FuseProvider{}
	mut app := laravel.base_app(laravel.Options{
		providers:  providers_list
		middleware: providers.middleware_defs()
	})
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

// all returns every artisan-style command, mirroring Laravel Go's
// `commands.All`. `serve` is intentionally absent: it is a `run` built-in.
pub fn all() []laravel.ConsoleCommand {
	mut out := []laravel.ConsoleCommand{}
	out << MigrateCommand{}
	out << MigrateStatusCommand{}
	out << MigrateRollbackCommand{}
	out << MigrateFreshCommand{}
	out << SeedCommand{}
	out << DbSeedCommand{}
	out << QueueWorkCommand{}
	out << QueueFailedCommand{}
	out << QueueRetryCommand{}
	out << ScheduleRunCommand{}
	out << DiagnoseCommand{}
	out << CacheClearCommand{}
	out << RouteListCommand{}
	out << RouteCacheCommand{}
	out << RouteClearCommand{}
	out << ConfigCacheCommand{}
	out << ConfigClearCommand{}
	out << MakeHandlerCommand{}
	out << MakeControllerCommand{}
	out << MakeModelCommand{}
	out << MakeMigrationCommand{}
	out << MakeMiddlewareCommand{}
	out << MakeRequestCommand{}
	out << MakeJobCommand{}
	out << MakeEventCommand{}
	out << MakeListenerCommand{}
	out << MakeSeederCommand{}
	out << McpCommand{}
	out << NewCommand{}
	out << laravel.FuseStatusCommand{}
	out << laravel.FuseResetCommand{}
	out << laravel.FuseOpenCommand{}
	out << laravel.FuseCloseCommand{}
	return out
}
