module commands

import os
import time
import laravelv.laravel

pub struct MakeHandlerCommand {}

pub fn (c MakeHandlerCommand) name() string {
	return 'make:handler'
}

pub fn (c MakeHandlerCommand) description() string {
	return 'Create a handler stub in handlers/<name>.'
}

pub fn (c MakeHandlerCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:handler Name')
		return
	}
	name := args[0]
	lower := name.to_lower()
	os.mkdir_all('handlers/${lower}') or {}
	os.write_file('handlers/${lower}/${lower}.v', "module ${lower}\n\nimport veb\nimport laravel\n\npub fn index(mut ctx laravel.Context) veb.Result {\n\treturn ctx.text('${name} index')\n}\n") or {
		panic(err)
	}
	println('created handler ${name}')
}

pub struct MakeModelCommand {}

pub fn (c MakeModelCommand) name() string {
	return 'make:model'
}

pub fn (c MakeModelCommand) description() string {
	return 'Create a model stub in models.'
}

pub fn (c MakeModelCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:model Name')
		return
	}
	name := args[0]
	os.mkdir_all('models') or {}
	os.write_file('models/${name.to_lower()}.v', 'module models\n\npub struct ${name} {\npub mut:\n\tid int\n}\n') or {
		panic(err)
	}
	println('created model ${name}')
}

pub struct MakeSeederCommand {}

pub fn (c MakeSeederCommand) name() string {
	return 'make:seeder'
}

pub fn (c MakeSeederCommand) description() string {
	return 'Create a seeder stub in database/seeders.'
}

pub fn (c MakeSeederCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:seeder Name')
		return
	}
	name := args[0]
	os.mkdir_all('database/seeders') or {}
	stub := 'module seeders\n\nimport laravel\n\n// seed_${name.to_lower()} inserts starter ${name} records.\n'
	os.write_file('database/seeders/${name.to_lower()}_seeder.v', stub) or {
		panic(err)
	}
	println('created seeder ${name}')
}

pub struct MakeControllerCommand {}

pub fn (c MakeControllerCommand) name() string {
	return 'make:controller'
}

pub fn (c MakeControllerCommand) description() string {
	return 'Create a resource handler set in handlers/<name>.'
}

pub fn (c MakeControllerCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:controller Name')
		return
	}
	name := args[0]
	lower := name.to_lower()
	os.mkdir_all('handlers/${lower}') or {}
	stub := "module ${lower}\n\nimport veb\nimport laravel\n\npub fn index(mut ctx laravel.Context) veb.Result {\n\treturn ctx.text('${name} index')\n}\n\npub fn show(mut ctx laravel.Context) veb.Result {\n\tid := ctx.param('id') or { '' }\n\treturn ctx.text('${name} ' + id)\n}\n\npub fn store(mut ctx laravel.Context) veb.Result {\n\treturn ctx.text('${name} stored')\n}\n\npub fn destroy(mut ctx laravel.Context) veb.Result {\n\tid := ctx.param('id') or { '' }\n\treturn ctx.text('${name} ' + id + ' deleted')\n}\n"
	os.write_file('handlers/${lower}/${lower}.v', stub) or { panic(err) }
	println('created controller ${name} (wire it in routes/web.v)')
}

pub struct MakeMigrationCommand {}

pub fn (c MakeMigrationCommand) name() string {
	return 'make:migration'
}

pub fn (c MakeMigrationCommand) description() string {
	return 'Create a tracked up/down SQL migration pair.'
}

pub fn (c MakeMigrationCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:migration Name')
		return
	}
	name := args[0].to_lower().replace(' ', '_')
	stamp := time.now().unix().str()
	os.mkdir_all(mig_dir) or {}
	up := '-- ${name}\n-- write the forward migration here\n'
	down := '-- rollback for ${name}\n-- write the reverse migration here\n'
	os.write_file('${mig_dir}/${stamp}_${name}.sql', up) or { panic(err) }
	os.write_file('${mig_dir}/${stamp}_${name}.down.sql', down) or { panic(err) }
	println('created ${stamp}_${name}.sql')
}

pub struct MakeMiddlewareCommand {}

pub fn (c MakeMiddlewareCommand) name() string {
	return 'make:middleware'
}

pub fn (c MakeMiddlewareCommand) description() string {
	return 'Create a middleware stub in providers/middleware.'
}

pub fn (c MakeMiddlewareCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:middleware Name')
		return
	}
	name := args[0]
	lower := name.to_lower()
	os.mkdir_all('providers/middleware') or {}
	stub := 'module middleware\n\nimport veb\nimport laravel\n\npub fn ${lower}(mut ctx laravel.Context) (bool, veb.Result) {\n\t_ = ctx\n\treturn true, veb.no_result()\n}\n'
	os.write_file('providers/middleware/${lower}.v', stub) or { panic(err) }
	println('created middleware ${name} (list it in providers.middleware_defs)')
}

pub struct MakeRequestCommand {}

pub fn (c MakeRequestCommand) name() string {
	return 'make:request'
}

pub fn (c MakeRequestCommand) description() string {
	return 'Create a Validatable request struct in requests/.'
}

pub fn (c MakeRequestCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:request Name')
		return
	}
	name := args[0]
	os.mkdir_all('requests') or {}
	stub := "module requests\n\n// ${name} is a validated request shape. Fill in fields, then\n// implement `validate() !` with domain invariants.\npub struct ${name} {\npub mut:\n\tname string\n}\n\npub fn (r ${name}) validate() ! {\n\tif r.name == '' {\n\t\treturn error('validation: name is required')\n\t}\n}\n"
	os.write_file('requests/${name.to_lower()}.v', stub) or { panic(err) }
	println('created request ${name}')
}

pub struct MakeJobCommand {}

pub fn (c MakeJobCommand) name() string {
	return 'make:job'
}

pub fn (c MakeJobCommand) description() string {
	return 'Create a queued job stub in jobs/.'
}

pub fn (c MakeJobCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:job Name')
		return
	}
	name := args[0]
	os.mkdir_all('jobs') or {}
	stub := 'module jobs\n\nimport laravel\n\npub struct ${name} {\npub mut:\n\tpayload string\n}\n\npub fn (j ${name}) handle(mut app laravel.Application) {\n\t_ = app\n\t_ = j.payload\n}\n'
	os.write_file('jobs/${name.to_lower()}.v', stub) or { panic(err) }
	println('created job ${name}')
}

pub struct MakeEventCommand {}

pub fn (c MakeEventCommand) name() string {
	return 'make:event'
}

pub fn (c MakeEventCommand) description() string {
	return 'Create a typed event struct in events/.'
}

pub fn (c MakeEventCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:event Name')
		return
	}
	name := args[0]
	os.mkdir_all('events') or {}
	stub := 'module events\n\npub struct ${name} {\npub:\n\tid int\n}\n'
	os.write_file('events/${name.to_lower()}.v', stub) or { panic(err) }
	println('created event ${name}')
}

pub struct MakeListenerCommand {}

pub fn (c MakeListenerCommand) name() string {
	return 'make:listener'
}

pub fn (c MakeListenerCommand) description() string {
	return 'Create an event listener stub in listeners/.'
}

pub fn (c MakeListenerCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: make:listener Name')
		return
	}
	name := args[0]
	os.mkdir_all('listeners') or {}
	stub := 'module listeners\n\nimport laravel\n\npub struct ${name} {}\n\npub fn register_${name.to_lower()}(mut app laravel.Application) {\n\t_ = app\n}\n'
	os.write_file('listeners/${name.to_lower()}.v', stub) or { panic(err) }
	println('created listener ${name} (subscribe it in listeners.register)')
}
