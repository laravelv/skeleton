module commands

import os
import time
import laravelv.laravel
import database.migrations
import database.seeders

// mig_dir is the tracked-SQL migration directory. `make:migration` creates
// it; `migrate` applies it after the compiled migrations.
const mig_dir = 'database/migrations-sql'

// MigrateStatusCommand reports tracked migration state without changing it.
pub struct MigrateStatusCommand {}

pub fn (c MigrateStatusCommand) name() string {
	return 'migrate:status'
}

pub fn (c MigrateStatusCommand) description() string {
	return 'Show tracked migration status.'
}

pub fn (c MigrateStatusCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut orm := app.make[laravel.ORM]()
	for st in laravel.migration_status(mut orm, mig_dir) {
		mark := if st.applied { 'applied' } else { 'pending' }
		println('${mark} batch=${st.batch} ${st.name}')
	}
}

// MigrateRollbackCommand reverses the latest tracked batch.
pub struct MigrateRollbackCommand {}

pub fn (c MigrateRollbackCommand) name() string {
	return 'migrate:rollback'
}

pub fn (c MigrateRollbackCommand) description() string {
	return 'Roll back the latest tracked migration batch.'
}

pub fn (c MigrateRollbackCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut orm := app.make[laravel.ORM]()
	batch := laravel.latest_migration_batch(mut orm)
	if batch == 0 {
		println('nothing to roll back')
		return
	}
	rolled := laravel.migrate_rollback_batch(mut orm, mig_dir, batch) or { panic(err) }
	for name in rolled {
		println('rolled back ${name}')
	}
}

// MigrateFreshCommand rolls back every tracked batch, then runs compiled +
// tracked migrations from scratch.
pub struct MigrateFreshCommand {}

pub fn (c MigrateFreshCommand) name() string {
	return 'migrate:fresh'
}

pub fn (c MigrateFreshCommand) description() string {
	return 'Roll back all tracked batches and re-run every migration.'
}

pub fn (c MigrateFreshCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut orm := app.make[laravel.ORM]()
	for {
		batch := laravel.latest_migration_batch(mut orm)
		if batch == 0 {
			break
		}
		laravel.migrate_rollback_batch(mut orm, mig_dir, batch) or { panic(err) }
	}
	migrations.run_all(mut orm) or { panic(err) }
	applied := laravel.run_migrations_tracked(mut orm, mig_dir) or { panic(err) }
	println('fresh: compiled + ${applied.len} tracked')
}

// DbSeedCommand is the `db:seed` alias of `seed`.
pub struct DbSeedCommand {}

pub fn (c DbSeedCommand) name() string {
	return 'db:seed'
}

pub fn (c DbSeedCommand) description() string {
	return 'Seed the database with starter records.'
}

pub fn (c DbSeedCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut orm := app.make[laravel.ORM]()
	seeders.run_all(mut orm) or { panic(err) }
	println('seeded')
}

// CacheClearCommand flushes the bound in-memory cache.

// CacheClearCommand flushes the bound in-memory cache.
pub struct CacheClearCommand {}

pub fn (c CacheClearCommand) name() string {
	return 'cache:clear'
}

pub fn (c CacheClearCommand) description() string {
	return 'Flush the application cache.'
}

pub fn (c CacheClearCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut cache := app.make[laravel.Cache]()
	cache.flush()
	println('cache cleared')
}

// QueueFailedCommand lists dead-lettered durable-queue jobs.
pub struct QueueFailedCommand {}

pub fn (c QueueFailedCommand) name() string {
	return 'queue:failed'
}

pub fn (c QueueFailedCommand) description() string {
	return 'List failed durable-queue jobs.'
}

pub fn (c QueueFailedCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut orm := app.make[laravel.ORM]()
	mut dq := laravel.new_db_queue(mut orm, laravel.new_job_registry()) or { panic(err) }
	println('failed: ${dq.failed_count()}')
}

// QueueRetryCommand re-dispatches one failed job by id (best-effort: the
// payload is re-queued on `default`; the original row is left for audit).
// Usage: queue:retry <id>
pub struct QueueRetryCommand {}

pub fn (c QueueRetryCommand) name() string {
	return 'queue:retry'
}

pub fn (c QueueRetryCommand) description() string {
	return 'Re-queue one failed job by id.'
}

pub fn (c QueueRetryCommand) handle(mut app laravel.Application, args []string) {
	_ = c
	mut orm := app.make[laravel.ORM]()
	if args.len < 1 {
		println('usage: queue:retry <id>')
		return
	}
	id := args[0].i64()
	rows := orm.query_raw('SELECT queue, name, payload FROM failed_jobs WHERE id = ${id}') or {
		panic(err)
	}
	if rows.len == 0 || rows[0].vals.len < 3 {
		println('no failed job ${id}')
		return
	}
	mut dq := laravel.new_db_queue(mut orm, laravel.new_job_registry()) or { panic(err) }
	dq.dispatch(rows[0].vals[0], rows[0].vals[1], rows[0].vals[2], 0, 5) or { panic(err) }
	println('re-queued ${id}')
}

