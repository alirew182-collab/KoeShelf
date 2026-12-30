# Independent review of KoeShelf

[Русский](../CRITIC_REVIEW.md) · **English**

27 December 2026. All remarks were confirmed by **reading the code**; the app was not run. The reproduction steps below are what the code implies; where the result depends on the environment, this is stated. Line numbers were matched on 27 December at about 11:00 while the code was being edited: if they have shifted, search by method name. Paths are from `lib/`.

## Remarks

### K1. A new file gets another file's place, and the player may stop opening files — Critical
- **Where:** the file player, `features/player/local_player.dart:41, 119-133`.
- **Problem:** `open()` first changes `queue`, then `jump()` calls `_store()` again. The index is still old, the list is already new, and the engine holds the old file. The place of A is written to B. If the old index is beyond the length of the new list, `queue[index]` throws a `RangeError`; later calls to `open()` fail on line 120 until the program is restarted.
- **Reproduce:** play A to 10:00, open B — it starts from 10:00. Second case: listen to the third file of a title, then open a separate file from Home.
- **Fix:** save the place once before the replacement, then change `queue` and `index` together; in `jump()` save only when moving inside the same queue. `current` must check bounds.
- **Done when:** the test "A at 600 s → open B" leaves A = 600 and creates no record for B; going from a queue of 3 files to a queue of one throws no exceptions.
- **Second check:** fixed, there is a test.

### K2. Your own full-screen video cannot be stopped or closed with a button — High
- **Where:** `features/player/local_player_screen.dart:47-57, 82, 254`.
- **Problem:** media_kit's full screen is a separate route, and the controls are turned off (`NoVideoControls`). The keys are described on the route below and do not reach it: space, arrows and F do not work, Esc is not assigned. By the code, on Windows the only way out is Alt+←, on Android the system Back button. There is no pause anywhere.
- **Reproduce:** open a video, press "Full screen", then space, F, Esc. The keys' behaviour should be confirmed live.
- **Fix:** expand the video inside its own screen, as in `AnimeScreen`, or turn on media_kit's ready controls with Esc to exit.
- **Done when:** pause, seeking, volume, a visible exit, Esc and F work in full screen.
- **Second check:** fixed.

### K3. A backup silently loses data — High
- **Where:** `features/backup/backup_service.dart:51-62, 122-129`; the promise is in `features/settings/settings_screen.dart:428`.
- **Problem:** only `yt:` progress is saved. Missing: the place on sites (`web:`, `web_places`), saved anime episodes (`anime_videos`), history and statistics, the manual links and video edits themselves. The new tables `ChapterProgress`, `Bookmarks` and `DubProjects` are missing too: with them the loss will be more noticeable. The place in your own files and books is not included either, and this is not stated.
- **Reproduce:** add an episode to an anime and watch a video on a site, save a backup, restore it into an empty folder with `--data=…`.
- **Fix:** version 2 of the format with these sections, reading version 1 too. Match files by path, size and name, or list plainly what is not included. Do not put voice recordings in JSON: the studio needs its own archive.
- **Done when:** the test "export → empty database → import" compares all user tables; a new table without a decision about the backup fails the test.
- **Second check:** fixed: backup version 2, the test compares all tables.

### K4. "Reset settings" erases your own sites and anime episodes — High
- **Where:** `app/settings.dart:162-170`; `features/anime/anime_screen.dart:159`; `features/sources/sources.dart:145`; the dialog at `settings_screen.dart:475-479`.
- **Problem:** your own sites (`custom_sources`) and the last episode (`ep_…`) are in the settings table and are deleted. The dialog promises only that the library, channels and keys are kept and does not warn about the loss. There is no undo.
- **Reproduce:** add a site, open episode 5, reset the settings.
- **Fix:** add `custom_sources` and `ep_*` to what is kept at once; then move them into tables.
- **Done when:** after a reset the sites and episodes are in place, and the theme and speed are the originals.
- **Second check:** fixed, there is a test.

### K5. A video saved from a title page is left without chapters — High
- **Where:** `features/channels/channels_repository.dart:569`, `addVideo`; `features/matching/matching_service.dart:38-40, 204-227`.
- **Problem:** `assign()` sets `manual = true`, and the next `run()` takes only `manual = false`. `parsedTitle`, `chapterFrom` and `chapterTo` are not filled in. There is no chapter order, Next is unreliable, and finishing a video does not move the mark in the library.
- **Reproduce:** from a title page find a new YouTube video "Title chapters 1–50", press Save, look at the chapter caption.
- **Fix:** parse the title before `assign()`; separate a manual link to a title from a manual edit of chapters.
- **Done when:** such a video has chapters 1–50, and finishing it sets "watched up to 50".
- **Second check:** fixed.

