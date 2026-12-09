module broadcast

import laravelv.laravel
import os
import veb

// auth answers `/broadcasting/auth` with Pusher-protocol semantics.
// It validates `socket_id` + `channel_name` (query or form), verifies the
// Bearer token, enforces `private-user.<id>` ownership, and returns
// `{"auth": "<key>:<sig>"}` — or a real 403 for every failure mode.
// Public channels need no auth (subscribe directly); missing broadcast
// secrets deny all private/presence subscriptions (fail closed).
pub fn auth(mut ctx laravel.Context) veb.Result {
	socket_id := ctx.query['socket_id'] or { ctx.form['socket_id'] or { '' } }
	channel := ctx.query['channel_name'] or { ctx.form['channel_name'] or { '' } }
	if socket_id == '' || channel == '' {
		ctx.res.set_status(.forbidden)
		return ctx.text('Forbidden')
	}
	if laravel.channel_kind_of(channel) == .public {
		ctx.res.set_status(.forbidden)
		return ctx.text('Forbidden')
	}
	mut token := ctx.get_custom_header('Authorization') or { '' }
	if token.starts_with('Bearer ') {
		token = token.all_after('Bearer ')
	}
	cfg := laravel.BroadcastConfig{
		app_key:    os.getenv('LARAVEL_V_BROADCAST_KEY')
		app_secret: os.getenv('LARAVEL_V_BROADCAST_SECRET')
	}
	auth := ctx.auth()
	reply := laravel.authorize_private_token(cfg, laravel.ChannelAuthRequest{socket_id, channel}, token,
		auth) or {
		ctx.res.set_status(.forbidden)
		return ctx.text('Forbidden')
	}
	return ctx.json({
		'auth': reply
	})
}
