module main

import laravelv.laravel
import bootstrap

// Application entry point, mirroring Laravel Go's `main.go`:
//
// ```go
// func main() {
//     laravel.Run(bootstrap.Options())
// }
// ```
//
// V 0.5.3 cannot store cross-module route functions as values, so the boot
// is spelled in two explicit steps instead of one nested call: `boot`
// composes providers, config, route files (direct calls), and core routes;
// `run` dispatches the console command or serves HTTP.
fn main() {
	mut app := bootstrap.boot()
	laravel.run(app, bootstrap.options())
}