### K6. The AI's suggestions disappear after the next update — Medium
- **Where:** `features/matching/matching_service.dart:52-79, 136, 162, 187-200`.
- **Problem:** an uncertain answer is written to `suggestedWorkId`, but the next `run()` parses the video again and usually sets it to `null`. The `ai:` mark prevents asking a second time. The request is spent, and there is no hint in "Not all titles were recognised".
- **Fix:** when the new match is empty, keep the earlier suggestion or take the id from `ai:<key>`.
- **Done when:** two runs in a row keep the suggestion; a test with a stand-in AI.
- **Second check:** fixed.

### K7. Merging cards loses notes or interrupts the update — Medium
- **Where:** `features/matching/matching_service.dart:165, 231-258`.
- **Problem:** if both cards are in the library, `UPDATE OR IGNORE` keeps the target one, and the second one's rating, notes and chapters are deleted by cascade. The AI does this by itself. If there is a subscription to both, updating `subscriptions` violates the primary key and breaks the pass. `web_places.work_id` stays on the deleted card.
- **Fix:** merge the fields (the higher chapter, both notes, favourite by "or"), move the subscription with `OR IGNORE`, update `web_places` and the new tables with `work_id`. When both have personal data, ask.
- **Done when:** a test with two records and two subscriptions loses nothing.
- **Second check:** fixed, there is a test.

### K8. "Limit for covers" limits nothing — Medium
- **Where:** `features/settings/settings_screen.dart:392-396`; `shared/widgets.dart:15-18`.
- **Problem:** only the settings screen itself reads `cacheMb`. On a phone with little memory this is a false promise.
- **Fix:** at startup and once a day delete old covers above the limit, or remove the setting.
- **Done when:** with a 100 MB limit the `covers` folder is no larger than 100 MB after cleaning.
- **Second check:** fixed: `trimCovers` at startup and once a day, there is a test.

### K9. A chapter made of one long picture is never counted as read — Medium
- **Where:** `features/reader/reader_screen.dart:99-126, 204`; `features/reader/ribbon.dart:51`.
- **Problem:** `_at()` exits if the page has not changed; for a file with one picture it is always 0. There is neither a place nor `chapterRead`. The place inside a long picture is not stored either. Also, `_store()` calls `ref.read` after an `await`, including from `dispose()`: if closed sooner than 600 ms, the chapter mark may be lost.
- **Fix:** save on opening and on reaching the end; store the fraction of the page (`ChapterProgress` already has the `part` field); take `libraryProvider` in `initState`.
- **Done when:** a CBZ of one picture is marked as read after scrolling and opens at the same place.
- **Second check:** fixed.

### K10. Views has no sites or anime — Medium
- **Where:** `features/library/history_screen.dart:20-36, 202`.
- **Problem:** the query is joined only with `videos` and `local_media`; the rest is dropped. The time of those views is in the statistics, so the figures do not match the list.
- **Fix:** join `web_places` and `anime_videos`, as in `player/resume.dart:59-74`.
- **Done when:** a RuTube view and a saved episode are visible in Views and open.
- **Second check:** fixed: sites and anime are visible and open.

### K11. A YouTube video closed quickly may play invisibly (Windows) — Medium
- **Where:** `features/player/youtube_view.dart:196-213, 224`; autoplay is line 21.
- **Problem:** `mounted` is checked before three `await`s but not after. If the screen is closed at that moment, `setState` throws into an empty `catch`, and the page is not released until the program exits. The window is short; it was not reproduced live.
- **Fix:** check `mounted` after `loadUrl` and call `releaseWebView(c)` in the `catch`, as in `web_player.dart:368`.
- **Done when:** 20 quick openings and closings leave no pages in the `_open` list.
- **Second check:** fixed in the code: the page is closed if the screen has gone. Quick closing was not checked live.

### K12. A large system font breaks the rows — Medium
- **Where:** `features/player/dubs_screen.dart:166` (118); `shared/hero.dart:105` (252); `features/home/home_screen.dart:245, 362`; `features/sources/sites_screen.dart:96`.
- **Problem:** the height is fixed while the text grows. By calculation the content stops fitting from a scale of about 1.5; Android allows up to 2.
- **Fix:** calculate the height through `MediaQuery.textScalerOf`.
- **Done when:** the screen test at scale 2.0 and width 360 passes without overflow.
- **Second check:** fixed: 25 screens at scale 2.0 and width 360 pass the test without overflow.

### K13. A download stays "Queued" without a reason — Medium
- **Where:** `features/downloads/downloads_screen.dart:227`; `features/downloads/download_manager.dart:159-172, 301-306`; `app/settings.dart:80`.
- **Problem:** "Wi-Fi only" is on from the start, but the row does not say so. The downloader does not watch the network; the queue wakes once every 15 minutes. A dropped connection gives "Failed", and you have to continue by hand.
- **Fix:** "Waiting for Wi-Fi" with the action "Download now", listening for network changes, up to 5 retries on a network failure.
- **Done when:** once the network is back, the download continues by itself from the same byte.
- **Second check:** fixed: "Waiting for Wi-Fi", "Download now", five retries from the same byte, there is a test. Not checked on a real mobile network.

