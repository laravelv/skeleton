// Scaffold a new Laravel V project (replaces install.sh + install.ps1).
//
// Usage: v run installer.vsh <name>   (run from a clone of laravelv/laravel,
//          or download this file first — requires V, see https://vlang.io)
//   LARAVEL_REPO env overrides the source repo (default below) — handy for
//   testing the installer without touching GitHub.
import os

const repo_url = 'https://github.com/laravelv/skeleton.git'
const framework_repo = 'https://github.com/laravelv/laravel.git'

fn main() {
	if os.args.len < 2 || os.args[1] == '' {
		eprintln('usage: v run installer.vsh <name>')
		exit(1)
	}
	name := os.args[1]
	if name.contains('..') || name.contains('/') || name.contains('\\') {
		eprintln("invalid project name '${name}'")
		exit(1)
	}
	if os.exists(name) {
		eprintln("destination '${name}' already exists")
		exit(1)
	}
	if os.exec(['git', '--version']).exit_code != 0 {
		eprintln('git is required to create a new Laravel V project.')
		exit(1)
	}
	repo := os.getenv_opt('LARAVEL_REPO') or { repo_url }
	if os.exec(['git', 'clone', '--depth', '1', repo, name]).exit_code != 0 {
		eprintln('clone failed')
		exit(1)
	}
	// Strip VCS, build output and runtime state — a fresh project starts clean.
	for entry in ['.git', '.v-cache', '.vmodules', 'site', 'storage', 'resources'] {
		os.rmdir_all('${name}/${entry}') or {}
	}
	entries := os.ls(name) or { []string{} }
	for entry in entries {
		if entry.ends_with('.exe') || entry.ends_with('.manifest') {
			os.rm('${name}/${entry}') or {}
		}
	}
	vmod := os.read_file('${name}/v.mod') or { '' }
	os.write_file('${name}/v.mod', vmod.replace("name: 'laravel_v'", "name: '${name}'")) or {
		panic(err)
	}
	// The app imports `laravelv.laravel`, so the framework must live at
	// ~/.vmodules/laravelv/laravel. Install it once per machine.
	vmodules := os.join_path(os.home_dir(), '.vmodules', 'laravelv')
	framework_path := os.join_path(vmodules, 'laravel')
	if !os.exists(framework_path) {
		os.mkdir_all(vmodules) or {}
		println('Installing the Laravel V framework into ${framework_path} ...')
		if os.exec(['git', 'clone', '--depth', '1', framework_repo, framework_path]).exit_code != 0 {
			eprintln('framework install failed: clone ${framework_repo} into ${framework_path}')
			exit(1)
		}
	}
	println('Created Laravel V project in ${name}')
	println('Next: cd ${name} && v test tests/ && v run .')
}
