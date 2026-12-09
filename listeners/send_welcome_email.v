module listeners

import laravelv.laravel
import events

// SendWelcomeEmail records a welcome delivery when a user registers.
// The welcome job (jobs.SendWelcomeEmail) performs the same write from the
// queue; both paths are idempotent so double delivery is harmless.
pub struct SendWelcomeEmail {}

pub fn register(mut app laravel.Application) {
	mut evts := app.make[laravel.Events]()
	evts.listen[events.UserRegistered](on_user_registered)
}

fn on_user_registered(app &laravel.Application, ev events.UserRegistered) {
	mut cache := app.make[laravel.Cache]()
	cache.put('welcome:' + ev.email, 'sent', 3600)
}
