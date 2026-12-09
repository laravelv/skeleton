module main

import commands
import laravelv.laravel
import bootstrap
import models
import os
import veb
import x.json2

// Three reference-application flows (traditional web session, Inertia page,
// headless API) as end-to-end compatibility tests. They run through the
// real router, middleware, and container — no network listener.

// --- shared fixtures -------------------------------------------------------

fn ref_page(mut ctx laravel.Context) veb.Result {
	page := laravel.inertia_page('Tasks/Index', {
		'tasks': json2.Any('do laundry')
		'total': json2.Any(1)
	}, ctx.req.url).with_version('ref-v1')
	return laravel.inertia_render(mut ctx, page)
}

fn ref_submit(mut ctx laravel.Context) veb.Result {
	return laravel.inertia_redirect(mut ctx, '/tasks')
}

fn ref_broken(mut ctx laravel.Context) veb.Result {
	return laravel.inertia_unprocessable(mut ctx, {
		'email': 'must be a valid email'
	})
}

fn ref_api_create(mut ctx laravel.Context) veb.Result {
	data := ctx.validator().validate({
		'title': ctx.req.data
	}, {
		'title': 'required|max:255'
	}) or {
		return laravel.api_validation_failed(mut ctx, laravel.validation_errors(err.msg()))
	}
	return laravel.api_created(mut ctx, {
		'title': json2.Any(data['title'])
	})
}

// --- App A: traditional server-rendered session flow -----------------------

fn test_reference_web_session_flow() {
	mut app := bootstrap.boot()
	codec := laravel.new_session_codec('ref-web-secret', 3600)
	assert codec.has_secret()
	mut s := laravel.new_session()
	mut auth := app.make[laravel.Auth]()
	auth.login(mut s, 'amina')
	// Privilege change re-issues the cookie (fixation protection).
	before := s.sid
	cookie := codec.issue(mut s)
	assert s.sid != before
	// Next request presents the cookie: full session restores.
	mut next := codec.restore(cookie) or { panic('session must restore') }
	assert auth.user(next) or { '' } == 'amina'
	// CSRF travels inside the signed session.
	token := laravel.csrf_token(mut next)
	assert laravel.csrf_verify(next, token)
	assert !laravel.csrf_verify(next, 'forged')
	assert laravel.csrf_verify_request(next, 'POST', '/tasks', token, laravel.CsrfOptions{})
	assert !laravel.csrf_verify_request(next, 'POST', '/tasks', 'forged', laravel.CsrfOptions{})
	assert laravel.csrf_verify_request(next, 'GET', '/tasks', '', laravel.CsrfOptions{})
	// Logout rotates and clears.
	auth.logout(mut next)
	laravel.csrf_rotate(mut next)
	assert auth.user(next) == none
	// Tampered cookies fail closed.
	assert codec.restore(cookie + 'x') == none
}

// --- App B: Inertia page flow ------------------------------------------------

fn test_reference_inertia_flow() {
	mut app := bootstrap.boot()
	mut r := app.mut_router()
	r.get('/ref-page', ref_page)
	r.post('/ref-submit', ref_submit)
	r.post('/ref-broken', ref_broken)
	// 1. First visit: full HTML document, no JSON.
	doc := laravel.test_request(app, 'GET', '/ref-page', '') or { panic(err) }
	assert doc.res.status_code == 200
	assert doc.res.body.contains('data-page')
	assert doc.res.body.contains('Tasks/Index')
	// 2. Inertia navigation: JSON page object + protocol headers.
	nav := laravel.test_request_with_headers(app, 'GET', '/ref-page', '', {
		'X-Inertia':         'true'
		'X-Inertia-Version': 'ref-v1'
	}) or { panic(err) }
	assert nav.res.status_code == 200
	assert (nav.res.header.get_custom('X-Inertia') or { '' }) == 'true'
	assert nav.res.body.contains('"component":"Tasks/Index"')
	assert nav.res.body.contains('"total":1')
	// 3. Stale asset version: 409 + location for a client-side reload.
	stale := laravel.test_request_with_headers(app, 'GET', '/ref-page', '', {
		'X-Inertia':         'true'
		'X-Inertia-Version': 'old-v0'
	}) or { panic(err) }
	assert stale.res.status_code == 409
	assert (stale.res.header.get_custom('X-Inertia-Location') or { '' }) == '/ref-page'
	// 4. Partial reload: only requested props for the matching component.
	partial := laravel.test_request_with_headers(app, 'GET', '/ref-page', '', {
		'X-Inertia':                   'true'
		'X-Inertia-Version':           'ref-v1'
		'X-Inertia-Partial-Data':      'total'
		'X-Inertia-Partial-Component': 'Tasks/Index'
	}) or { panic(err) }
	assert partial.res.body.contains('"total":1')
	assert !partial.res.body.contains('do laundry')
	// 5. POST redirect uses 303 (no XHR window escape).
	redir := laravel.test_request_with_headers(app, 'POST', '/ref-submit', '', {
		'X-Inertia': 'true'
	}) or { panic(err) }
	assert redir.res.status_code == 303
	// 6. Validation failure shape.
	bad := laravel.test_request_with_headers(app, 'POST', '/ref-broken', '', {
		'X-Inertia': 'true'
	}) or { panic(err) }
	assert bad.res.status_code == 422
	assert bad.res.body.contains('must be a valid email')
}

