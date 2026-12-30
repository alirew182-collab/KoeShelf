# The brief of 29 December 2026: languages, Access, finishing

[Русский](../SPEC_ACCESS.md) · **English**

Translated from the owner's own words. Before the stages, the owner asked for YouTube and VK Video, chapter translation and the Windows players to be checked and for whatever was found to be fixed.

ROLE
You are the lead developer and tester. You are finishing my existing app for anime, manga, manhwa and manhua. It has or plans: real integration with Mihon, shared reading, voice chat, servers, translation and narration.

MAIN GOAL
Bring all functions to the highest quality: everything really works, quickly, beautifully and very simply for the user.

WHEN TO START
After all current tasks are finished.

ORDER OF WORK
1. Study the whole project: stack, platform, architecture, dependencies.
2. Build it and write down what is already broken.
3. Make a plan and a task list.
4. Work in stages. Build and check after each one.
5. Do not break what works; commit before large changes.
6. Decide small things yourself and write them in the report.

STAGE 1. SOURCES BY LANGUAGE
- A choice of "Russian / English" on first launch and in the settings.
- English: English-language sites and extensions for anime and reading. They appear only in this mode.
- Russian: everything stays as it is now.
- The list, search and suggestions update as soon as the language changes.
- Check every source: opening, search, chapters, episodes, video. Official services first.
- History, bookmarks and favourites are not lost when the language changes.

STAGE 2. FULL LOCALISATION
- In English everything Russian changes to English: interface, menus, buttons, dialogs, errors, notifications, hints, descriptions, genres, dates, servers, translation, narration, services.
- Move all strings to localisation files.
- Search the code for any remaining Russian text.
- Check that long strings do not break screens.
- Do not translate users' messages and names.

STAGE 3. THE ACCESS TAB
A screen on the principle of Tor Browser: a large Connect button, a progress scale, status, speed, a log, bridge settings. A design of our own, without the Tor logo or name.

Modes:
1. Auto: tests the modes and turns on the fastest that works, switches when the connection drops.
2. ByeDPI: a local SOCKS5, ready profiles, automatic choice of strategy.
3. Tor: Arti or tor-android, obfs4, Snowflake and meek bridges, entering your own bridges.
4. VPN: Proton VPN Free (no traffic limit) through a WireGuard config, Cloudflare WARP, importing your own configs, clear instructions.
5. Proxy: SOCKS5/HTTP, the free Tor proxy, import, checking delay and speed.

Rules:
- It applies only to this app: requests, WebView, player, downloads, extensions.
- DNS also goes through the chosen mode.
- If the bypass is on and it drops, do not send traffic directly without a warning.
- Everything is free. Respect licences and the services' terms.
- Do not connect random public proxies: they may steal data.
- Keep passwords and configs in protected storage and do not write them to the log.
- The chosen mode is kept after a restart.

STAGE 4. MAIN FUNCTIONS TO THE MAXIMUM
- Mihon: extensions, sources, catalog, search, chapters, downloads, offline, updates.
- Reading: page-turning modes, webtoon, zoom, progress, smoothness.
- Anime: video quality, subtitles, continuing from the same place, the next episode.
- Reading and watching together: rooms, invitations, synchronisation, reconnecting.
- Voice chat: clean sound, turning the microphone off, participants' volume.
- Servers: creation, roles, moderation, data protection.
- Translation and narration: accuracy, voice choice, speed, cache.
- For modes that do not support voice (Tor does not carry UDP), switch to a suitable one.

STAGE 5. DESIGN AND CONVENIENCE
- Any main action in 1–3 presses.
- One style, light and dark themes.
- Clear loading, empty-screen and error states with a Retry button.

STAGE 6. CHECKING
- Find and fix all bugs, crashes, hangs and memory leaks.
- Write automated tests for key functions.
- Go through all scenarios: both languages, all access modes and none, slow internet, a dropped connection, first launch, updating.
- Make sure other apps do not go through the bypass.
- Rebuild, improve, check, recheck and rebuild again.

READINESS CRITERIA
- The build passes without errors.
- Every item is checked in practice; there are no stubs or fake buttons.
- Do not write "done" until it is. If something does not work out, try other ways and show the result honestly.

REPORT
A table by item: done, how it was checked, result. Separately: fixed bugs, what I need to set up myself and where the build is.