### K14. Two channel updates can run at once — Medium
- **Where:** `features/channels/channels_repository.dart:376-389`, the start of `refreshAll`.
- **Problem:** `running` is checked at once but set after two `await`s. The program's startup and a manual update both get through: double requests to YouTube, which already answers with refusals.
- **Fix:** keep the current `Future` and return it to the second caller.
- **Done when:** two calls in a row give one set of requests.
- **Second check:** fixed.

### K15. The notification feed fills up with errors and cannot be cleared — Medium
- **Where:** `features/notifications/notification_service.dart:137-145`; `background.dart`, the 15-minute timer; `notifications_screen.dart`.
- **Problem:** the repeat key includes text with counters ("3 of 82", "5 of 82"). Each attempt with a new number is a new entry. Neither the service nor the screen can delete.
- **Fix:** the key "update error + date" with the text replaced, Clear, automatic deletion after 30 days.
- **Done when:** five failures in a day give one entry.
- **Second check:** fixed: one entry a day, Clear with undo, a 30-day period, there is a test.

### K16. "Play the next one" does not work in full screen (Windows) — Medium
- **Where:** `features/player/watch_screen.dart:134`.
- **Problem:** the condition `!full` silently cancels moving on in the most convenient viewing mode.
- **Fix:** load the next video in the same player, or leave full screen and move on.
- **Done when:** the next chapter starts without a person doing anything.
- **Second check:** fixed in the code: leaving full screen and moving on. Not checked live.

### K17. A database failure leaves a window with no explanation — Medium
- **Where:** `main.dart:47-66`.
- **Problem:** settings are read before `runApp` with no error handling. A damaged database, a full disk or a failed schema update (it is changing now) will prevent the interface from appearing.
- **Fix:** a "The database did not open" screen with the path, a retry and a hint; a copy of the database file before a schema update. Delete nothing automatically.
- **Done when:** with a damaged database file a clear screen is visible and the file itself is unchanged.
- **Second check:** fixed: the "The database did not open" screen, the copy `koeshelf.sqlite.v<version>.bak`. The copy was checked by a test and on a copy of the owner's database; the screen itself was not opened live.

### K18. Every file from Explorer opens a second process — Medium
- **Where:** `windows/runner/main.cpp`; `main.dart`, `_openFiles`.
- **Problem:** there is no check for a program already running. Two windows write to one database, two players sound together; the write may be locked (not checked).
- **Fix:** a named mutex per data folder and passing the path to the first window. Copies with different `--data` do not disturb each other.
- **Done when:** the second file opens in the window already running.
- **Second check:** fixed: a file lock in the data folder, files are passed to the first window; there is a test. Not checked from Explorer.

### Minor — Low unless stated otherwise
| No. | Place | Problem | Fix and criterion | Second check |
|---|---|---|---|---|
| K19 | `catalog/shikimori_api.dart:37` | An answer with `errors` turns into an empty list; recognition remembers "not found" for 14 days | Throw an error on `errors`; the `lookup:` mark is not set | fixed, there is a test |
| K20 | `catalog/catalog_screen.dart:455` | The filter compares the translated "RuRanobe" with the stored Russian name: in English mode it will be empty | The value is a constant, the translation only a caption | fixed |
| K21 | `player/local_player_screen.dart:148-150, 332` | Subtitles are read only as UTF-8; `setState` after an `await` without `mounted` | Take encoding detection from the reader; a cp1251 file is shown correctly | fixed |
| K22 | `works/work_screen.dart:788` | "Where to read" leads out of the app although it has its own browser | Open inside; the external browser as a second button | fixed |
| K23 | `matching/edit_match.dart:166-171` | The window closes on an error too, and the edit is lost | Close only on success | fixed |
| K24 | `matching/review_screen.dart:140-152` | Yes and "Do not match" change all videos with this title without undo | A message with Undo | fixed |
| K25 | `reader/zoom.dart:152`, `player/local_player_screen.dart:144` | Pages have no caption; for a screen reader the slider is a percentage, not a time | "Page N of M"; `semanticFormatterCallback` | fixed; not checked with a screen reader |
| K26 | `chapters/chapters_repository.dart:274-317` (new code, no screen yet), **Medium** | Chapter downloads ignore "Download over Wi-Fi only"; the queue lives in memory and is lost on closing | A shared network check and a queue in the database; on a mobile network the chapter waits | fixed |
| K27 | `chapters/chapters_repository.dart:160-169` | The comment promises not to delete a chapter you started, the code checks only downloaded ones: progress is left without a chapter | Check `ChapterProgress`; a started chapter stays in the list | fixed, there is a test |

