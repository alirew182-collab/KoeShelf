# Architecture

[Русский](../ARCHITECTURE.md) · **English**

A Flutter app that needs no server. Screens read the database through Drift streams and the network only adds to the database, so everything saved keeps working offline.

- `lib/app` — routes (`app.dart`), Riverpod providers, settings, background updates.
- `lib/core` — database (`database/`), HTTP with retries and pauses, text normalisation, errors.
- `lib/shared` — theme, shared widgets, formatting.
- `lib/features/<section>` — a screen with its repository next to it.

## Data flow

1. `channels` receives new videos: RSS without a key, the uploads playlist with one.
2. `matching/title_parser.dart` extracts the title, chapters, season, part, language and type.
3. `matching/matcher.dart` compares the title with known ones. From 0.88 the link is made automatically, 0.62–0.88 is offered to the user, below that nothing happens.
4. `matching_service.dart` looks up unknown titles in Shikimori, then in MangaDex. The number of requests per pass is limited, and failures are remembered for 14 days.
5. If the catalog does not know the title but the video has chapters, a card with `source = 'video'` is created. It can be merged with a title (`merge`), and the rule is remembered.
6. User corrections are kept in `match_corrections` and outrank the automatic result.

## Decisions

- **Two languages.** The translation key is the Russian string: `tr('Каталог')`, with English values in `assets/i18n/en.json`. `scripts/dev/i18n_keys.py --check` and a test check completeness. The languages of chapters, narrations, subtitles and voice are set separately. Another language is never passed off as the chosen one: if there is no English description, none is shown.
- **Shikimori is the main catalog**: Russian titles and an open API. AniList was ruled out by its terms.
- **YouTube only through the IFrame API**: in a WebView on Android, in WebView2 on Windows.
- **The download queue** checks the response type and refuses YouTube pages.
- Search: SQLite FTS5 over normalised titles, then a comparison that tolerates typos.
- Anime: `work_anime` stores adaptations from Shikimori, `anime_videos` stores the user's links to episodes. Every 12 hours, together with the channels, `WorksRepository.refreshTracked` updates statuses in batches of up to 50 cards. An episode notification comes only for titles in the library and subscriptions.
- Reader: `reader/formats.dart` converts FB2, MOBI, DOCX, ODT, RTF, HTML, MD and TXT to `EpubBook`; the file kind in the database is `epub`. Comic pages are unpacked in an isolate. `ribbon.dart` is the continuous strip, `zoom.dart` is pages and zoom.
- Scrolling: `shared/smooth_scroll.dart`. Pressing the wheel works in every list through `AppScrollBehavior`.
- Browser: `sources/web_player.dart` on WebView2 and Android WebView. `web_place.dart` adds a script to the page that reads the video time and returns to where you stopped. Messages from a page are treated as untrusted data and checked. `third_party/webview_windows` is a modified copy of the plugin, protected against an empty compositor.
- Android allows `http://` sites (`usesCleartextTraffic`): the browser opens any address, as on Windows.
- `player/resume.dart` builds Continue from `playback_progress`: keys `yt:`, `file:` and `web:`.
- AI, `ai/ai_client.dart`: up to 100 titles per update, 25 per request. An answer is accepted only if the title was found in the catalog (`WorksRepository.resolve`): from 0.95 it becomes a link, below that a suggestion. The built-in key is never sent to an address the user entered. Without a key, suggestions are based on genres.
- Keys: `keys.json` → `--dart-define-from-file`. A built-in key can be extracted from the program, so it is restricted to one API. With a shared YouTube key, new videos come from open feeds and the quota is spent on the archive.
- Closing the Windows version: save the place, close pages and the player, end the process without tearing down the engine.
- Chapters: `chapters` (MangaDex behind the `ChapterSource` interface). A new source is a new class and a line in `sources`.
- Reading aloud and recognition: `speech`. Windows uses `windows/voice` (system voices and OCR), Android uses `MainActivity.kt` (system TTS and Tesseract). Everything runs on the device.
- Rooms: the protocol and server are in the `server/` package, the client is `rooms/room_client.dart`. A screen becomes shared through `RoomTarget`. The server checks permissions. Only the place and commands are transferred.
- Studio: `studio/project.dart` keeps the project in `dub_projects`, recordings are in the project folder, `wav.dart` mixes the sound.
- My servers: `spaces/`, delivered through Nostr relays — see [SERVER_ARCHITECTURE.md](SERVER_ARCHITECTURE.md).
- Voice pack: `voices/`, the model lives in a separate thread — see [VOICE_SYSTEM.md](VOICE_SYSTEM.md).
- There are five sections: Home, Read, Watch, Together, My stuff; the rest is tabs and "Advanced" (`app/app.dart`).
- Startup: `app/startup.dart` — one window per data folder, a database copy before a schema update, a database error screen.
- The database schema is version 5. When you change tables, raise `schemaVersion` and add a migration.

## Access

`features/access` starts the program for the chosen mode (byedpi, tor, koewg) and gives its port to the gateway, `core/network/gate.dart`. The gateway is an HTTP proxy on 127.0.0.1 in a separate isolate. When the connection drops it is closed (`Hop.closed`) and breaks open connections. `core/network/route.dart` sends Dart requests into it, `Access.kt` does so for WebView and Android extensions, and `webview_env.dart` for WebView2. Configs and passwords are in `access.sealed` (DPAPI or Android Keystore). `scripts/access/build.sh` builds the programs; checksums are in `sums.txt`.
