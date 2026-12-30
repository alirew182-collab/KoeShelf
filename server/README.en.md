# KoeShelf room server

[Русский](README.md) · **English**

It passes the place and commands to participants. Files, videos and texts do not go through it, and nothing is written to disk.

Running it on a computer (Dart 3.14 or newer is needed), port 8787:

```powershell
cd server
```

```powershell
dart pub get
```

```powershell
dart run bin/server.dart
```

In a container:

```powershell
docker build -t koeshelf-rooms .
```

```powershell
docker run -d --restart unless-stopped -p 8787:8787 koeshelf-rooms
```

The `PORT` variable sets another port. For the internet, put HTTPS (Caddy, nginx or a tunnel) in front of the server and enter the `https://…` address in the app. Then set `TRUST_PROXY=1` for the server (`-e TRUST_PROXY=1` in a container): without it all participants share one address, and the common limit on wrong codes will lock out honest guests. Do not set it without a proxy: the address could then be forged. Rooms live in memory: after a restart they are created again.

Limits: 20 people in a room, an 8-character code, limits on message size, frequency and wrong codes.
