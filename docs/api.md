# API Reference

Every public symbol in module `laravel`, plus the example application surface. For guides, start with [Architecture](architecture.md); this page is the lookup table.

## Application & Container

```v
app := laravel.new_application() &Application
app.bind[T](service T)            // composition roots only (providers, boot, commands, tests)
app.make[T]() &T                  // shared heap ref; panics when unbound
app.has[T]() bool
mut r := app.mut_router() &Router
mut app.register_provider(p ServiceProvider)
mut app.boot()                    // calls boot() on providers in order
```

Application code never calls `make` directly: handlers and middleware use
typed accessors — `ctx.orm()`, `ctx.cache()`, `ctx.validator()`,
`ctx.events()`, `ctx.queue()`, `ctx.auth()`, `ctx.config()`, `ctx.router()` —
and app services via `services.from(ctx)`.

## Options & Run (Laravel Go entry point)

```v
pub struct Options {
pub mut:
    providers []ServiceProvider
    commands  []ConsoleCommand
}
mut app := bootstrap.boot()              // base_app + route files + register_core
laravel.run(app, bootstrap.options())      // console dispatch or serve $PORT/8080
laravel.base_app(opts Options) &Application
laravel.register_core(mut app, health string)
laravel.health_check(mut ctx)      // '/up' handler
laravel.not_found_handler          // declarative fallback
laravel.default_config() Config
```

Route files are plain functions called directly — never stored as values
(stock 0.5.3 miscompiles stored cross-module `fn (mut &Router, ...)`):

```v
pub fn web(mut r &laravel.Router, cfg &laravel.Config) {
    r.get('/', welcome.show)
}
```

```v
pub interface ServiceProvider {
    register(mut app Application)
    boot(mut app Application)
}
```

## Facades

All take `&Application` — no globals:

```v
laravel.app_router(app) &Router
laravel.app_orm(app) &ORM
laravel.app_cache(app) &Cache
laravel.app_validator(app) &Validator
laravel.app_events(app) &Events
laravel.app_queue(app) &Queue
laravel.app_auth(app) &Auth
```

## Router

```v
pub type HandlerFn    = fn (mut Context) veb.Result
pub type MiddlewareFn = fn (mut Context) (bool, veb.Result)
pub type RouteSet     = fn (mut r &Router, cfg &Config)

pub struct Route {
pub:
    method     string
    path       string
    middleware []string
}

mut r := app.mut_router() &Router     // bootstrap builds it; route files receive it
r.register_middleware(name string, mw MiddlewareFn)
r.use(names []string)                              // global middleware for later routes
r.get(path, handler) / r.post / r.put / r.patch / r.delete
r.get_named(path, handler, name)                   // + put/post/patch/delete_named
r.url_for(name string, params map[string]string) string
r.add(method, path, handler, middleware []string)
r.add_with(method, full_path, handler, middleware []string)
r.group(prefix string, cb fn (mut RouterGroup))
r.resource(path, index, show, store, update, destroy HandlerFn)  // CRUD set, no names
r.fallback(handler HandlerFn)          // unmatched requests (default: 404)
r.dispatch(mut ctx Context) veb.Result
r.routes() []Route
laravel.not_found_handler              // declarative fallback: r.fallback(laravel.not_found_handler)
```

`RouterGroup`: `get / post / put / patch / delete`, `middleware(name)`, nested `group()`.

```v
pub struct Context {
    veb.Context
pub mut:
    app    &Application
    user   string
    params map[string]string
}
ctx.param(name string) string
laravel.new_app(app &Application) App  // veb wrapper; catch-all → dispatch
```

## ORM & Database

```v
mut orm := laravel.new_orm(path string)! ORM  // ':memory:' or file path
orm.exec_raw(sql string)!
orm.create_table[T]()!
orm.save[T](item T)!
orm.all[T]() []T
orm.find[T](id int)! T                        // error 'orm: record not found'

mut db := laravel.new_database() Database
mut db.add(name string, orm ORM)
db.connection(name string)? ORM
db.has(name string) bool
```

Models use `table` + `primary; sql: serial` tags — see [Database](database.md).

## Migrations

```v
laravel.run_migrations(mut orm ORM, dir string)!
laravel.run_rollback(mut orm ORM, dir string)!  // *.down.sql, reverse order
laravel.run_seeds(mut orm ORM, dir string)!     // same runner, seeds dir

// Tracked (schema_migrations, pending-only, per-file transactions):
laravel.ensure_migrations_table(mut orm)!
laravel.run_migrations_tracked(mut orm, dir)! []string   // newly applied
laravel.migration_status(mut orm, dir) []MigrationStatus
laravel.latest_migration_batch(mut orm) int
laravel.migrate_rollback_batch(mut orm, dir, batch)! []string
laravel.run_migrations_locked(mut orm, dir, lock_path)! []string  // file-locked
laravel.acquire_file_lock(path)! FileLock / lock.release() / laravel.with_file_lock(path, work)!
mut orm.transaction(work fn (mut ORM) !)!        // nested savepoints
mut orm.begin()! / mut orm.commit()! / mut orm.rollback()!
```

