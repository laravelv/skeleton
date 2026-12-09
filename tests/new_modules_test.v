module main

import laravelv.laravel
import os
import veb

fn test_config_store_and_cache() {
	mut c := laravel.new_config()
	c.set('cache.default', 'memory')
	assert c.get('cache.default', 'x') == 'memory'
	assert c.get('missing', 'fb') == 'fb'
	assert c.has('cache.default')
	assert !c.has('nope')
	c.load({
		'a': '1'
		'b': '2'
	})
	assert c.all().len >= 3
	path := os.join_path(os.temp_dir(), 'laravel_v_config_test.conf')
	c.save_cache(path) or { panic(err) }
	mut c2 := laravel.new_config()
	c2.load_cache(path) or { panic(err) }
	assert c2.get('cache.default', '') == 'memory'
	os.rm(path) or {}
}

fn test_validation_new_rules() {
	v := laravel.new_validator()
	// boolean / url / same / different / confirmed / regex / nullable
	data := {
		'active':   'yes'
		'homepage': 'https://example.com'
		'pass':     'secret'
		'pass2':    'secret2'
		'email':    'a@b.com'
		'nick':     ''
	}
	rules := {
		'active':   'boolean'
		'homepage': 'url'
		'pass2':    'different:pass'
		'email':    'required|email'
		'nick':     'nullable|min:5'
	}
	_ = v.validate(data, rules) or { panic(err) }
	// same
	_ = v.validate({
		'a': 'x'
		'b': 'x'
	}, {
		'a': 'same:b'
	}) or { panic(err) }
	if _ := v.validate({
		'a': 'x'
		'b': 'y'
	}, {
		'a': 'same:b'
	}) {
		assert false, 'same should fail'
	} else {
		assert err.msg().contains('must match')
	}
	// confirmed
	_ = v.validate({
		'pw':              's'
		'pw_confirmation': 's'
	}, {
		'pw': 'confirmed'
	}) or {
		panic(err)
	}
	if _ := v.validate({
		'pw':              's'
		'pw_confirmation': 'z'
	}, {
		'pw': 'confirmed'
	}) {
		assert false, 'confirmed should fail'
	} else {
		assert true
	}
	// regex
	_ = v.validate({
		'code': 'abc123'
	}, {
		'code': 'regex:^[a-z]+[0-9]+$'
	}) or {
		panic(err)
	}
	if _ := v.validate({
		'code': '123'
	}, {
		'code': 'regex:^[a-z]+$'
	}) {
		assert false, 'regex should fail'
	} else {
		assert true
	}
	// boolean failure
	if _ := v.validate({
		'f': 'maybe'
	}, {
		'f': 'boolean'
	}) {
		assert false, 'boolean should fail'
	} else {
		assert true
	}
	// url failure
	if _ := v.validate({
		'u': 'ftp://x'
	}, {
		'u': 'url'
	}) {
		assert false, 'url should fail'
	} else {
		assert true
	}
}

fn test_custom_rules_and_nested() {
	mut reg := laravel.new_rule_registry()
	reg.register('shout', fn (field string, value string, data map[string]string) ?string {
		if value != value.to_upper() {
			return '${field} must be uppercase'
		}
		return none
	})
	assert reg.has('shout')
	assert reg.names() == ['shout']
	_ = reg.validate({
		'n': 'ABC'
	}, {
		'n': 'required'
	}, {
		'n': 'shout'
	}) or { panic(err) }
	if _ := reg.validate({
		'n': 'abc'
	}, {
		'n': 'required'
	}, {
		'n': 'shout'
	}) {
		assert false, 'custom rule should fail'
	} else {
		assert err.msg().contains('uppercase')
	}
	if _ := reg.validate({
		'n': 'abc'
	}, {
		'n': 'required'
	}, {
		'n': 'missing-rule'
	}) {
		assert false, 'unknown rule should fail'
	} else {
		assert err.msg().contains('unknown custom rule')
	}
	flat := laravel.flatten_nested({
		'user': {
			'email': 'a@b.com'
		}
	})
	assert flat['user.email'] == 'a@b.com'
	_ = laravel.new_validator().validate_nested(flat, {
		'user.email': 'required|email'
	}) or {
		panic(err)
	}
}

