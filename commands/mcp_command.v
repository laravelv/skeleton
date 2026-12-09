module commands

import x.json2
import os
import mcp
import laravelv.laravel
import database.migrations
import database.seeders

pub struct McpCommand {}

pub fn (c McpCommand) name() string {
	return 'mcp'
}

pub fn (c McpCommand) description() string {
	return 'Serve the Laravel V artisan MCP server over stdio.'
}

pub fn (c McpCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	_ = args
	run_mcp()
}

fn run_mcp() {
	mut server := mcp.new_server(mcp.ServerConfig{
		name:         'laravel-v'
		version:      '0.1.0'
		instructions: 'Laravel V artisan MCP server for agents.'
	})

	server.add_tool(mcp.Tool{
		name:        'migrate'
		description: 'Run database migrations.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		mut app := boot_app()
		mut orm := app.make[laravel.ORM]()
		migrations.run_all(mut orm) or { return error(err.msg()) }
		return mcp.ToolResult{ content: mcp.text_content('migrated') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'seed'
		description: 'Seed the database.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		mut app := boot_app()
		mut orm := app.make[laravel.ORM]()
		seeders.run_all(mut orm) or { return error(err.msg()) }
		return mcp.ToolResult{ content: mcp.text_content('seeded') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:         'make_handler'
		description:  'Create a handler stub. Arguments: {"name":"Name"}'
		input_schema: '{"type":"object","properties":{"name":{"type":"string"}},"required":["name"]}'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		args := json2.decode[map[string]string](arguments, json2.DecoderOptions{}) or {
			map[string]string{}
		}
		name := args['name'] or { return error('name is required') }
		lower := name.to_lower()
		os.mkdir_all('handlers/${lower}') or {}
		os.write_file('handlers/${lower}/${lower}.v', "module ${lower}\n\nimport veb\nimport laravel\n\npub fn index(mut ctx laravel.Context) veb.Result {\n\treturn ctx.text('${name} index')\n}\n") or {
			return error(err.msg())
		}
		return mcp.ToolResult{ content: mcp.text_content('created handler ${name}') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:         'make_model'
		description:  'Create a model stub. Arguments: {"name":"Name"}'
		input_schema: '{"type":"object","properties":{"name":{"type":"string"}},"required":["name"]}'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		args := json2.decode[map[string]string](arguments, json2.DecoderOptions{}) or {
			map[string]string{}
		}
		name := args['name'] or { return error('name is required') }
		os.mkdir_all('models') or {}
		os.write_file('models/${name.to_lower()}.v', 'module models\n\npub struct ${name} {\npub mut:\n\tid int\n}\n') or {
			return error(err.msg())
		}
		return mcp.ToolResult{ content: mcp.text_content('created model ${name}') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'queue_work'
		description: 'Process queued jobs.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		mut app := boot_app()
		mut queue := app.make[laravel.Queue]()
		queue.work(mut app)
		return mcp.ToolResult{ content: mcp.text_content('queue processed') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'route_list'
		description: 'List registered routes.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		app := boot_app()
		mut out := ''
		for route in app.mut_router().routes() {
			out += '${route.method} ${route.path}\n'
		}
		return mcp.ToolResult{ content: mcp.text_content(out) }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'app_info'
		description: 'Show application info.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		return mcp.ToolResult{ content: mcp.text_content('Laravel V 0.6.0') }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'model_list'
		description: 'List model files.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		files := os.ls('models') or { []string{} }
		return mcp.ToolResult{ content: mcp.text_content(files.join('\n')) }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'controller_list'
		description: 'List handler modules.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		files := os.ls('handlers') or { []string{} }
		return mcp.ToolResult{ content: mcp.text_content(files.join('\n')) }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'view_list'
		description: 'List view files.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		files := os.ls('resources/views') or { []string{} }
		return mcp.ToolResult{ content: mcp.text_content(files.join('\n')) }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'workflow_list'
		description: 'List workflow files.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		files := os.ls('storage/workflows') or { []string{} }
		return mcp.ToolResult{ content: mcp.text_content(files.join('\n')) }
	}) or { panic(err) }

	server.add_tool(mcp.Tool{
		name:        'queue_status'
		description: 'Show queue status.'
	}, fn (ctx mcp.Context, arguments string) !mcp.ToolResult {
		app := boot_app()
		q := app.make[laravel.Queue]()
		return mcp.ToolResult{ content: mcp.text_content('jobs: ${q.jobs.len}') }
	}) or { panic(err) }

	server.serve_stdio() or { panic(err) }
}
