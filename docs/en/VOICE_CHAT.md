# Voice conversation in a room

[Русский](../VOICE_CHAT.md) · **English**

Code: `lib/features/rooms/call.dart` and `call_bar.dart`; participants are introduced by `server/lib/rooms.dart`.

## How it works

- Sound goes directly between devices (WebRTC, the `flutter_webrtc` 1.8.0 plugin, MIT) and is encrypted by WebRTC itself.
- The room passes only introduction messages, and only between those who joined the conversation.
- Public STUN servers tell a device its external address: `stun.cloudflare.com` and `stun.l.google.com`. They do not receive sound.
- Up to six people: everyone is connected to everyone.
- The microphone is turned on only by a button and is closed completely when turned off. Nothing is recorded.
- Before the first conversation, the app says that participants can learn each other's network address.

## What is on the screen

Join with a microphone or only listen, the microphone, choice of devices, volume and mute for each person, who is speaking, connection quality, reconnecting, a clear error when the microphone is blocked.

## What is missing

A relay for sound (TURN). It costs money, so none is connected. Without it, some mobile and work networks cannot connect directly, and the app says so. The code can take the address of your own TURN server from the settings: Settings → Advanced → Calls.

## Checked

| Check | Result |
|---|---|
| Three participants on one computer: joining, leaving, returning, observer, closing the room | PASS, `scripts/dev/call_check.dart`, 28 December 2026 |
| Whether voice is heard: Android in an emulator and a PC, both sides, and with the app minimised | PASS with the owner's permission, 29 December 2026: received volume 0 with the microphone off and up to 0.30 on a test phrase. Measured by instruments, not judged by ear |
| Two devices on different networks | BLOCKED: there is no second device or network |
| Android in the MuMu emulator with Windows: joining, denying and allowing the microphone, connection, turning the microphone off, leaving | PASS, `scripts/dev/room_buddy.dart`, 29 December 2026 |
| The same: 28 seconds with the app minimised, leaving from the notification | PASS: the connection held, the microphone was not muted |
| Phone, headphones, earpiece | NOT_TESTED |
