module main

import laravelv.laravel
import bootstrap

fn test_http_index() {
	app := bootstrap.boot()
	ctx := laravel.test_request(app, 'GET', '/tasks', '') or { panic(err) }
	assert ctx.res.body == '[]'
}

fn test_http_store_and_list() {
	app := bootstrap.boot()
	ctx := laravel.test_request(app, 'POST', '/tasks', 'hello') or { panic(err) }
	assert ctx.res.body.contains('hello')

	ctx2 := laravel.test_request(app, 'GET', '/tasks', '') or { panic(err) }
	assert ctx2.res.body.contains('hello')
}

fn test_http_admin_requires_auth() {
	app := bootstrap.boot()
	ctx := laravel.test_request(app, 'GET', '/admin/tasks', '') or { panic(err) }
	assert ctx.res.body == 'Unauthorized'
}
