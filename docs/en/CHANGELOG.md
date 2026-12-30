# What changed

[Русский](../CHANGELOG.md) · **English**

## 1.4.4, 30 December 2026

- Connect a site: 18+ sites are no longer lost below hundreds of ordinary ones. After "Show 18+ sites" only they are shown; the "18+ only" button turns this off.
- A long list of sites opens in full with "Show more". Before, only the first 80 were shown.
- All reading sites were checked live again on Windows. 19 sites were added, 8 of them 18+, and 3 more open through Access. 13 that stopped answering moved behind the button.
- Connecting two sites in a row no longer breaks loading of the list.

## 1.4.3, 30 December 2026

- Studio: the last edit is saved even if you close the app, or minimise it on a phone, right after it. Before, an edit made in the last half second could be lost.

## 1.4.2, 30 December 2026

- Windows: removed a possible cause of the app closing on a computer without a sound device when you close a player or a studio project.

## 1.4.1, 30 December 2026

- Genres, types and categories can be excluded on any site that has them, 18+ included. If the site cannot do it, the app removes the unwanted titles itself.
- You can add your own word: a genre or a word from a title.
- Exclusions are remembered for each site. They are not included in backups.
- Some sites promise to exclude a genre but send it anyway. The app notices and removes the extras itself.
- On 18+ sites every title is checked before it is shown, so the list opens more slowly. 19 sites were removed entirely.
- Windows now shows tags that a site groups by letter.
- More filter names are translated into Russian. The list of connected sites shows only the languages you chose.
- The app says how many titles are hidden and for how many the site gave no genres.

## 1.4.0, 29 December 2026

- 18+ sites were checked like all the others: 382 of 507 can be read on Windows and 394 of 504 on Android, some of them through Access.
- The app asks your age once instead of on every site. 18+ sites do not appear in the shared search or in rooms.
- Genres, tags and type (manga, manhwa, manhua) were checked live on every site that opens.
- Genres load by themselves: you no longer need to press Reset.
- A chosen genre is no longer confused with its neighbour when a site updates its list.
- Long genre lists now have a search box.
- Common genres and filter names on foreign sites are shown in Russian.
- A site that does not respond is now described that way on Windows too. Before, there was an unclear error.

## 1.3.1, 29 December 2026

- All non-18+ reading sites in all languages were checked. Those that opened without signing in come first: 900 on Windows and 954 on Android.
- Another 31 sites on Windows and 35 on Android are blocked by the internet provider. They are labelled as opening once Access is on.
- Windows: MangaLib and SlashLib can be read without signing in.
- A paid chapter is called exactly that, with a button back to the chapter list.
- Sites lost after a reinstall come back by themselves.
- Access: the names of image servers no longer leak to the provider. Open pages reload when you turn it on.
- "Delete all data" also erases VPN and proxy keys.
- A site can be updated only by the list it was connected from.
- Back on any tab leads to Home instead of closing the app.
- After you connect a site, the button at the bottom opens that very site.
- Windows: someone else's program lying next to a book no longer runs in place of the system one.

## 1.3.0, 29 December 2026

- New Access tab: Auto, ByeDPI, Tor, VPN and proxy, for this app only.
- The Russian and English modes have their own sets of sites. In English mode anime has English titles.

## 1.2.8, 29 December 2026

- Android: video no longer pauses when you enter or leave full screen.
- Your own video: you can pick the audio track if there are several. Track and subtitle languages are written in words.
- Browser: tabs from last time do not load until you open them. Before, a video in them could start playing unnoticed.
- Android: sites and YouTube open in the app's language, not the phone's.
- Browser: the Save icon on the orange button is now visible.

## 1.2.7, 29 December 2026

- Studio: a quiet recording is now visible on the track. Before, it looked empty.

## 1.2.6, 29 December 2026

- Android: the app no longer closes when sound starts playing. Because of this, reading aloud and your own video and audio did not work in versions 1.2.0–1.2.5.
- A room conversation continues when you minimise the app. The notification shows whether the microphone is on and has an exit button.
- Reading aloud on Android no longer reads drawing strokes as letters.
- Listen works on the first press: before, the first press after launch was lost.
- Errors are visible above an open bottom sheet too. If there is no microphone access, the button leads straight to the settings.
- The room button no longer covers Send. When a server or room is deleted, everyone leaves it.
- Studio: recording stops if you minimise the app, and if the microphone was silent, you are told.

## 1.2.5, 29 December 2026

- Android: reading sites now work. Until this version, no site from the list opened on a phone; the fault was in the app, not the sites. One incompatible extension no longer closes the whole app.
- Chapter downloads: a Download button above the list (next 10, all unread, all). You can see how many are left and stop the download. "Downloaded only" keeps what can be read offline.
- Read has a new section, "Downloaded: readable offline".
- Reader on the phone: a quick swipe turns the page.
- Russian sites show titles in Russian straight away if the site can do it.
- If a manga needs signing in, the app offers to find it on another site.
- Android 8 or newer is required.