// prune_auth_tokens is the daily hygiene task: drop expired refresh entries.
fn prune_auth_tokens(mut app laravel.Application) {
	mut auth := app.make[laravel.Auth]()
	n := auth.prune_expired_refresh_tokens()
	println('pruned ${n} expired refresh tokens')
}

// register_schedules lists every scheduled task (edit here to add more).
pub fn register_schedules(mut sched laravel.Scheduler) {
	sched.daily('auth:prune', prune_auth_tokens)
}

// ScheduleRunCommand executes due scheduled tasks (add `--force` to run all).
pub struct ScheduleRunCommand {}

pub fn (c ScheduleRunCommand) name() string {
	return 'schedule:run'
}

pub fn (c ScheduleRunCommand) description() string {
	return 'Run due scheduled tasks.'
}

pub fn (c ScheduleRunCommand) handle(mut app laravel.Application, args []string) {
	_ = c
	force := args.len > 0 && args[0] == '--force'
	mut sched := laravel.new_scheduler()
	register_schedules(mut sched)
	ran := sched.run_due(mut app, force)
	if ran.len == 0 {
		println('nothing due')
		return
	}
	for name in ran {
		println('ran ${name}')
	}
}

// diag_record prints one diagnose check line and records failures.
fn diag_record(ok bool, label string, mut failures []string) {
	if ok {
		println('ok   ${label}')
	} else {
		println('FAIL ${label}')
		failures << label
	}
}

// DiagnoseCommand validates configuration and backing services for
// deploys: `v run . diagnose`. Any FAIL line ends the run with a panic
// (non-zero exit); warnings print but pass.
pub struct DiagnoseCommand {}

pub fn (c DiagnoseCommand) name() string {
	return 'diagnose'
}

pub fn (c DiagnoseCommand) description() string {
	return 'Check configuration, storage, database, routes, and environment.'
}

pub fn (c DiagnoseCommand) handle(mut app laravel.Application, args []string) {
	_ = args
	_ = c
	mut failures := []string{}
	// 1. Environment sanity.
	env := os.getenv('APP_ENV')
	diag_record(env == '' || env == 'local' || env == 'production', 'APP_ENV sane (${env})', mut failures)
	diag_record(os.getenv('LARAVEL_V_AUTH_SECRET') != '', 'LARAVEL_V_AUTH_SECRET set', mut failures)
	// 2. Writable storage tree.
	os.mkdir_all('storage/logs') or {}
	os.mkdir_all('storage/workflows') or {}
	os.mkdir_all('storage/app') or {}
	diag_record(os.is_dir('storage/logs'), 'storage/logs writable', mut failures)
	diag_record(os.is_dir('storage/workflows'), 'storage/workflows writable', mut failures)
	diag_record(os.is_dir('storage/app'), 'storage/app writable', mut failures)
	// 3. Database reachable + compiled migrations apply.
	mut orm := app.make[laravel.ORM]()
	mut db_ok := true
	migrations.run_all(mut orm) or { db_ok = false }
	diag_record(db_ok, 'database reachable + compiled migrations', mut failures)
	// 4. Core bindings present.
	diag_record(app.has[laravel.Queue](), 'queue bound', mut failures)
	diag_record(app.has[laravel.Cache](), 'cache bound', mut failures)
	diag_record(app.has[laravel.Auth](), 'auth bound', mut failures)
	diag_record(app.has[laravel.Validator](), 'validator bound', mut failures)
	// 5. Routes registered (beyond the health route).
	n := app.mut_router().routes().len
	diag_record(n > 1, 'routes registered (${n})', mut failures)
	// 6. Asset manifest (warn only — dev mode has none).
	manifest := os.is_file('public/build/manifest.json')
	hot := os.is_file('public/hot')
	if !manifest && !hot {
		println('warn asset manifest missing (dev without vite, or unbuilt)')
	} else {
		println('ok   frontend assets (manifest=${manifest} hot=${hot})')
	}
	// 7. Tracked migrations status.
	pending := laravel.migration_status(mut orm, mig_dir).filter(it.applied == false)
	if pending.len > 0 {
		println('warn ${pending.len} tracked migrations pending (run migrate)')
	} else {
		println('ok   tracked migrations current')
	}
	_ = time.now()
	if failures.len > 0 {
		panic('diagnose: ${failures.len} failing checks')
	}
	println('diagnose: all checks passed')
}
