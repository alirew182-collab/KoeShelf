# Work status

[Русский](../WORK_STATUS.md) · **English**

Version 1.4.4 of 30 December 2026, files in `dist/1.4.4/`. The same version is on GitHub, built without the key. Earlier versions are next to it, each in its own folder. They contain the AI key: only builds made with `-Public` may be given out.
Full run for 1.4.4: 932 passed, 12 skipped (live checks), 0 failed.

## SPEC stages

| Stage | State |
|---|---|
| 0. Audit | Done: [AUDIT.md](AUDIT.md) |
| 1. Mihon sources | Done. Counting 18+, 1234 sites on Windows (30 December 2026) and 1317 on Android (29 December 2026) opened without signing in, plus 69 and 66 through Access. Genres and type were checked live on Windows. Android means the emulator. See [MIHON_INTEGRATION.md](MIHON_INTEGRATION.md) |
| 2. Interface | Reviewed from screenshots, the critic's remarks fixed. See [SIMPLICITY_AUDIT.md](SIMPLICITY_AUDIT.md) |
| 3. Rooms | Done, tests passed. You can start from a title page. See [SHARED_READING.md](SHARED_READING.md) |
| 4. Shared browser | Checked in two windows on one computer. Screen sharing only from Windows |
| 5. Voice | A connection of three participants on one computer was checked. Audibility and different networks were not. See [VOICE_CHAT.md](VOICE_CHAT.md) |
| 6. Servers | Compared with the SPEC; options and prices are in [SERVER_ARCHITECTURE.md](SERVER_ARCHITECTURE.md) |
| 7. Translation | On the device and through AI, a name dictionary. See [TRANSLATION_SYSTEM.md](TRANSLATION_SYSTEM.md) |
| 8. Voices and studio | Compared with the SPEC: [VOICE_SYSTEM.md](VOICE_SYSTEM.md) |
| 9. The rest | Services, an entry code, statistics, anime age ratings. There is no children's mode or age rating for chapters |

## Next steps

1. The owner's check on a phone and a tablet: the list is in [SIMPLICITY_AUDIT.md](SIMPLICITY_AUDIT.md). In particular: pressing a notification while the app is closed (QA-127), the snapshot in the recent apps list (SEC-74).
2. Our own APK signing key (SEC-17): after changing it, the old version has to be uninstalled, so data must be backed up first.
3. An independent second check of the last round of fixes.

## In progress: the brief of 29 December 2026
The text is in [SPEC_ACCESS.md](SPEC_ACCESS.md).
- Done: checked YouTube and VK Video, chapter translation on Android, players on Windows. Fixed QA-190–QA-195. Full run: 856 passed, 7 skipped.
- Done: English sites only in English mode, English anime titles, the Access tab (Auto, ByeDPI, Tor with bridges, VPN, proxy), light and dark themes captured section by section.
- Checked on Windows and in the Android emulator: ByeDPI, Tor, Auto; on Android also a dropped connection and a restart. VPN was checked on our own WireGuard server.
- Done: surveyed all non-18+ sites in all languages, fixed MangaLib and SlashLib on Windows, paid chapters, return of lost sites.
- Done: a critic and a security review looked at 1.3.0 separately from the developer. Fixed SEC-86–SEC-91, SEC-93–SEC-95, CR-116–CR-120. They did not look at the fixes again.
- Done (1.4.4): the "18+ only" filter, the whole list of sites through "Show more", a second live run over all sites on Windows (QA-226, QA-227).
- Done (1.4.3): a studio project is saved when the app is closed or minimised (QA-225); the tests wait until the player has closed. The emulators were removed from the computer: there is nothing to check Android on.
- Done (1.4.2): Windows keeps the sound library loaded, so closing a player without a sound device does not crash the program (QA-224). The app itself has not been checked on a computer without sound.
- Done (1.4.1): excluding genres, types and categories, 18+ included; checking 18+ titles before showing them; 19 sites removed. The critic and security reviewed the code twice, a tester went through Android. The fixes from the second pass were not reviewed again.
- Remaining: CR-128, CR-132, SEC-92 (the gateway has no password against other programs on the device), SEC-96.
- Not checked: a real Proton VPN file, WARP, Tor bridges on Android, a real phone. Not solved: QA-197, QA-200.

## Done in 1.2.8
- Watch and the players were walked through on Android in the emulator. Fixed QA-185–QA-189.
- Not checked: full screen on RuTube and VK Video.

## Done in 1.2.7
- Sound in conversations and recordings was measured with a real microphone. Fixed QA-184.

## Done in 1.2.6
- Android was checked in MuMu together with Windows: rooms, conversation, reading aloud, studio. Fixed QA-143, QA-174…183.
- The main point: APKs 1.2.0–1.2.5 closed at the first sound (QA-174). The build script now checks the icons.

## Done in 1.2.5
- Android: reading sites did not open at all (QA-165…168); fixed and checked in the MuMu emulator.
- Downloading several chapters and offline reading (QA-171), a quick swipe (QA-169), Russian titles (QA-170).

## Done in 1.2.4
- Sites that do not let the app in are not offered. 34 sites for reading in Russian were rechecked live on Windows: all opened.

## Done in 1.2.3
- Windows: fixed the first preparation for reading (QA-162). Earlier live checks used a ready program and did not see this.
- Rooms: "Connect the same sites?", the chapter and page for a friend (QA-163). The check is `scripts/dev/read_check.dart`.
- Sites with a robot check were moved behind a button; another site is offered instead.

## Done in 1.2.2
- Sites: the real reason for a refusal and a button for what to do; sign-in, settings and disconnecting; a check right after connecting.
- Critic, security review and tester: CR-107…115, SEC-79…84, QA-145…161 fixed.
- Left on sites: signing in with a real account was not checked; MangaLib and SlashLib could not be read on Windows (a Suwayomi error).

## Done in 1.2.1
- Read is a separate place: the Keiyoushi list is connected from the start, and the section is empty until a site is connected.
- Sites filtered by language (several allowed), a site choice at the top, its titles, search and the site's own filters.
- A separate manga page with that site's chapters only, reading without the translator.

## Done by 1.1.5
- Sections, first launch, title page, reader, settings and help were simplified following the critic's remarks.
- My servers: creation, invitations, roles, rooms, moving. See [SERVER_ARCHITECTURE.md](SERVER_ARCHITECTURE.md).
- Offline voices and narration. See [VOICE_SYSTEM.md](VOICE_SYSTEM.md).
- Findings of the three reviewers were fixed, except those postponed below.
- If there is no chapter in your language, it opens with translation on the page. A browser for reading in two languages.

## Postponed
- Handwritten type is not fully readable: such lines stay in the original (CR-77, CR-84, CR-85). The AI conveys the meaning of some lines inaccurately (CR-93).
- The video library is from 2023: media_kit has no newer build (SEC-64).
- Several large pictures on a harmful page take a lot of memory for a few seconds (SEC-53).
- Keys on Windows are in an unencrypted file (SEC-15).
- The APK is signed with a debug key: we do not have our own yet (SEC-17).
- After moving a server you must disconnect the old device yourself (QA-34).
- Download page: https://github.com/alirew182-collab/KoeShelf/releases, every version since 1.0.0.
- The project page, release notes and all documents exist in Russian and English. Code comments and commit messages are in Russian.
- The GitHub check: formatting and analysis on Ubuntu, tests on Windows in three parts. It skips live checks of services.

## Not checked
- Android phones and tablets.
- Twenty participants over the internet from different countries.
- Real people of different ages: a critic checked the profiles, not live participants.
