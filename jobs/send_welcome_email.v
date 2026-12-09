module jobs

import laravelv.laravel

// SendWelcomeEmail is a queued job, mirroring Laravel Go's plain-struct
// jobs with a `handle` method. Dependencies travel on the struct, set
// explicitly at dispatch — never resolved inside the job:
//
// ```v
// mut q := ctx.queue()
// q.push(jobs.SendWelcomeEmail{ email: 'a@x.io', cache: ctx.cache() })
// ```
pub struct SendWelcomeEmail {
pub:
	email string
pub mut:
	cache &laravel.Cache = unsafe { nil }
}

pub fn (j SendWelcomeEmail) handle(mut app laravel.Application) {
	_ = app
	if j.cache == unsafe { nil } {
		panic('jobs: SendWelcomeEmail.cache not set — pass ctx.cache() at dispatch')
	}
	j.cache.put('welcome:' + j.email, 'sent', 3600)
}
