module main

import os
import laravelv.laravel

fn test_auth_token() {
	a := laravel.new_auth()
	token := a.issue_token('user1')
	assert a.verify_token(token) or { '' } == 'user1'
}

fn test_workflow() {
	mut w := laravel.new_workflow('demo')
	w.set_saved('status', 'done') or { panic(err) }
	mut w2 := laravel.new_workflow('demo')
	w2.load() or { panic(err) }
	assert w2.get('status') or { '' } == 'done'
}

fn test_view() {
	os.mkdir_all('resources/views') or {}
	os.write_file('resources/views/hello.html', 'Hello {{ name }}') or {}
	v := laravel.new_view()
	assert v.render('hello.html', {
		'name': 'V'
	}) == 'Hello V'
}

fn test_password() {
	a := laravel.new_auth()
	hash := a.hash_password('secret') or { panic(err) }
	assert a.check_password('secret', hash)
	assert !a.check_password('wrong', hash)
}

fn test_session() {
	mut s := laravel.new_session()
	s.put('user', 'alice')
	assert s.get('user') or { '' } == 'alice'
	s.forget('user')
	assert (s.get('user') or { 'none' }) == 'none'
}

fn test_openapi() {
	routes := [laravel.Route{ method: 'GET', path: '/tasks' }]
	out := laravel.openapi_json('Laravel V', routes)
	assert out.contains('/tasks')
}
