module main

import os
import veb
import net.http
import net.websocket
import laravelv.laravel
import bootstrap
import models
import providers

fn test_application_container() {
	mut app := laravel.new_application()
	app.bind[laravel.Cache](laravel.new_cache())
	assert app.has[laravel.Cache]()
	mut c := app.make[laravel.Cache]()
	c.put('k', 'v', 0)
	assert app.make[laravel.Cache]().get[string]('k') or { '' } == 'v'
}

fn test_service_provider_boot() {
	mut app := laravel.new_application()
	app.register_provider(providers.AppServiceProvider{})
	app.boot()
	assert app.has[laravel.ORM]()
}

fn test_auth_all() {
	mut a := laravel.new_auth()
	hash := a.hash_password('secret') or { panic(err) }
	assert a.check_password('secret', hash)
	assert !a.check_password('wrong', hash)
	token := a.issue_token('user1')
	assert a.verify_token(token) or { '' } == 'user1'
	assert a.check_token(token)
	assert a.user_from_token(token) or { '' } == 'user1'
	rt := a.issue_refresh_token('user1')
	assert a.verify_refresh_token(rt) or { '' } == 'user1'
	nt := a.refresh(rt) or { panic('refresh failed') }
	assert a.verify_token(nt) or { '' } == 'user1'
	mut s := laravel.new_session()
	a.login(mut s, 'alice')
	assert a.user(s) or { '' } == 'alice'
	a.logout(mut s)
	assert a.user(s) == none
}

fn test_gate_all() {
	mut g := laravel.new_gate()
	g.define('admin', fn (app &laravel.Application, user string) bool { return user == 'admin' })
	g.policy('admin', fn (app &laravel.Application, user string) bool { return user == 'admin' })
	app := laravel.new_application()
	assert g.allows(app, 'admin', 'admin')
	assert g.deny(app, 'admin', 'bob')
	g.authorize(app, 'admin', 'admin') or { panic(err) }
	mut failed := false
	g.authorize(app, 'admin', 'bob') or { failed = true }
	assert failed
}

fn test_cache_all() {
	mut c := laravel.new_cache()
	c.put('k', 'v', 60)
	assert c.get[string]('k') or { '' } == 'v'
	assert c.has('k')
	c.forget('k')
	assert c.get[string]('k') == none
	c.put('n', '42', 0)
	assert c.get[int]('n') or { 0 } == 42
	c.flush()
	assert !c.has('n')
}

fn test_validation_all() {
	vv := laravel.new_validator()
	data := vv.validate({
		'title': 'hello'
		'email': 'a@b.com'
	}, {
		'title': 'required|min:3|max:10'
		'email': 'required|email'
	}) or { panic(err) }
	assert data['title'] == 'hello'
	mut failed := false
	vv.validate({
		'title': ''
	}, {
		'title': 'required'
	}) or { failed = true }
	assert failed
	failed = false
	vv.validate({
		'title': 'ab'
	}, {
		'title': 'min:3'
	}) or { failed = true }
	assert failed
	failed = false
	vv.validate({
		'email': 'bad'
	}, {
		'email': 'email'
	}) or { failed = true }
	assert failed
	failed = false
	vv.validate({
		'x': 'z'
	}, {
		'x': 'in:a,b,c'
	}) or { failed = true }
	assert failed
}

fn test_events_all() {
	mut app := laravel.new_application()
	mut events := laravel.new_events()
	events.listen[string](fn (app &laravel.Application, event string) {})
	events.dispatch[string](app, 'shipped')
}

fn test_queue_all() {
	mut app := laravel.new_application()
	mut q := laravel.new_queue()
	assert q.jobs.len == 0
	q.work(mut app)
	assert q.jobs.len == 0
}

fn test_orm_all() {
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	orm.create_table[models.Task]() or { panic(err) }
	orm.save[models.Task](models.Task{ title: 'task1' }) or { panic(err) }
	tasks := orm.all[models.Task]()
	assert tasks.len == 1
	assert tasks[0].title == 'task1'
	found := orm.find[models.Task](tasks[0].id) or { panic(err) }
	assert found.title == 'task1'
	orm.exec_raw('DELETE FROM tasks') or { panic(err) }
	assert orm.all[models.Task]().len == 0
}

fn test_router_all() {
	mut app := laravel.new_application()
	mut r := app.mut_router()
	r.register_middleware('mw', fn (mut ctx laravel.Context) (bool, veb.Result) {
		return true, veb.no_result()
	})
	r.use(['mw'])
	r.get('/x', fn (mut ctx laravel.Context) veb.Result { return ctx.text('ok') })
	r.post('/x', fn (mut ctx laravel.Context) veb.Result { return ctx.text('posted') })
	r.put('/x', fn (mut ctx laravel.Context) veb.Result { return ctx.text('put') })
	r.patch('/x', fn (mut ctx laravel.Context) veb.Result { return ctx.text('patched') })
	r.delete('/x', fn (mut ctx laravel.Context) veb.Result { return ctx.text('deleted') })
	r.group('/g', fn (mut g laravel.RouterGroup) {
		g.middleware('mw')
		g.get('/y', fn (mut ctx laravel.Context) veb.Result { return ctx.text('group') })
		g.group('/h', fn (mut gg laravel.RouterGroup) {
			gg.get('/z', fn (mut ctx laravel.Context) veb.Result { return ctx.text('nested') })
		})
	})
	r.get('/p/:id', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text(ctx.param('id') or { '' })
	})
	ctx := laravel.test_request(app, 'GET', '/x', '') or { panic(err) }
	assert ctx.res.body == 'ok'
	ctx2 := laravel.test_request(app, 'GET', '/p/42', '') or { panic(err) }
	assert ctx2.res.body == '42'
}

