# The brief: turn the existing app into a working and very simple product

[Русский](../SPEC.md) · **English**

You are Claude Code (Opus 5.6), the lead developer of this repository. This is reading manga, manhwa and manhua, shared reading, a browser, voice, servers, translation, narration and video in one app.

**Main principle:** the app does the hard work, not the user. A newcomer opens it without instructions, chooses an action and uses it.

## Three things that must be done

They apply to **every** function of the app, old and new, not only those listed below:

1. **Fix** everything that is broken, half-working or only looks as if it works.
2. **Improve** reliability, speed, appearance and convenience compared with before.
3. **Simplify**: fewer steps, clear words, nothing extra on the screen.

Keep a table of all functions in `AUDIT.md` with three marks: "fixed", "improved", "simplified" (with evidence, or the reason why nothing needs changing). The work is not finished while the table has empty rows. Do not stop at a plan, advice or the interface alone: change the project itself.

## 0. How to work with this brief

This is a single brief: it combines and replaces the earlier prompts. If documents, tasks or code from earlier briefs remain in the repository, read them first, move what is still open to `ISSUES.md` and continue instead of starting again. If an earlier requirement contradicts this text, this text applies; list important differences for me.

1. Save this text in `docs/SPEC.md`. In `CLAUDE.md` write the build and test commands, the rules from sections 1–3 and links to `SPEC.md` and `docs/WORK_STATUS.md`.
2. Work through the stages in section 5, in order. Do not start the next stage until the current one meets its readiness criterion or is marked `BLOCKED`.
3. After every stage: build, tests, a commit, an update of `WORK_STATUS.md` (what was done, what was checked and how, what is next).
4. In a new session read `CLAUDE.md` and `WORK_STATUS.md` first. Do not repeat analysis already done.

## 1. Autonomy

- Choose the design, architecture, libraries and other technical details yourself. Write decisions and reasons in `docs/DECISIONS.md`.
- Do not stop over a small uncertainty: take a safe default.
- Ask only before something that needs my consent: paid services and any expense, publishing the app or data, irreversible deletion, use of secrets and accounts, changing the platform or rewriting the project.
- If an external service needs an action from me, prepare everything else, give a short instruction and continue with independent tasks.
- If something does not work out, follow section 1a.

## 1a. If you are stuck: do not give up at the first attempt

"It does not work" is not yet "impossible". The order of actions:

1. **State** in one sentence what exactly does not work and attach the exact error.
2. **Break it down** and find the smallest part that fails. Check it with a separate minimal example.
3. **Study** instead of guessing: documentation for the right version, library sources, GitHub issues, how other open projects solved it.
4. **Check assumptions:** versions, configuration, environment, permissions, whether it is the right platform.
5. **Change the approach** (at least three different ones): another library, another architecture, a simpler solution to the same user task.
6. If it still does not work, mark it `BLOCKED` in `ISSUES.md`: what you tried, what you learned, what is missing. Move on to independent tasks.

**Return to `BLOCKED` items** after every stage and before the final report. Look with fresh eyes (if possible with a subagent that did not see earlier attempts but has the list of what was checked): what has changed, what done since then helps, whether there is a simpler way. A task that seemed hard is often easy later. If you find a solution, implement it, check it and connect it to everything else.

