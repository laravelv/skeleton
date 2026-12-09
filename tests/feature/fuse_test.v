module main

import laravelv.laravel
import bootstrap

fn on_fuse_opened(app &laravel.Application, event laravel.CircuitBreakerOpened) {
	mut cache := app.make[laravel.Cache]()
	cache.put('fuse:opened:${event.service}', '1', 60)
}

fn test_fuse_status_page_and_data() {
	mut app := bootstrap.boot()
	page := laravel.test_request(app, 'GET', '/fuse', '') or { panic(err) }
	laravel.assert_status(page, 200)
	laravel.assert_see(page, 'Fuse')

	data := laravel.test_request(app, 'GET', '/fuse/data', '') or { panic(err) }
	laravel.assert_status(data, 200)
	laravel.assert_see(data, 'demo')
	laravel.assert_see(data, 'circuit_breaker_enabled')
}

fn test_fuse_status_page_forbidden_outside_local() {
	mut app := bootstrap.boot()
	mut cfg := app.make[laravel.Config]()
	original := cfg.get('app.env', 'local')
	cfg.set('app.env', 'production')
	page := laravel.test_request(app, 'GET', '/fuse', '') or { panic(err) }
	laravel.assert_status(page, 403)
	cfg.set('app.env', original)
}

fn test_fuse_commands_control_circuit() {
	mut app := bootstrap.boot()
	breaker := app.make[laravel.Fuse]().breaker('demo')
	breaker.force_open() or { panic(err) }
	assert (breaker.state() or { laravel.CircuitState.closed }) == .open

	laravel.FuseCloseCommand{}.handle(mut app, ['demo'])
	closed := app.make[laravel.Fuse]().breaker('demo')
	assert (closed.state() or { laravel.CircuitState.open }) == .closed

	laravel.FuseOpenCommand{}.handle(mut app, ['demo'])
	opened := app.make[laravel.Fuse]().breaker('demo')
	assert (opened.state() or { laravel.CircuitState.closed }) == .open

	laravel.FuseResetCommand{}.handle(mut app, ['demo'])
	reset := app.make[laravel.Fuse]().breaker('demo')
	assert (reset.state() or { laravel.CircuitState.open }) == .closed
}

fn protected_job(payload string, mut app laravel.Application) ! {
	_ = payload
	mut cache := app.make[laravel.Cache]()
	cache.put('protected_ran', 'yes', 60)
}

fn fuse_middleware() []laravel.JobMiddleware {
	mut out := []laravel.JobMiddleware{}
	out << laravel.FuseMiddleware{ service: 'demo' }
	return out
}

fn test_fuse_protects_db_queue_job() {
	mut app := bootstrap.boot()
	mut orm := app.make[laravel.ORM]()
	mut reg := laravel.new_job_registry()
	reg.register_with_middleware('protected', protected_job, fuse_middleware())
	mut dq := laravel.new_db_queue(mut orm, reg) or { panic(err) }
	app.make[laravel.Fuse]().breaker('demo').force_open() or { panic(err) }
	dq.dispatch('default', 'protected', '{}', 0, 3) or { panic(err) }
	dq.work_once('default', 'w1', mut app) or { panic(err) }
	assert dq.queue_size('default') == 1, 'an open circuit releases the job'
	assert (app.make[laravel.Cache]().get[string]('protected_ran') or { '' }) == ''

	app.make[laravel.Fuse]().breaker('demo').force_close() or { panic(err) }
	mut orm2 := app.make[laravel.ORM]()
	orm2.exec_raw('UPDATE jobs SET available_at = 0') or { panic(err) }
	dq.work_once('default', 'w1', mut app) or { panic(err) }
	assert (app.make[laravel.Cache]().get[string]('protected_ran') or { '' }) == 'yes'
}

fn test_fuse_events_are_dispatched() {
	mut app := bootstrap.boot()
	mut events := app.make[laravel.Events]()
	events.listen[laravel.CircuitBreakerOpened](on_fuse_opened)
	app.make[laravel.Fuse]().breaker('demo').force_open() or { panic(err) }
	assert (app.make[laravel.Cache]().get[string]('fuse:opened:demo') or { '' }) == '1'
}
