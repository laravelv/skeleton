module main

import os
import laravelv.laravel
import bootstrap
import jobs
import events
import services
import models
import database.factories
import database.migrations
import database.seeders

fn boot_migrated() &laravel.Application {
	app := bootstrap.boot()
	mut orm := app.make[laravel.ORM]()
	migrations.run_all(mut orm) or { panic(err) }
	return app
}

fn test_options_health() {
	app := boot_migrated()
	ctx := laravel.test_request(app, 'GET', '/up', '') or { panic(err) }
	laravel.assert_status(ctx, 200)
	laravel.assert_see(ctx, 'ok')
}

fn test_named_routes_and_url_generation() {
	app := boot_migrated()
	mut r := app.mut_router()
	assert r.url_for('tasks.index', map[string]string{}) == '/tasks'
	assert r.url_for('tasks.show', {
		'id': '7'
	}) == '/tasks/7'
	assert r.url_for('no.such.route', map[string]string{}) == ''
}

fn test_options_welcome() {
	app := boot_migrated()
	ctx := laravel.test_request(app, 'GET', '/', '') or { panic(err) }
	laravel.assert_status(ctx, 200)
	laravel.assert_see(ctx, 'Welcome')
}

fn test_resource_crud() {
	app := boot_migrated()
	created := laravel.test_request(app, 'POST', '/tasks', 'docs-task') or { panic(err) }
	laravel.assert_status(created, 200)
	laravel.assert_see(created, 'docs-task')

	list := laravel.test_request(app, 'GET', '/tasks', '') or { panic(err) }
	laravel.assert_see(list, 'docs-task')

	all := app.make[laravel.ORM]().all[models.Task]()
	assert all.len > 0
	id := all[all.len - 1].id

	shown := laravel.test_request(app, 'GET', '/tasks/${id}', '') or { panic(err) }
	laravel.assert_status(shown, 200)
	laravel.assert_see(shown, 'docs-task')

	updated := laravel.test_request(app, 'PUT', '/tasks/${id}', 'docs-task-renamed') or {
		panic(err)
	}
	laravel.assert_see(updated, 'docs-task-renamed')

	deleted := laravel.test_request(app, 'DELETE', '/tasks/${id}', '') or { panic(err) }
	laravel.assert_see(deleted, 'deleted')
	gone := laravel.test_request(app, 'GET', '/tasks/${id}', '') or { panic(err) }
	laravel.assert_status(gone, 404)
}

fn test_api_tasks() {
	app := boot_migrated()
	laravel.test_request(app, 'POST', '/tasks', 'api-task') or { panic(err) }
	ctx := laravel.test_request(app, 'GET', '/api/tasks', '') or { panic(err) }
	laravel.assert_status(ctx, 200)
	laravel.assert_see(ctx, 'api-task')
}

fn test_channels_auth() {
	app := boot_migrated()
	denied := laravel.test_request(app, 'POST', '/broadcasting/auth', '') or { panic(err) }
	laravel.assert_see(denied, 'Forbidden')

	auth := app.make[laravel.Auth]()
	token := auth.issue_token('user1')
	os.setenv('LARAVEL_V_BROADCAST_KEY', 'test-key', true)
	os.setenv('LARAVEL_V_BROADCAST_SECRET', 'test-secret', true)
	allowed := laravel.test_request_with_headers(app, 'POST',
		'/broadcasting/auth?socket_id=123.456&channel_name=private-user.user1', '', {
			'Authorization': 'Bearer ' + token
		}) or { panic(err) }
	laravel.assert_status(allowed, 200)
	laravel.assert_see(allowed, '"auth"')
}

fn test_fallback_404() {
	app := boot_migrated()
	ctx := laravel.test_request(app, 'GET', '/no-such-page', '') or { panic(err) }
	laravel.assert_status(ctx, 404)
}

fn test_job_and_listener_write_welcome() {
	mut app := boot_migrated()
	mut q := app.make[laravel.Queue]()
	q.push(jobs.SendWelcomeEmail{ email: 'job@example.com', cache: app.make[laravel.Cache]() })
	q.work(mut app)
	check := app.make[laravel.Cache]()
	assert (check.get[string]('welcome:job@example.com') or { '' }) == 'sent'

	mut evts := app.make[laravel.Events]()
	evts.dispatch(app, events.UserRegistered{ user_id: 2, email: 'listener@example.com' })
	assert (check.get[string]('welcome:listener@example.com') or { '' }) == 'sent'
}

fn test_services_and_factories() {
	app := boot_migrated()
	task := factories.new_task('factory-task')
	assert task.title == 'factory-task'
	task.validate() or { panic(err) }
	bad := factories.new_task('')
	mut bad_failed := false
	bad.validate() or { bad_failed = true }
	assert bad_failed
	post := factories.new_post('Hello', 'World')
	assert post.excerpt() == 'World'
	svc := services.new(app).stats
	assert svc.task_count() >= 0
	mut orm := app.make[laravel.ORM]()
	seeders.run_all(mut orm) or { panic(err) }
	assert svc.post_count() >= 1
	ctx := laravel.test_request(app, 'GET', '/tasks', '') or { panic(err) }
	via_ctx := services.from(ctx).stats
	assert via_ctx.task_count() == svc.task_count()
}
