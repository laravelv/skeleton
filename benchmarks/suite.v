module main

import laravelv.laravel
import os
import time
import veb
import x.json2
import x

fn bench(name string, n int, f fn ()) {
	start := time.now()
	for _ in 0 .. n {
		f()
	}
	dur := time.since(start)
	ops := f64(n) / dur.seconds()
	println('${name}: ${n} ops in ${dur} = ${ops:.2f} ops/s')
}

fn main() {
	// Router: exact-match dispatch without network listener.
	app := laravel.new_application()
	mut r := app.mut_router()
	r.get('/ping', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text('pong')
	})
	bench('router.dispatch exact', 20000, fn [app] () {
		_ = laravel.test_request(app, 'GET', '/ping', '') or { return }
	})

	// Container make.
	mut app2 := laravel.new_application()
	app2.bind[laravel.Cache](laravel.new_cache())
	bench('container.make', 200000, fn [app2] () {
		_ = app2.make[laravel.Cache]()
	})

	// Validation.
	v := laravel.new_validator()
	data := {
		'email': 'a@example.com'
		'name':  'Amina'
	}
	rules := {
		'email': 'required|email'
		'name':  'required|min:3|max:50'
	}
	bench('validation', 50000, fn [v, data, rules] () {
		_ = v.validate(data, rules) or { return }
	})

	// ORM raw insert on :memory:.
	mut orm := laravel.new_orm(':memory:') or { panic(err) }
	orm.exec_raw('CREATE TABLE IF NOT EXISTS bench_items (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT)') or {
		panic(err)
	}
	bench('orm.exec_raw insert', 2000, fn [mut orm] () {
		orm.exec_raw("INSERT INTO bench_items (title) VALUES ('x')") or { return }
	})

	// Authenticated JSON API dispatch (token verify + handler).
	mut app3 := laravel.new_application()
	app3.bind[laravel.Cache](laravel.new_cache())
	app3.bind[laravel.Validator](laravel.new_validator())
	app3.bind[laravel.Auth](laravel.new_auth_with_secret('bench-secret', 'bench', 'bench', 3600))
	mut r3 := app3.mut_router()
	r3.get('/api/ping', fn (mut ctx laravel.Context) veb.Result {
		auth := ctx.auth()
		user := auth.verify_token(ctx.get_custom_header('Authorization') or { '' }) or {
			return ctx.text('Unauthorized')
		}
		return ctx.json({
			'user': user
		})
	})
	token := app3.make[laravel.Auth]().issue_token('amina')
	bench('auth json api', 5000, fn [app3, token] () {
		_ = laravel.test_request_with_headers(app3, 'GET', '/api/ping', '', {
			'Authorization': token
		}) or { return }
	})

	// Inertia JSON page render.
	page := laravel.inertia_page('Bench', {
		'n': x.json2.Any(1)
	}, '/bench')
	bench('inertia.page_json', 20000, fn [page] () {
		_ = laravel.inertia_data_page(page)
	})

	// HTML-escaped template render.
	os.mkdir_all('resources/views') or {}
	os.write_file('resources/views/bench.html', '<li>{{name}}</li>') or {}
	vw := laravel.new_view()
	bench('view.render escaped', 20000, fn [vw] () {
		_ = vw.render('bench.html', {
			'name': '<amina>'
		})
	})
	os.rm('resources/views/bench.html') or {}
}
