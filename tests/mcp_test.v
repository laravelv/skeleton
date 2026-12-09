module main

import mcp
import laravelv.laravel
import bootstrap

fn test_mcp_server_registers_tools() {
	mut server := mcp.new_server(mcp.ServerConfig{
		name:    'laravel-v'
		version: '0.1.0'
	})
	server.add_tool(mcp.Tool{ name: 'ping', description: 'ping' }, fn (ctx mcp.Context, args string) !mcp.ToolResult {
		return mcp.ToolResult{ content: mcp.text_content('pong') }
	}) or { panic(err) }
}
