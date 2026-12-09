module main

import os

fn esc(s string) string {
	return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
}

fn render_inline(s string) string {
	mut out := esc(s)
	// `code`
	for {
		a := out.index('`') or { break }
		b := out[a + 1..].index('`') or { break }
		inner := out[a + 1..a + 1 + b]
		out = out[..a] + '<code>' + inner + '</code>' + out[a + 1 + b + 1..]
	}
	// [text](url)
	for {
		a := out.index('[') or { break }
		m := out[a..].index('](') or { break }
		b := out[a + m + 2..].index(')') or { break }
		text := out[a + 1..a + m]
		mut url := out[a + m + 2..a + m + 2 + b]
		if url.ends_with('.md') {
			url = url.all_before('.md') + '.html'
		}
		out = out[..a] + '<a href="' + url + '">' + text + '</a>' + out[a + m + 2 + b + 1..]
	}
	// **bold**
	for {
		a := out.index('**') or { break }
		b := out[a + 2..].index('**') or { break }
		inner := out[a + 2..a + 2 + b]
		out = out[..a] + '<strong>' + inner + '</strong>' + out[a + 2 + b + 2..]
	}
	return out
}

fn cells(line string) []string {
	mut out := []string{}
	mut cur := ''
	for ch in line {
		if ch == `|` {
			out << cur.trim_space()
			cur = ''
		} else {
			cur += ch.str()
		}
	}
	if cur.trim_space() != '' {
		out << cur.trim_space()
	}
	return out
}

fn callout(kind string, text string) string {
	title := match kind {
		'NOTE' { 'Note' }
		'TIP' { 'Tip' }
		'WARNING' { 'Warning' }
		else { kind }
	}
	cls := kind.to_lower()
	return '<div class="callout ' + cls + '"><span class="callout-title">' + title + '</span>' + render_inline(text) + '</div>'
}

fn markdown_to_html(md string) string {
	mut out := []string{}
	mut in_code := false
	mut code_lang := ''
	mut code_buf := []string{}
	mut in_list := false
	mut in_table := false
	mut table_head_done := false
	for raw in md.split('\n') {
		line := raw.trim_right('\r')
		if line.starts_with('```') {
			if in_code {
				out << '<pre data-lang="' + code_lang + '"><code>' + code_buf.join('\n') + '</code></pre>'
				code_buf = []string{}
				in_code = false
			} else {
				code_lang = line[3..].trim_space()
				in_code = true
			}
			continue
		}
		if in_code {
			code_buf << esc(line)
			continue
		}
		if line.starts_with('|') {
			c := cells(line)
			if all_dashes(c) {
				continue
			}
			if !in_table {
				out << '<table><thead><tr>' + c.map('<th>' + render_inline(it) + '</th>').join('') + '</tr></thead><tbody>'
				in_table = true
				table_head_done = true
			} else {
				out << '<tr>' + c.map('<td>' + render_inline(it) + '</td>').join('') + '</tr>'
			}
			_ = table_head_done
			continue
		} else if in_table {
			out << '</tbody></table>'
			in_table = false
		}
		if line.starts_with('> [!NOTE]') {
			out << callout('NOTE', line['> [!NOTE]'.len..].trim_space())
			continue
		}
		if line.starts_with('> [!TIP]') {
			out << callout('TIP', line['> [!TIP]'.len..].trim_space())
			continue
		}
		if line.starts_with('> [!WARNING]') {
			out << callout('WARNING', line['> [!WARNING]'.len..].trim_space())
			continue
		}
		if line.starts_with('> ') {
			out << '<blockquote>' + render_inline(line[2..]) + '</blockquote>'
			continue
		}
		if line.starts_with('# ') {
			out << '<h1>' + render_inline(line[2..]) + '</h1>'
		} else if line.starts_with('## ') {
			out << '<h2>' + render_inline(line[3..]) + '</h2>'
		} else if line.starts_with('### ') {
			out << '<h3>' + render_inline(line[4..]) + '</h3>'
		} else if line.starts_with('- ') {
			if !in_list {
				out << '<ul>'
				in_list = true
			}
			out << '<li>' + render_inline(line[2..]) + '</li>'
		} else {
			if in_list {
				out << '</ul>'
				in_list = false
			}
			if line.trim_space() == '' {
				continue
			} else {
				out << '<p>' + render_inline(line) + '</p>'
			}
		}
	}
	if in_code {
		out << '<pre data-lang="' + code_lang + '"><code>' + code_buf.join('\n') + '</code></pre>'
	}
	if in_list {
		out << '</ul>'
	}
	if in_table {
		out << '</tbody></table>'
	}
	return out.join('\n')
}

