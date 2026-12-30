# State as of 29 December 2026

[Русский](../PROJECT_STATE.md) · **English**

Progress is in `PROGRESS.md`, decisions in `DECISIONS.md`, reviewers' findings in `ISSUES.md`, postponed items in `WORK_STATUS.md`.

## What the owner wants
- Reading, anime, narrations, rooms and a studio in one app. Russian and English are two full modes.
- All players work, and Continue returns to the same place everywhere. A real browser inside, any site.
- YouTube without a key, through the built-in browser. Nothing is downloaded from YouTube.
- Read is a separate place for Mihon sites. The Keiyoushi list is connected from the start at the owner's request; people choose and connect the sites themselves. We did not check the legality of the sites in the list. The code and builds were published on 30 December 2026 by the owner's decision; the owner knows about this.

## Now
- Database: schema 5. Before an update the old one is saved as `koeshelf.sqlite.v<number>.bak`.
- Version 1.4.1. Builds in `dist/1.4.1/` from 30 December: Windows x64 (zip), Android arm64 and armv7 (debug signature). Each version has its own folder `dist/<version>/`; the build scripts create it.
- The version number is changed in `pubspec.yaml` and `appVersion` (`version_test` compares them).
- The Windows build fails with "Building native assets failed" after a sudden shutdown: files full of zeros remain in `.dart_tool/hooks_runner`; delete their folders.
- Full run for 1.4.0: 916 passed, 12 skipped (live checks), 0 failed.
- `scripts/dev/proven.py` builds the list of checked sites from the survey results.
- Checked sites are in `extensions/proven.dart`, the survey is `test/live/russian_sites_test.dart` (`SITES_LANG`, `ONLY`, `ADULT=1` for 18+, `FILTERS=1` for genres and type). Reasons for refusal are `extReason` in `engine.dart`.
- Next: a check on a phone, APK signing (SEC-17), translation accuracy (CR-92, CR-93), encrypting the key on Windows (SEC-15), the video library (SEC-64).
- Page translation: frames in `windows/voice/voice.cpp`, joining in `speech/page_pixels.dart` and `voice_engine.dart`, labels in `reader/translate.dart`.
- Reading in two languages: `reader/languages.dart`, `reader/translate.dart`. Reading sites: `sources/sources.dart`, `web_reader.dart`, `web_reads.dart`.
- Consents are separate: `ai_on` for suggestions and titles, `ai_text_ok` for page text, `reader_translate` for the person's choice.
- Pictures from other people's pages are loaded only by `core/network/safe_image.dart`.
- Read: `extensions/manga_screen.dart` (languages, site choice, titles), `manga_card_screen.dart`, `sources_screen.dart` ("Connect a site"), `languages.dart`, `store_index.dart` (site languages from `index.pb`). The catalog and Sites are now on Home, under the Catalog button.
- Sections: Home, Read, Watch, Together, My stuff. My servers — `SERVER_ARCHITECTURE.md`, voices — `VOICE_SYSTEM.md`.

## Checked live on Windows
- 1.2.3: a clean folder → a 221 MB download, unpacking, connecting Desu, a chapter. Two people reading in two windows (`scripts/dev/read_check.dart`).
- All sections in Russian, the main ones in English; updating a copy of the owner's database from schema 3.
- The MangaDex chapter catalog (108 English chapters), reading a chapter, Wikipedia in reading mode.
- Studio: four lines voiced by a system voice. Microphone recording was not checked.
- A room without internet: a script as host, an app window as participant, on one computer; not checked over Wi-Fi.
- The Windows archive: unpacked, started on an empty data folder; a second launch with the same folder exits by itself.
- Earlier, on 27 December: YouTube, RuTube, VK, your own files, AI with the owner's key.
- Offline voices: resuming a download, a sound sample. Servers through real relays, 3 devices on one computer.

## Not checked
- The APK on a real phone. In the MuMu emulator, reading, sites, downloads, rooms, a conversation with sound, voices and recording were checked.
- The partner for checking rooms with Android is `scripts/dev/room_buddy.dart` (commands at the top of the file).
- The database failure screen live, opening files from Explorer, a screen reader, a mobile network.
- Full screen and video on sites other than YouTube, RuTube and VK; the YouTube Data API.
- YouTube feeds answer 503 to frequent requests: channels fill up gradually.

## How to check
- Do not change the real database `%APPDATA%\KoeShelf\KoeShelf`, only a copy: `MSYS_NO_PATHCONV=1 python scripts/dev/life.py <full path to koeshelf.exe> <copy's folder> /sites 10 <screenshot prefix>`
- Do not run a live check during a build: on one core the window has no time to draw.
- The owner can see the check window and may be working in it.
