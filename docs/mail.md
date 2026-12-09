# Mail

Send mailables through swappable drivers. The log driver is the default for local development; SMTP carries production.

## Sending Mail

```v
mut mailer := laravel.new_mailer_service(laravel.new_log_mailer('storage/mail.log'))
app.bind[laravel.MailerService](mailer)

mut mailer := app.make[laravel.MailerService]()
mut welcome := laravel.new_mailable('amina@example.com', 'Welcome', '# Hi!\nThanks for joining.')
mailer.send(welcome.as_markdown())!
mailer.sent_count() // 1
```

## Drivers

| Driver | Constructor | Notes |
| ------ | ----------- | ----- |
| Log | `laravel.new_log_mailer(path)` | Appends `timestamp to cc subject markdown body` lines; never touches the network |
| SMTP | `laravel.new_smtp_mailer(config)` | Real delivery via `net.smtp` (TLS/STARTTLS, auth, HTML, attachments, CC/BCC); errors are returned |
| Fake | `laravel.new_mail_fake()` | In-memory recorder for tests (`sent_to`, `last`, `clear`) |

```v
mut smtp := laravel.new_smtp_mailer(laravel.SmtpConfig{
    host: 'smtp.example.com'
    port: 587
    username: 'user'
    password: 'secret'
    from: 'noreply@example.com'
    starttls: true
})
```

> [!NOTE]
> SMTP has no fallback: without a reachable server `send` returns an error. Point development at a local catcher (Mailpit/MailHog) and tests at `MailFake` or `LogMailer`.

## Mailables

```v
pub struct Mailable {
pub mut:
    to          string
    cc          []string
    bcc         []string
    subject     string
    body        string
    html_body   string
    attachments []MailAttachment
    markdown    bool
}
```

`new_mailable(to, subject, body)` builds plaintext; `.as_markdown()` flags Markdown rendering; `.html(body)` sets the HTML alternative; `.attach(filename, bytes)` adds a file.

Next: [Notifications](notifications.md) · [Queues](queues.md)