## Validation

```v
v := laravel.new_validator() Validator
v.validate(data map[string]string, rules map[string]string)! map[string]string
// rules: required | min:n | max:n | email | numeric | in:a,b,c
```

## Cache

```v
mut c := laravel.new_cache() Cache
mut c.put(key, value string, seconds int)  // seconds <= 0 → no expiry
c.get[T](key)? T                           // string | int | bool | f64
c.has(key string) bool
mut c.forget(key string)
mut c.flush()
c.keys() []string
```

## Events

```v
mut e := laravel.new_events() Events
mut e.listen[T](handler fn (&Application, T))
e.dispatch[T](app &Application, event T)
```

## Queues

```v
pub interface Job { handle(mut app Application) }

mut q := laravel.new_queue() Queue
mut q.push(job Job)
mut q.work(mut app Application)  // runs all jobs, then clears

rq := laravel.new_redis_queue() RedisQueue  // host, port, connect()!, is_connected()
sq := laravel.new_sqs_queue() SQSQueue      // EXPLICITLY UNSUPPORTED: is_supported() == false

// Durable Redis queue (at-least-once, Lua atomic claim, heartbeats, reclaim):
mut rjq := laravel.new_redis_job_queue(host, port, registry) RedisJobQueue
rjq.connect()!
id := rjq.dispatch(queue, name, payload, delay_secs, max_attempts)!
job := rjq.reserve(queue, timeout_secs)?   // none on timeout
rjq.ack(queue, job)! / rjq.fail(queue, job, err)!
rjq.work_once(queue, mut app, timeout)! bool
rjq.reclaim(queue, stuck_secs) int / rjq.dead_count(queue) int
```

## Auth, Sessions & Gates

```v
a := laravel.new_auth() Auth
a.issue_token(user string) string
a.verify_token(token string)? string
a.check_token(token string) bool
a.user_from_token(token string)? string
a.issue_refresh_token(user string) string   // 'refresh.' + token
a.verify_refresh_token(token string)? string
a.refresh(refresh_token string)? string
a.hash_password(password string)! string    // bcrypt
a.check_password(password, hash string) bool
a.login(mut session Session, user string)
a.logout(mut session Session)
a.user(session Session)? string

mut s := laravel.new_session() Session
mut s.put(key, value string)
s.get(key string)? string
mut s.forget(key string)
s.has(key string) bool
s.all() map[string]string
mut s.flush()
mut s.sid_of() string / mut s.rotate_sid()   // fixation protection

// Server-side session stores (memory/file/DB/Redis share value semantics):
mut mem := laravel.new_memory_session_store() MemorySessionStore
file := laravel.new_file_session_store(dir) FileSessionStore
mut dbs := laravel.new_db_session_store(mut orm)! DbSessionStore
mut rds := laravel.new_redis_session_store(host, port) RedisSessionStore
store.read(sid)? Session / store.write(sid, session, ttl)! / store.destroy(sid)! / store.gc() int
mut mgr := laravel.new_session_manager(store, codec, ttl) SessionManager
mgr.start(cookie_value) Session / mgr.save(mut session)! string / mgr.regenerate(mut session)! / mgr.destroy(mut session)!
laravel.flash(mut s, key, value) / laravel.age_flash(mut s) / laravel.get_flash(s, key)? string
laravel.flash_input(mut s, data) / laravel.old_input(s, key, default) string
laravel.field_error(errors, field)? string / laravel.error_list_html(errors) string
laravel.form_open(mut session, action, method) string  // CSRF + _method included

mut g := laravel.new_gate() Gate
mut g.define(name string, policy fn (&Application, string) bool)
mut g.policy(name string, cb fn (&Application, string) bool)  // alias
g.allows(app &Application, name, user string) bool
g.deny(app &Application, name, user string) bool
g.authorize(app &Application, name, user string)!              // error when denied
```

## Views & Assets

```v
v := laravel.new_view() View
v.render(name string, data map[string]string) string  // resources/views/<name>, escaped
v.render_raw(name, data) string                       // trusted HTML only
v.render_partial(name, data) string
v.render_each(name, rows []map[string]string) string  // loops
v.render_conditional(name, data) string               // {{#if key}}...{{/if}}
v.render_layout(layout, body_html, data) string       // {{content}} slot is raw
laravel.escape_html(s string) string
laravel.store_upload(mut fs, filename, data, max_bytes)! string   // jailed, sized
laravel.store_upload_s3(mut s3, filename, data, max_bytes)! string

laravel.asset(path string) string
laravel.mix(manifest_path, asset string) string
laravel.vite_asset(entry string) string
laravel.vite_scripts(entry string) string
laravel.vite_hot() string
laravel.vite_dev(entry string) string
```

