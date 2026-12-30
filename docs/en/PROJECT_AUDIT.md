# KoeShelf audit

[Русский](../PROJECT_AUDIT.md) · **English**

Date: 27 December 2026. Method: reading all of our own code in `lib/`. The app, the build, the analyser and the tests were **not run** during the audit. The code was changing at the time (interface translation, database schema v4), so line numbers may have shifted slightly. Unfinished translation was not counted as a defect. Details and ways to check remarks K1–K27 are in `CRITIC_REVIEW.md`.

> This is a snapshot **before** the improvements. What was fixed is in `CRITIC_REVIEW.md` (recheck of K1–K27); what exists now is in `PROJECT_STATE.md`.

## Modules

"Ready" means the code carries the action through; it does not mean everything was checked on a device.

| Module, where | What it does | Readiness | Problems | What to change |
|---|---|---|---|---|
| Startup: `main.dart`, `app/background.dart` | Window, database, player, background services, channel updates | Ready | A database failure before `runApp` leaves an empty window; a second file starts a second process (K17, K18) | An error screen; one copy per data folder |
| Routes and frame: `app/app.dart` | 14 sections at the side, 4 + More on a phone, hotkeys | Ready | Navigation is already long | Attach new functions to the title page, player and reader |
| Settings: `app/settings.dart`, `features/settings/` | Typed settings, keys, first launch | Almost | A reset erases your own sites and episodes (K4); the cover limit has no effect (K8) | Separate data from settings; connect or remove the limit |
| Database: `core/database/` | Drift/SQLite v4, FTS5 search, migrations | Ready | v4 added tables that are not in the backup (K3) | Add to the backup together with the table |
| Network and text: `core/network`, `core/text`, `core/errors` | Retries, pauses between requests, normalisation, error texts | Ready | Retries do not apply to file downloads (K13) | See downloads |
| Translation: `core/i18n.dart`, `assets/i18n/en.json` | Russian text as the key | In progress | Loading the dictionary appeared in `app/language.dart` during the audit; `Isolate.run` in `reader/book.dart` does not get the dictionary | Return an error code from isolates and build the text on the screen |
| Catalog: `features/catalog/` | Shikimori, MangaDex, filters, manual cards | Ready | A GraphQL error looks like "nothing there" (K19); filtering by a translated word (K20) | Check `errors`; separate values from captions |
| Search: `features/search/` | Locally, then online; chapter number | Ready | With few matches it reads up to 20,000 genre links (`works_repository.dart:463`) | Measure; keep in memory if there is a delay |
| Title page: `features/works/` | Narrations, anime, where to read, notes, files | Ready | 1020 lines in one file; reading sites go to an external browser (K22) | Split by section; open inside |
| Library and history: `features/library/` | Statuses, collections, history, statistics | Almost | Sites and anime are missing from Views (K10) | Extend the query |
| Channels: `features/channels/` | RSS/API, subscriptions, adding videos | Ready | Two updates at once are possible (K14); repeated errors (K15) | Set the mark before the first `await`; an error key without numbers |
| Recognition: `features/matching/` | Parsing titles, AI, checking | Almost | K5, K6, K7 | Parse manual videos too; store suggestions; merge records |
| YouTube: `features/youtube/`, `player/youtube_view.dart`, `watch_screen.dart` | Official player, place, queue | Ready | A page leaks on quick closing (K11); no automatic next in full screen (K16) | Check `mounted`; move on after leaving full screen |
| File player: `player/local_player*.dart` | Queue, speed, sleep, subtitles, screen lock | There is a critical error | K1, K2, K21 | Fix before adding TTS and the studio |
| Narrations: `player/dubs_screen.dart` | Choosing the type and narrator | Ready | Overflow with large text (K12) | Height from the text scale |
| MangaDex chapters: `features/chapters/` | Chapter list, progress, offline pages | In progress: no screen at the time of the audit | K26, K27 | Take Wi-Fi into account; keep the queue in the database |
| Reader: `features/reader/` | CBZ, folders, PDF, EPUB and other books, strip, auto-scroll | Ready | K9; pictures have no caption for a screen reader | Save the zero page too; a "Page N" caption |
| Anime: `features/anime/` | Catalog, episodes, site choice, YouTube videos | Ready | The last episode is in the settings (K4); anime cannot be added to the library | An anime table with status and episode |
| Browser: `features/sources/` | Any site, continuing a video, your own sites | Ready | One tab, no bookmarks; this is planned | Tabs and bookmarks inside the `/web` screen |
| Downloads: `features/downloads/` | Queue, resuming, importing files | Ready | Silent waiting for Wi-Fi (K13) | A reason in the row, resuming when the network appears |
| Notifications: `features/notifications/` | New items, quiet hours, digest | Ready | The feed is never cleared (K15) | Clear, a storage period |
| AI: `features/ai/` | Recognises titles, advises; the answer is compared with the catalog | Ready | Suggestions are lost (K6) | See K6 |
| Suggestions: `features/recommendations/` | Points by genre and history, with an explanation | Ready | Nothing significant found | — |
| Backup: `features/backup/` | Export and import in one transaction | Almost | Does not save everything it promises (K3) | Version 2 of the format |
| Shared: `shared/` | Covers, empty states, theme, scrolling | Ready | The showcase has a fixed height (K12) | A minimum height instead of a fixed one |

