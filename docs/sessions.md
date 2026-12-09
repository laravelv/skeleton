# Sessions

Explicit string-keyed session values, typically paired with [Authentication](authentication.md) login state. Values travel in signed cookies via `SessionCodec` (HMAC, expiry, fixation rotation) — the in-memory value itself never leaves the process except through the codec.

## Basic Usage

```v
mut session := laravel.new_session()
session.put('user', 'amina')
session.put('auth', 'true')

user := session.get('user') or { 'guest' }
if session.has('auth') {
    // ...
}
all := session.all() // map[string]string clone
session.forget('auth')
session.flush()      // clear everything
```

## Transport

```v
codec := laravel.new_session_codec(os.getenv('LARAVEL_V_AUTH_SECRET'), 7200)
cookie_value := codec.issue(mut session) // fresh sid per issue
ctx.set_cookie(laravel.session_cookie(cookie_value, true))
mut restored := codec.restore(presented) or { return login_page() }
session := restored
```

## API

| Method | Description |
| ------ | ----------- |
| `put(key, value string)` | Store a value |
| `get(key) ?string` | `none` when missing |
| `has(key) bool` | Existence check |
| `all() map[string]string` | Clone of all values |
| `forget(key)` | Remove one key |
| `flush()` | Remove all keys |
| `sid_of() string` / `rotate_sid()` | Session id + fixation rotation |
| `SessionCodec.issue/reissue/restore` | Signed cookie transport |

## With Auth

`Auth` encodes login as two session keys (`user` + `auth == 'true'`):

```v
auth := laravel.new_auth()
auth.login(mut session, 'amina')
user := auth.user(session) or { 'guest' }
auth.logout(mut session)
```

See [Authentication](authentication.md) for token-based (stateless) auth.

Next: [Authentication](authentication.md) · [Cache](cache.md)