fn all_dashes(cells []string) bool {
	for c in cells {
		if c.len == 0 {
			continue
		}
		mut dashed := true
		for ch in c {
			if !(ch == `-` || ch == `:`) {
				dashed = false
				break
			}
		}
		if !dashed {
			return false
		}
	}
	return true
}

const css = '
:root{--red:#ff2d20;--red-dark:#c81f14;--bg:#fff;--text:#1a1a1a;--muted:#6b7280;--border:#e5e7eb;--code-bg:#0f172a;--code-fg:#e2e8f0;--inline:#f1f5f9;--note:#eff6ff;--note-b:#3b82f6;--tip:#f0fdf4;--tip-b:#22c55e;--warn:#fef2f2;--warn-b:#ef4444}
*{box-sizing:border-box}
body{margin:0;font:16px/1.7 Inter,-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;color:var(--text);background:var(--bg)}
header{height:64px;border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 24px;position:sticky;top:0;background:rgba(255,255,255,.95);backdrop-filter:blur(8px);z-index:10}
header .brand{font-weight:800;font-size:20px;color:var(--red);text-decoration:none;letter-spacing:-.02em}
header .brand span{color:var(--text);font-weight:600}
header .tag{margin-left:10px;color:#fff;background:var(--red);font-size:11px;font-weight:700;padding:2px 8px;border-radius:999px;text-transform:uppercase;letter-spacing:.06em}
header .spacer{flex:1}
header a.nav{color:var(--muted);text-decoration:none;margin-left:20px;font-size:14px;font-weight:500}
header a.nav:hover{color:var(--text)}
.layout{display:flex;max-width:1280px;margin:0 auto}
nav{width:260px;flex-shrink:0;padding:28px 20px;border-right:1px solid var(--border);position:sticky;top:64px;height:calc(100vh - 64px);overflow:auto}
nav h4{font-size:11px;text-transform:uppercase;letter-spacing:.1em;color:var(--muted);margin:22px 0 8px}
nav h4:first-child{margin-top:0}
nav a{display:block;padding:5px 10px;color:#374151;text-decoration:none;font-size:14px;border-radius:6px}
nav a:hover{background:#f9fafb;color:var(--red)}
nav a.active{background:#fef2f2;color:var(--red);font-weight:600}
main{padding:36px 48px;flex:1;min-width:0;max-width:860px}
h1{font-size:34px;margin:0 0 12px;letter-spacing:-.02em}
h2{font-size:23px;margin:42px 0 12px;padding-top:16px;border-top:1px solid var(--border);letter-spacing:-.01em}
h3{font-size:18px;margin:28px 0 8px}
a{color:var(--red-dark)}
p code,li code,td code,th code{background:var(--inline);padding:2px 6px;border-radius:6px;font-size:13px;color:#0f172a}
pre{background:var(--code-bg);color:var(--code-fg);padding:18px;border-radius:12px;overflow:auto;position:relative;font-size:13.5px;line-height:1.6}
pre::before{content:attr(data-lang);position:absolute;top:10px;right:14px;font-size:11px;text-transform:uppercase;letter-spacing:.08em;opacity:.5}
pre code{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace}
table{border-collapse:collapse;width:100%;margin:20px 0;font-size:14px}
th,td{border:1px solid var(--border);padding:9px 12px;text-align:left}
th{background:#f9fafb;font-weight:600}
li{margin:5px 0}
.callout{border-radius:10px;padding:12px 16px;margin:18px 0;font-size:14.5px;border:1px solid}
.callout .callout-title{display:block;font-weight:700;font-size:12px;text-transform:uppercase;letter-spacing:.08em;margin-bottom:4px}
.callout.note{background:var(--note);border-color:#bfdbfe}
.callout.note .callout-title{color:var(--note-b)}
.callout.tip{background:var(--tip);border-color:#bbf7d0}
.callout.tip .callout-title{color:var(--tip-b)}
.callout.warning{background:var(--warn);border-color:#fecaca}
.callout.warning .callout-title{color:var(--warn-b)}
blockquote{border-left:3px solid var(--red);margin:18px 0;padding:4px 16px;color:var(--muted)}
.next-links{margin-top:40px;padding-top:16px;border-top:1px solid var(--border);color:var(--muted);font-size:14px}
@media(max-width:860px){nav{display:none}main{padding:24px 20px}}
'

struct NavSection {
	title string
	pages []string
}

const nav_sections = [
	NavSection{'Getting Started', ['index', 'installation', 'directory-structure', 'deployment',
		'migration-guide']},
	NavSection{'Architecture', ['architecture', 'packages']},
	NavSection{'Basics', ['routing', 'middleware', 'controllers', 'requests-responses', 'views',
		'validation']},
	NavSection{'Digging Deeper', ['cache', 'events', 'queues', 'sessions', 'workflows', 'scheduling',
		'mail', 'filesystem', 'notifications', 'frontend', 'openapi']},
	NavSection{'Security', ['authentication', 'authorization']},
	NavSection{'Database', ['database', 'migrations']},
	NavSection{'Tutorials', ['tutorial-blog', 'tutorial-api-auth', 'tutorial-queues', 'tutorial-testing']},
	NavSection{'Tools', ['testing', 'artisan', 'api', 'benchmarks']},
	NavSection{'Project', ['roadmap', 'contributing', 'gap-analysis']},
]

const page_titles = {
	'index':               'Introduction'
	'installation':        'Installation'
	'directory-structure': 'Directory Structure'
	'deployment':          'Deployment'
	'migration-guide':     'PHP → V Migration'
	'architecture':        'Architecture'
	'packages':            'Packages'
	'routing':             'Routing'
	'middleware':          'Middleware'
	'controllers':         'Controllers'
	'requests-responses':  'Requests & Responses'
	'views':               'Views'
	'validation':          'Validation'
	'cache':               'Cache'
	'events':              'Events'
	'queues':              'Queues'
	'sessions':            'Sessions'
	'workflows':           'Workflows'
	'scheduling':          'Scheduling'
	'mail':                'Mail'
	'filesystem':          'Filesystem'
	'notifications':       'Notifications'
	'frontend':            'Frontend'
	'openapi':             'OpenAPI'
	'authentication':      'Authentication'
	'authorization':       'Authorization'
	'database':            'Database'
	'migrations':          'Migrations'
	'tutorial-blog':       'Blog in 30 Min'
	'tutorial-api-auth':   'API + Auth'
	'tutorial-queues':     'Jobs & Queues'
	'tutorial-testing':    'Testing Guide'
	'testing':             'Testing'
	'artisan':             'Artisan CLI'
	'api':                 'API Reference'
	'benchmarks':          'Benchmarks'
	'roadmap':             'Roadmap'
	'contributing':        'Contributing'
	'gap-analysis':        'Gap Analysis'
}

fn nav_html(active string) string {
	mut out := []string{}
	for s in nav_sections {
		out << '<h4>' + s.title + '</h4>'
		for p in s.pages {
			title := page_titles[p] or { p }
			cls := if p == active { ' class="active"' } else { '' }
			out << '<a href="' + p + '.html"' + cls + '>' + title + '</a>'
		}
	}
	return out.join('')
}

fn page(title string, nav string, content string) string {
	return '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Laravel V - ' + title + '</title><style>' + css + search_css + '</style></head><body><header><a class="brand" href="index.html">Laravel <span>V</span></a><span class="tag">Docs</span><span class="spacer"></span><input id="docsearch" type="search" placeholder="Search docs…" oninput="filterDocs(this.value)"><a class="nav" href="https://github.com/laravelv/skeleton">GitHub</a><a class="nav" href="api.html">API</a></header><div class="layout"><nav id="sidenav"><div id="navlinks">' + nav + '</div></nav><main>' + content + '</main></div><script>' + search_js + '</script></body></html>'
}

const search_css = '
#docsearch{margin-left:16px;padding:7px 12px;border:1px solid var(--border);border-radius:8px;font-size:14px;width:200px}
@media(max-width:860px){#docsearch{display:none}}
'

const search_js = 'function filterDocs(q){q=q.toLowerCase();var links=document.querySelectorAll("#navlinks a");for(var i=0;i<links.length;i++){var t=links[i].textContent.toLowerCase();links[i].style.display=t.indexOf(q)>=0?"":"none";}var heads=document.querySelectorAll("#navlinks h4");for(var j=0;j<heads.length;j++){var n=heads[j].nextElementSibling;var any=false;while(n&&n.tagName==="A"){if(n.style.display!=="none"){any=true;break;}n=n.nextElementSibling;}heads[j].style.display=any?"":"none";}}'

fn main() {
	os.mkdir_all('site') or { panic(err) }
	mut count := 0
	for s in nav_sections {
		for name in s.pages {
			content := os.read_file('docs/${name}.md') or { continue }
			os.write_file('site/${name}.html', page(page_titles[name] or { name }, nav_html(name),
				markdown_to_html(content))) or { panic(err) }
			count++
		}
	}
	println('generated ${count} docs pages')
}