## Inertia

```v
pub struct InertiaPage {
pub:
    component string
    props     map[string]json2.Any  // arbitrary JSON values
    url       string
    version   string
}
laravel.inertia_page(component string, props map[string]json2.Any, url string) InertiaPage
page.with_version(version string) InertiaPage   // pin asset version
laravel.inertia_render(mut ctx Context, page InertiaPage) veb.Result
laravel.inertia_redirect(mut ctx Context, url string) veb.Result      // 303 for state-changing methods
laravel.inertia_location(mut ctx Context, url string) veb.Result      // 409 + X-Inertia-Location (external)
laravel.inertia_unprocessable(mut ctx Context, errors map[string]string) veb.Result  // 422
laravel.inertia_response(mut ctx Context, component string, props map[string]string, url string) veb.Result  // legacy shorthand
mut shared := laravel.new_inertia_shared() InertiaShared
shared.share(key string, value json2.Any)
page := shared.merge(page) InertiaPage           // shared + page props (page wins)
page.with_flash(session) InertiaPage            // merges staged flash as `flash`
page.with_deferred(groups map[string][]string) InertiaPage
page.with_merge(keys []string) InertiaPage
laravel.is_inertia_request(ctx) bool / laravel.inertia_partial(ctx)? InertiaPartial
```

## Workflows

```v
mut w := laravel.new_workflow(id string) Workflow  // unsafe ids → 'invalid'
mut w.set(key, value string)         // stages in memory
w.get(key string)? string
w.has(key string) bool
w.keys() []string
w.revision int                       // persisted revision (CAS)
mut w.delete(key string)             // stages removal
w.exists() bool
mut w.reset()                        // clears staged state
mut w.save() !                       // atomic persist, bumps revision
mut w.set_saved(key, value string) ! // set + save
mut w.save_if_revision(n int) !      // CAS: refuses on conflict
mut w.load() !                       // reload or error
w.history() []string                 // revision trail
```

## OpenAPI

```v
laravel.openapi_json(title string, routes []Route) string
```

## WebSockets & Broadcasting

```v
mut ws := laravel.new_websocket_server(port int, route string) WebSocketServer
mut ws.on_connect(cb fn (mut websocket.ServerClient)! bool)!
ws.on_message(cb fn (mut websocket.Client, &websocket.Message)!)
ws.on_close(cb fn (mut websocket.Client, int, string)!)
mut ws.set_ping_interval(seconds int)
ws.get_ping_interval() int
mut ws.listen()!

// Channel authorization (Pusher-protocol subset):
laravel.channel_kind_of(name string) ChannelKind        // public/private/presence
cfg := laravel.BroadcastConfig{app_key, app_secret}    // or broadcast_config_from_env()
cfg.sign(socket_id, channel) string                    // "key:sig"
cfg.verify(socket_id, channel, reply) bool             // constant-time
laravel.authorize_channel(cfg, req ChannelAuthRequest)? string        // none = public/deny
laravel.authorize_private_token(cfg, req, bearer, auth &Auth)? string // + ownership
mut ch := laravel.new_presence_channel(name) PresenceChannel
ch.join(member) / ch.leave(user_id) / ch.count() / ch.member_ids()

// Multi-process fan-out over Redis:
mut b := laravel.new_redis_broadcaster(host, port) RedisBroadcaster
b.connect()! / b.is_connected()
b.publish(BroadcastEvent{channel, event, data})! i64   // subscriber count
ev.to_json() string / laravel.broadcast_event_from_json(raw)? BroadcastEvent
```

## Testing

```v
laravel.test_request(app &Application, method, url, data string)!&Context
laravel.test_request_with_headers(app &Application, method, url, data string, headers map[string]string)!&Context
laravel.assert_status(ctx &Context, expected int)
laravel.assert_see(ctx &Context, substr string)
laravel.assert_json_field(body, field, expected string)
laravel.mock_service[T](mut app Application, service T)
laravel.new_snapshot(dir string) Snapshot
snap.assert_match(name, body string)!
```

## Config & Modules

```v
mut c := laravel.new_config() Config
mut c.set(key, value string)
c.get(key, default_ string) string
c.has(key string) bool
c.all() map[string]string
mut c.load(entries map[string]string)
c.save_cache(path string)!
mut c.load_cache(path string)!
laravel.module_manifests() []ModuleManifest

mut app.remember[T](factory fn (mut Application) T) T
mut app.forget[T]()
mut app.rebind[T](service T)
mut console := laravel.new_console() Console
console.register(cmd ConsoleCommand)
console.has(name string) bool
console.names() []string
mut console.run(mut app, name string, args []string)!
```

