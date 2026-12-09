# Notifications

Fan one event out to mail, database, and broadcast channels with a single call.

## Sending Notifications

```v
mut mail := laravel.new_mailer_service(laravel.new_log_mailer('storage/mail.log'))
mut db := laravel.new_database_channel()
mut bus := laravel.new_string_bus()
mut notifier := laravel.new_notifier(mut mail, mut db, mut bus)

mut n := laravel.new_notification(['mail', 'database', 'broadcast'])
n.mail = laravel.new_mailable('', 'Ship it', 'Your order shipped.')
n.db_kind = 'order.shipped'
n.db_data = 'order:42'
n.bus_name = 'orders'
notifier.send(mut app, 'amina', n)!
```

An empty `mail.to` defaults to the recipient `user`. Unknown channels return `notifications: unknown channel`.

## Database Channel

```v
db.for_user('amina')       // []DbNotification{user, kind, data, read}
db.unread_count('amina')  // 1
db.mark_read('amina')     // mark all read
```

The in-memory `DatabaseChannel` suits tests and single-process dev. For
durable, multi-process delivery use `DbNotificationStore` (backed by the
`notifications` table):

```v
mut store := laravel.new_db_notification_store(mut orm)!
id := store.send('amina', 'order.shipped', 'order:42')!
store.for_user('amina', 20)   // newest-first, optional limit
store.mark_read_id(id, 'amina')
store.prune(90)               // delete read notifications older than 90 days
```

## Broadcast Channel

Broadcast dispatches `(bus_name, db_data)` on the [StringBus](events.md), so websocket or log subscribers react without extra code.

Next: [Mail](mail.md) · [Events](events.md) · [Frontend](frontend.md)
