# Filesystem

Local-disk storage with traversal protection, plus an S3-compatible driver that shares the same surface.

## Local Driver

```v
mut fs := laravel.new_filesystem('storage/app')

fs.put('notes/hi.txt', 'hello')!
fs.get('notes/hi.txt')!        // 'hello'
fs.exists('notes/hi.txt')      // true
fs.size('notes/hi.txt')!       // 5
fs.delete('notes/hi.txt')
```

> [!WARNING]
> Names containing `..` are rejected with `filesystem: path traversal denied`. Empty names are rejected too.

## S3-Compatible Driver

```v
mut s3 := laravel.new_s3_filesystem(laravel.S3Config{
    endpoint: 'https://s3.example.com'
    bucket:   'assets'
    key:      'KEY'
    secret:   'SECRET'
    region:   'us-east-1'
})

s3.put('logo.png', bytes)!
s3.get('logo.png')!
s3.exists('logo.png')
s3.size('logo.png')!
keys := s3.list('logos/', 100)!
url := s3.presigned_url('logo.png', 3600)!
s3.put_large('video.mp4', big)!
s3.delete('logo.png')!
```

The S3 driver speaks real SigV4 S3 (`net.s3`): every operation hits the network and returns its error. Object keys are jailed like local paths. Presigned URLs are pure signing (safe to unit-test offline). Configure from the environment with `new_s3_filesystem_from_env()`; never commit credentials.

Next: [Mail](mail.md) · [Deployment](deployment.md)
