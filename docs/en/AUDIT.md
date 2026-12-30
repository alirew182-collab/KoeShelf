# Audit of functions

[Русский](../AUDIT.md) · **English**

Date: 28 December 2026, version 1.2.0 in progress. The earlier code review is [PROJECT_AUDIT.md](PROJECT_AUDIT.md), remarks are in [ISSUES.md](ISSUES.md).

"Works" means confirmed by the named check on Windows. No function was run on a phone or tablet. Three independent agents checked 1.2.0: critic, security, tester. They read the code and screenshots and did not run the program. Their findings are in [QA_REPORT.md](QA_REPORT.md). "—" means there was nothing to fix because the function is new.

## Reading

| Function | State | Fixed | Improved | Simplified | Evidence and what remains |
|---|---|---|---|---|---|
| Shikimori and MangaDex catalog | works | 1.1.0: a service failure no longer looks like "nothing there" | 1.1.4: one search for everything | 1.1.0: one field instead of sections | catalog_test |
| Mihon sources on Windows | works | —: new function | 1.2.0: installation, filters, search, updating | 1.2.0: link → Connect → Install | extensions_test, sources_screen_test, a live check on our own extension |
| Mihon sources on Android | not checked | —: new function | 1.2.0: an extension loader | 1.2.0: the same screen | only the APK build; not run on a device |
| Title page | works | 1.1.0: Read opened the prequel | 1.2.0: choosing a chapter source | 1.1.0: one main button | flows_test, screens_test |
| Chapter list | works | 1.1.4: one chapter is one line | 1.1.5: searching for a chapter | 1.1.4: "Read up to this one" | feat114_test, qa115_test |
| Picture reader | works | 1.1.4: the place at a neighbouring page; remainder QA-86 | 1.1.5: Contrast, soft light | 1.1.0: slider and buttons at the bottom | reader_test, reader_screen_test |
| EPUB, FB2, PDF, CBZ books | works | 1.1.4: huge pictures in books | 1.1.0: themes and text size | open with one tap, nothing to change | formats_test |
| "Read comfortably" on sites | works | 1.1.2: paragraphs are not lost | 1.1.2: translation, search, reading aloud | 1.1.2: one button on the page | browser_test, qa112_screen_test |
| Chapter downloads | partly | 1.1.4: a replaced file, a full disk | 1.1.4: "Download the next 10" | 1.1.4: one action instead of ten | downloads_test, qa115_test; 1.2.0 finishes downloads with the app closed too, not checked on a phone; extension chapters wait for a launch |
| Shelf, collections, history | works | 1.1.4: reading is visible in Continue | 1.1.4: what you start goes on the shelf by itself | 1.1.4: nothing to mark | data_test, feat114_test |

## Watching and listening

| Function | State | Fixed | Improved | Simplified | Evidence and what remains |
|---|---|---|---|---|---|
| Anime: catalog and episodes | works | 1.1.4: one episode count | 1.1.4: offers the next one | 1.1.4: one tap to the next | anime_test |
| Narrations and YouTube channels | works | 1.1.0: double updates | 1.1.4: sleep timer | 1.1.0: a selection without a key | youtube_test, matching_test |
| Player for your own files | works | 1.1.4: only real recordings | place, speed, subtitles | 1.1.0: one queue | data_test; the video library is from 2023, SEC-64 |
| Browser | works | 1.1.4: files and windows only on a press | 1.1.4: safe search | 1.1.4: the bar fits on a phone | browser_test, web_place_test |
| Suggestions and AI advice | works | 1.1.0: offers are not lost | the answer is compared with the catalog | one question in your own words | ai_test |

## Together

| Function | State | Fixed | Improved | Simplified | Evidence and what remains |
|---|---|---|---|---|---|
| Rooms | works | 1.2.0: a participant received a place without a message type | 1.2.0: creator and observer | 1.2.0: "Take control back" with one button | rooms_test, room_client_test, shared_test |
| A shared chapter from a source | works | —: new function | 1.2.0 | 1.2.0: opens by itself if the source is there | shared_test |
| Shared browser, navigation and scrolling | works | 1.2.0: the page name lagged by one step | 1.2.0: the place as a fraction of the page | 1.2.0: one menu item, visible and can be turned off | browser_check: two windows on one PC, 28.12.2026; not checked with Android |
| Screen sharing in a room | works | —: new function | 1.2.0: three quality levels, full screen | 1.2.0: a button in the call, choosing a window | rooms_test, call_check: the picture reached the viewer on one PC; Android cannot share |
| Voice conversation | partly | —: new function | 1.2.0: each person's volume, devices, quality | 1.2.0: one button in the room | call_check: three connected on one PC; voice by ear and different networks not checked |
| My servers and invitations | partly | 1.1.x: roles, moving, attacks | 1.1.0: moving to another device | 1.1.0: a link instead of an address and ports | spaces_test, spaces_attack_test; two copies of data after a move, QA-34, SEC-20 |

## Translation, voice, studio

| Function | State | Fixed | Improved | Simplified | Evidence and what remains |
|---|---|---|---|---|---|
| Page translation by AI | partly | 1.1.3: the wrong bubble; 1.1.4: invented phrases | 1.1.2: translation right on the page | 1.1.2: turns on by itself for a foreign language | translate_test, qa112–qa114; CR-84, 85, 87, 92, 93 are open |
| On-device translation, no key | works | —: new function | 1.2.0: a fallback, a comparison | 1.2.0: one question, "How to translate?" | device_translate_test, a live check on Windows; Android not checked |
| Text recognition | partly | 1.1.4: a double check, slanted text | 1.1.2: correction by hand | works by itself | ocr_test; handwritten type is broken up, CR-84 |
| Reading aloud and voices | works | 1.1.0: wrong voice files | 1.1.0: ten offline voices | 1.1.0: a sample and installation with one button | voices_test; not the whole SPEC catalog was chosen |
| Narration studio | works | 1.1.4: projects longer than six hours | 1.1.0: matching voices to characters | 1.1.0: starts without thinking up a name | studio_test, qa2_studio_test |

## The app

| Function | State | Fixed | Improved | Simplified | Evidence and what remains |
|---|---|---|---|---|---|
| First launch and Home | works | 1.1.0 | 1.1.0: the question "what do you want to do" | 1.1.0: five sections instead of seventeen | simple_test, sections_test |
| Settings | works | 1.1.0: a reset does not erase data | 1.2.0: your own relay for sound | 1.1.0: rare things under Advanced | screens_test |
| Notifications and background checks | works | 1.1.5: the language of titles | 1.1.4: new chapters in the second language | 1.1.0: one digest | data_test; Android background work not checked on a device |
| Backup | works | 1.1.4: a large library does not freeze the window | 1.2.0: the TURN address and password are not included in a backup | by itself once a week | data_test, journey_test |
| Entry code | works | —: new function | 1.2.0: pauses after errors, the time limit is stored | 1.2.0: one window in Privacy | lock_test; the code does not encrypt files on disk |
| Anime age ratings | works | —: new function | 1.2.0: an unknown age is called unknown | 1.2.0: one switch, "Hide 17+ anime" | anime_test, a live request to Shikimori |
| Age labels for chapters, children's mode | none | no | no | no | CR-07: chapter catalogs do not state an age, and it must not be invented |
| Connected services | works | —: new function | 1.2.0: checked by a real request | 1.2.0: nine services on one screen | lock_test |
| Reading statistics | works | —: new function | 1.2.0: chapters finished per day | counted by itself | lock_test |

## Summary

works: 27, not checked: 1, partly: 5, none: 1. Functions in total: 34.
