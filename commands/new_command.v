module commands

import os
import laravelv.laravel

pub struct NewCommand {}

pub fn (c NewCommand) name() string {
	return 'new'
}

pub fn (c NewCommand) description() string {
	return 'Scaffold a new Laravel V project from the current directory.'
}

pub fn (c NewCommand) handle(mut app laravel.Application, args []string) {
	_ = app
	if args.len < 1 {
		println('usage: new Name')
		return
	}
	new_project(args[0]) or { panic(err) }
}

fn new_project(name string) ! {
	if name.contains('..') || name.contains('/') || name.contains('\\') {
		return error('invalid project name')
	}
	entries := os.ls('.') or { return err }
	os.mkdir_all(name) or { return err }
	for entry in entries {
		if entry == name || entry in ['.git', '.v-cache', '.vmodules', 'site', 'storage', 'resources'] {
			continue
		}
		if entry.ends_with('.exe') || entry.ends_with('.manifest') {
			continue
		}
		src := './${entry}'
		dst := '${name}/${entry}'
		if os.is_dir(src) {
			copy_tree(src, dst) or { return err }
		} else {
			os.cp(src, dst, os.CopyParams{}) or { return err }
		}
	}
	vmod := os.read_file('${name}/v.mod') or { '' }
	os.write_file('${name}/v.mod', vmod.replace("name: 'laravel_v'", "name: '${name}'")) or {
		return err
	}
	println('created project ${name}')
	println('next: cd ${name} && v test tests/ && v run .')
}

fn copy_tree(src string, dst string) ! {
	entries := os.ls(src) or { return err }
	os.mkdir_all(dst) or { return err }
	for entry in entries {
		if entry in ['.git', '.v-cache', '.vmodules', 'site', 'storage', 'resources'] {
			continue
		}
		if entry.ends_with('.exe') || entry.ends_with('.manifest') {
			continue
		}
		s := '${src}/${entry}'
		d := '${dst}/${entry}'
		if os.is_dir(s) {
			copy_tree(s, d) or { return err }
		} else {
			os.cp(s, d, os.CopyParams{}) or { return err }
		}
	}
}
