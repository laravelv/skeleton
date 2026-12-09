module main

import laravelv.laravel
import veb

// Deterministic router fuzz: every registered exact route must dispatch to
// itself, and unknown paths must 404. No randomness — exhaustive over a
// generated matrix of prefixes and segments.
fn test_router_fuzz_exact_matrix() {
	app := laravel.new_application()
	mut r := app.mut_router()
	mut expected := []string{}
	for i in 0 .. 50 {
		path := '/fuzz/${i}/item'
		expected << path
		r.get(path, fn (mut ctx laravel.Context) veb.Result {
			return ctx.text('ok')
		})
	}
	for path in expected {
		ctx := laravel.test_request(app, 'GET', path, '') or { panic(err) }
		laravel.assert_status(ctx, 200)
		laravel.assert_see(ctx, 'ok')
	}
	for i in 50 .. 60 {
		ctx := laravel.test_request(app, 'GET', '/fuzz/${i}/missing', '') or {
			panic(err)
		}
		laravel.assert_status(ctx, 404)
	}
}

// Deterministic param fuzz: params must round-trip, wildcards must capture
// tails, and method mismatches must not cross-match.
fn test_router_fuzz_params() {
	app := laravel.new_application()
	mut r := app.mut_router()
	r.get('/u/:id', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text('id=' + (ctx.param('id') or { '' }))
	})
	r.get('/f/:path...', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text('tail=' + (ctx.param('path') or { '' }))
	})
	r.post('/u/:id', fn (mut ctx laravel.Context) veb.Result {
		return ctx.text('posted')
	})
	for id in ['1', 'abc', 'a-b_c', '999999'] {
		ctx := laravel.test_request(app, 'GET', '/u/${id}', '') or { panic(err) }
		laravel.assert_see(ctx, 'id=${id}')
	}
	ctx := laravel.test_request(app, 'GET', '/f/a/b/c', '') or { panic(err) }
	laravel.assert_see(ctx, 'tail=a/b/c')
	posted := laravel.test_request(app, 'POST', '/u/7', '') or { panic(err) }
	laravel.assert_see(posted, 'posted')
}