fn test_session_all() {
	mut s := laravel.new_session()
	s.put('user', 'alice')
	assert s.get('user') or { '' } == 'alice'
	assert s.has('user')
	assert s.all()['user'] == 'alice'
	s.forget('user')
	assert (s.get('user') or { 'none' }) == 'none'
	s.put('a', 'b')
	s.flush()
	assert !s.has('a')
}

fn test_view_all() {
	os.mkdir_all('resources/views') or {}
	os.write_file('resources/views/hello.html', 'Hello {{name}} and {{ name }}') or {}
	v := laravel.new_view()
	assert v.render('hello.html', {
		'name': 'V'
	}) == 'Hello V and V'
}

fn test_workflow_all() {
	mut w := laravel.new_workflow('demoall')
	w.set_saved('status', 'done') or { panic(err) }
	assert w.get('status') or { '' } == 'done'
	assert w.has('status')
	assert w.keys().len == 1
	mut w2 := laravel.new_workflow('demoall')
	w2.load() or { panic(err) }
	assert w2.get('status') or { '' } == 'done'
	w2.delete('status')
	w2.save() or { panic(err) }
	assert !w2.has('status')
	w2.reset()
	w2.save() or { panic(err) }
	assert w2.keys().len == 0
	os.rm('storage/workflows/demoall.json') or {}
}

fn test_migration_all() {
	os.mkdir_all('tmpmigall') or {}
	os.write_file('tmpmigall/001.sql', 'CREATE TABLE IF NOT EXISTS foo (id INTEGER PRIMARY KEY, name TEXT);') or {}
	os.write_file('tmpmigall/001.down.sql', 'DROP TABLE IF EXISTS foo;') or {}
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	laravel.run_migrations(mut orm, 'tmpmigall') or { panic(err) }
	laravel.run_rollback(mut orm, 'tmpmigall') or { panic(err) }
	os.rmdir_all('tmpmigall') or {}
}

fn test_openapi_all() {
	routes := [laravel.Route{ method: 'GET', path: '/tasks' },
		laravel.Route{ method: 'POST', path: '/tasks' }]
	out := laravel.openapi_json('Laravel V', routes)
	assert out.contains('/tasks')
	assert out.contains('get')
	assert out.contains('post')
}

fn test_inertia_all() {
	mut app := laravel.new_application()
	mut ctx := laravel.Context{ app: app }
	res := laravel.inertia_response(mut ctx, 'Comp', {
		'a': 'b'
	}, '/x')
	_ = res
}

fn test_database_all() {
	mut db := laravel.new_database()
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	db.add('default', orm)
	assert db.has('default')
	assert db.connection('default') != none
}

fn test_assets_all() {
	assert laravel.asset('app.js') == '/assets/app.js'
	assert laravel.mix('mix-manifest.json', 'app.js') == 'app.js'
}

fn test_testing_utility() {
	app := bootstrap.boot()
	ctx := laravel.test_request(app, 'GET', '/tasks', '') or { panic(err) }
	assert ctx.res.body == '[]'
}

fn test_redis_queue_all() {
	mut q := laravel.new_redis_queue()
	q.host = '127.0.0.1'
	q.port = 6379
	assert !q.is_connected()
	_ = q
}

fn test_vite_all() {
	assert laravel.vite_asset('app.js') == '/build/app.js'
	assert laravel.vite_scripts('app.js').contains('script')
	assert laravel.vite_dev('app.js').contains('script')
}

fn test_sqs_queue_all() {
	mut q := laravel.new_sqs_queue()
	q.region = 'us-east-1'
	assert !q.is_supported()
	assert q.support_status().contains('unsupported')
	_ = q
}

fn test_websocket_all() {
	mut ws := laravel.new_websocket_server(8099, '/ws')
	ws.set_ping_interval(10)
	assert ws.get_ping_interval() == 10
	ws.on_message(fn (mut c websocket.Client, msg &websocket.Message) ! {})
	ws.on_close(fn (mut c websocket.Client, code int, reason string) ! {})
}

fn test_http_admin_auth() {
	app := bootstrap.boot()
	auth := app.make[laravel.Auth]()
	token := auth.issue_token('user1')
	ctx := laravel.test_request_with_headers(app, 'GET', '/admin/tasks', '', {
		'Authorization': 'Bearer ' + token
	}) or { panic(err) }
	assert ctx.res.body != 'Unauthorized'
}