## Route Caching

```v
r.to_table() []string
r.save_cache(path string)!int
mut r.load_cache(path string)!int
r.rehydrate(handlers map[string]HandlerFn) int
laravel.route_cache_key(method, path string) string
```

## Validation Extras

```v
// extra built-ins: boolean | url | same:f | different:f | confirmed | regex:pat | nullable
mut reg := laravel.new_rule_registry() RuleRegistry
mut reg.register(name string, rule CustomRule)
reg.validate(data, rules, custom map[string]string)!map[string]string
laravel.flatten_nested(data map[string]map[string]string) map[string]string
v.validate_nested(data, rules)!map[string]string
```

## Cache Stores

```v
mut fc := laravel.new_file_cache(dir string) FileCache
fc.put(key, value string, seconds int)!
fc.get(key string)?string
mut tagged := laravel.new_tagged_cache(mut inner Cache, tag string) TaggedCache
mut lck := laravel.new_cache_lock(mut inner Cache, key string, seconds int) CacheLock
lck.acquire(owner string) bool
lck.release(owner string) bool
```

## Events Bus

```v
mut bus := laravel.new_string_bus() StringBus
bus.listen(name string, handler fn (&Application, string, string))
bus.listen_wildcard(pattern string, handler fn (&Application, string, string))
bus.dispatch(app &Application, name, payload string)
bus.bridge_to_queue(mut queue Queue, name, payload string)
```

## Queue Jobs

```v
mut store := laravel.new_failed_job_store() FailedJobStore
store.record(job_name, err string)
mut batch := laravel.new_job_batch(name string) JobBatch
batch.add(job Job) / batch.dispatch(mut queue) / batch.work_all(mut app)
mut chain := laravel.new_job_chain() JobChain
chain.then(job Job) JobChain / chain.dispatch(mut queue) / chain.run(mut app)
mut limiter := laravel.new_rate_limiter(mut cache Cache) RateLimiter
limiter.hit(key string, max int, window int) bool
```

## Auth Extras

```v
mut pr := laravel.new_password_resets(ttl int) PasswordResets
pr.issue(user string) string / pr.verify(token)?string / pr.consume(token)?string
mut ev := laravel.new_email_verifier(ttl int) EmailVerifier
mut rm := laravel.new_remember_me() RememberMe
```

## ORM Extras

```v
mut s := laravel.new_schema(table string) Schema
s.increments(name) / s.string(name) / s.boolean(name) / s.timestamps() / s.soft_deletes()
s.to_sql() string / s.create(mut orm)!
laravel.paginate[T](items []T, page, per_page int) Paginator[T]
laravel.filter_items[T](items []T, pred fn (T) bool) []T
mut hooks := laravel.new_model_hooks() ModelHooks
hooks.on(table string, event ModelEvent, handler fn (&Application, string))
mut f := laravel.new_factory(table string) Factory
```

## Mail / Filesystem / Notifications / Scheduler

```v
mut mailer := laravel.new_mailer_service(driver MailDriver) MailerService
laravel.new_log_mailer(path string) LogMailer
laravel.new_smtp_mailer(config SmtpConfig) SmtpMailer         // real SMTP; no fallback
laravel.new_mail_fake() MailFake                             // test recorder
mut fs := laravel.new_filesystem(root string) Filesystem
fs.put/get/exists/delete/size(name string)
mut s3 := laravel.new_s3_filesystem(config S3Config) &S3Filesystem  // real SigV4 client
s3.put/put_large/get/exists/size/delete/list/presigned_url(name string)
mut db := laravel.new_database_channel() DatabaseChannel     // single-process fan-out
mut store := laravel.new_db_notification_store(mut orm)! DbNotificationStore  // persistent
mut notifier := laravel.new_notifier(mut mail MailerService, mut db DatabaseChannel, mut bus StringBus)
notifier.send(mut app, user string, notif Notification)!
mut sched := laravel.new_scheduler() Scheduler
sched.call/every_minute/hourly/daily(name string, task fn (mut Application))
sched.run_due(mut app, force bool) []string
```

## Example Application

| Symbol | Description |
| ------ | ----------- |
| `bootstrap.boot() &Application` | Build app via `laravel.build_app(options())` |
| `bootstrap.migrate()` | Create `tasks` + `posts` tables + print `migrated` |
| `bootstrap.seed()` | Insert sample task/post + print `seeded` |
| `routes.web(mut r, cfg)` | `/`, named `/tasks` set, `/admin/*` group, declarative fallback |
| `task.index / task.store` | List as JSON / validate + save |
| `models.Task{ id, title, completed, user_id }` | `@[table: 'tasks']`, `is_pending()` helper |

Next: [Introduction](index.md) · [Testing](testing.md) · [Artisan CLI](artisan.md)