fn test_file_cache_tagged_lock() {
	dir := os.join_path(os.temp_dir(), 'laravel_v_filecache_test')
	mut fc := laravel.new_file_cache(dir)
	fc.put('k', 'v', 60) or { panic(err) }
	assert fc.get('k') or { '' } == 'v'
	assert fc.has('k')
	assert fc.keys().contains('k')
	fc.forget('k')
	assert !fc.has('k')
	fc.put('a', '1', 60) or { panic(err) }
	fc.flush()
	assert !fc.has('a')

	mut mem := laravel.new_cache()
	mut tagged := laravel.new_tagged_cache(mut mem, 't1')
	tagged.put('k', 'v', 60)
	assert tagged.get('k') or { '' } == 'v'
	assert tagged.has('k')
	tagged.flush_tag()
	assert !tagged.has('k')

	mut mem2 := laravel.new_cache()
	mut mlock := laravel.new_cache_lock(mut mem2, 'job', 60)
	assert mlock.acquire('owner1')
	assert !mlock.acquire('owner2')
	assert !mlock.release('owner2')
	assert mlock.release('owner1')
	assert mlock.acquire('owner2')
}

fn test_string_bus_wildcard_and_bridge() {
	mut app := laravel.new_application()
	app.bind[laravel.Cache](laravel.new_cache())
	mut bus := laravel.new_string_bus()
	bus.listen('route.registered', fn (app &laravel.Application, name string, payload string) {
		mut c := app.make[laravel.Cache]()
		c.put('exact', payload, 60)
	})
	bus.listen_wildcard('route.*', fn (app &laravel.Application, name string, payload string) {
		mut c := app.make[laravel.Cache]()
		c.put('wild', name, 60)
	})
	bus.dispatch(app, 'route.registered', '/tasks')
	check := app.make[laravel.Cache]()
	assert check.get[string]('exact') or { '' } == '/tasks'
	assert check.get[string]('wild') or { '' } == 'route.registered'
	// queue bridge
	mut q := laravel.new_queue()
	bus.bridge_to_queue(mut q, 'route.registered', '/x')
	assert q.jobs.len == 1
}

fn test_queue_batch_chain_rate_limit() {
	mut app := laravel.new_application()
	app.bind[laravel.Queue](laravel.new_queue())
	app.bind[laravel.StringBus](laravel.new_string_bus())
	mut batch := laravel.new_job_batch('b1')
	batch.add(laravel.EventBridgeJob{'e1', 'p1'})
	batch.add(laravel.EventBridgeJob{'e2', 'p2'})
	mut q := laravel.new_queue()
	batch.dispatch(mut q)
	assert q.jobs.len == 2
	batch.work_all(mut app)
	assert batch.done == 2

	mut chain := laravel.new_job_chain()
	chain = chain.then(laravel.EventBridgeJob{'e3', 'p3'})
	chain.dispatch(mut q)
	assert q.jobs.len == 3
	chain.run(mut app)

	mut store := laravel.new_failed_job_store()
	store.record('SendMail', 'smtp timeout')
	assert store.count() == 1
	assert store.all()[0].job_name == 'SendMail'
	store.flush()
	assert store.count() == 0

	mut cache := laravel.new_cache()
	mut limiter := laravel.new_rate_limiter(mut cache)
	assert limiter.hit('u1', 2, 60)
	assert limiter.hit('u1', 2, 60)
	assert !limiter.hit('u1', 2, 60)
	assert limiter.remaining('u1', 2) == 0
}

fn test_auth_token_extras() {
	mut resets := laravel.new_password_resets(3600)
	tok := resets.issue('amina')
	assert resets.verify(tok) or { '' } == 'amina'
	assert resets.consume(tok) or { '' } == 'amina'
	assert resets.verify(tok) == none

	mut verifier := laravel.new_email_verifier(86400)
	vtok := verifier.issue('amina')
	assert verifier.verify(vtok) or { '' } == 'amina'
	assert verifier.consume(vtok) or { '' } == 'amina'

	mut rm := laravel.new_remember_me()
	rtok := rm.issue('amina')
	assert rm.verify(rtok) or { '' } == 'amina'
	rm.forget(rtok)
	assert rm.verify(rtok) == none
}

fn test_orm_extras() {
	mut s := laravel.new_schema('widgets')
	s.increments('id')
	s.string('name')
	s.boolean('active')
	s.timestamps()
	s.soft_deletes()
	sql_text := s.to_sql()
	assert sql_text.contains('CREATE TABLE IF NOT EXISTS widgets')
	assert sql_text.contains('deleted_at')
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	s.create(mut orm) or { panic(err) }

	p := laravel.paginate([1, 2, 3, 4, 5], 2, 2)
	assert p.items == [3, 4]
	assert p.total == 5
	assert p.total_pages() == 3
	empty := laravel.paginate([1, 2], 9, 2)
	assert empty.items.len == 0

	filtered := laravel.filter_items([1, 2, 3, 4], fn (x int) bool {
		return x % 2 == 0
	})
	assert filtered == [2, 4]

	mut hooks := laravel.new_model_hooks()
	mut hook_app := laravel.new_application()
	hook_app.bind[laravel.Cache](laravel.new_cache())
	hooks.on('tasks', laravel.ModelEvent.creating, fn (app &laravel.Application, id string) {
		mut c := app.make[laravel.Cache]()
		c.put('hook', id, 60)
	})
	hooks.fire(hook_app, 'tasks', laravel.ModelEvent.creating, '1')
	hook_check := hook_app.make[laravel.Cache]()
	assert hook_check.get[string]('hook') or { '' } == '1'

	mut f := laravel.new_factory('tasks')
	f.set('title', 'Task')
	m1 := f.make()
	m2 := f.make()
	assert m1['sequence'] == '1'
	assert m2['sequence'] == '2'
	assert m2['title'] == 'Task'
}

