# Authentication

Laravel V keeps auth explicit: HMAC-signed expiring tokens for stateless APIs, bcrypt for passwords, and signed-cookie sessions for stateful login. No globals, no hidden guards.

## Tokens

`Auth.issue_token()` creates a versioned `v1.<user>.<exp>.<nonce>.<sig>` token where `sig = HMAC-SHA256(secret, ...)`. Verification is constant-time, enforces expiry (default 1h), and fails closed without a secret.

```v
auth := laravel.new_app_auth() // env secret in prod, random per-process in dev
// or: auth := app.make[laravel.Auth]()

token := auth.issue_token('amina')

user := auth.verify_token(token) or {
    // bad shape, forged signature, expired, wrong issuer/audience, no secret
    return ctx.text('Unauthorized')
}
// user == 'amina'

auth.check_token(token)      // bool shortcut
auth.user_from_token(token)  // ?string alias for verify_token
```

Configure with `new_auth_with_secret(secret, issuer, audience, ttl)` (one persistent secret per production deployment) and rotate with `auth.rotate_secret(new)` — the previous secret verifies during the rotation window. The pre-0.6 unsigned format is rejected.

### Refresh Tokens

Opaque single-use tokens (`lr_...`, digest-stored, 30-day TTL). `refresh()` consumes the presented token and returns a fresh access token — replays fail:

```v
mut auth := app.make[laravel.Auth]()
refresh_token := auth.issue_refresh_token('amina')
user := auth.verify_refresh_token(refresh_token) or { '' } // no consume
fresh := auth.refresh(refresh_token) or { '' }             // consumes
auth.revoke_refresh_token(refresh_token)                   // single revoke
auth.revoke_user_tokens('amina')                           // revoke all
```

### Middleware Pattern

The default `auth` middleware accepts a raw token or `Bearer <token>`,
throttled at 600 authenticated attempts per minute per IP (single-process
`Cache`; back multi-instance login flows with Redis — see
[Cache](cache.md)):

```v
mut token := ctx.get_custom_header('Authorization') or { '' }
if token.starts_with('Bearer ') {
    token = token.all_after('Bearer ')
}
user := auth.verify_token(token) or {
    return false, ctx.text('Unauthorized')
}
ctx.user = user
```

Then handlers read `ctx.user`.

## Password Hashing

Bcrypt via `hash_password` / `check_password`:

```v
hash := auth.hash_password('secret') or { panic(err) }
ok := auth.check_password('secret', hash) // true
```

## Session Login

For stateful flows, sessions travel in signed cookies (`SessionCodec`: HMAC, expiry, fixation rotation) and `Auth` tracks login markers on the `Session` value:

```v
mut session := laravel.new_session()
auth.login(mut session, 'amina')      // sets user + auth=true
codec := laravel.new_session_codec(os.getenv('LARAVEL_V_AUTH_SECRET'), 7200)
cookie := codec.issue(mut session)    // fresh sid (fixation protection)
ctx.set_cookie(laravel.session_cookie(cookie, true))
// ...next request:
restored := codec.restore(presented_cookie) or { return login_page() }
user := auth.user(restored) or { 'guest' } // none unless auth == 'true'
auth.logout(mut restored)             // clears both keys
```

## Choosing a Strategy

| Need | Use |
| ---- | --- |
| Mobile / SPA API | Access + refresh tokens |
| Server-rendered app | Session login |
| Passwords | Always `hash_password` / `check_password`, never plaintext |

Next: [Authorization](authorization.md) · [Sessions](sessions.md) · [Middleware](middleware.md)
