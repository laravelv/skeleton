# Broadcasting

Real-time fan-out with honest authorization — not a bare WebSocket server.
Public channels need no auth; `private-*` channels require a signed auth
reply; `presence-*` channels add member tracking. Multi-process fan-out goes
over Redis; every instance pushes to its own socket clients.

## Channel Authorization

`POST /broadcasting/auth` with `socket_id` + `channel_name` (query or form)
and a `Bearer` token. Public channels are rejected here (subscribe
directly); private channels return `{"auth": "<key>:<sig>"}`; anything else
is a real 403:

```v
cfg := laravel.BroadcastConfig{
    app_key:    os.getenv('LARAVEL_V_BROADCAST_KEY')
    app_secret: os.getenv('LARAVEL_V_BROADCAST_SECRET')
}
reply := laravel.authorize_private_token(cfg, laravel.ChannelAuthRequest{
    socket_id:    socket_id
    channel_name: channel
}, bearer, ctx.auth()) or {
    return ctx.text('Forbidden') // with 403 status
}
```

`private-user.<id>` additionally requires the token subject to equal `<id>`
— a user cannot authorize another user's channel.

## Events

```v
ev := laravel.BroadcastEvent{channel: 'orders', event: 'shipped', data: 'id:42'}
mut b := laravel.new_redis_broadcaster('127.0.0.1', 6379)
b.connect()!
n := b.publish(ev)!  // subscriber count; fails closed when disconnected
```

Subscribe with `db.redis` `connect_pubsub` + `psubscribe('laravelv:*')` and
push each envelope to the instance's socket clients.

## Presence

```v
mut c := laravel.new_presence_channel('presence-room')
c.join(laravel.PresenceMember{user_id: 'u1', user_info: 'Amina'})
c.member_ids() // sorted occupant ids
```

In-memory (single-process); back multi-instance presence with Redis sets.

## Transport Honesty

The pinned `net.websocket` server exposes no server→client send and no
public payload accessor: use it for client→server ingest (proven by the
loopback test with `LARAVEL_V_LOOPBACK=1`), and treat server push as
requiring a toolchain upgrade. The auth + fan-out contract above is
transport-independent and stays valid when the socket layer is replaced.

Next: [Events](events.md) · [Queues](queues.md) · [Deployment](deployment.md)
