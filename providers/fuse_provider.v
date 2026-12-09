module providers

import laravelv.laravel

// FuseProvider binds the Fuse circuit-breaker service.
//
// Configuration comes from the FUSE_* environment variables plus the
// services declared here. Swap `MemoryStore` for `RedisFuseStore` in
// production when several workers run:
//
// ```v
// mut cache := laravel.new_redis_cache('127.0.0.1', 6379)
// cache.connect() or { panic(err) }
// app.bind[laravel.RedisCache](cache)
// app.bind[laravel.Fuse](laravel.new_fuse(cfg, laravel.new_redis_fuse_store(app.make[laravel.RedisCache]())) or { panic(err) })
// ```
pub struct FuseProvider {}

// register binds the configured Fuse service.
pub fn (p FuseProvider) register(mut app laravel.Application) {
	mut cfg := laravel.load_config_from_env()
	// The demo app serves the monitoring dashboard at /fuse. It stays
	// local-only (allow_remote is false) unless the app opts in.
	cfg.status_page.enabled = true
	cfg.services['demo'] = laravel.ServiceConfig{
		threshold:       50
		timeout_seconds: 30
		min_requests:    3
		release_seconds: 10
	}
	app.bind[laravel.Fuse](laravel.new_fuse(cfg, laravel.new_memory_store()) or { panic(err) })
}

// boot attaches events now that every provider has registered.
pub fn (p FuseProvider) boot(mut app laravel.Application) {
	mut fuse := app.make[laravel.Fuse]()
	fuse.events = laravel.LaravelFuseEvents{
		app:    &app
		events: app.make[laravel.Events]()
	}
	mut events := app.make[laravel.Events]()
	events.listen[laravel.JobFailed](laravel.clear_failed_probe_candidate)
}