## Scenarios (a mental run through the code)

| Who | What gets in the way |
|---|---|
| A newcomer | The first screen is clear. It is not clear that only your own files can be read inside. MangaDex chapters will help |
| An experienced reader | K9, no bookmarks; anime does not live in the library |
| An English speaker | K20. Changing the language also changes the narration language: this should be said, or the feed suddenly becomes different |
| A narrator | K1, K2 and K21 will hit the studio: it relies on the same player and subtitles |
| A tablet | The wide view starts at 840 points; in portrait there is the phone view, usable but without a two-page spread |
| A room guest | Not there yet. Clear "No connection", "The host has left" and "You do not have this file" are needed |
| Slow internet | K13, K15; the browser has light pages and a retry — good |
| A screen reader | K25. A screen reader's press in the reader arrives at the centre and opens the panels, so there is no dead end |

## Suggestions

The rule: **do not add six new sections**. There are already 14. Something new is an action on the title page, in the reader, in the player or in the browser.

| No. | Suggestion | Benefit | Effort | Upkeep | Speed | Connected with |
|---|---|---|---|---|---|---|
| P1 | MangaDex chapters as a "Read here" row in "Where to read"; the same reader | Very high | Medium | Medium: someone else's API | Load 2–3 pages ahead | `works`, `reader`, `Chapters` |
| P2 | A full backup and saving it automatically once a week, keeping 3 | High | Medium | Low | Unnoticeable | `backup`, all tables |
| P3 | "Listen from here" in the reader: a system voice, speed and sleep from the player, paragraph highlighting | High | Medium | Low | Small | `reader`, `local_player`, audio_service |
| P4 | Tabs, bookmarks and reading mode inside `/web`; open text as a strip, like a book | High | Medium | Medium | Up to 3 live pages, the rest asleep | `sources`, `ribbon`, `text_look` |
| P5 | Together in the player and reader: a room code, a shared position. Everyone opens the video themselves | High | Large | High: network, server | Small: commands only | `watch_screen`, `reader`, `resume` |
| P6 | The studio as a project of the title page: video, subtitles, tracks. Subtitle editing is its tab | High for authors | Large | High | Mixing in the background | `DubProjects`, `local_player` |
| P7 | "Recognise text" for one page, then editing and P3 | Medium | Large | Medium: models | Heavy: on request, with a cache | `reader`, TTS |
| P8 | Hints in place and one "How to do this" page in the settings instead of a guides section | Medium | Small | Low | None | `settings`, `welcome` |
| P9 | A shared Undo for matching, sites, episodes and links | Medium | Small | Low | None | `shared/widgets` |
| P10 | Anime in the library: status and episode in its own table | High | Medium | Low | None | `anime`, `library`, K4 |

**Order.** K1–K5 → P2 → P1 → P4 → P3 → P10 → P5 → P6 → P7. The backup before new tables with data, the player before TTS and the studio.

**Rooms: conditions.** Entry only by code, limits on attempts and message size, the server off by default and visible when on. Do not distribute files or streams. The YouTube player stays official and visible.

**What I would not do:**
- Downloading and cutting out YouTube sound, a hidden player — forbidden by the project's rules and YouTube's.
- A built-in list of pirate sites — the owner has already decided to add them personally.
- Cloning other people's voices — a risk to people and narrators, heavy models.
- Profiles, comments, a friends' feed — they need a server and moderation, and the budget is zero.
- Automatic OCR of whole chapters — battery, heat and poor text; only on request.
- A separate section for every new function — the phone's More would become a dumping ground.

## The developer's answer

| No. | Decision | Why and what was done |
|---|---|---|
| P1 | Accepted | MangaDex chapters on the title page, the same reader, downloading |
| P2 | Accepted | A full backup and an automatic one once a week; three are kept |
| P3 | Accepted | "Listen from here" with a system voice, highlighting, a sleep timer |
| P4 | Accepted | Tabs, bookmarks, history, reading mode; no more than three live pages |
| P5 | Accepted | Rooms of up to 20 people, the server is off by default |
| P6 | Accepted | The studio; export of WAV, SRT, VTT and a project archive. The program does not assemble video |
| P7 | Accepted | Recognition on request, on the device, with editing and a cache |
| P8 | Partly | The owner directly asked for a guides section, so there is one |
| P9 | Accepted | Undo for matching, sites, episodes, suggestions, the anime library, notifications |
| P10 | Accepted | The `anime_entries` table: a list, an episode count, notifications |

The rule "no new sections" was accepted in part: the owner asked for rooms, the studio and guides. Reading aloud and bookmarks did not become separate sections; they open from the library.
