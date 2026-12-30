# Mihon sources in the Read section

[Русский](../MIHON_INTEGRATION.md) · **English**

As of 29 December 2026. Mihon is an Android app under the Apache-2.0 licence. Its extensions are separate APKs, each able to read one or more sites.

## How it works here

| | Android | Windows |
|---|---|---|
| What runs the extension | The app itself, `Extensions.kt` | Suwayomi-Server v2.4.2373 (MPL-2.0) and Java from Adoptium |
| What is downloaded | Nothing extra | 232 MB once, after consent |
| Connection | Inside the app | 127.0.0.1, a random port and a password for each launch |
| When it runs | During a request | Starts by itself, sleeps after 10 minutes, closes with the app |

Both engines sit behind one interface, `ExtensionEngine`, one repository, `ExtensionsRepository`, and the same screens. Source numbers and chapter addresses are identical on both platforms, so a chapter from a backup opens on another device.

## What came from Mihon and what is ours

- From Mihon: the source interface (`source-api`) and the network helpers that extensions rely on. They are in `third_party/mihon_api` with the licence.
- Ours: loading and checking extensions, screens, search, links to title pages, downloads, reading, translation, rooms.
- Not carried over: the Cloudflare bypass and tracker accounts.

## What a person does

1. Read → "Connect a site". On Windows the program for sources is downloaded once; the button shows the size.
2. The Keiyoushi site list is already connected (`defaultRepo`). Its key is recorded in the app, and a list with a different key is not accepted. A list you removed does not come back by itself. Your own list: "Add by link", the button on its page, or a QR code.
3. Reading languages are ticked with buttons (`manga_langs`); `store_index.dart` reads the sites' languages from `index.pb`. Press Connect next to a site, then Read: the site choice at the top, its titles, search and filters, the page `/manga/<number>`, chapters.
4. From Read a chapter opens without translation, and neighbouring chapters come from the same site (`?plain=1`).
5. Lists and extensions update themselves once a day.

If a title has no chapters in MangaDex, the app looks for it in connected sources by itself and takes only an exact title match. To do it by hand, use "Choose a chapter source" on the title page.

## Built-in sources whose legality was checked

| Source | Why it is allowed | How it is connected |
|---|---|---|
| MangaDex | An official open API, free, with credit to the translation team | Built in |

The Keiyoushi list is connected at the owner's request. It is someone else's catalog: the legality of its sites was not checked, and no site installs itself. This decision must be reviewed before the app is published.

## Protection

- A repository is accepted only over https.
- Android: an extension's signature is matched against the repository key; without a key the extension is not installed.
- Windows: Suwayomi does not check the signature. The app rejects a repository without a key but will not notice a file swapped inside the repository. This is a remaining risk.
- An extension runs with the app's permissions. This is stated before connecting.
- A source with a robot check offers to find the same manga on another site. The check is not bypassed. Such sites were removed from the ordinary list (`asksCheck` in `proven.dart`).

## What was checked

| Check | Result |
|---|---|
| Windows: repository → installation → filters → search → chapter → restart → clean device, with the real Suwayomi and our own test extension | PASS |
| A downloaded chapter without the engine or network, failure of one source, languages, forged addresses | PASS, tests on a stand-in engine |
| Android: the loader, 48 non-18+ sites, the MuMu emulator (Android 15) | PASS: 38 opened down to a picture. Not checked on a real phone |
| Windows: the real Keiyoushi list (1838 extensions, 71 readable in Russian) and the AComics site: filters, popular, chapters, a page | PASS, `test/live/keiyoushi_test.dart`, 29 December 2026 |
| A real extension's signature matches the list's key | PASS, one file, `apksigner` |
| All non-18+ sites in the list in all languages: 1331 on Windows, 1329 on Android | Opened down to a picture without signing in: 900 on Windows and 31 more through Access, 954 on Android and 35 more. The list is in `proven_data.dart` |

## Russian sites in the list, 29 December 2026