## How the main scenarios go

| Scenario | Path | Result |
|---|---|---|
| Search | `search_screen` → `searchLocal` (FTS) → Shikimori, MangaDex → database | Works by code; offline the local result remains |
| Reading | title page or downloads → `openMedia` → `/read/:id` → `reading_progress` | Only your own files. The place is not saved for a single page (K9) |
| Place in a video | player → `saveProgress` → `playback_progress` → Continue | YouTube, sites and files are brought together. Error K1 for files |
| Download | link → queue → `.part` → file → `local_media` | Resuming exists; waiting for the network is not explained (K13) |
| Narration of a new video | RSS → parsing → database → AI → check | Works by code; the AI's suggestions are lost (K6) |
| Rooms, studio, TTS, OCR, guides | — | No screens in the code read; the database has the tables `Chapters`, `ChapterProgress`, `Bookmarks`, `WebHistory`, `DubProjects` |

## Coverage map

Read in full (generated `*.g.dart`, `build/` and `third_party/` were excluded on purpose):

- [x] `main.dart`; `app/`: app, background, language, providers, settings
- [x] `core/`: app_dir, errors, exit, i18n, database/{database, tables}, network/http, text/normalize
- [x] `shared/`: format, hero, smooth_scroll, theme, widgets
- [x] `features/ai/`: ai_client, advise_screen
- [x] `features/anime/`: anime_catalog, anime_screen
- [x] `features/backup/`: backup_service
- [x] `features/catalog/`: add_work, catalog_screen, kitsu_api, mangadex_api, remote_work, shikimori_api, works_repository
- [x] `features/chapters/`: chapters_repository; `features/channels/`: channels_repository, channels_screen, channel_screen
- [x] `features/downloads/`: download_manager, downloads_screen
- [x] `features/`: home_screen, search_screen, recommender, subscriptions_screen
- [x] `features/library/`: library_repository, library_screen, history_screen
- [x] `features/matching/`: matcher, matching_service, title_parser, edit_match, review_screen
- [x] `features/notifications/`: notification_service, notifications_screen
- [x] `features/player/`: dubs_screen, local_player, local_player_screen, mini_player, resume, watch_screen, webview_env, youtube_view
- [x] `features/reader/`: book, formats, reader_screen, ribbon, text_look, zoom
- [x] `features/settings/`: settings_screen, welcome_screen
- [x] `features/sources/`: sites_screen, sources, web_place, web_player
- [x] `features/works/`: work_screen; `features/youtube/`: videos_query, video_tile, youtube_api

The folder is not a Git repository: there is no history of edits and no way back. While there are many edits, this is a noticeable risk.

Not checked: the text of the tests (only the list of files), native code other than `windows/runner/main.cpp` and `AndroidManifest.xml`, build scripts, work on a phone, speed and memory. Files the developer changed after they were read were reread only where there were remarks.

## Unused code

- `title_parser.dart:14-16` — the fields `compilation`, `reupload` and `extra` are filled in, but nothing in `lib/` or `test/` reads them. Either show "reupload" and "compilation" in the list or remove them.
- The fields `team`, `externalUrl` and `localDir` of the new tables are not used yet: this is unfinished current work, not rubbish.

## Duplication

- Android full screen (`_enter`, `_leave`, `_restoreUi`) is repeated in `youtube_view.dart:146-178` and `web_player.dart:299-330`. Extract it before a third player appears.
- The story type is determined from the words for manhwa and manhua in `dubs_screen.dart:35-39` and in `works_repository.dart:255`. One function is needed.
- The check "is there a permitted network" is repeated in `channels_repository.dart:365-370` and `download_manager.dart:159-165`.
- Rows of cards with height `w * 9 / 16 + 56` are put together by hand in `home_screen.dart:245, 362` and `sites_screen.dart:96`; rows of 330/268 in `home_screen.dart`, `anime_catalog.dart`, `work_screen.dart`.

## Fake and incomplete elements

- **"Limit for covers"** (`settings_screen.dart:392`) saves a number that nothing else reads: the cache is always limited to 3000 files and 30 days (`shared/widgets.dart:17`). The comment there promises the opposite.
- **"Save a backup"** promises "Library, channels, progress and settings", but the progress is only from YouTube (K3).
- **"Play the next one"** does not work when YouTube is full screen on Windows (K16).
- No other empty buttons were found while reading.

## What is done well and should not be broken

- One Continue for YouTube, sites and files; the place is saved on exit and on minimising.
- The AI's answers are compared with the catalog, and invented ones are not shown.
- A backup is imported in one transaction with a preview.
- Resuming with an ETag check; only files the app itself downloaded are deleted.
- The built-in AI key is not sent to an address the user entered.
- Most icon buttons have hints; empty states offer an action.
