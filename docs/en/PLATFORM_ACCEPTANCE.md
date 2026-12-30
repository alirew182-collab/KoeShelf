# Checks by platform

[Русский](../PLATFORM_ACCEPTANCE.md) · **English**

Results: PASS — checked and works, FAIL — checked and does not work, NOT_TESTED — not checked, BLOCKED — cannot be checked, NOT_APPLICABLE — does not apply. "Test" means an automated test on Windows, not the live app. Dates: 27–28 December 2026.

## Windows 11 (the computer used for development)

| What | Method | Result |
|---|---|---|
| Launch, Home, sections, closing | live app | PASS |
| Database update: the program was closed 9 times in the middle of work | live app, tester | PASS |
| Offline voices: resuming, checking files, a sound sample | live app | PASS |
| Servers through real relays, 3 devices on one computer | a script on the same code | PASS |
| 20 participants in a room | a script on our own test relay | PASS, see the note |
| Reader, studio, rooms, backups, settings | tests | PASS |
| The largest text at width 360 | test | PASS |
| A chapter in another language with translation on the page, RU and EN | live app 1.1.4, critic | PASS, machine translation |
| A book from a site in comfortable reading with translation | live app 1.1.2 | PASS |
| Real sites other than Gutenberg and Wikisource: comfortable reading | — | NOT_TESTED |
| Shared browser: host and participant in two windows | `scripts/dev/browser_check.dart`, 1.2.0 | PASS |
| A conversation of three and screen sharing on one computer | `scripts/dev/call_check.dart`, 1.2.0, the microphone was not turned on | PASS |
| On-device translation: download, translate offline, remove | `scripts/dev/device_translate_check.dart`, 1.2.0 | PASS |
| Mihon sources through Suwayomi, our own test extension | live check, 1.2.0 | PASS |
| The Keiyoushi list and the AComics site: languages, filters, chapters, a page | `test/live/keiyoushi_test.dart`, 1.2.1 | PASS |
| The 1.2.2 archive: launch on an empty folder, connecting the Desu site with the button, "Works", a title page, a chapter | the built program, clicks in the window; Suwayomi and Java were put in place beforehand, so their download was not checked | PASS |
| 35 Russian and 13 English sites: list, chapters, a page | `test/live/russian_sites_test.dart`, 1.2.2 | PASS |
| The 1.2.5 archive: launch, Read, a title page, downloading chapters with progress | the built program; Suwayomi and Java put in place beforehand | PASS |
| Signing in to a site with a real account | — | NOT_TESTED |
| Voice by ear, a conversation between two different networks | — | NOT_TESTED |
| Recording from a real microphone | — | NOT_TESTED |
| A screen reader | — | NOT_TESTED |
| The disk fills up in the middle of a download | — | NOT_TESTED |

Twenty participants were checked on our own test relay on one computer. That many people were not checked over the internet, from different devices or from different countries.

## Android

| What | Result | Why |
|---|---|---|
| Phones, POCO X6 Pro | NOT_TESTED | development has no phone at hand |
| Tablets, Samsung Tab A9 | NOT_TESTED | the same |
| MuMu emulator, Android 15, 900x1600: connect a site, titles, search, a chapter, the next chapter, Continue | PASS | live app 1.2.5 |
| The same: download 10 chapters, restart, read offline | PASS | the network was blocked for the app |
| The same: Watch, Together, My stuff, Studio, Catalog | PASS | they open; a narration video plays |
| The same, 29 December: YouTube in the built-in player and in the browser, full screen and back, continuing from the same place | PASS | the video does not pause, the site is in Russian |
| The same: your own video — seeking, subtitles, full screen, mini player, sound with the app minimised, the place after closing | PASS | mkv, 720p |
| The same: finding an episode on RuTube and VK Video | PASS | pages open, videos were not watched to the end; the site itself blocks the film on RuTube for this country |
| The same: a room on one network and a server over the internet with Windows, a shared chapter, chat, readiness, reactions | PASS | 1.2.6, `scripts/dev/room_buddy.dart` |
| The same: a conversation, also with the app minimised | PASS | sound arrives both ways, measurements are in `VOICE_CHAT.md` |
| The same: downloading voices, reading a chapter aloud, also with the app minimised | PASS | 1.2.6; in 1.2.0–1.2.5 the app closed |
| The same: your own sound file, also with the app minimised | PASS | 1.2.6 |
| The same: studio — recording, the program's voice, saving a file | PASS | the phrase's sound is in the saved file; with the microphone off the app says so |
| Building APK 1.2.2 with sources, voice and the translator | PASS | built, not run |
| Screen sizes 360, 393, 412 and landscape | PASS | only layout tests on Windows |

On a phone, check first: launch, reading a chapter, video, voice and downloading voices, microphone recording, sources, a conversation, finishing chapter downloads with the app closed, joining a server by link and QR, background work, saving a file.

## Web

NOT_APPLICABLE: the app has no web version.