## 1.2.4, 29 December 2026

- Sites that do not let the app in are no longer offered and take no space in the shared feed. You can still find them by name, and they are labelled.
- An ordinary refusal from a site is no longer called a robot check.

## 1.2.3, 29 December 2026

- The main problem on the computer is fixed: the first download of the reading component broke off while unpacking, so no site could be connected on a clean computer. What is already downloaded is not downloaded again.
- A chapter from a room opens even for someone who has never opened that manga.
- Robot checks: sites that ask for one were moved from the ordinary list to a separate button. If a site asks later, the first button looks for the same manga on another connected site.
- Reading with a friend: a participant is offered the same sites the host has. Once they agree, the app installs them and opens the same chapter on the same page. If they decline, the button stays in the room.
- "Read with a friend" is right inside the chapter: More → Read with a friend.
- Participants see only the names of the host's sites. 18+ sites are not shown and cannot be installed at someone else's suggestion.

## 1.2.2, 29 December 2026

- Connecting sites: the app names the real reason (sign-in needed, robot check, chapters removed, no chapters, site not responding, GitHub unavailable) and gives a button for what to do. Before, Android called all of this "not responding".
- A site has sign-in with a login and password, its own settings and a "Disconnect site" button.
- A site is checked right after it is connected: "Works", or why it does not. One closed manga does not mark the whole site as broken.
- 35 Russian sites were opened during testing down to an actual chapter page: they come first, marked "opened for us".
- Search says which sites did not answer and does not write "Nothing found" while they are still answering.
- Changing the language does not hide connected sites.
- Security: "Delete all data" and disconnecting a site erase its password; someone else's backup cannot send an extension to another server; someone else's list cannot replace a checked site; a site cannot redirect the app into your home network.

## 1.2.1, 29 December 2026

- Read is a separate place for connected sites only. Until something is connected, it shows a single button.
- The Keiyoushi site list (`index.pb`) connects by itself. You choose the sites from it; they are not installed on their own.
- You choose the reading language, and can choose several: it filters both the sites in the list and the connected ones. Languages come from `index.pb` itself, so multilingual sites are found too (71 sites can be read in Russian). 18+ sites are behind a separate button.
- At the top of Read you choose a site: "All sites" or one of them. Below are its titles, search and the site's own filters (genres as buttons, the number chosen, Reset). The choice is remembered. "All sites" has "My reading" and what is popular on each.
- Manga from a site has its own page: description, Read, shelf, that site's chapters. No narrations, anime or other sites' chapters.
- A chapter from Read opens without translation or questions about it. You can still turn translation on inside the chapter.
- The general catalog and Sites for reading moved: Home → Catalog. Manga from sites does not go into the catalog.
- Sites with both ordinary and 18+ content are no longer treated as adult sites: they are labelled "has 18+ sections".

## 1.2.0, 28 December 2026

- Read → Sources: connecting Mihon repositories and extensions, a catalog, filters, search, chapters on the title page.
- A room has a creator, who can always take control back. An observer watches but does not write or speak.
- Voice conversation in a room for up to six people, with a volume for each and a choice of microphone.
- A chapter from a source opens for a friend if they have the same source connected.
- Browser: "Browse with the room" shares navigation and scrolling.
- The host can show the room a window or the screen, without sound.
- Translation on the device itself: free, with no key and no internet. One 35 MB download.
- A code to open the app.
- Name dictionary: names and terms are translated the same way on every page.
- Android finishes downloading chapters even if the app is closed.
- Security: an observer does not regain their voice by rejoining, an extension is updated only by its own repository, the microphone closes at once.
- "Connected services": what is sent where, what it costs, and a connection check.
- Reading statistics: chapters finished per day.
- "Read and watch together" right in the title's menu.
- The browser shows whether the page is visible to the room, and has a "Show to the room" button.
- Anime age ratings and a "Hide 17+ anime" switch.
- Offline search, the lock and the dictionary explain what happened. Help was extended.
- Advanced: choosing and comparing translators, your own TURN server for conversations.

### Fixed after the full check
- The second anime episode opens instead of the first one carrying on.
- Chapter bookmarks move with the backup. A second note on a page replaces the first.
- Downloaded chapters from sources open from Downloads; cancelled ones take no space.
- Notifications come only about new videos, and not from channels you did not choose.
- An invitation you have sent stays valid even if you later choose a different expiry.
- Video search ignores upper and lower case in Russian.
- Leaving a server and withdrawing a request reach the owner even if you were offline.
- "Delete everything" stops downloads. With history off, searches are not saved either.
- Sites in the built-in Windows browser get no camera, microphone or location.