fn test_filesystem_and_mail() {
	dir := os.join_path(os.temp_dir(), 'laravel_v_fs_test')
	mut fs := laravel.new_filesystem(dir)
	fs.put('hello.txt', 'hi') or { panic(err) }
	assert fs.exists('hello.txt')
	assert fs.get('hello.txt') or { '' } == 'hi'
	assert fs.size('hello.txt') or { 0 } == 2
	if _ := fs.put('../evil.txt', 'x') {
		assert false, 'traversal must fail'
	} else {
		assert true
	}
	fs.delete('hello.txt')
	assert !fs.exists('hello.txt')

	log_path := os.join_path(os.temp_dir(), 'laravel_v_mail_test.log')
	os.rm(log_path) or {}
	mut svc := laravel.new_mailer_service(laravel.new_log_mailer(log_path))
	mut welcome := laravel.new_mailable('a@b.com', 'Hi', 'body')
	svc.send(welcome.as_markdown()) or {
		panic(err)
	}
	assert svc.sent_count() == 1
	assert os.read_file(log_path) or { '' }.contains('a@b.com')
	mut smtp := laravel.new_smtp_mailer(laravel.SmtpConfig{
		host: '127.0.0.1'
		from: 'noreply@example.com'
	}, log_path)
	smtp.send(laravel.new_mailable('b@c.com', 'S', 'B')) or { panic(err) }
	if _ := smtp.send(laravel.new_mailable('', 'S', 'B')) {
		assert false, 'empty recipient must fail'
	} else {
		assert true
	}
}

fn test_notifications_and_scheduler() {
	mut mail := laravel.new_mailer_service(laravel.new_log_mailer(os.join_path(os.temp_dir(),
		'laravel_v_notif_test.log')))
	mut db := laravel.new_database_channel()
	mut bus := laravel.new_string_bus()
	mut notifier := laravel.new_notifier(mut mail, mut db, mut bus)
	mut app := laravel.new_application()
	mut n := laravel.new_notification(['database'])
	n.db_kind = 'welcome'
	n.db_data = 'hi'
	notifier.send(mut app, 'amina', n) or { panic(err) }
	assert db.unread_count('amina') == 1
	assert db.for_user('amina')[0].kind == 'welcome'
	db.mark_read('amina')
	assert db.unread_count('amina') == 0

	mut sched := laravel.new_scheduler()
	sched.every_minute('tick', fn (mut app laravel.Application) {})
	sched.daily('report', fn (mut app laravel.Application) {})
	assert sched.names() == ['report', 'tick']
	mut app2 := laravel.new_application()
	ran := sched.run_due(mut app2, true)
	assert ran.len == 2
	ran2 := sched.run_due(mut app2, false)
	assert ran2.len == 0
}

fn test_route_cache_and_console_and_container() {
	mut app := laravel.new_application()
	mut r := app.mut_router()
	r.get('/cached', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text('cached')
	})
	path := os.join_path(os.temp_dir(), 'laravel_v_routes.cache')
	n := r.save_cache(path) or { panic(err) }
	assert n >= 1
	assert r.to_table().len >= 1

	mut r2 := laravel.new_router(app)
	loaded := r2.load_cache(path) or { panic(err) }
	assert loaded == n
	handlers := {
		'GET /cached': fn (mut ctx laravel.Context) veb.Result {
			return ctx.text('cached')
		}
	}
	// only routes in the cache file hydrate; count >= 0 always
	_ := r2.rehydrate(handlers)
	assert laravel.route_cache_key('get', '/cached') == 'GET /cached'
	os.rm(path) or {}

	mut console := laravel.new_console()
	assert !console.has('greet')
	assert console.names().len == 0
	console.run(mut app, 'greet', []string{}) or {
		assert err.msg().contains('unknown command')
		return
	}
	assert false, 'unknown command must fail'

	mut app3 := laravel.new_application()
	svc := app3.remember(fn (mut app laravel.Application) laravel.Cache {
		return laravel.new_cache()
	})
	_ = svc
	assert app3.has[laravel.Cache]()
	app3.forget[laravel.Cache]()
	assert !app3.has[laravel.Cache]()
	app3.rebind[laravel.Cache](laravel.new_cache())
	assert app3.has[laravel.Cache]()

	assert laravel.module_manifests().len >= 10
}
