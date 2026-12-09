# Frontend

Views, asset helpers, Vite integration, Inertia responses, and WebSockets.

## Views

See [Views](views.md) for template rendering. Frontend helpers build on the same `resources/` + `public/` layout:

```text
resources/views/welcome.html   # {{ key }} templates
resources/js/app.js             # Vite entry
public/build/manifest.json      # Vite build manifest
public/hot                      # Vite dev-server URL (dev only)
```

## Asset Helpers

```v
laravel.asset('css/app.css')
// → /assets/css/app.css

laravel.mix('public/mix-manifest.json', '/css/app.css')
// → versioned path from manifest, or the input unchanged

laravel.vite_asset('resources/js/app.js')
// → /build/<hashed file> from public/build/manifest.json

laravel.vite_scripts('resources/js/app.js')
// → <script type="module" src="..."></script>
```

For local development with Hot Module Replacement:

```v
laravel.vite_hot()  // contents of public/hot, or ''
laravel.vite_dev('resources/js/app.js')
// → dev-server <script> tags when public/hot exists, else built asset
```

## Inertia

Render protocol-complete pages (arbitrary JSON props, asset versioning,
partial reloads, 409/303/422 handling — see INERTIA_MATRIX.md):

```v
import x.json2

page := laravel.inertia_page('Tasks/Index', {
    'tasks': json2.Any('do laundry')
    'total': json2.Any(3)
}, ctx.req.url).with_version(manifest_hash)
return laravel.inertia_render(mut ctx, page)
```

The legacy string-props shorthand `inertia_response(mut ctx, component, props, url)` still works (no version enforcement).

## WebSockets

Wrap V's websocket server for realtime endpoints:

```v
mut ws := laravel.new_websocket_server(8081, '/ws')
ws.on_connect(fn (mut client websocket.ServerClient) !bool {
    return true
})!
ws.on_message(fn (mut client websocket.Client, msg &websocket.Message) ! {
    // handle msg.payload
})
ws.on_close(fn (mut client websocket.Client, code int, reason string) ! {
    // cleanup
})
ws.set_ping_interval(30)
ws.listen()!
```

| Method | Purpose |
| ------ | ------- |
| `new_websocket_server(port, route)` | Create server |
| `on_connect / on_message / on_close` | Lifecycle hooks |
| `set_ping_interval(s)` / `get_ping_interval()` | Keepalive tuning |
| `listen()` | Block and serve |

Next: [Views](views.md) · [Deployment](deployment.md)