## 1.1.5, 28 December 2026
- Search for a chapter by number or title when there are more than twelve.
- "Contrast" in the reader: pale scans are easier to read. It sits next to "Darker" and "Warmer".
- Anime and narration notifications name the title in the app's language.

## 1.1.4, 28 December 2026

### New
- One search for everything: books, anime, narrations, channels and your own files.
- "History → Continue" shows reading too: chapters, books and sites. What you start goes onto the shelf by itself; you can undo it.
- Sleep timer for YouTube narrations: after 15–90 minutes or at the end of the video.
- The last page leads on: one more tap opens the next chapter. The screen stays on while you read.
- "Soft light" in the reader: darker and warmer for the night.
- "Read up to this chapter" and "Download the next 10".
- Anime: one episode count, and after watching the app offers the next episode.
- Safe search in the browser, on from the start.

### Fixed
- Recognition checks a page twice and finds speech bubbles it used to miss.
- Slanted text is recognised in place: lines are not doubled, and the translation does not land beside the bubble.
- If words could not be read, the line stays in the original instead of being replaced by an invented phrase.
- Abbreviations, times and addresses are not spoiled by translation.
- Translation labels do not cover each other, long words are not broken, stray capitals are gone.
- Names and the English "I" keep their capitals in translation. The translation appears with the picture, not before it.
- One chapter is one line in the list, with other translations inside it. New chapters are announced in the second language too.
- With history off, no traces are left in the browser itself either.
- Sites cannot save files or open windows by themselves without a press.
- Fake videos, huge pictures in books and other people's backups do not open outside addresses or fill all the memory.
- After a dropped connection the room does not receive the host's private address.
- If the AI asks to wait, translation waits and continues by itself.
- Lines set in columns are read in order. The browser's top bar fits on a phone.
- A large library does not freeze the window during a backup, a search or when showing all chapters.
- Downloads: a file replaced on the server is downloaded again; names with "%" and a full disk are handled correctly.
- Studio projects longer than six hours keep their markup.
- After a finished chapter, every screen says which is next. Undo also restores your place in a chapter you had started.
- The chapter number is visible on a narrow screen too.
- The player for your own files opens only real recordings and does not go online.

## 1.1.3, 27 December 2026
- A translation no longer lands in the neighbouring bubble: each line is checked against its own text, and a mismatched one is requested again.
- A bubble that recognition used to split is put back together, and the phrase is translated in full.
- An error in one line of the AI's answer no longer leaves the whole page untranslated.
- Long lines are not written all in capitals.
- Pages translated by the previous version are translated again. Translated books and your own text edits stay.

## 1.1.2, 27 December 2026

### New
- If there is no chapter in your language, it opens in another one with the translation right on the pages. Works from English to Russian and back.
- Tap a line (hold it in page mode) to see it large and in the original. You can listen to the translation.
- Read → Sites: 15 reading sites in two languages, plus any of your own. Russian readers see Russian ones, English readers see English ones.
- "Read comfortably" on a chapter page: only text and pictures, translation, large type, search, reading aloud, "Continue reading".

### Fixed
- Translating a book on a site no longer loses paragraphs. Sites without a background of their own are readable.
- What you read in one language counts as read in the other.
- Separate consent for sending the text of pages; a refusal is remembered.
- Pictures on other people's pages are limited in size and cannot reach into your home network.
- "Delete all data" also removes traces from the database file itself.

## 1.1.0, 27 December 2026

### Simpler
- Five sections instead of seventeen: Home, Read, Watch, Together, My stuff. The first screen asks what you want to do.
- A title page has one main button: Read, Continue, Listen or Find where to read. Rare things are under Details.
- Settings: the main things first, the rest under "Advanced". Text size: normal, large, very large.
- Reader: Listen and More in words, a slider and page buttons at the bottom.
- Help starts with seven short answers.
- Narration starts at once, without having to think up a name.

### New
- My servers: a place for friends from any country, an invitation link, roles, rooms, moving to another device.
- Voice: ten offline voices, file checks, a sample, deletion.
- Translation of the text recognised on a page.
- Studio: voices are matched to characters automatically.

### Fixed
- An interrupted database update locked you out of the app.
- A voice recording was lost on a tap outside the window and after a crash.
- One missing file prevented the whole project from being exported.
- Your place in a book was lost during auto-scroll.
- Read opened the prequel instead of the first chapter.
- Other people's books, backups, projects and links no longer go beyond their limits.

Full list: [ISSUES.md](ISSUES.md).

## 1.0.0, 27 December 2026
- Two languages, MangaDex chapters, tabs and a reading mode in the browser, reading aloud, text recognition, rooms, the studio.
