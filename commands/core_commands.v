module commands

import os
import laravelv.laravel
import database.migrations
import database.seeders

pub struct MigrateCommand {}

pub fn (c MigrateCommand) name() string {
	return 'migrate'
}

pub fn (c MigrateCommand) description() string {
	return 'Run database migrations compiled into the binary.'
}

pub fn (c MigrateCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	mut orm := app.make[laravel.ORM]()
	migrations.run_all(mut orm) or { panic(err) }
	applied := laravel.run_migrations_tracked(mut orm, mig_dir) or { panic(err) }
	println('migrated (compiled + ${applied.len} tracked)')
}

pub struct SeedCommand {}

pub fn (c SeedCommand) name() string {
	return 'seed'
}

pub fn (c SeedCommand) description() string {
	return 'Seed the database with starter records.'
}

pub fn (c SeedCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	mut orm := app.make[laravel.ORM]()
	seeders.run_all(mut orm) or { panic(err) }
	println('seeded')
}

pub struct QueueWorkCommand {}

pub fn (c QueueWorkCommand) name() string {
	return 'queue:work'
}

pub fn (c QueueWorkCommand) description() string {
	return 'Process queued jobs.'
}

pub fn (c QueueWorkCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	mut queue := app.make[laravel.Queue]()
	queue.work(mut app)
	println('queue processed')
}

pub struct RouteListCommand {}

pub fn (c RouteListCommand) name() string {
	return 'route:list'
}

pub fn (c RouteListCommand) description() string {
	return 'List registered routes.'
}

pub fn (c RouteListCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	for row in app.mut_router().to_table() {
		println(row)
	}
}

pub struct RouteCacheCommand {}

pub fn (c RouteCacheCommand) name() string {
	return 'route:cache'
}

pub fn (c RouteCacheCommand) description() string {
	return 'Cache routes to storage/routes.cache.'
}

pub fn (c RouteCacheCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	os.mkdir_all('storage') or {}
	n := app.mut_router().save_cache('storage/routes.cache') or { panic(err) }
	println('cached ${n} routes')
}

pub struct RouteClearCommand {}

pub fn (c RouteClearCommand) name() string {
	return 'route:clear'
}

pub fn (c RouteClearCommand) description() string {
	return 'Remove the cached routes file.'
}

pub fn (c RouteClearCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	os.rm('storage/routes.cache') or {}
	println('route cache cleared')
}

pub struct ConfigCacheCommand {}

pub fn (c ConfigCacheCommand) name() string {
	return 'config:cache'
}

pub fn (c ConfigCacheCommand) description() string {
	return 'Cache configuration to storage/config.cache.'
}

pub fn (c ConfigCacheCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	mut config := laravel.new_config()
	config.load({
		'app.name':  'Laravel V'
		'app.env':   'production'
		'cache.dir': 'storage/cache'
	})
	os.mkdir_all('storage') or {}
	config.save_cache('storage/config.cache') or { panic(err) }
	println('configuration cached')
}

pub struct ConfigClearCommand {}

pub fn (c ConfigClearCommand) name() string {
	return 'config:clear'
}

pub fn (c ConfigClearCommand) description() string {
	return 'Remove the cached configuration file.'
}

pub fn (c ConfigClearCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	os.rm('storage/config.cache') or {}
	println('configuration cache cleared')
}
