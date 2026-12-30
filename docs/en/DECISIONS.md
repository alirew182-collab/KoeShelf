# Decisions

[Русский](../DECISIONS.md) · **English**

| Date | Decision | Why |
|---|---|---|
| 26.12.2026 | YouTube without a key, through the built-in browser | The owner decided so |
| 26.12.2026 | Pirate sites are not built in; anyone can add any site themselves | Project rules |
| 27.12.2026 | Russian by default, English as a full mode | The new brief replaced "Russian only" |
| 27.12.2026 | Voices and recognition come from the system | Free, offline, nothing is sent |
| 27.12.2026 | Rooms: a server on your own device or your own on the internet | Budget 0, no shared server |
| 27.12.2026 | The studio exports WAV, not MP3 or video | The built-in libmpv cannot encode |
| 27.12.2026 | Real people's voices are not copied | A condition of the brief |
| 27.12.2026 | Anime is stored separately from titles | It has its own episode count |
| 27.12.2026 | Servers through public Nostr relays with encryption | Friends from any country without a paid server. The price: relays promise nothing |
| 27.12.2026 | Only the owner's device decides | Rights cannot be forged, but new members are accepted only by the owner's running app |
| 27.12.2026 | Up to 20 people on a server | More has not been load-tested |
| 27.12.2026 | Supertonic 3 voices are downloaded on request | Not everyone needs 139 MB, and the basic build is smaller |
| 27.12.2026 | No children's mode | There is no reliable age data, and there is an open browser inside |
| 27.12.2026 | Five sections, rare things under Advanced | The owner asked that anyone should understand it at once |
| 27.12.2026 | No chapter in your language: take another and translate on the page | Of 30 popular stories, 17 have Russian chapters; with translation 24 can be read |
| 27.12.2026 | Separate consent for translation | It sends the text of pages, not just a query |
| 27.12.2026 | Pirate reading sites are not built in | A person can add any address themselves |
| 28.12.2026 | Mihon sources: a loader inside the app on Android, Suwayomi on Windows | Mihon extensions are Android programs. Suwayomi runs the same extensions on Java, so they need no rewriting |
| 28.12.2026 | Suwayomi and Java (232 MB) are downloaded only after consent | Not everyone needs them. The address, size and SHA-256 are recorded in the app |
| 28.12.2026 | We do not offer other people's repositories, but any can be added with one link | We cannot confirm that other people's sites are legal |
| 28.12.2026 | We do not bypass robot checks | SPEC, section 2: do not get around sources' restrictions |
| 28.12.2026 | Voice is direct WebRTC, up to six people, your own TURN if you wish | A relay for sound costs money. Without it some mobile networks will not connect |
| 28.12.2026 | The room's creator keeps their rights after passing on the host role | SPEC, stage 3 |
| 28.12.2026 | On-device translation is Mozilla's Bergamot (WASM in a hidden page) | No key and no text sent, one codebase on both platforms. About 36 MB per direction, only Russian and English |
| 28.12.2026 | Before the first translation the person chooses: on the device or with AI | Quality and privacy differ; it is not ours to decide |
| 28.12.2026 | The screen can be shared only from Windows | Android needs a separate service for this, and there is nothing to test it on |
| 28.12.2026 | The entry code covers the screen but does not encrypt files | It is more honest to say so than to promise disk protection. Resetting the code erases everything, automatic backups included |
| 28.12.2026 | An extension is updated only by a repository with the same signing key | Otherwise another repository could replace an installed one with a higher version number |
| 28.12.2026 | A system task finishes downloading chapters on Android | A permanent service with a notification drains the battery. The price: the system decides when to continue |
| 28.12.2026 | Channels connected without asking send no notifications | The person did not choose them |
| 28.12.2026 | A request to leave a server is kept on disk until it arrives | Otherwise someone offline would stay on the member list forever |
| 28.12.2026 | An invitation already sent is not withdrawn when the expiry changes | An extra working link is better than a friend who cannot get in. It can be withdrawn in the server settings |
| 28.12.2026 | Sources stay in plain view | The owner asked for them, although the critic suggested moving them to More |
| 29.12.2026 | The Keiyoushi list is connected from the start; Read shows only connected sites | A direct request from the owner; it replaces "we neither connect nor recommend sources". No sites are installed by default, and their legality was not checked one by one. This must be reviewed if the app is published |
| 29.12.2026 | Keiyoushi's signing key is recorded in the app | A swapped list with another key will not connect |
| 29.12.2026 | The catalog and reading sites open from Home | They do not belong in Read, and there is no reason to delete what works |
| 29.12.2026 | A person passes a robot check themselves on the open site | Sites' protection must not be bypassed. The app only shows a button |
| 29.12.2026 | Checked sites are marked in the app itself | Of 71 Russian sites some are closed or broken: people need somewhere to start. `test/live/russian_sites_test.dart` checks the list |
| 29.12.2026 | A site's password is stored unencrypted, and the screen says so | The extension itself reads it, and all extensions run in one process |
| 29.12.2026 | Sites with a robot check were moved behind a button, not "cured" | The owner asked for no checks. They cannot be deceived, so the ordinary path leads to sites without them |
| 29.12.2026 | The host tells the room the names of their sites | The owner's request: a friend connects the same sites. 18+ sites are not named, and the room says so |
| 29.12.2026 | We do not reproduce Mihon's hidden passing of Cloudflare checks | The owner asked for no checks. But that is bypassing sites' protection: SPEC, section 2. Such sites are simply not offered |
| 29.12.2026 | Android 8 and newer (`minSdk 26`), previously 7 | Extensions are designed for it, as is Mihon itself: on older versions some sites break |
| 29.12.2026 | Our own `CloudflareInterceptor` only reports a site's check | Extensions look for it by name and do not work without it. It does not pass the check |
| 29.12.2026 | Russian titles are turned on once, when a Russian site is connected | The app is in Russian. After that we leave the person's choice alone |
| 29.12.2026 | Access: one local gateway carries requests, the browser, extensions and downloads | One place to close the network when the connection drops. Other programs are not affected |
| 29.12.2026 | On Windows the browser always goes through the gateway, even with Access off | The WebView2 proxy is set only at launch; otherwise the mode would need a restart |
| 29.12.2026 | While Access is on, background updates wait for the app to be opened | Without a running gateway they would go directly |
| 29.12.2026 | Voice in rooms goes directly, with a warning before joining | Tor does not carry UDP, and WebRTC cannot go through SOCKS. The person decides |
| 29.12.2026 | Cloudflare WARP only through its official program's proxy; we do not register with WARP ourselves | The service's terms do not allow third-party registrations |
| 29.12.2026 | Proton VPN through a WireGuard file from the account page | The person creates the account; the app does not need the password |
| 29.12.2026 | Each language has its own set of reading sites | English sites are visible only in English mode. What is connected is not removed |
| 29.12.2026 | The browser inside Suwayomi is not enabled | Another 268 MB for three sites, and it crashed. On Android those sites open |
| 29.12.2026 | On Windows we answer "guest" in advance for MangaLib and its neighbours | Otherwise the extension waits for a browser page. This is not a bypass: the site gives out chapters without signing in anyway. A person's own token is left alone |
| 29.12.2026 | Sites blocked by the provider are shown with a label about Access | They opened through ByeDPI. The person turns it on |
| 29.12.2026 | The Access gateway has no password | ByeDPI and Tor ports have none, so a password on the gateway alone would close nothing. The remainder is SEC-92 |
| 29.12.2026 | An old Android System WebView does not open pages while Access is on | Otherwise they would go directly. Reading and downloads still work |
| 29.12.2026 | Age is asked once, and the answer is not included in backups | There is no server and nothing to verify a document with; asking on every site was only a nuisance |
| 29.12.2026 | Chosen filters are matched with the site by name before every request | Item numbers shift when a site sends more genres |
| 29.12.2026 | The app waits up to 6 seconds for genres by itself | People did not notice the request to press Reset, and it may be in a foreign language |
| 29.12.2026 | Only common filter names are translated | The site always receives its own word, and an unfamiliar one is shown as is |
| 29.12.2026 | Tags and collections about minors are hidden and cannot be turned on | They must not be offered under any settings |
| 30.12.2026 | The site excludes if it can; otherwise the app checks title pages and subtracts the list of the excluded section | Title pages are requested only when something is excluded: 4 at a time, no more than 120 without scrolling |
| 30.12.2026 | On 18+ sites every title page is checked before it is shown, and unchecked titles are not shown | A cover of forbidden content must not flash by; the 18+ list opens more slowly because of this |
| 30.12.2026 | The repository and all versions are public, without the AI key | The owner's decision. A key is easy to extract from a finished program |
| 30.12.2026 | In earlier versions the key was replaced right in the finished files | The code of 1.0.0–1.1.4 was not kept separately, so they cannot be rebuilt. The build path was replaced with one that has the same hash, because Flutter finds plugins by it |