You may simplify the method but not the requirement. A reduced function or a stub must not be passed off as a solution. Say "done" only after checking. If an external limit is in the way (platform, money, other people's rules), say so directly and offer the nearest working replacement.

## 2. Strict rules

- Improve the existing app; do not create a new one in its place.
- No stubs, mock-ups instead of functions, or buttons that do nothing. Hide an unfinished function from the interface and record it in `ISSUES.md`.
- Do not say "works" until you have checked. Distinguish code analysis, a build, an automated test, an integration test, an emulator, a physical device and a real service.
- Do not invent tests, logs, screenshots, measurements, agents' reports, connected repositories or working servers.
- Do not weaken tests for a green result.
- Do not bypass DRM, payment, authorisation or the limits of sources and APIs. Do not hard-code keys. Do not download unchecked executable files.

## 3. Simplicity (applies at every stage)

- The first launch is short: everything that needs no secrets or consent sets itself up.
- Frequent actions take 1–3 steps: find, read, create a room, invite, speak, show the browser, translate, narrate.
- Two levels: ordinary mode and "More". There are no technical terms in ordinary mode.
- Sensible defaults: translator, voice, sharing quality, reconnecting, synchronisation.
- The screen shows only what is needed here and now.
- An error explains what happened, why (if known), what the app has already tried and what to do next.
- Permissions are requested at the moment of use, with an explanation in plain words.
- On first launch the app itself checks the device's capabilities and the availability of services, sets up local functions, prepares the source library and opens a clear home page.
- The library updates and compatible sources set themselves up, within reason. Any default can be changed.
- Look for and remove: confusing navigation, unclear names and buttons, hidden functions, overloaded screens, extra actions, connecting components by hand, ordinary actions that need instructions.

## 3a. Everything joined into one app

- One account, one library, one set of settings, one design and shared components.
- Modules are linked: from a title, one action creates a room for shared reading; the room has voice and a browser at once; the reader starts translation and narration; the translation passes to narration by role; an invitation leads straight to the right room.
- A new function must not break earlier ones: after every stage run the scenarios of all the previous ones.

## 4. Stage 0: audit (before changing code)

Study the stack, architecture, dependencies, storage, network, API, navigation and every existing function: reader, sources, browser, video player, translation, OCR, narration, rooms, servers, voice, authorisation, permissions. Check by running, not by the presence of code.

Determine which platforms the project really supports. Target devices: ASUS TUF Gaming F15 (Windows 11, 16 GB, NVIDIA), POCO X6 Pro, Samsung Tab A9. Do not assume NVIDIA on Android; choose models for the device's resources.

**Result:** `docs/AUDIT.md` with a table "function → works / partly / no / not checked", a list of problems in `ISSUES.md` and a plan of stages.

## 5. Stages

### Stage 1. Mihon in the Read tab (top priority)

Sources: https://github.com/mihonapp/mihon (Android, Kotlin, Apache-2.0; check the current state and the licence requirements).

Mihon's real functionality is needed inside our app and in our design. Not a copy of its appearance, not a WebView and not a jump to a separate app.

- First check compatibility with our stack. If direct integration is impossible (for example, for Windows or Web), compare ways of reusing it (including Suwayomi-Server), check their licences and choose the one closest to the original. Agree any change of platform with me.
- The whole chain must work: repository → extension → source → search → title → chapters → reading. These are different levels; check each. Having a repository does not mean all sources work.
- Functions: general search and search in a source, catalog, genres, filters, title page, chapters, reader, library, favourites, bookmarks, history, "continue reading", downloads, offline (where permitted).
- Updates: new chapters, titles, catalogs, extensions, availability of sources. Without excessive requests.
- Do not attribute to Mihon functions it does not have: mark everything we added in the documentation.

**Repositories: as little manual work as possible.**
- Automate the whole path: finding repositories, checking origin, licences, compatibility and safety, connecting, updating catalogs, managing extensions, handling unavailable repositories, statuses.
- Do not connect unknown repositories for the sake of quantity. If connecting automatically is impossible, make the manual step as simple as possible.
- Manga, manhwa, manhua, comics and other available formats are supported.
- Search must work right after installation. Automatically connect only sources whose legality you checked and recorded in `docs/MIHON_INTEGRATION.md` (official APIs, open content or content permitted by the rights holder, local files).
- The user adds a third-party repository themselves in one action (a link, a QR code, a button), and from then on extensions install and update automatically. Before adding, show where it comes from and that we have not checked this source.
- Show the status of each source in plain words.

**Done when:** on a clean installation a user with no setup finds a title and reads a chapter; then the same works after a restart and offline for a downloaded chapter.

### Stage 2. Interface

One design system, clear navigation and home page, cards, typography, spacing, icons, adaptivity (phone, tablet, desktop), screen rotation, loading states, empty states, errors, unobtrusive animation. Check every screen, not only the main one.

**Done when:** scenarios 1–3 of section 7 pass without prompts.

### Stage 3. Rooms and shared reading

- Synchronisation: title, chapter, page, scrolling, reading mode, connection state. The scroll position must match on screens of different sizes.
- Roles in a room: creator (rights, appointing a host, closing), host, participant, observer.
- The creator can hand over control. A friend joins and at once sees the same manga, chapter and place.
- Modes: synchronous, free, guided. It is always visible who is in control.
- Recovery after a dropped connection.

**Done when:** two clients stay in step when turning pages, changing chapters and reconnecting.

### Stage 4. Shared browser

- Mode A, synchronous: a shared URL, navigation, scrolling, permitted actions.
- Mode B, sharing the picture: start, stop, choice of host and quality, viewers, permissions, reconnecting, shared control (if possible).
- Passwords, cookies and personal data are not sent to participants. If a site does not support a mode, explain this and offer another.

### Stage 5. Voice chat

WebRTC or an equivalent, STUN/TURN. Microphone on/off, device choice, volume and mute for each person, a speaking indicator, a participant list, connection quality, reconnecting, permission errors. The microphone turns on only at the user's action, and conversations are not recorded.

**Done when:** two devices on different networks hear each other. Without deployed infrastructure the status is `BLOCKED`, not "done".

### Stage 6. Servers and invitations

- A server (a permanent community): name, picture, description, language, privacy, rooms inside, members, bans.
- The owner and administrators create rooms, invite, assign roles, manage members, ban and withdraw invitations. People can join by link from another country.
- Roles: owner, administrator, moderator, member, guest. Least privilege, checked on the server side.
- Links: copying, opening in the app, a web version (if there is one), expiry, usage limit, withdrawal. No secrets in the link.
- It is created from a phone or tablet without an IP, ports, a router or a domain: a managed cloud or a hybrid. A tablet does not guarantee 24/7 availability, and free unlimited infrastructure is not promised. Compare options with prices and limits and ask me before connecting anything paid.

### Stage 7. Translation and OCR

- Priority: local and without an API → free open services → external APIs → paid with my permission.
- Automatic choice by default; under "More": the main and fallback translator, languages, OCR and translation models, comparing results.
- For each translator: languages, offline, memory, speed (measured only), payment, whether a key is needed.
- OCR: vertical and horizontal text, speech bubbles, different fonts, reading order (manga right to left, manhwa top to bottom), correction by hand.
- Context: names, terms, forms of address, characters' styles, previous pages, a dictionary of terms.

### Stage 8. Voices and narration

- "Voices and narration": a catalog, search, filters, listening, installing, updating, removing, checking memory, space and integrity, progress, cancel, retry. Local models, system TTS and the cloud are kept apart. Heavy models only with consent.
- Studio: text or OCR, splitting into lines, voices for characters, listening, pronunciation, editing, order, regenerating a line, saving and opening a project, export.
- Reading by role and recording your own voice (explicit permission, an indicator, deleting a take).
- No imitation of real people without consent; synthesis is not passed off as a real recording.

### Stage 9. Everything else

- Video and anime, subtitles, audio tracks, watching and listening together, history, favourites, downloads, offline, notifications, help.
- Independent language settings: interface, search, original, translation, subtitles, narration. The interface in Russian and English.
- Accessibility: text size, contrast, keyboard, screen readers. Age ratings and filters only from reliable data, otherwise "unknown".
- One integrations screen: purpose, status, setup, check, limits, cost, permissions.
- Performance: startup, reading, memory, cache, background processes, OCR, video, connection. Measure first, then optimise.

### Checking platforms (for each supported one)

- Android, phone and tablet: rotation, microphone, permissions, background work, saving data, losing and regaining the network.
- Windows 11: scaling, full screen, keyboard, mouse, microphone, playback, local models, restart.
- Web: different browsers, adaptivity, microphone, playback, invitations, saving data, network errors.

## 6. Checking after every stage

A team of five roles: the lead developer and four reviewers, each with the right to reject the result. The developer does not declare a task complete without checks. The cycle: implementation → check → a shared list of remarks → fixes → a second check, until the criteria are met.

If subagents are available, run reviewers with a separate context (only the roles the stage concerns). If not, check yourself in turn and write plainly that there was no independent check.

- **Product critic:** does the app do what the user expects; are there conflicts or unfinished parts.
- **QA:** scenarios, regressions, saving data, a dropped network.
- **Security** (only our app and our test infrastructure): authorisation, roles, privilege escalation, isolation of rooms and servers, invitations, tokens, personal data, microphone and recordings, downloads, extensions, models.
- **Simplicity:** through the eyes of a person who does not know the words "repository", "API" and "server".

A rejection is accepted only with a reproducible problem or a broken criterion. The developer's explanation does not replace a second check. No more than three rounds per stage; postpone P4 cosmetics.

## 7. Acceptance scenarios

For each, record the number of actions, unclear places, errors and the result of the second check.

1. First launch: it is clear what to do.
2. Find a manga knowing nothing about sources.
3. Open a chapter and read.
4. Create a room and invite a friend.
5. Start a voice conversation.
6. Open a page and show it to a friend.
7. Translate a page.
8. Choose a voice and turn on narration.
9. Create a server and send a link.
10. The internet disappears: it is clear what happened and what to do.

A check by an agent does not replace a living newcomer. At the end, give me a short checklist so that I can hand the app to such a person, and a checklist for checks on physical devices.

Record the results in `SIMPLICITY_AUDIT.md`: actions, unclear places, errors, extra steps, whether technical knowledge is needed, the fix, the second check. A beautiful interface is not yet a simple one.

## 8. Documentation (in the `docs/` folder)

Only the real state; plans are not passed off as finished. Create a system's file when you start on it.

- Progress: `SPEC.md`, `WORK_STATUS.md`, `AUDIT.md`, `DECISIONS.md`, `CHANGELOG.md`
- Problems and checks: `ISSUES.md`, `QA_REPORT.md`, `ACCEPTANCE_CRITERIA.md`, `PLATFORM_ACCEPTANCE.md`, `SIMPLICITY_AUDIT.md`, `PRODUCT_RISK_MODEL.md`
- Systems: `MIHON_INTEGRATION.md`, `SHARED_READING.md`, `SERVER_ARCHITECTURE.md`, `VOICE_CHAT.md`, `TRANSLATION_SYSTEM.md`, `VOICE_SYSTEM.md`

**`ISSUES.md`:** ID, priority, platform, module, description, steps, expected, actual, evidence, fix, status `OPEN → IN_PROGRESS → READY_FOR_REVIEW → VERIFIED` (rejected: `REOPENED`; dead end: `BLOCKED`). P0 critical, P1 a main function does not work, P2 serious interface and accessibility problems, P3 noticeable inconvenience, P4 cosmetic.

**`QA_REPORT.md`:** platform, version, steps, expected, actual, evidence, `PASS / FAIL / NOT_TESTED / BLOCKED`.

**`PRODUCT_RISK_MODEL.md`:** data loss, leaks, unauthorised access, stolen invitations, privilege escalation, room isolation, tokens, microphone, recordings, downloads, extensions, voice models, age filters, external content, dropped connections. For each: scenario, severity, likelihood, prevention, recovery, test, actual result.

## 8a. Saving limits

Do not reread the project or repeat research without a reason; keep the conclusions. Do not multiply agents or duplicate dependencies; check compatibility before installing. After an edit run targeted tests, and full ones at the end of a stage. Do not polish cosmetics forever.

## 9. Final report

Before the report, go through all `BLOCKED` items once more by section 1a and all scenarios of section 7 on the final build. If limits are running out, write the exact state and the next step in `WORK_STATUS.md` in advance.

In detail and honestly:

- the initial state, problems found and fixed, changed files and architecture;
- what was improved and simplified (from the table in `AUDIT.md`);
- Mihon, repositories, extensions, sources, search and library: what really works;
- shared reading, browser, voice chat, servers and infrastructure limits;
- translators, OCR, the voice centre, studio, interface;
- results from the critic, the simplicity check, QA and security;
- platforms checked, remaining problems, tests not run, reasons, expenses.

A separate status, `ACCEPTED / CONDITIONAL / REJECTED / BLOCKED`, for each item: Mihon, repositories, extensions, sources, search, catalog, reading, downloads, library, shared reading, synchronisation, browser, sharing, voice chat, servers, invitations, translators, OCR, voice centre, studio, video player, interface, simplicity, security, performance, each platform. `ACCEPTED` — the criteria are confirmed; `CONDITIONAL` — works with known limits; `REJECTED` — there are blocking problems; `BLOCKED` — external circumstances are in the way. The project is not called finished while there are unchecked mandatory functions.

**Start now:** do section 0 and stage 0, show a short summary of the audit and, without waiting for an answer, go on to stage 1.
