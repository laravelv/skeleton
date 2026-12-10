module services

import laravelv.laravel
import models

// Services is the application's typed service layer, mirroring Laravel Go's
// `services.Services`: plain structs built once at startup, read from the
// request context — never globals, never string-keyed lookups. Add app
// services as fields here and construct them in `new()`; handlers reach them
// through `services.from(ctx)`.
pub struct Services {
pub:
	stats StatsService
}

pub fn new(app &laravel.Application) Services {
	return Services{
		stats: StatsService{ app: app }
	}
}

// from reads the application services for a request. The context carries
// the application explicitly, so this is a typed projection — not a lookup.
pub fn from(ctx &laravel.Context) Services {
	return new(ctx.app)
}

// StatsService is an application service: a plain struct built in one place
// and used directly — no container magic. Build it with `services.new(app)`,
// mirroring Laravel Go's `services.New` / `services.From`.
pub struct StatsService {
	app &laravel.Application
}

// task_count returns the number of tasks.
pub fn (s StatsService) task_count() int {
	return s.app.make[laravel.ORM]().all[models.Task]().len
}

// post_count returns the number of posts (via count: see ORM docs on why
// the second model avoids generic `all[T]` on stock 0.5.3).
pub fn (s StatsService) post_count() int {
	return s.app.make[laravel.ORM]().count('posts')
}