// --- App C: headless API flow -------------------------------------------------

fn test_reference_api_flow() {
	mut app := bootstrap.boot()
	mut r := app.mut_router()
	r.post('/ref-things', ref_api_create)
	mut auth := app.make[laravel.Auth]()
	// 1. Protected route without a token: 401.
	anon := laravel.test_request(app, 'GET', '/admin/tasks', '') or { panic(err) }
	assert anon.res.status_code == 200
	assert anon.res.body == 'Unauthorized'
	// 2. Bearer token authenticates (throttled middleware passes).
	token := auth.issue_token('amina')
	authed := laravel.test_request_with_headers(app, 'GET', '/admin/tasks', '', {
		'Authorization': 'Bearer ${token}'
	}) or { panic(err) }
	assert authed.res.status_code == 200
	// 3. Forged token stays out.
	forged := laravel.test_request_with_headers(app, 'GET', '/admin/tasks', '', {
		'Authorization': 'Bearer forged.token.here'
	}) or { panic(err) }
	assert forged.res.body == 'Unauthorized'
	// 4. Valid create: 201 envelope.
	created := laravel.test_request(app, 'POST', '/ref-things', 'buy milk') or {
		panic(err)
	}
	assert created.res.status_code == 201
	assert created.res.body.contains('"title":"buy milk"')
	// 5. Invalid create: 422 structured errors.
	invalid := laravel.test_request(app, 'POST', '/ref-things', '') or { panic(err) }
	assert invalid.res.status_code == 422
	assert invalid.res.body.contains('title')
	// 6. Pagination envelope over real rows.
	mut orm := app.make[laravel.ORM]()
	for title in ['a', 'b', 'c'] {
		orm.exec_raw("INSERT INTO tasks (title, completed, created_at, updated_at) VALUES ('${title}', 0, '', '')") or {
			panic(err)
		}
	}
	tasks := orm.all[models.Task]()
	assert tasks.len >= 3
	paged := laravel.paginate(tasks, 1, 2)
	assert paged.total >= 3
	assert paged.items.len == 2
	assert paged.total_pages() == 2
}

// --- App B2: broadcast channel authorization ---------------------------------

fn test_reference_broadcast_auth() {
	os.setenv('LARAVEL_V_BROADCAST_KEY', 'test-key', true)
	os.setenv('LARAVEL_V_BROADCAST_SECRET', 'test-secret-0123456789', true)
	mut app := bootstrap.boot()
	mut auth := app.make[laravel.Auth]()
	token := auth.issue_token('amina')
	// Missing params: 403.
	missing := laravel.test_request(app, 'POST', '/broadcasting/auth', '') or { panic(err) }
	assert missing.res.status_code == 403
	// Public channel: 403 (subscribe directly, no auth endpoint).
	public := laravel.test_request(app, 'POST', '/broadcasting/auth?socket_id=1.1&channel_name=news', '') or {
		panic(err)
	}
	assert public.res.status_code == 403
	// Private channel, valid token: auth reply.
	ok := laravel.test_request_with_headers(app, 'POST', '/broadcasting/auth?socket_id=1.1&channel_name=private-chat', '', {
		'Authorization': 'Bearer ${token}'
	}) or { panic(err) }
	assert ok.res.status_code == 200
	assert ok.res.body.contains('test-key:')
	// Forged token: 403.
	bad := laravel.test_request_with_headers(app, 'POST', '/broadcasting/auth?socket_id=1.1&channel_name=private-chat', '', {
		'Authorization': 'Bearer forged'
	}) or { panic(err) }
	assert bad.res.status_code == 403
	// Ownership: amina cannot authorize bilal's channel.
	mine := laravel.test_request_with_headers(app, 'POST', '/broadcasting/auth?socket_id=1.1&channel_name=private-user.amina', '', {
		'Authorization': 'Bearer ${token}'
	}) or { panic(err) }
	assert mine.res.status_code == 200
	theirs := laravel.test_request_with_headers(app, 'POST', '/broadcasting/auth?socket_id=1.1&channel_name=private-user.bilal', '', {
		'Authorization': 'Bearer ${token}'
	}) or { panic(err) }
	assert theirs.res.status_code == 403
}

// --- Scheduler wiring (cross-module named task fns) -------------------------

fn test_reference_scheduler_wiring() {
	mut app := commands.boot_app()
	mut sched := laravel.new_scheduler()
	commands.register_schedules(mut sched)
	assert sched.names() == ['auth:prune']
	ran := sched.run_due(mut app, true)
	assert ran == ['auth:prune']
}