69 of 71 were checked, on Windows. All of them connect. 18+ sites were checked later, see below.
- Opened down to a chapter page: 37, counting MangaLib and SlashLib after the fix.
- Sign-in needed: all of MintManga; certain titles on ReadManga, SeiManga, SelfManga and Usagi.
- MangaLib and SlashLib opened a browser page only to ask whether the person had signed in. On Windows we now answer in the extension's own setting that this is a guest. Publishers' chapters there are paid.
- Ask for a robot check: WebOfComics; Com-X, on Windows only.
- Did not answer or returned an error: Manga Multi, Niadd, Manga Ball, NovelCool, MangaChan, Comico.moe, CloudInsect. Swarm has no chapters.

## All sites in the list, 29 December 2026

Without signing in, checks or settings: connect → list → chapters → page → picture → search. Those that failed were checked twice. To repeat: `test/live/russian_sites_test.dart` (`SITES_LANG=*`) and `scripts/dev/android_sites.dart`, then `scripts/dev/proven.py`.
- Senkuro: 10 titles, the first, middle and last chapters — all 30 opened.
- Senkuro and MangaLib were also walked through on the app's screens: find → Connect → catalog → title page → page (`test/live/app_sites_test.dart`; Senkuro also in the emulator).
- Russian: WebOfComics (robot check), MintManga (sign-in) and MangaChan (the site answers 502) did not open; on Windows, Com-X (a check) did not either.
- Silent directly but opened through ByeDPI: almost all sites on `blogspot.com`. In the list they are labelled as opening once Access is on.
- Failures on Windows (400 sites): 156 — a robot check, 41 — a 403 refusal (some admit only visitors from Japan), 12 — sign-in, 24 — need a browser page, about 90 — the site is closed, empty or has moved; the rest are faults in the extensions themselves and self-hosted servers that need an address.
- A browser page inside Suwayomi (another 268 MB) was tried: of 26 sites it opened MangaFire, Coffee Manga and YupManga, and the second time it crashed on MangaFire. We are not enabling it.
- A newer preview of Suwayomi, 2.4.2539, was tried on 18 failing sites: it helped two (DaysNeo, Manben). We will not take a preview build for them and will move when a regular release comes out.
- "Connect a site" shows the sites that opened on this platform. The rest are behind a button or found by name.
- 18+ sites (29 December 2026, 1.4.0): of 507 on Windows, 382 can be read, 35 of them through Access. Of 504 on Android, 394, 31 of them through Access. The rest ask for a robot check or sign-in, are silent or empty. Only numbers went into the survey report. Collections about minors are neither checked nor offered.
- Filters (Windows, `FILTERS=1`): a genre changes the list on 678 of the 705 sites where the survey found one, not counting Russian sites. "Empty" is usually a section with 0 titles on the site itself. Filters were not surveyed on Android.
- pandachaika and spyfakku show no pictures on Android: their addresses point to the device itself, and the home network protection blocks that.
- The owner's GoodbyeDPI was running on the test computer at the time: with another provider, some sites may not open without Access.
- Excluding genres (30 December 2026, Windows): on 161 of 193 18+ sites and 20 of 24 Russian ones where the check found a genre, the app recognises it on the page of every title checked. On another 29 18+ sites the page does not always name it, so the section's own list is subtracted there.
- Exclusion by the site itself (30 December 2026, Windows, 240 sites with filters): 60 can exclude a genre, 46 of them cleanly by both list and title pages; 28 can exclude a type, 12 cleanly. On two more, excluding a genre gave an empty list. That is why the app checks again.
- Forbidden tags (30 December 2026, Windows): 506 18+ sites were asked and 386 measured, 8–24 titles each. On 19, forbidden content is on at least every fifth title: they are no longer offered. On the rest, each title page is checked before it is shown. 120 sites could not be measured.
- Second Windows run (30 December 2026, 1.4.4): every site in the list was asked, except collections about minors. Without signing in, 902 ordinary and 332 18+ sites opened, and 33 and 36 more through Access. The others ask for a robot check or sign-in, are closed or are empty. Android was not checked this time: there is no emulator any more.
