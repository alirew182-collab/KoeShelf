# Issues

[Русский](../ISSUES.md) · **English**

This file is built by `python -X utf8 scripts/dev/issues.py` from `scripts/dev/issues.txt` and `scripts/dev/issues.en.txt`.

Who found it: SEC — security review, QA — tester, CR — product critic, DEV — developer. The first three worked separately from the developer and did not change the code.

Statuses: OPEN → IN_PROGRESS → READY_FOR_REVIEW → VERIFIED. If the second check failed: REOPENED. DEFERRED means postponed on purpose, with the reason in the fix. Only the person who checked sets VERIFIED, not the author of the fix.

Now: BLOCKED — 1, DEFERRED — 5, FIXED — 121, OPEN — 25, READY_FOR_REVIEW — 81, VERIFIED — 230.

## P0. Blocks startup or damages data

### QA-01. An interrupted database update locks you out for good

- **Status:** VERIFIED
- **Platform, module:** both; database
- **How to reproduce and what happened:** kill the program during a schema update: duplicate column name at every start
- **Expected:** the update continues or rolls back
- **Fix and evidence:** Update steps run in one transaction and look at what is already there; tests regress 01, 02

### QA-162. The first download of the reading program broke off while unpacking: on a clean computer no site could be connected

- **Status:** FIXED
- **Platform, module:** Windows; sites
- **How to reproduce and what happened:** a clean folder, Download
- **Expected:** the program is ready
- **Fix and evidence:** Unpacking was moved into a separate function, a test of the first preparation, checked live

### QA-165. Not one site from the Keiyoushi list opened: the extension crashed before the first request

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** connect any site on Android
- **Expected:** titles and chapters
- **Fix and evidence:** The CloudflareInterceptor interceptor and the zstd library were missing, and the build shrank classes the extensions need. Checked in the MuMu emulator, the test mihon_host_test

### QA-166. One incompatible extension closed the whole app

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** open such a site
- **Expected:** an error only for this site
- **Fix and evidence:** LinkageError becomes an ordinary site error

## P1. Lost work or a broken main function

### SEC-01. One message brings down a dedicated server

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** a ping or content with 7900 nested brackets: Stack Overflow, code 255
- **Expected:** the message is rejected
- **Fix and evidence:** fields are parsed by a schema, and an error costs the offender their place; the test "harmful messages do not bring down the server" in rooms_test.dart

### QA-02. Tapping outside the window deletes a voice recording

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** Record, tap the dimmed area: recorder.cancel()
- **Expected:** the recording is saved, or a question
- **Fix and evidence:** The recording stops and is saved; regress W4

### QA-03. After a crash the studio erases a surviving recording

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** kill the program while recording, open the project and leave: rec_* is deleted
- **Expected:** an offer to bring the recording back
- **Fix and evidence:** A "Return to the project" button; regress 05

### QA-04. Studio projects come back from a backup without sound

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** back up, delete, restore: the project number is different, the folder is not found
- **Expected:** the sound is in place, or a warning
- **Fix and evidence:** The tester reopened it: projects from the earlier version lost their sound. The folder gets its name on opening and before a backup; qa2_studio N3

### QA-05. One missing file breaks the export of the whole project

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** delete a WAV from the project folder, export: PathNotFoundException
- **Expected:** a list of lines without sound, and the rest exported
- **Fix and evidence:** Missing lines are marked, the rest is saved; regress 04

### CR-02. A room with friends over the internet cannot be created without a terminal

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** Rooms → "On your own server": Dart and cloudflared are needed
- **Expected:** one button
- **Fix and evidence:** Together → Create a server, Nostr relays, encryption; spaces_test, a live check of three devices on one computer

### CR-03. The room code is shown in large type, but you cannot join with it

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** enter 8 characters: "The server cannot be found by the code alone"
- **Expected:** joining by code at home, or the code is not shown
- **Fix and evidence:** The code is no longer shown: people invite by link and QR, and captions do not promise joining by code

### CR-04. An invitation does not open the app

- **Status:** VERIFIED
- **Platform, module:** Android; rooms
- **How to reproduce and what happened:** tap the link: a browser with text opens
- **Expected:** the app opens, there is Share
- **Fix and evidence:** The koeshelf:// scheme, Share through Android; not checked on a phone

### CR-25. Read opened the prequel, not the first chapter

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** Berserk
- **Expected:** the first chapter
- **Fix and evidence:** Numbered chapters first; if there is only a one-shot, it says so, with "Find where to read" next to it

### CR-26. "Read aloud" without a voice led to a dead end

- **Status:** VERIFIED
- **Platform, module:** both; reading aloud
- **How to reproduce and what happened:** no voice on the device
- **Expected:** offer to download one
- **Fix and evidence:** Voice opens; the same for a single line in the studio

### CR-27. The publisher's English site without a warning

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** Solo Leveling
- **Expected:** a warning
- **Fix and evidence:** "Read in English on the publisher's site"

### QA-24. "Voice a comic" created a project without pages

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** choose pictures
- **Expected:** the pages are visible
- **Fix and evidence:** The project folder is written at once; qa2_studio N1

### QA-25. Servers from an earlier build disappeared after updating

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** a file in the earlier format
- **Expected:** the server is in place
- **Fix and evidence:** The old format is read, and an unreadable server does not hide the others; qa2_spaces T1

### QA-26. One disk failure turned saving off

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** lock the file and release it
- **Expected:** saving resumes
- **Fix and evidence:** A warning and a retry after 5 s; qa2_spaces S1

### QA-27. A request made offline was lost after closing

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** send, close, bring the network back
- **Expected:** it arrives
- **Fix and evidence:** Sent again at startup, and without a network it says so; qa2_spaces S4

### CR-39. Translating a site page erased some paragraphs

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a Gutenberg book with translation: 9 lines of 30 are empty
- **Expected:** the text is in place
- **Fix and evidence:** An empty translation of a paragraph is not accepted, the original is visible; qa112_translate_test

### CR-40. Sites without a background of their own: black on black

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a Gutenberg book
- **Expected:** readable
- **Fix and evidence:** A white background, as in ordinary browsers

### SEC-54. Without history, addresses with tokens remained in the browser profile and video places

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** save_history=0, a video by a link with a token
- **Expected:** no traces
- **Fix and evidence:** A hash key, an address without tokens, history files deleted on exit and at startup

### CR-62. Search did not find anime or your own files

- **Status:** VERIFIED
- **Platform, module:** both; search
- **How to reproduce and what happened:** Fullmetal Alchemist
- **Expected:** there is an Anime row
- **Fix and evidence:** The rows Anime and My files

### CR-63. "Nothing to continue" with a chapter started

- **Status:** VERIFIED
- **Platform, module:** both; history
- **How to reproduce and what happened:** My stuff → History
- **Expected:** the chapter is in the list
- **Fix and evidence:** The Reading row: chapters, books, sites

### CR-64. Unfinished → All led to an empty shelf

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** start a chapter
- **Expected:** a list
- **Fix and evidence:** It leads to Continue; what you start goes on the shelf by itself

### CR-91. A label covered the end of the line above it

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 2, page 12
- **Expected:** both are visible
- **Fix and evidence:** Labels one above another share the height

### QA-100. Bubbles right next to each other caused a failure instead of a translation because of rounding (QG03)

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a page with bubbles side by side
- **Expected:** the page is drawn
- **Fix and evidence:** The calculation has a margin for rounding. The tester: 252 drawings without failures

### QA-122. The second episode did not start: the earlier one played, and the place was written to the new one

- **Status:** FIXED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** open an episode, press another
- **Expected:** the other plays
- **Fix and evidence:** The test qa120_test

### QA-123. Bookmarks in chapters were lost on restoring

- **Status:** FIXED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** a bookmark in a chapter, a backup, a restore
- **Expected:** the bookmark is in place
- **Fix and evidence:** The test sec114_test

### QA-124. A downloaded source chapter did not open from Downloads

- **Status:** FIXED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** a source chapter, Downloads
- **Expected:** the chapter opens
- **Fix and evidence:** The test qa120_test

### QA-145. On Android the reason for a site's refusal is always "not answering"

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** connect a site with a locked manga
- **Expected:** the reason and an action are named
- **Fix and evidence:** The test ext_reason_test

### QA-146. There was nowhere to sign in to a site

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** a locked manga → "Sign in to your account"
- **Expected:** a sign-in screen
- **Fix and evidence:** Not checked with a real account

### CR-107. Search passes off a site's refusal as "Nothing found"

- **Status:** FIXED
- **Platform, module:** both; Read
- **How to reproduce and what happened:** search offline
- **Expected:** the sites are named, there is Retry
- **Fix and evidence:** Fixed

### QA-163. A chapter from a room answered "The site no longer has this" if this manga had not been opened here yet

- **Status:** FIXED
- **Platform, module:** Windows; rooms
- **How to reproduce and what happened:** a friend connected the site for the first time
- **Expected:** the same chapter
- **Fix and evidence:** The link carries the manga's title, checked in two windows

### QA-167. Desu and similar sites did not open chapters: the manga's service data was lost

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** Desu, any chapter
- **Expected:** the chapter opens
- **Fix and evidence:** The data is stored, checked after a restart

### QA-168. MangaDex: pictures were rejected by the address check

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** a MangaDex chapter
- **Expected:** the pages are visible
- **Fix and evidence:** The address is parsed correctly

### QA-169. A quick swipe did not turn the page

- **Status:** FIXED
- **Platform, module:** Android; reader
- **How to reproduce and what happened:** a long swipe in 60–150 ms
- **Expected:** the next page
- **Fix and evidence:** Zoom no longer takes one finger's movement, the test swipe_test

### QA-174. The app closed as soon as sound started playing: reading aloud, your own video or file. It was so in every 1.2.x APK

- **Status:** FIXED
- **Platform, module:** Android; player
- **How to reproduce and what happened:** a chapter, Listen
- **Expected:** sound plays
- **Fix and evidence:** The build tool threw away the notification icon. It is kept in keep.xml, and the build script will not release an APK without it

### QA-191. English bubbles were recognised as rubbish ("rane a", "PSE")

- **Status:** FIXED
- **Platform, module:** Android; chapter translation
- **How to reproduce and what happened:** open an English chapter, Translate
- **Expected:** the lines are read correctly
- **Fix and evidence:** Each bubble is read separately with the drawing around it covered: on 9 pages, 647 correct words of 712 instead of 521; `Balloons.kt`

### QA-196. The built-in browser looked up site addresses with Cloudflare's servers past Access

- **Status:** FIXED
- **Platform, module:** Windows; Access
- **How to reproduce and what happened:** turn on Tor, open a site, watch the processes' connections
- **Expected:** all requests through the gateway
- **Fix and evidence:** DNS in Edge is off, the gateway looks names up; the network process has no direct connections left

### QA-201. MangaLib and SlashLib cannot be read on a computer

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; sites
- **How to reproduce and what happened:** connect MangaLib: "Timed out waiting for WebView"
- **Expected:** readable without signing in
- **Fix and evidence:** We answer the extension in advance that this is a guest; the live path to a page in app_sites_test

### QA-204. After files go missing, sites are visible but do not open

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** delete the extensions, leaving the data: "This chapter's site is not connected"
- **Expected:** the sites come back
- **Fix and evidence:** They come back by themselves, once, all at once; extensions_test, checked in the emulator

### SEC-86. Picture server names went to the provider past Access

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** turn on Tor, read a chapter or a page in reading mode: the server's name is asked from the system
- **Expected:** DNS through the chosen mode
- **Fix and evidence:** With Access on, the gateway looks the name up; audit130_test, on Android the same check in Extensions.kt

### CR-116. The reason a chapter is paid or locked did not reach the reader

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; reader
- **How to reproduce and what happened:** open a paid chapter: "It does not open" and Retry
- **Expected:** a reason and a way out
- **Fix and evidence:** "The chapter is locked on the site" and "To the chapter list"; manga_test

### CR-117. MangaLib connected earlier stayed unreadable

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; sites
- **How to reproduce and what happened:** update the app without connecting anything new
- **Expected:** readable at once
- **Fix and evidence:** The "guest" answer is given at the first contact with the site; app_sites_test

### QA-214. There are no genres until you press Reset

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** Com-X, MangaBuff and more than 500 other sites
- **Expected:** genres arrive by themselves
- **Fix and evidence:** The sheet waits for them for up to 6 seconds and keeps the choice; manga_test

### QA-215. A choice could go to the wrong genre

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** the site sent genres after the choice
- **Expected:** matching by name
- **Fix and evidence:** carryFilters; filters_test

### CR-121. Show during loading throws the count off and may crash the sheet

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** a quick choice
- **Expected:** the choice is intact
- **Fix and evidence:** The filter itself remembers its initial value; filters_test

### CR-126. On many sites, 18+ included, a genre, type or category cannot be excluded

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** a site with a genre list
- **Expected:** exclusion works everywhere
- **Fix and evidence:** Three states for every item, your own words, the choice is remembered; manga_test, filters_test, a live check

### CR-129. A site promises to exclude a genre or type but still sends it

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** 12 of 60 sites with genres, 16 of 28 with types
- **Expected:** nothing excluded is shown
- **Fix and evidence:** The first 8 titles and the section's list are always compared; if the site was wrong, the program checks from then on; manga_test

### SEC-103. Works with banned tags were shown in the list until opened; 19 sites consisted of them by a fifth or more

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; 18+ sites
- **How to reproduce and what happened:** the catalog of an 18+ site
- **Expected:** do not show
- **Fix and evidence:** A title is checked before it is shown, the _mostly list; manga_test, NEVER=1

### CR-130. A site did not understand a filter, and the program hid ordinary works

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** Popular with an exclusion
- **Expected:** do not hide too much
- **Fix and evidence:** The section's list is compared with the ordinary one; manga_test

### SEC-104. A banned work could be opened through the host's chapter or from a site's row

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** a room, a row
- **Expected:** does not open
- **Fix and evidence:** A check in open, link and list

## P2. A noticeable nuisance

### SEC-02. Message size is checked after receiving

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** a 100 MB message: memory 210 → 413 MB
- **Expected:** the offender is disconnected
- **Fix and evidence:** compression is off, the connection closes after size and persistent errors; Dart gives no frame limit before the message is assembled, so on the internet a proxy with a limit is needed

### SEC-03. A server is easy to fill up, and behind a proxy easy to block for everyone

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** 253 rooms in 50 s; 10 wrong codes close entry for everyone
- **Expected:** limits per participant
- **Fix and evidence:** a creation limit, an empty room lives for a minute, your own key is checked before the counter, TRUST_PROXY, 10 s to join; tests in rooms_test.dart

### SEC-04. Over http:// the host role can be intercepted

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** read the token in open Wi-Fi traffic
- **Expected:** the key is not visible, or there is a warning
- **Fix and evidence:** safeServer: without https only the home network; voices_test

### SEC-05. A removed person comes straight back

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** join with the same code without a key
- **Expected:** entry is closed
- **Fix and evidence:** the code changes on removal, on your own servers there is a ban by participant key; a test

### SEC-06. Someone else's backup can cause a folder to be deleted

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** a record with downloaded: true and another path, then Delete
- **Expected:** only the app's files are deleted
- **Fix and evidence:** Only files from the downloads folder are deleted, and the question shows the path; data_test

### SEC-07. Network paths in someone else's project

- **Status:** VERIFIED
- **Platform, module:** Windows; studio
- **How to reproduce and what happened:** video: \\\\server\\x — existsSync contacts the server
- **Expected:** network paths are dropped
- **Fix and evidence:** The reviewer reopened it: the video path and notation like \/host. Video from someone else's archive is now always dropped, and the path is converted to Windows form before the check; guard_test

### SEC-08. The host can flood a participant's screen

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** change content many times a second
- **Expected:** no more than once in 3 s, one question
- **Fix and evidence:** No more than once in 3 s, the next one waits for an answer to the previous question

### QA-06. Back is covered by auto-scroll at 360 points

- **Status:** VERIFIED
- **Platform, module:** Android; reader
- **How to reproduce and what happened:** a comic as a strip, a 360 screen: buttons overlap
- **Expected:** the button can be pressed
- **Fix and evidence:** At the top only Back, the title, Listen and More; regress W2, X1

### QA-07. The place is not saved during auto-scroll

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** turn on auto-scroll and kill the program
- **Expected:** the place is saved
- **Fix and evidence:** Saving every second instead of after stopping; regress W1

### QA-08. A damaged PDF shows Flutter's error screen

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** open a damaged PDF
- **Expected:** "The file is damaged"
- **Fix and evidence:** "The PDF does not open"; regress X2

### QA-09. A chapter the host opened while offline does not reach the guests

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** a dropped connection, the next chapter, the connection is back
- **Expected:** guests move on
- **Fix and evidence:** regress 13

### QA-10. You cannot return to a closed room after a dropped connection

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** "Let nobody in", disappear for more than 45 s
- **Expected:** your people come back
- **Fix and evidence:** the keys of former participants are remembered, the creator is host again (SEC-09 too); a test

### QA-11. A network failure marks the whole chapter queue as failed

- **Status:** VERIFIED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** queue chapters, turn the internet off
- **Expected:** the queue waits for the network
- **Fix and evidence:** The queue waits for the network and retries by itself; regress 12

### QA-12. A bookmark opens someone else's book after moving

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** the bookmark points to a file number from the old device
- **Expected:** the same book, or no bookmark
- **Fix and evidence:** regress 10

### QA-13. Restoring leaves the old place in a chapter

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** page 40 in the backup, 3 on the device
- **Expected:** the newer one is taken
- **Fix and evidence:** regress 11

### QA-14. A guest with a PDF does not get to the host's page

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** the PDF is not loaded yet: clamp(0, -1)
- **Expected:** the host's page
- **Fix and evidence:** The PDF joins the room after its pages are loaded; regress W3

### QA-15. "Voice the rest" loses sound on Undo

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** press Undo while it works
- **Expected:** the sound is in place
- **Fix and evidence:** The sound finds its line by number; an isolate failure with a pending autosave was also found and fixed; regress 09

### CR-05. The room disappears if the host minimises the app

- **Status:** VERIFIED
- **Platform, module:** Android; rooms
- **How to reproduce and what happened:** Android stops the program in the background
- **Expected:** a warning or a service
- **Fix and evidence:** A warning in the room on Android; there is no background service

### CR-06. "Close for everyone" and Remove act without a question

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** press the menu item
- **Expected:** a question
- **Fix and evidence:** A question before closing and removing

### CR-07. No age labels or children's mode

- **Status:** DEFERRED
- **Platform, module:** both; catalog
- **How to reproduce and what happened:** Catalog → Berserk: no age given
- **Expected:** a label and a mode with a code
- **Fix and evidence:** The manga source does not report an age: the title page says so. There is no children's mode: there is an open browser inside, and the mode would give false confidence

### CR-08. Empty Subscriptions and Narrations give false advice

- **Status:** VERIFIED
- **Platform, module:** both; narrations
- **How to reproduce and what happened:** 82 channels are connected, no videos: "Subscribe"
- **Expected:** the real reason and Retry
- **Fix and evidence:** The critic reopened it: the reason was only in memory. Now the channel's saved reason is used (channelTroubleProvider)

### CR-09. The promise "will update in 15 minutes" cannot be checked

- **Status:** VERIFIED
- **Platform, module:** both; channels
- **How to reproduce and what happened:** a list of red rows without a time
- **Expected:** the time of the next attempt
- **Fix and evidence:** The critic reopened it: the channel's row had no time. Now "We will check again after 15:45"

### CR-10. There is no Read button on the first screen

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** open a manga's title page
- **Expected:** Read first
- **Fix and evidence:** The main button by state, above the description; simple_test

### CR-11. 17 equal sections, some beyond the edge of the screen

- **Status:** VERIFIED
- **Platform, module:** both; menu
- **How to reproduce and what happened:** a 1280×800 window: Settings is not visible
- **Expected:** the main things in view
- **Fix and evidence:** Five sections, tabs inside; simple_test

### CR-12. There is no voice centre

- **Status:** VERIFIED
- **Platform, module:** both; voices
- **How to reproduce and what happened:** no Russian voice: only text with advice
- **Expected:** installation in the app
- **Fix and evidence:** The Voice screen: download, resume, check, listen, remove; voices_test

### CR-13. Manhwa and manga open the same way

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** open a manhwa: pages left to right
- **Expected:** a strip for manhwa, right to left for manga
- **Fix and evidence:** Manhwa and manhua as a strip, manga right to left, until the person chooses themselves

### CR-14. The Russian word for Save in English mode

- **Status:** VERIFIED
- **Platform, module:** both; language
- **How to reproduce and what happened:** title page → number of chapters
- **Expected:** Save
- **Fix and evidence:** The caption goes through tr()

### CR-15. A frame on a comic cannot be placed without a gesture

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** keyboard, screen reader
- **Expected:** buttons
- **Fix and evidence:** Frame buttons in the line editor and "Add a frame"

### CR-16. No guides about ordinary use

- **Status:** VERIFIED
- **Platform, module:** both; guides
- **How to reproduce and what happened:** Guides
- **Expected:** reading, your own file, voicing a comic
- **Fix and evidence:** Seven short answers at the start of Help

### SEC-18. A person removed from a room kept reading it

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** a modified program asks again and gets the new key
- **Expected:** the key only for those who joined
- **Fix and evidence:** The key is sent after joining; attack N-01

### SEC-19. The same link worked after removal

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** remove and join by the earlier link
- **Expected:** the link is disabled
- **Fix and evidence:** Reopened: demoting a moderator and joining with an old build remained. Now all links are disabled; attack N-02

### SEC-21. An outsider delayed a removal

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** 5 junk messages a second
- **Expected:** the ban goes out at once
- **Fix and evidence:** We wait no longer than 2 s, a limit for strangers, your own people first; attack N-04

### SEC-22. An old move file brought removed people back

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** move with a file made before the ban
- **Expected:** the latest state
- **Fix and evidence:** The state is taken from the relays, the key is new, refusal without a network; attack N-05

### SEC-23. Repeating an old request returned a withdrawn role

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** repeat an event after a restart
- **Expected:** the repeat is rejected
- **Fix and evidence:** Memory for each member and a lower time bound; attack N-06

### SEC-24. A moderator threw the owner out of a room

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** kick the owner
- **Expected:** refusal
- **Fix and evidence:** Seniority in the room core; attack N-07

### CR-28. A friend needed five presses to join

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** "Join by link"
- **Expected:** one window
- **Fix and evidence:** The link, the name and an explanation together

### CR-29. The invitation does not say where to get the app

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** read the invitation
- **Expected:** it says so
- **Fix and evidence:** "Don't have the app? Ask me for the file": there was no public address yet

### CR-30. You had to think up a name

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** "Voice a text"
- **Expected:** straight to work
- **Fix and evidence:** The project "My narration", which can be renamed later

### CR-31. "A room without internet" led to a server on the internet

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** open the screen
- **Expected:** Wi-Fi only
- **Fix and evidence:** The heading was fixed, your own server is under Advanced

### CR-32. 11 buttons on an empty shelf

- **Status:** VERIFIED
- **Platform, module:** both; shelf
- **How to reproduce and what happened:** a clean program
- **Expected:** an explanation and one button
- **Fix and evidence:** Filters appear when there is something to filter

### CR-33. Switches are cut off with large text

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** very large text
- **Expected:** fully visible
- **Fix and evidence:** The switch becomes a column

### CR-34. The QR code may not open with the camera

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; servers
- **How to reproduce and what happened:** the camera, the koeshelf:// scheme
- **Expected:** a fallback
- **Fix and evidence:** The text under the code says to send a message; not checked on a phone

### CR-18. Reader buttons overlap at 360 points

- **Status:** VERIFIED
- **Platform, module:** Android; reader
- **How to reproduce and what happened:** the same as QA-06
- **Expected:** separate buttons
- **Fix and evidence:** A new top bar

### QA-28. The host vanished, and you cannot open the room yourself

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** join twice
- **Expected:** the second attempt opens it
- **Fix and evidence:** A silent room is skipped; qa2_spaces S3

### QA-29. Editing a restored copy erased the original's sound

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** delete a line in the copy
- **Expected:** the sound is intact
- **Fix and evidence:** A repeat is recognised by its folder, and shared files are not deleted; qa2_studio N4

### QA-30. A deleted line was offered as a lost one

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** delete it in another session
- **Expected:** it is not offered
- **Fix and evidence:** Recordings that were already in the project are remembered; qa2_studio N2

### QA-31. Cut off at the largest text

- **Status:** VERIFIED
- **Platform, module:** both; appearance
- **How to reproduce and what happened:** 1.5 and 1.3, width 360
- **Expected:** fully visible
- **Fix and evidence:** Buttons under the title, lines wrap; qa2_font

### QA-32. "Delete all data" left servers and recordings

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** delete everything
- **Expected:** deleted and named
- **Fix and evidence:** Reopened: earlier database copies with a key and site sign-ins remained. Now they are deleted, the browser on Windows at the next start; wipe_test. Reopened: the key could be read in the database file. Now secure_delete, database compaction and log cleaning; on Android the browser folder is deleted; T10

### SEC-32. Accumulated requests were carried out in reverse order

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** give and withdraw a role while the owner is offline
- **Expected:** the last one applies
- **Fix and evidence:** Requests are sorted by time, and an old decision about a role does not pass; attack N-15

### SEC-40. Consent did not say that page text is sent

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** allow suggestions, open a chapter in another language
- **Expected:** separate consent
- **Fix and evidence:** Its own window and the key ai_text_ok; the text in the settings was corrected

### SEC-41. An endless page picture filled up memory

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a picture stream without an end
- **Expected:** a limit of 30 MB and 60 s
- **Fix and evidence:** One shared download for display and translation, safe_image.dart

### SEC-42. A small file unfolded into gigabytes

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a 32 KB PNG, 11000×11000
- **Expected:** refusal before unfolding
- **Fix and evidence:** A limit of 40 million pixels; translate_test

### CR-41. "Next chapter" opened another language without translation

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** chapters in your language ran out
- **Expected:** a question about translation
- **Fix and evidence:** The reader itself asks, on every path; qa112_screen_test

### CR-42. The consent question was not about translation

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** the first translation
- **Expected:** clear text
- **Fix and evidence:** See SEC-40

### CR-43. A wrong translation looked like a real one

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a chapter with a fancy font
- **Expected:** the original is visible
- **Fix and evidence:** Pressing a line shows it large and in the original; a note about machine translation; whatever was skipped is asked again

### CR-44. The place was lost when a chapter came out in your language

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** read the English one, the Russian one comes out
- **Expected:** the place is kept
- **Fix and evidence:** sharedProgress, a started chapter stays in the list

### CR-45. Help described old buttons

- **Status:** VERIFIED
- **Platform, module:** both; help
- **How to reproduce and what happened:** "How to open a site"
- **Expected:** correct captions
- **Fix and evidence:** Fixed, a new topic about reading with translation

### CR-46. Large text did not affect manga translation

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** text_scale 1.6
- **Expected:** larger
- **Fix and evidence:** The lower size grows with the setting, and a line opens in large type

### CR-47. Listen on a site without a voice gave an error

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** no downloaded voice
- **Expected:** offer a voice
- **Fix and evidence:** The same question as in the reader

### CR-48. A caption promised comfortable reading everywhere

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** the Sites section
- **Expected:** honest text
- **Fix and evidence:** "When "Read comfortably" appears…"

### QA-38. An endless "Translating the page…" on a broken page

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** scroll to a broken one
- **Expected:** a refusal and Retry
- **Fix and evidence:** Coming back to the page tries again; qa112 T1, W2

### QA-39. Pages without text were all loaded at once

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a chapter without text
- **Expected:** only the neighbouring ones
- **Fix and evidence:** A page without text is ready at once; T2, T2b

### QA-40. Searching a translated page gave an error

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a picture without text
- **Expected:** search works
- **Fix and evidence:** W1

### QA-41. With the chapter language Japanese, translation went into Russian

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** the "Chapter language" setting
- **Expected:** do not offer it
- **Fix and evidence:** Only Russian and English have a second language; T4

### QA-42. Listen hung if you turned translation off

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** Listen and at once Original
- **Expected:** a stop
- **Fix and evidence:** T3

### QA-49. Closing the screen with a question open counted as a refusal

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** the host changed the chapter
- **Expected:** not a refusal
- **Fix and evidence:** askYesNo; qa113_screen_test D1

### QA-50. Listen waited for a broken page forever

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** the next page did not load
- **Expected:** an error
- **Fix and evidence:** qa113_test G1

### CR-58. One damaged entry in the AI's answer left a whole page untranslated

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** 3 answers of 20
- **Expected:** the page is translated
- **Fix and evidence:** Intact entries are kept, what is missing is asked up to two more times; translate_test, ai_test. The tester: no more than 5 requests per portion, no endless retries

### CR-59. A line that arrives in capitals loses the English "I" and names

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 12 into English: "i had no relatives left"
- **Expected:** "I had…", names capitalised
- **Fix and evidence:** 1.1.4: Names are taken from other lines of the chapter, "I" is restored, and ordinary case goes to the AI

### CR-61. Neighbouring bubbles are mixed up, three bubbles are left untranslated with no explanation

- **Status:** VERIFIED
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** chapter 12, page 5
- **Expected:** each bubble separately
- **Fix and evidence:** 1.1.4: Two recognition passes: 34 lines instead of 20 on a hard page; a line is cut at a wide gap. Reopened because of CR-76

### QA-55. A shift is not noticed if the source line is right but the translation is a neighbour's

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a stand-in AI
- **Expected:** each line in its own bubble
- **Fix and evidence:** 1.1.4: A repeat of another line's translation and an answer without the source line are asked again

### SEC-55. A "video" with a list of addresses led the player onto the network

- **Status:** VERIFIED
- **Platform, module:** both; player
- **How to reproduce and what happened:** evil.mp4 with #EXTM3U
- **Expected:** refusal
- **Fix and evidence:** The start of the file is checked before opening. Reopened: UTF-16, an extra byte and MPD got round the list of bans. Now only real recordings are let through, and the player for your own files has no network

### SEC-56. A file:// bookmark from someone else's backup opened a network folder

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** importing a backup
- **Expected:** refusal
- **Fix and evidence:** A check before the first load and on import

### SEC-57. A 64 KB CBZ took up gigabytes

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** a 20000×20000 PNG
- **Expected:** refusal
- **Fix and evidence:** A limit of 50/30 million pixels, books and the studio too

### SEC-58. After a dropped connection the room received the host's private address

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** show A, go to B, a break
- **Expected:** address A
- **Fix and evidence:** The address that was shown is remembered

### SEC-59. A site saved a file by itself and replaced the page with a window

- **Status:** VERIFIED
- **Platform, module:** Windows; browser
- **How to reproduce and what happened:** a download without a press
- **Expected:** stopped
- **Fix and evidence:** Downloads are cancelled with a caption, windows only on a press

### SEC-60. The README said nothing about TRUST_PROXY

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** a server behind a proxy
- **Expected:** stated
- **Fix and evidence:** The README and a warning in the log

### CR-65. One chapter was in the list several times

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** the English Solo Leveling
- **Expected:** one line
- **Fix and evidence:** Translations inside the line

### CR-66. Two episode counters, and an old episode threw the count off

- **Status:** VERIFIED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** open episode 1 after 5
- **Expected:** the count is intact
- **Fix and evidence:** The count on the shelf; "Have you watched the episode?"

### CR-67. The screen went dark while reading

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; reader
- **How to reproduce and what happened:** read for a minute
- **Expected:** it stays on
- **Fix and evidence:** It goes dark after 10 minutes without movement; not checked on a phone

### CR-68. The last page led nowhere

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** keep scrolling
- **Expected:** the next chapter
- **Fix and evidence:** The "Chapter finished" sheet

### CR-69. New chapters in the second language were not reported

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** read with translation
- **Expected:** a notification
- **Fix and evidence:** Both languages are checked

### CR-70. "Download all" without a question

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** hundreds of chapters
- **Expected:** a question with a number
- **Fix and evidence:** Plus "Download the next 10"

### SEC-64. The video library mpv 0.36 / FFmpeg 6.0 was built in 2023

- **Status:** OPEN
- **Platform, module:** both; player
- **How to reproduce and what happened:** open a harmful video
- **Expected:** a fresh build
- **Fix and evidence:** This is media_kit's latest build; a replacement of our own needs a separate check. Before SEC-55 it could be reached with a fake video

### QA-57. The weekly backup froze the window with a large shelf

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** 5000 titles
- **Expected:** the window responds
- **Fix and evidence:** Grouping instead of going through one by one, writing the file in another thread

### QA-58. After the AI's "please wait" translation stopped altogether

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a 429 answer with Retry-After 2 s
- **Expected:** it continues by itself
- **Fix and evidence:** A pause of up to a minute, no more than twice, with a caption

### QA-59. A call and unplugged headphones did not stop reading aloud

- **Status:** VERIFIED
- **Platform, module:** Android; reading aloud
- **How to reproduce and what happened:** unplug the headphones
- **Expected:** silence
- **Fix and evidence:** pause() stops reading too; not checked on a phone

### QA-60. "Show all" built thousands of rows at once

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** 2000 chapters
- **Expected:** fast
- **Fix and evidence:** A long list in its own scrolling window

### QA-61. Line order: a column on the right was broken by a tall bubble on the left

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** two on the right, one on the left
- **Expected:** in order
- **Fix and evidence:** Sorting by columns. Reopened: a row was measured by its first bubble. Now by any of them

### QA-62. The top bar did not fit on a phone

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a 360 screen
- **Expected:** it fits
- **Fix and evidence:** Tabs as an icon, Refresh in the menu

### QA-63. A project longer than 6 hours lost its timing

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** save and open
- **Expected:** the time is intact
- **Fix and evidence:** A limit of 100 hours

### QA-64. A full disk was reported as no connection

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** little space
- **Expected:** a clear error
- **Fix and evidence:** A write error is separated from a network one

### QA-65. Two versions of a file were glued together

- **Status:** VERIFIED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** the file was replaced during a break
- **Expected:** start again
- **Fix and evidence:** The full size is compared

### QA-66. One deleted title stopped the check of the others

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** 404
- **Expected:** they are checked
- **Fix and evidence:** It is skipped; a Shikimori failure does not stop MangaDex

### CR-76. Two recognition passes duplicated lines

- **Status:** VERIFIED
- **Platform, module:** Windows; recognition
- **How to reproduce and what happened:** a chapter with a handwritten font
- **Expected:** each line once
- **Fix and evidence:** The whole bubble is taken from the pass that read more. Compared on 15 real pages

### CR-79. Undo erased the place in a started chapter (QA: N-1)

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** start chapter 2, mark up to 5, undo
- **Expected:** everything as it was
- **Fix and evidence:** The earlier entries and the shelf count come back

### CR-84. A shout in a handwritten font broke into pieces, each translated separately

- **Status:** OPEN
- **Platform, module:** Windows; recognition
- **How to reproduce and what happened:** chapter 2, pages 16 and 19
- **Expected:** a whole line or the original
- **Fix and evidence:** The frames are turned back by the tilt angle, and pieces on the same paper are joined. The critic: partly, not considered blocking

### CR-85. From misread words the AI made up a confident phrase

- **Status:** OPEN
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 2, pages 5 and 18
- **Expected:** the original
- **Fix and evidence:** A phrase with a long corrupted word stays in the original. The critic: partly, not considered blocking

### CR-86. A long word broke without a hyphen

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a narrow bubble
- **Expected:** the word is whole
- **Fix and evidence:** A wider label, a smaller font

### CR-88. Random capitals: "YOU should too"

- **Status:** OPEN
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 12
- **Expected:** ordinary case
- **Fix and evidence:** Capitals stay for abbreviations and whole shouts. The critic: partly, not considered blocking

### CR-89. A label covered the start of a neighbour's lines

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 12, page 12
- **Expected:** both visible
- **Fix and evidence:** The border is halfway between the bubbles

### CR-92. One bubble is sometimes translated in two pieces

- **Status:** OPEN
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** chapter 2, page 12
- **Expected:** one phrase
- **Fix and evidence:** The text is visible, but the phrase does not come together

### CR-93. The AI changes the meaning of some lines and the speaker's gender, differently from run to run

- **Status:** OPEN
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 12, pages 10 and 12
- **Expected:** the exact meaning
- **Fix and evidence:** Depends on the free AI. Holding a line opens the original

### QA-97. A correct long translation of a short line was dropped: "OMG" (QF12)

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a short bubble
- **Expected:** the translation is in place
- **Fix and evidence:** A line asked separately is allowed a long answer

### SEC-70. There is no PIN on entry: anyone who picks up the device sees history and rooms

- **Status:** FIXED
- **Platform, module:** both; app
- **How to reproduce and what happened:** open someone else's device
- **Expected:** entry by PIN
- **Fix and evidence:** 1.2.0: an entry code, lock_test. Files on disk are not encrypted, and the window says so

### QA-101. Chapters do not download once the system has closed the app

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; downloads
- **How to reproduce and what happened:** a queue, minimise
- **Expected:** they download in the background
- **Fix and evidence:** 1.2.0: a system task finishes the queue, qa115_test. Not checked on a phone. Chapters from Mihon extensions wait for the app to start

### QA-103. The seventh person in a conversation saw themselves speaking although the room had refused them

- **Status:** FIXED
- **Platform, module:** both; calls
- **How to reproduce and what happened:** 6 are speaking, join as the seventh
- **Expected:** a refusal and leaving the conversation
- **Fix and evidence:** The test shared_test

### QA-104. After "Delete all data" sources did not work until a restart

- **Status:** FIXED
- **Platform, module:** Windows; sources
- **How to reproduce and what happened:** delete everything, open sources
- **Expected:** they work
- **Fix and evidence:** The engine is created anew. There is no separate test

### QA-105. A download in progress created the erased folders again

- **Status:** FIXED
- **Platform, module:** both; deletion
- **How to reproduce and what happened:** download and delete everything
- **Expected:** empty
- **Fix and evidence:** Downloads are stopped first. There is no separate test

### QA-106. An "all languages" source: a second request changed the language of chapters already received

- **Status:** FIXED
- **Platform, module:** both; sources
- **How to reproduce and what happened:** Russian, then English
- **Expected:** the earlier language
- **Fix and evidence:** The test extensions_test

### QA-107. Deleting a link turned sources off, while the text promised the opposite

- **Status:** FIXED
- **Platform, module:** Android; sources
- **How to reproduce and what happened:** remove a link
- **Expected:** honest text
- **Fix and evidence:** The behaviour is the same, the text was corrected

### QA-108. In the background a chapter vanished from the queue if the server was busy

- **Status:** FIXED
- **Platform, module:** Android; downloads
- **How to reproduce and what happened:** a 503 answer
- **Expected:** it stays in the queue
- **Fix and evidence:** The test qa115_test. Not checked on a phone

### QA-113. Right after being accepted to a server: "Only a moderator can open"

- **Status:** FIXED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** join by link and open a room at once
- **Expected:** it opens
- **Fix and evidence:** The full run found it: the member list arrives slightly later than the permission

### CR-94. A room promised to show a site by itself

- **Status:** FIXED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** open a site from a room
- **Expected:** it is clear that it is not shown
- **Fix and evidence:** A row with a "Show to the room" button

### CR-95. You cannot start reading together from a title page

- **Status:** FIXED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** the title page menu
- **Expected:** one action
- **Fix and evidence:** "Read and watch together". There is no separate test

### CR-96. "Repository" and "extension" in ordinary mode

- **Status:** FIXED
- **Platform, module:** both; sources
- **How to reproduce and what happened:** the Sources section
- **Expected:** clear without knowledge
- **Fix and evidence:** "Add by link"

### CR-97. Two contradictory messages without internet

- **Status:** FIXED
- **Platform, module:** both; search
- **How to reproduce and what happened:** search offline
- **Expected:** one, and Retry
- **Fix and evidence:** Search tests

### CR-98. The earlier translation is described, conversations and sources are missing

- **Status:** FIXED
- **Platform, module:** both; help
- **How to reproduce and what happened:** Help
- **Expected:** as it really is
- **Fix and evidence:** Rewritten in two languages

### QA-115. "Looking for chapters…" did not go away if the second chapter language did not load

- **Status:** FIXED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** a title page, MangaDex does not answer
- **Expected:** the available chapters are shown
- **Fix and evidence:** The test sources_screen_test found it

### QA-116. The lock was removed even if erasing failed

- **Status:** FIXED
- **Platform, module:** both; entry code
- **How to reproduce and what happened:** "Forgot the code?", a locked file
- **Expected:** the lock stays
- **Fix and evidence:** The test lock_test

### QA-117. A room in a server just created: "No internet connection"

- **Status:** FIXED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** create and open at once
- **Expected:** it opens
- **Fix and evidence:** It waits for the connection for up to 5 seconds, the test qa2_spaces_test

### QA-125. A second note on the same page silently disappeared

- **Status:** FIXED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** two bookmarks on a page
- **Expected:** the new note replaces the earlier one
- **Fix and evidence:** The test feat114_test

### QA-126. One new video caused notifications about old ones

- **Status:** FIXED
- **Platform, module:** both; notifications
- **How to reproduce and what happened:** a channel, one new video
- **Expected:** one notification
- **Fix and evidence:** The test youtube_test

### QA-127. A press with the app closed opened Home

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; notifications
- **How to reproduce and what happened:** close the app, press the notification
- **Expected:** the chapter or the video
- **Fix and evidence:** Not checked on a phone

### QA-128. Changing the period withdrew an invitation already sent

- **Status:** FIXED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** send a link, choose another period
- **Expected:** the earlier link works
- **Fix and evidence:** The test feat114_test. A QR code that was shown does not count as sent

### QA-129. Video search distinguished upper- and lowercase Russian letters

- **Status:** FIXED
- **Platform, module:** both; search
- **How to reproduce and what happened:** a Russian title in lowercase
- **Expected:** finds it capitalised too
- **Fix and evidence:** The test qa120_test

### QA-143. If the app was minimised, the connection to others dropped and the system muted the microphone

- **Status:** FIXED
- **Platform, module:** Android; calls
- **How to reproduce and what happened:** a conversation, minimise
- **Expected:** the conversation goes on
- **Fix and evidence:** A service with a notification and a Leave button. In the emulator, 28 seconds minimised without a break

### CR-100. Notifications from channels the person did not choose

- **Status:** FIXED
- **Platform, module:** both; first launch
- **How to reproduce and what happened:** first launch
- **Expected:** no notifications
- **Fix and evidence:** The test flows_test

### CR-101. An error opening a chapter without Retry, another source's chapter led to MangaDex

- **Status:** FIXED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** a chapter offline
- **Expected:** Retry, the right link
- **Fix and evidence:** Only the code was checked

### CR-102. "Server" and technical words in ordinary mode

- **Status:** FIXED
- **Platform, module:** both; errors
- **How to reproduce and what happened:** network errors
- **Expected:** simple words
- **Fix and evidence:** Error tests

### CR-108. "No chapters yet" next to "You need to sign in"

- **Status:** FIXED
- **Platform, module:** both; manga title page
- **How to reproduce and what happened:** a locked manga
- **Expected:** no button, the reason below
- **Fix and evidence:** Fixed

### CR-109. A slow site gets no result after connecting

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** an answer longer than 45 s
- **Expected:** it says that the site is slow
- **Fix and evidence:** Fixed

### CR-110. Changing the language hides connected sites

- **Status:** FIXED
- **Platform, module:** both; language
- **How to reproduce and what happened:** a Russian site → English
- **Expected:** the site is in place
- **Fix and evidence:** Fixed

### CR-111. It is hard to find how to disconnect a site

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** site settings
- **Expected:** a button at the bottom
- **Fix and evidence:** Fixed

### CR-112. Join, Leave, Collector and Open a site are in the wrong places

- **Status:** FIXED
- **Platform, module:** both; English
- **How to reproduce and what happened:** English
- **Expected:** the right words
- **Fix and evidence:** Fixed

### CR-113. Help does not match the program: voice, another site

- **Status:** FIXED
- **Platform, module:** both; help
- **How to reproduce and what happened:** read Help
- **Expected:** it matches
- **Fix and evidence:** Fixed

### CR-114. General search says "Nothing found" while sites are still answering

- **Status:** FIXED
- **Platform, module:** both; search
- **How to reproduce and what happened:** search from Home
- **Expected:** it waits for the sites
- **Fix and evidence:** Fixed

### SEC-79. A site's password remains after erasing data and disconnecting

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** delete all data
- **Expected:** settings files are erased
- **Fix and evidence:** Only the code was checked

### SEC-80. Someone else's backup leads an extension to another server

- **Status:** FIXED
- **Platform, module:** Android; backups
- **How to reproduce and what happened:** importing a backup
- **Expected:** the address is dropped
- **Fix and evidence:** The test ext_address_test

### SEC-81. Another list passes an extension off as checked

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** a second list
- **Expected:** the main one wins
- **Fix and evidence:** Only the code was checked

### QA-147. After connecting a site the title page says "disconnected"

- **Status:** FIXED
- **Platform, module:** both; manga title page
- **How to reproduce and what happened:** connect and come back
- **Expected:** the site is in place
- **Fix and evidence:** Only the code was checked

### QA-148. "Disconnect the site" leads to the site catalog

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** disconnect
- **Expected:** the Read section
- **Fix and evidence:** The test manga_test

### QA-150. "To the chapter list" opens the wrong title page

- **Status:** FIXED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** finish a manga from a site
- **Expected:** the site's title page
- **Fix and evidence:** The test manga_test

### QA-151. Chapters of a multilingual site disappear after changing the language offline

- **Status:** FIXED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** change the language
- **Expected:** the chapters are in place
- **Fix and evidence:** The test manga_test

### QA-152. The reason an extension broke is lost

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** a broken extension
- **Expected:** the reason is named
- **Fix and evidence:** Only the code was checked

### QA-155. Changing the language hides sites in a third language

- **Status:** FIXED
- **Platform, module:** both; language
- **How to reproduce and what happened:** chapters ja, ru → en
- **Expected:** the sites are in place
- **Fix and evidence:** Only the code was checked

### QA-164. Old data, a new reading program: no site list, and Refresh does not bring it back

- **Status:** FIXED
- **Platform, module:** Windows; sites
- **How to reproduce and what happened:** delete the program's folder, download it again
- **Expected:** the list and sites are in place
- **Fix and evidence:** They come back by themselves, there is a test

### QA-170. Desu showed English titles in the Russian app

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** connect Desu
- **Expected:** Russian titles
- **Fix and evidence:** Connecting a Russian site turns on Russian titles; on Android a site's setting applies at once, without a restart

### QA-171. Several chapters could be downloaded only through a hidden menu, and downloads are not visible in Read

- **Status:** FIXED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** open a manga
- **Expected:** a button in view
- **Fix and evidence:** A Download button, progress with cancel, the filter "Downloaded only", a Downloaded section

### QA-172. A manga is locked behind sign-in, and looking for it on another site was not offered

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** Solo Leveling on ReadManga
- **Expected:** a second button
- **Fix and evidence:** "Find on another site"

### QA-173. Download progress froze on the screen, Stop worked but the caption "Left to download" did not change

- **Status:** FIXED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** download all chapters, stop
- **Expected:** the Download button returns at once
- **Fix and evidence:** Every change signal is now different, there is a test

### QA-175. Notifications about new chapters and releases did not turn on in the APK: the system did not find the same icon

- **Status:** FIXED
- **Platform, module:** Android; notifications
- **How to reproduce and what happened:** turn on notifications
- **Expected:** a notification arrives
- **Fix and evidence:** The cause is shared with QA-174. The notification about a new chapter itself was not checked live

### QA-176. An error in a sheet opened from the bottom was not visible: the message appeared under it

- **Status:** FIXED
- **Platform, module:** both; messages
- **How to reproduce and what happened:** deny the microphone in a room
- **Expected:** it is clear what happened
- **Fix and evidence:** The message is above the sheet, a button "Open settings", the test room_sheet_test

### QA-178. Drawing strokes were taken for letters, and the voice read out stray marks and single letters

- **Status:** FIXED
- **Platform, module:** Android; reading aloud
- **How to reproduce and what happened:** a long manhua page, Listen
- **Expected:** only lines are read
- **Fix and evidence:** Filtering by confidence and words, the test scribble_test on real data

### QA-179. A server or room was deleted, but the open room stayed on the screen

- **Status:** FIXED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** delete a server during a conversation
- **Expected:** everyone has left
- **Fix and evidence:** The room watches the server, a test in spaces_test

### QA-180. With the app minimised, recording went on but recorded silence

- **Status:** FIXED
- **Platform, module:** Android; studio
- **How to reproduce and what happened:** a recording, minimise
- **Expected:** the recording is stopped, what was said is intact
- **Fix and evidence:** It stops with an explanation; if the microphone was silent for the whole recording, it says so

### QA-183. The first Listen after startup did nothing, only the second worked

- **Status:** FIXED
- **Platform, module:** both; reading aloud
- **How to reproduce and what happened:** start, open a chapter, Listen
- **Expected:** reading starts at once
- **Fix and evidence:** The voice list waits until the downloaded set is checked. A test in voices_test, it fails on the old code

### QA-185. Full screen paused the video: both in narrations and on sites

- **Status:** FIXED
- **Platform, module:** Android; player
- **How to reproduce and what happened:** open a video, "Full screen"
- **Expected:** the video goes on playing
- **Fix and evidence:** Android hides the page for a moment, and the site pauses by itself. That pause is lifted, one set by a person is not. Checked in the emulator

### QA-186. Tabs from last time loaded by themselves, and video in them started playing

- **Status:** FIXED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** open an episode on YouTube, close, open another site
- **Expected:** only the open tab plays
- **Fix and evidence:** An earlier tab loads when it is opened. The test QCB in qa114_screens_test

### QA-187. You could not choose an audio track, and subtitles were labelled "rus"

- **Status:** FIXED
- **Platform, module:** both; your own video
- **How to reproduce and what happened:** open a video with two tracks
- **Expected:** a choice of voice-over and the language in words
- **Fix and evidence:** The sheet "Sound and subtitles", a test in watch128_test

### QA-190. On VK Video the place was not remembered: the player is hidden in a closed part of the page

- **Status:** FIXED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** watch an episode on VK, close, open again
- **Expected:** "Continue watching" from this place
- **Fix and evidence:** The video search goes into hidden parts and foreign frames; a search mark in the address does not create a second place

### QA-192. Drawing strokes turned into "Ss. ip Go" over the page

- **Status:** FIXED
- **Platform, module:** Android; chapter translation
- **How to reproduce and what happened:** translate a real manga
- **Expected:** only the lines are captioned
- **Fix and evidence:** Scraps without normal words are filtered out, a test in ocr_test

### QA-193. Your own English file was read as Russian, and pages could not be translated in place

- **Status:** FIXED
- **Platform, module:** both; chapter translation
- **How to reproduce and what happened:** open your own CBZ in English
- **Expected:** the language is clear by itself, there is "Translate pages"
- **Fix and evidence:** The language is determined from the page; an item under More

### QA-197. The system part of Edge itself connects to Microsoft (an outlook.com certificate) past Access

- **Status:** BLOCKED
- **Platform, module:** Windows; Access
- **How to reproduce and what happened:** open the built-in browser with Tor, watch the processes' connections
- **Expected:** no connections past the gateway
- **Fix and evidence:** Tried: turning off SmartScreen and Edge background services with switches, a DNS ban, a clean profile. The content is encrypted and unknown to us; Microsoft sees the real address. It could not be closed without changing the system. Android is not affected

### QA-198. Anime were captioned with romanised Japanese titles

- **Status:** FIXED
- **Platform, module:** both; English
- **How to reproduce and what happened:** English, Watch
- **Expected:** Attack on Titan
- **Fix and evidence:** Shikimori's English title is used

### QA-199. After turning Access on or off, rooms could wait for a connection for up to a minute

- **Status:** FIXED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** join a room, switch Access
- **Expected:** a connection at once
- **Fix and evidence:** `NetRoute.opened`, a test in spaces_attack_test

### QA-202. A paid chapter opens empty or with an unclear error

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** a locked chapter: no pages; MangaLib gives the site's answer in English
- **Expected:** it says that the chapter is paid
- **Fix and evidence:** The reason "The chapter is locked on the site", and the whole site is not considered broken; extensions_test, ext_reason_test

### QA-203. Sites blocked by the provider simply "do not answer"

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** open a site on blogspot.com
- **Expected:** a hint about what will help
- **Fix and evidence:** A caption in the list and a button "Turn on Access"; 31 sites on Windows and 35 on Android were checked through ByeDPI

### QA-205. With Tor on, some sites refuse and the reason is not named

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** Tor is on, open Senkuro: "This site does not let the app in"
- **Expected:** it says that Access is the cause
- **Fix and evidence:** "The site does not let you in through Access" and a button to it; sources_screen_test

### SEC-87. "Delete all data" left VPN keys and proxy passwords

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** erase data: the file access.sealed and the folder access are in place
- **Expected:** everything is erased
- **Fix and evidence:** Access.wipe; audit130_test

### SEC-88. Windows programs were started by a short name

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; startup
- **How to reproduce and what happened:** put reg.exe next to a book and open the book: the planted one starts
- **Expected:** only Windows' own programs
- **Fix and evidence:** Full paths, and the book's folder is excluded from the search for programs and libraries; audit130_test

### SEC-89. On an old Android System WebView pages went directly, and the app might not open

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; Access
- **How to reproduce and what happened:** a WebView without a proxy setting, turn on Access
- **Expected:** the page does not open, the reason is named
- **Fix and evidence:** The error no longer prevents startup, and the browser and YouTube explain the reason. Not checked on such a device

### SEC-90. Another list could replace a connected site with its own file of the same name

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** add a second list with a higher version, wait for an update
- **Expected:** only the earlier list updates it
- **Fix and evidence:** We remember where a site was installed from; extensions_test

### SEC-91. A page already open could keep a connection past Access

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; Access
- **How to reproduce and what happened:** open a video, turn on Access
- **Expected:** the page reloads through it
- **Fix and evidence:** The browser and YouTube reload. Traffic was not captured separately

### SEC-92. The local gateway has no password: another program on the device can go through your VPN or proxy

- **Status:** OPEN
- **Platform, module:** both; Access
- **How to reproduce and what happened:** find the port on 127.0.0.1 and send a request
- **Expected:** only this app
- **Fix and evidence:** A password on the gateway does not help: the ByeDPI and Tor ports have none. Tor Browser and Orbot work the same way. An ordinary web page cannot use it

### CR-118. Bringing back missing sites broke on a network failure and did not work on Windows

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** files missing without internet; missing on Windows
- **Expected:** a retry helps, the list is intact
- **Fix and evidence:** The needed site first, the others after it, a disconnected one does not come back; extensions_test, app_sites_test

### CR-119. The reason for a refusal was guessed wrongly

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** an address with the word login or premium, a TLS break
- **Expected:** a connection problem differs from payment and sign-in
- **Fix and evidence:** The connection is checked first; a chapter without pages is not called paid without a sign; ext_reason_test

### CR-120. Advice on the error screen went in circles

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** a site with a check while Access is on; a silent site while it is on
- **Expected:** advice depends on the method and the site
- **Fix and evidence:** For ByeDPI and sites with a check, the ordinary reason; "Change the method"; after connecting the site opens by itself

### QA-208. After connecting a site it is not clear that it is connected, and Read opens another

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** connect a second site from the middle of the list and press Read
- **Expected:** the button leads to the new site
- **Fix and evidence:** The button at the bottom is called "Read on …" with the site's name and opens it; manga_test

### QA-213. Back on a tab closes the program

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; navigation
- **How to reproduce and what happened:** Read → Back
- **Expected:** Home opens
- **Fix and evidence:** manga_test

### QA-216. Thousands of tags in one heap

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** PureManga, 2211 tags
- **Expected:** a search, 60 in view
- **Fix and evidence:** manga_test

### QA-217. An error reading filters on 23 sites

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; filters
- **How to reproduce and what happened:** mangataro, inkr
- **Expected:** filters open
- **Fix and evidence:** Repeated live: 22 of 23, scanvf itself answers 404

### QA-218. Unchecked sites stood on a par with working ones

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; 18+ sites
- **How to reproduce and what happened:** "Show 18+ sites"
- **Expected:** working ones first
- **Fix and evidence:** 507 were visited on Windows and 504 on Android

### CR-122. A genre that vanished from a drop-down list was lost silently

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** restarting the engine
- **Expected:** a message
- **Fix and evidence:** filters_test

### CR-123. Reset worked only after the site answered

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** Reset and at once Show
- **Expected:** at once
- **Fix and evidence:** Erased on the spot; a separate button "Ask again"

### SEC-97. A banned collection is visible after Refresh

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** Refresh
- **Expected:** not visible and cannot be installed
- **Fix and evidence:** manga_test

### SEC-98. Banned tags are visible in drop-down lists

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** a site with genres as a list
- **Expected:** hidden
- **Fix and evidence:** neverTag in every kind of filter; filters_test

### CR-127. A failed check was called "The site did not name genres", and the site received extra requests

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** a dropped connection
- **Expected:** an honest reason
- **Fix and evidence:** Refusals are counted for the whole list, a limit of 120 titles without scrolling, Retry

### QA-220. Filter names of MangaDex and of Turkish and Vietnamese sites stayed foreign

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** Filters
- **Expected:** the program's language
- **Fix and evidence:** filter_names, filters_test

### QA-222. Tags a site sorted by letter could not be excluded

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** HentaiClap, Tags, "C"
- **Expected:** can be excluded
- **Fix and evidence:** A nested group inherits the outer one's meaning; filters_test, manga_test

### QA-223. Tags sorted by letter were empty on Windows

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; filters
- **How to reproduce and what happened:** HentaiClap, Tags
- **Expected:** the tags are visible
- **Fix and evidence:** The request goes one level deeper; a live try

### CR-131. With a silent site it said "hidden by your filters"

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; 18+ sites
- **How to reproduce and what happened:** the site stopped answering
- **Expected:** an honest reason
- **Fix and evidence:** Its own text and a stop; read by the critic, not triggered live

### QA-225. An edit in the studio is lost if the app is closed right away

- **Status:** FIXED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** change the text of a phrase and close the window within the same half second
- **Expected:** the text is saved
- **Fix and evidence:** an edit was written half a second later, and nothing saved the project on exit. 1.4.3: the project screen saves edits on exit and when minimised, test W6 in regress_w_test

### QA-226. After "Show 18+ sites" none of them can be seen

- **Status:** FIXED
- **Platform, module:** both; 18+ sites
- **How to reproduce and what happened:** many languages or English, "Show 18+ sites"
- **Expected:** the sites are visible
- **Fix and evidence:** The list stopped at 80 rows, and 18+ sites stand below ordinary ones. 1.4.4: the "18+ only" filter and "Show more"; manga_test

## P3. Minor

### SEC-09. After a long break the room has no host

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** a break longer than 45 s
- **Expected:** the creator is host again
- **Fix and evidence:** the test "a host who lost the connection for long"

### SEC-10. A home server is open to the network and to sites

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** a connection with a foreign Origin
- **Expected:** refusal
- **Fix and evidence:** A foreign Origin is rejected (test); a device is allowed one room of its own

### SEC-11. "Next chapter" opens file: and network addresses

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** rel=next with file://
- **Expected:** only http and https
- **Fix and evidence:** Neighbouring chapters only on the same site; the browser does not open other schemes

### SEC-12. openUrl passes any scheme to the system

- **Status:** VERIFIED
- **Platform, module:** both; links
- **How to reproduce and what happened:** a file: or intent: address
- **Expected:** only http and https
- **Fix and evidence:** openUrl and YouTube let only http and https through

### SEC-13. No limit on unpacked size

- **Status:** VERIFIED
- **Platform, module:** both; reader, studio
- **How to reproduce and what happened:** a 446 KB archive unfolds into 100 MB
- **Expected:** refusal with an explanation
- **Fix and evidence:** 64 MB per file, 300 MB per book

### SEC-14. Video titles go to the AI before consent

- **Status:** VERIFIED
- **Platform, module:** both; AI
- **How to reproduce and what happened:** the first start of a build with a key
- **Expected:** a question first
- **Fix and evidence:** The AI is off, with a question before the first request

### QA-16. A new voice is not visible until a restart

- **Status:** VERIFIED
- **Platform, module:** both; voices
- **How to reproduce and what happened:** install a voice in the system
- **Expected:** visible at once
- **Fix and evidence:** The list updates after installation; regress 15

### QA-17. Pressing Record twice starts two recordings

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** press twice without a countdown
- **Expected:** one recording
- **Fix and evidence:** regress Y1

### QA-18. A project archive reveals the video path with the user name

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** project.json: C:\\Users\\Name
- **Expected:** only the file name
- **Fix and evidence:** regress 07

### QA-19. "Place in a row" undoes the order from the Start field

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** put line 3 first, place in a row
- **Expected:** the order is kept
- **Fix and evidence:** Ordered by time; regress 08

### QA-20. A truncated database copy is treated as finished

- **Status:** VERIFIED
- **Platform, module:** both; database
- **How to reproduce and what happened:** kill the program while it copies
- **Expected:** the copy is redone
- **Fix and evidence:** A copy of a different size is redone; regress 03

### QA-21. A message disappears without a connection

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** send it offline
- **Expected:** the text stays in the field
- **Fix and evidence:** The text stays in the field

### QA-22. When the microphone is refused, there is no way to the settings

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; studio
- **How to reproduce and what happened:** deny the microphone
- **Expected:** a hint where to turn it on
- **Fix and evidence:** A hint for Windows and Android

### QA-23. Export reads the whole WAV into memory

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; studio
- **How to reproduce and what happened:** an hour of stereo is 630 MB
- **Expected:** as a stream
- **Fix and evidence:** Android copies as a stream through the system window; not checked on a phone

### CR-17. Guides do not match the interface

- **Status:** VERIFIED
- **Platform, module:** both; guides
- **How to reproduce and what happened:** "A room for a call", "project notes", "Create a project"
- **Expected:** captions from the program
- **Fix and evidence:** Help was rewritten, and a test compares the captions with the program

### CR-19. Hidden panels cannot be brought back from the keyboard

- **Status:** VERIFIED
- **Platform, module:** Windows; reader
- **How to reproduce and what happened:** only a touch toggles the panels
- **Expected:** a key
- **Fix and evidence:** Enter shows and hides, Esc first brings the panels back

### CR-20. A screen reader does not hear which section is open

- **Status:** VERIFIED
- **Platform, module:** both; menu
- **How to reproduce and what happened:** the choice is conveyed by colour
- **Expected:** selected
- **Fix and evidence:** selected on the section

### CR-21. The first screen asks you to choose among 57 channels

- **Status:** VERIFIED
- **Platform, module:** both; first launch
- **How to reproduce and what happened:** a clean installation
- **Expected:** first, what the person wants to do
- **Fix and evidence:** "Where shall we start?" and four answers; channels connect by themselves

### CR-23. "Hidden genres" is described wrongly

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** the genre disappears from the catalog too
- **Expected:** an honest caption
- **Fix and evidence:** "We do not show it in the catalog and suggestions"

### CR-24. Settings speak the developer's language

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** an API key and a quota next to the theme; no text size
- **Expected:** Advanced apart, text size
- **Fix and evidence:** Ten main rows, the rest under Advanced, text size

### SEC-20. A participant moved the room to their device

- **Status:** DEFERRED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** an announcement with time 0
- **Expected:** the earlier host
- **Fix and evidence:** The earlier bypasses are closed. What remains: right after the program starts, a member with the right to open rooms and a modified program can move people to themselves. A choice "Open at: …" is needed; until then, with people you barely know, let only moderators open rooms

### SEC-25. A relay could send a 100 MB frame

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** compression and no limit
- **Expected:** the connection is closed
- **Fix and evidence:** Compression is off, a large frame breaks the connection; what remains: the frame itself does reach memory

### SEC-26. An announcement from the future

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** the date 2036
- **Expected:** dropped
- **Fix and evidence:** No more than two minutes ahead

### SEC-27. The signature check queue has no limit

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** 1010 events
- **Expected:** a limit
- **Fix and evidence:** Up to 1500 at once

### SEC-28. A key change was lost when the program closed

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** close right after a removal
- **Expected:** sent later
- **Fix and evidence:** The mark is saved

### SEC-29. Changing the room key was cheap to cause

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** a removed person knocks
- **Expected:** the key does not change
- **Fix and evidence:** It changes only if the person who left knew it

### CR-35. The new server window has no Cancel

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** open the window
- **Expected:** there is one
- **Fix and evidence:** Added

### CR-36. Icons without captions

- **Status:** VERIFIED
- **Platform, module:** both; catalog
- **How to reproduce and what happened:** Read, Read aloud
- **Expected:** captions
- **Fix and evidence:** Paste, "Open a file", rare things under More in words

### QA-33. A dropped connection showed technical text

- **Status:** VERIFIED
- **Platform, module:** both; voices
- **How to reproduce and what happened:** break the connection
- **Expected:** clear text
- **Fix and evidence:** "The connection dropped. Please try again."

### QA-34. After a move the old device lives on as its own copy

- **Status:** DEFERRED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** move and do not delete
- **Expected:** one device
- **Fix and evidence:** The app warns; there is no switch yet

### QA-35. Without internet it asked about the mobile network

- **Status:** VERIFIED
- **Platform, module:** both; voices
- **How to reproduce and what happened:** no network
- **Expected:** "No connection"
- **Fix and evidence:** Whether there is a network is checked first

### SEC-33. Moving with an old file revived a withdrawn link

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** withdraw, move with an old file
- **Expected:** the link does not work
- **Fix and evidence:** After a move all invitations are new

### SEC-34. Junk from a link holder pushed out honest requests

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** 60 events
- **Expected:** the request arrives
- **Fix and evidence:** The excess waits in a queue, the limit is higher

### SEC-35. "Delete all data" left a copy with keys

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** a .broken file
- **Expected:** deleted
- **Fix and evidence:** The file, the draft and copies are deleted; an error is shown; attack N-18

### SEC-36. A move brought back those the relay kept silent about

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** no answer about the ban
- **Expected:** not a member
- **Fix and evidence:** Without a key to the new document only confirmed members remain

### CR-37. "We will check again after 17:15" is out of date the next day

- **Status:** VERIFIED
- **Platform, module:** both; channels
- **How to reproduce and what happened:** open on another day
- **Expected:** "at the next update"
- **Fix and evidence:** The date is shown too: "after 17:15 (27.12)"

### QA-37. Actions within one second ran in random order

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** change a role twice within a second while the owner is offline
- **Expected:** the last one applies
- **Fix and evidence:** Each request is a second younger than the previous one; attack N-15

### SEC-43. One paragraph sent megabytes to the AI

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a 2 MB paragraph
- **Expected:** a request limit
- **Fix and evidence:** Blocks of up to 4000 characters, a request of up to 4500, a daily allowance for the built-in key

### SEC-44. An address with a token remained with history off

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** save_history=0
- **Expected:** no address
- **Fix and evidence:** The key of a place is a hash; sign-in keys are cut out; clearing removes places too

### SEC-45. Texts of the pages you read piled up

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** read with translation
- **Expected:** a limit and clearing
- **Fix and evidence:** Up to 100 MB, not written without history, cleared with history

### SEC-46. A page made the app contact the home network

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a picture with a 192.168.* address
- **Expected:** refusal
- **Fix and evidence:** The name, the address and every redirect are checked

### SEC-47. "Translate the page (Google)" silently gave away the full address

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** the browser menu
- **Expected:** a question
- **Fix and evidence:** A question the first time and always when the address has keys; there is no such item for home addresses

### CR-49. Unnatural captions

- **Status:** VERIFIED
- **Platform, module:** both; English
- **How to reproduce and what happened:** Easy reading, Any translation
- **Expected:** living language
- **Fix and evidence:** Reader view, All teams, narration, dates like Dec 30, 2018

### CR-50. Translation into Russian was offered for Japanese and other languages

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** "Chapter language: Japanese"
- **Expected:** do not offer it
- **Fix and evidence:** See QA-41

### CR-51. One story is shown twice

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** Home
- **Expected:** once
- **Fix and evidence:** The one at the top is removed from Unfinished

### CR-52. "with translation" when translation is off

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** turn translation off
- **Expected:** "in English"
- **Fix and evidence:** The caption depends on the setting

### CR-53. Next read as a page

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** the bottom of the reader
- **Expected:** "Next chapter"
- **Fix and evidence:** Renamed

### QA-43. What you read in another language did not count

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** read 1–3, Russian ones came out
- **Expected:** chapter 4
- **Fix and evidence:** T8, T8b

### QA-44. A bookmark from comfortable reading lost its place

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** open the bookmark
- **Expected:** the same paragraph
- **Fix and evidence:** Comfortable reading opens at the paragraph

### QA-45. A page address stayed in the database

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** history is off
- **Expected:** no address
- **Fix and evidence:** See SEC-44; W4

### QA-46. Site names are cut off at 1.6

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** width 360
- **Expected:** visible
- **Fix and evidence:** One column

### QA-47. A slow site: "no text found" too early

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a slow load
- **Expected:** wait for loading
- **Fix and evidence:** The time runs after loading, the limit is about 40 s

### DEV-01. A download retry woke up after the storage was closed

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** the full run, regress 12
- **Expected:** a stop
- **Fix and evidence:** ChaptersRepository.close

### SEC-50. Consent to translation turned on sending video titles

- **Status:** VERIFIED
- **Platform, module:** both; AI
- **How to reproduce and what happened:** allow translation
- **Expected:** separate consents
- **Fix and evidence:** Two independent switches in the settings

### SEC-53. The remainder of SEC-42: several large pictures at once take up to 1.5 GB for a few seconds

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a harmful page in comfortable reading
- **Expected:** unfold one at a time
- **Fix and evidence:** 1.1.4: They unfold one at a time, the limit is 25 million pixels

### CR-56. The translation is visible before the picture

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; translation
- **How to reproduce and what happened:** opening a page for the first time on a weak computer
- **Expected:** the picture first
- **Fix and evidence:** 1.1.4: The labels wait for the picture itself

### CR-57. The translation sometimes slips to a neighbouring line

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a Russian chapter into English: about 8 lines in a row
- **Expected:** each line in its own bubble
- **Fix and evidence:** Fixed in 1.1.3: the lines of one bubble are collected whole, the translation is compared with the source line, and someone else's is requested again. Three live chapters without a shift; the critic: 195 lines of four chapters without a shift; the tester: a retry puts lines back in place. What remains is QA-55, QA-56

### QA-51. "Mark as unread" did nothing

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** read in another language
- **Expected:** the mark is removed
- **Fix and evidence:** M1

### QA-52. A bookmark at the end of a page opened the beginning

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a bookmark on the last paragraph
- **Expected:** the same paragraph
- **Fix and evidence:** K1

### QA-53. After turning translation off the question was asked again

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** turn it off in the settings
- **Expected:** do not ask
- **Fix and evidence:** Checked live

### DEV-02. regress_test got stuck on test 02 in the shared run

- **Status:** VERIFIED
- **Platform, module:** Windows; tests
- **How to reproduce and what happened:** twice for the developer
- **Expected:** the file finishes
- **Fix and evidence:** A media_kit debug file with another process's memory address: the tests delete it. The tester found the cause

### CR-60. A capital in the middle of a sentence split across two bubbles

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; translation
- **How to reproduce and what happened:** "The only thing I want to be" / "Is an eminence…"
- **Expected:** "is"
- **Fix and evidence:** 1.1.4: The continuation of a sentence does not start with a capital

### QA-56. Two bubbles on one axis with a gap of 1.0–1.57 line heights stick together

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** an artificial example
- **Expected:** two lines
- **Fix and evidence:** 1.1.4: Joining is stricter, and the test has no false joins

### SEC-61. Silent connections were not closed

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** 3000 from one address
- **Expected:** a limit
- **Fix and evidence:** 10 seconds and a limit per address

### SEC-62. Consent to Google arrived with someone else's backup

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** importing settings
- **Expected:** not carried over
- **Fix and evidence:** google_ok, save_history, safe_search

### SEC-63. Repeating old events of a member who left

- **Status:** VERIFIED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** repeat signed events
- **Expected:** dropped
- **Fix and evidence:** Event numbers are remembered for the whole life of the room

### SEC-65. Search without protection from adult pages

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a child searching
- **Expected:** safe search
- **Fix and evidence:** On from the start, turned off under Privacy

### CR-71. The chapter number is cut off

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** a narrow screen
- **Expected:** visible
- **Fix and evidence:** The number comes first. Reopened: the volume took up the space. Now the chapter number is first

### CR-72. The description did not expand

- **Status:** VERIFIED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** a long description
- **Expected:** it expands
- **Fix and evidence:** "Read in full"

### CR-73. "Read: one-shot" as the main button

- **Status:** VERIFIED
- **Platform, module:** both; title page
- **How to reproduce and what happened:** Berserk
- **Expected:** clear
- **Fix and evidence:** "A short story, 1 chapter" as the second button

### CR-74. "What shall we listen to?"

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; search
- **How to reproduce and what happened:** empty search
- **Expected:** about everything
- **Fix and evidence:** "What are we looking for?"

### QA-67. An endless "Translating the page…" after a broken last one

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** go back a page
- **Expected:** it is translated
- **Fix and evidence:** The queue starts again

### QA-68. With a full disk a page was not translated

- **Status:** VERIFIED
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** a full disk
- **Expected:** it is translated
- **Fix and evidence:** A write error does not get in the way

### QA-69. An empty recording broke the whole export

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** a 0-byte rec
- **Expected:** the export goes on
- **Fix and evidence:** Empty ones are skipped. Reopened: a damaged recording longer than 44 bytes. Now the file itself is checked

### QA-70. The picture "100%.png" prevented an EPUB from opening

- **Status:** VERIFIED
- **Platform, module:** both; books
- **How to reproduce and what happened:** such a book
- **Expected:** it opens
- **Fix and evidence:** The address is taken as it is

### QA-71. A name with "%" crashed a download

- **Status:** VERIFIED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** "100% love.mp4" (Russian name)
- **Expected:** it downloads
- **Fix and evidence:** Extra decoding was removed

### QA-72. A server's compressed answer ended in a refusal

- **Status:** VERIFIED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** gzip
- **Expected:** done
- **Fix and evidence:** We ask for no compression

### QA-73. A video's place was not saved with a windows-1251 address

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** ?q=%EF%F0
- **Expected:** it is saved
- **Fix and evidence:** The query is taken as it is

### QA-74. 30 empty entries hid Continue

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** 30 entries without title pages
- **Expected:** visible
- **Fix and evidence:** Filtering before the limit

### QA-75. Two "Chapter N" books of one site pushed each other out

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** two books
- **Expected:** both
- **Fix and evidence:** The address folder is compared

### QA-76. A new link closed all tabs of the same site

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** 3 tabs
- **Expected:** they remain
- **Fix and evidence:** One gives way, the one of the same series

### QA-77. A search with a typo froze on a large library

- **Status:** VERIFIED
- **Platform, module:** both; search
- **How to reproduce and what happened:** 25 thousand titles
- **Expected:** the window responds
- **Fix and evidence:** The search runs in another thread

### QA-78. A newer place in a comic from a backup was not applied

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** 90 against 5
- **Expected:** 90
- **Fix and evidence:** The later one wins

### QA-79. In English, Continue showed the Russian title

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** language en
- **Expected:** the English one
- **Fix and evidence:** The title follows the language

### QA-80. A skipped translation line became the word null

- **Status:** VERIFIED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** null in the answer
- **Expected:** the original
- **Fix and evidence:** The source line stays

### QA-81. A damaged setting crashed Home

- **Status:** VERIFIED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** home_order
- **Expected:** it opens
- **Fix and evidence:** An empty list

### SEC-67. Without history an address remained in the browser's service folders

- **Status:** VERIFIED
- **Platform, module:** Windows; browser
- **How to reproduce and what happened:** turn history off, open an address with a token
- **Expected:** no traces
- **Fix and evidence:** The folders shared_proto_db and blob_storage and the DIPS file are cleared at startup

### CR-77. Scraps of handwritten text are translated into nonsense

- **Status:** OPEN
- **Platform, module:** both; translation
- **How to reproduce and what happened:** a page with a handwritten font
- **Expected:** the original stays
- **Fix and evidence:** There are fewer scraps after CR-76, but there is no reliable sign of a scrap

### CR-78. After "Read up to this chapter" it is unclear what is next

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** mark up to chapter 5
- **Expected:** "Next: chapter 6"
- **Fix and evidence:** Home and history offer the next chapter

### CR-80. The last chapter is a dead end with the word "End"

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** finish the last chapter
- **Expected:** clear where to go next
- **Fix and evidence:** A "To the chapter list" button, and new chapters are checked at once

### CR-81. In search, anime lies below all the books

- **Status:** VERIFIED
- **Platform, module:** both; search
- **How to reproduce and what happened:** a phone, search
- **Expected:** anime is visible sooner
- **Fix and evidence:** On a narrow screen, after the first six books

### QA-87. Chapters with the same number from different volumes merged

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** chapter 1 of volume 1 and volume 2
- **Expected:** two lines
- **Fix and evidence:** A different volume means different chapters

### QA-88. After going to the next chapter the screen could go dark

- **Status:** VERIFIED
- **Platform, module:** Android; reader
- **How to reproduce and what happened:** finish and go on
- **Expected:** the screen stays on
- **Fix and evidence:** Only the screen that set the hold releases it

### QA-89. A finger got stuck in the window of a long chapter list

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** 2000 chapters, 360×740
- **Expected:** the page moves
- **Fix and evidence:** At the edge of the window the whole page scrolls

### QA-90. A late translation in the second language was reported as a new chapter

- **Status:** VERIFIED
- **Platform, module:** both; notifications
- **How to reproduce and what happened:** Russian 1–5, English 3 came out
- **Expected:** silence
- **Fix and evidence:** Known numbers are not counted as new

### QA-91. The frame of a large sound swallowed a line inside it

- **Status:** VERIFIED
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** BOOM and a line inside the frame
- **Expected:** both in place
- **Fix and evidence:** —

### QA-94. Restoring 5000 titles froze the window

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** a large backup
- **Expected:** the window responds
- **Fix and evidence:** A pause of 0.08 s instead of 4.9 in the test

### CR-87. Some clumsy or misspelled Russian words in the translation

- **Status:** OPEN
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 2, page 20
- **Expected:** living speech
- **Fix and evidence:** Depends on the free AI

### CR-90. A mark at the end broke off onto its own line

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** chapter 12, page 5
- **Expected:** together with the word
- **Fix and evidence:** The word is measured before wrapping

### QA-95. Correcting digits spoiled real numbers (QE16)

- **Status:** VERIFIED
- **Platform, module:** both; recognition
- **How to reproduce and what happened:** a line with a number
- **Expected:** the number is intact
- **Fix and evidence:** Replacements only inside words

### QA-96. Undo removed the mark from chapters read after pressing (QE12)

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** mark, read, undo
- **Expected:** the reading is intact
- **Fix and evidence:** Each chapter is checked

### QA-98. Abbreviations, times, addresses and short lowercase lines were spoiled (QF06, 07, 10)

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** "UN" in Russian, "10:30", "help me"
- **Expected:** intact
- **Fix and evidence:** —

### QA-99. Undo erased the place in a chapter being reread and raised a lowered count (QF03, 04)

- **Status:** VERIFIED
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** mark, reread, undo
- **Expected:** everything is intact
- **Fix and evidence:** A chapter you touched does not change

### QA-109. After several breaks the connection no longer recovered

- **Status:** FIXED
- **Platform, module:** both; calls
- **How to reproduce and what happened:** break the connection
- **Expected:** all attempts every time
- **Fix and evidence:** The code was checked, there was no live break

### QA-110. Back on the lock acted on the screen under it

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; entry code
- **How to reproduce and what happened:** the lock, Back
- **Expected:** it closes only the lock's question
- **Fix and evidence:** Not checked on a phone

### QA-111. A reread chapter counted as read today

- **Status:** FIXED
- **Platform, module:** both; statistics
- **How to reproduce and what happened:** reread
- **Expected:** once
- **Fix and evidence:** The test lock_test

### QA-112. The name dictionary was passed to the AI only from English to Russian, and a name with a line break was not found

- **Status:** FIXED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** translation into English
- **Expected:** the right pair
- **Fix and evidence:** The test device_translate_test

### CR-99. On a narrow screen Hidden is not fully visible

- **Status:** OPEN
- **Platform, module:** both; channels
- **How to reproduce and what happened:** channels, width 360
- **Expected:** everything visible
- **Fix and evidence:** The bar scrolls

### QA-118. After deleting all data, background downloads stopped working

- **Status:** FIXED
- **Platform, module:** Android; downloads
- **How to reproduce and what happened:** delete everything, download a chapter
- **Expected:** it finishes
- **Fix and evidence:** Only the code was checked

### QA-119. Chapters of an "all languages" source were fixed to the fallback language

- **Status:** FIXED
- **Platform, module:** both; sources
- **How to reproduce and what happened:** your own request failed
- **Expected:** the reading language
- **Fix and evidence:** The test extensions_test

### QA-120. Done in the name dictionary did not close the window after an error

- **Status:** FIXED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** clear a field, Done
- **Expected:** it closes
- **Fix and evidence:** Only the code was checked

### QA-121. After the lock, Back could minimise the app

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; entry code
- **How to reproduce and what happened:** a title page, the lock, Back
- **Expected:** the previous screen
- **Fix and evidence:** Not checked on a phone

### QA-130. An address entered during startup created a second browser

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; browser
- **How to reproduce and what happened:** enter an address at once
- **Expected:** one browser
- **Fix and evidence:** Only the code was checked

### QA-131. "Withdraw the request" did not withdraw it

- **Status:** FIXED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** a request, a withdrawal
- **Expected:** the owner does not have it
- **Fix and evidence:** The test qa2_spaces_test

### QA-132. Leaving without internet did not reach the owner

- **Status:** FIXED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** leave offline
- **Expected:** the owner learns of it when the connection returns
- **Fix and evidence:** The test qa2_spaces_test, with a restart

### QA-133. A manual choice of title was overwritten by recognition

- **Status:** FIXED
- **Platform, module:** both; narrations
- **How to reproduce and what happened:** correct a video during an update
- **Expected:** the choice stays
- **Fix and evidence:** The test youtube_test

### QA-134. After editing the text there was nothing to start it with; a book was built whole

- **Status:** FIXED
- **Platform, module:** both; reading aloud
- **How to reproduce and what happened:** change the text; paste a book
- **Expected:** there is a button, visible paragraphs are built
- **Fix and evidence:** The test qa120_test for length, the button was checked by code

### QA-135. No Retry when YouTube drops

- **Status:** FIXED
- **Platform, module:** both; player
- **How to reproduce and what happened:** a dropped connection
- **Expected:** a button
- **Fix and evidence:** Visible on the screen in tests

### QA-136. "Refresh chapters" was silent offline

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; chapters
- **How to reproduce and what happened:** refresh offline
- **Expected:** progress and a reason
- **Fix and evidence:** Only the code was checked

### QA-137. Typing pushed out the earlier undo steps

- **Status:** FIXED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** type a phrase, undo
- **Expected:** the phrase is undone whole
- **Fix and evidence:** The test regress_test

### QA-138. On a very large window the list did not load further

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; catalogs
- **How to reproduce and what happened:** a large window
- **Expected:** it loads
- **Fix and evidence:** Only the code was checked

### QA-139. A collection showed the new name although it could not be saved

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; shelf
- **How to reproduce and what happened:** a name already taken
- **Expected:** the earlier name
- **Fix and evidence:** Only the code was checked

### QA-140. The next chapter left full screen

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; reader
- **How to reproduce and what happened:** full screen, the next chapter
- **Expected:** full screen stays
- **Fix and evidence:** Only the code was checked

### QA-141. A cancelled chapter left invisible files

- **Status:** FIXED
- **Platform, module:** both; downloads
- **How to reproduce and what happened:** cancel a download
- **Expected:** takes no space
- **Fix and evidence:** The test qa115_test

### QA-142. A correct YouTube key was lost if the window was closed during the check

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; settings
- **How to reproduce and what happened:** close the window
- **Expected:** the key is saved
- **Fix and evidence:** Only the code was checked

### SEC-71. A file download could finish writing after "Delete everything"

- **Status:** FIXED
- **Platform, module:** both; data deletion
- **How to reproduce and what happened:** delete during a download
- **Expected:** nothing is written
- **Fix and evidence:** The test downloads_test

### SEC-72. Consent did not mention the titles that go in a request

- **Status:** FIXED
- **Platform, module:** both; AI
- **How to reproduce and what happened:** turn on suggestions
- **Expected:** it says so
- **Fix and evidence:** Text

### SEC-73. Queries were saved with history off

- **Status:** FIXED
- **Platform, module:** both; history
- **How to reproduce and what happened:** turn history off, search
- **Expected:** not saved, and erased
- **Fix and evidence:** Only the code was checked

### SEC-74. A screenshot remained in the recent apps list

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; entry code
- **How to reproduce and what happened:** the code, the recent list
- **Expected:** the screen is hidden
- **Fix and evidence:** Not checked on a phone

### SEC-75. A site could ask for the camera, microphone and location

- **Status:** FIXED
- **Platform, module:** Windows; browser
- **How to reproduce and what happened:** a site asks for access
- **Expected:** refusal, as on Android
- **Fix and evidence:** Only the code was checked

### SEC-78. Promises broader than the truth: conversation, backup, history

- **Status:** FIXED
- **Platform, module:** both; texts
- **How to reproduce and what happened:** read them
- **Expected:** stated exactly, including about Cloudflare and Google
- **Fix and evidence:** Texts in two languages

### CR-103. An unnecessary choice of room type, a pause mode, your own server for everyone

- **Status:** FIXED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** create a room
- **Expected:** nothing extra
- **Fix and evidence:** Removed

### CR-104. The same thing in two Continue places

- **Status:** FIXED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** Home
- **Expected:** once
- **Fix and evidence:** Only the code was checked

### CR-105. "Hide 17+ anime" is buried under Advanced, space was not counted in full

- **Status:** FIXED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** settings
- **Expected:** in view, space in full
- **Fix and evidence:** Only the code was checked

### CR-106. "Is everyone ready?" and the countdown are two similar buttons

- **Status:** OPEN
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** a room
- **Expected:** one
- **Fix and evidence:** Postponed

### CR-115. Watch opens search

- **Status:** FIXED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** an anime page
- **Expected:** "Find episode 1"
- **Fix and evidence:** Fixed

### SEC-82. Sign out does not erase cookies

- **Status:** FIXED
- **Platform, module:** Android; sites
- **How to reproduce and what happened:** sign out
- **Expected:** cookies are erased
- **Fix and evidence:** Only the code was checked

### SEC-83. Another program chooses the first screen

- **Status:** FIXED
- **Platform, module:** Android; startup
- **How to reproduce and what happened:** extra route
- **Expected:** the app chooses the screen
- **Fix and evidence:** Only the code was checked

### SEC-84. Secret fields are visible under More

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** site settings
- **Expected:** hidden with dots
- **Fix and evidence:** Fixed

### QA-149. The loading bar does not go out after clearing

- **Status:** FIXED
- **Platform, module:** both; search
- **How to reproduce and what happened:** clear the field
- **Expected:** it went out
- **Fix and evidence:** Only the code was checked

### QA-153. "The sites did not answer" although some did

- **Status:** FIXED
- **Platform, module:** both; Read
- **How to reproduce and what happened:** search
- **Expected:** "Nothing found" and who is silent
- **Fix and evidence:** Only the code was checked

### QA-154. No Sign out after a failed sign-in

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** a site error on sign-in
- **Expected:** there is a button
- **Fix and evidence:** Only the code was checked

### QA-156. Genres are shown in Russian in the catalog and history

- **Status:** FIXED
- **Platform, module:** both; English
- **How to reproduce and what happened:** English
- **Expected:** in English
- **Fix and evidence:** Only the code was checked

### QA-157. After changing the language there is no "Continue: episode N"

- **Status:** FIXED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** change the language
- **Expected:** the button is in place
- **Fix and evidence:** Only the code was checked

### QA-158. Update, Undo, Redo and End are translated with the wrong words

- **Status:** FIXED
- **Platform, module:** both; English
- **How to reproduce and what happened:** English
- **Expected:** the right words
- **Fix and evidence:** Fixed

### QA-159. The language from a backup turns on only halfway

- **Status:** FIXED
- **Platform, module:** both; backups
- **How to reproduce and what happened:** restore with settings
- **Expected:** the whole language at once
- **Fix and evidence:** Only the code was checked

### QA-160. Two sites at once: one goes unchecked

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** connect two
- **Expected:** both are checked
- **Fix and evidence:** Only the code was checked

### QA-161. The heading "The site did not answer" for other reasons

- **Status:** FIXED
- **Platform, module:** both; sites
- **How to reproduce and what happened:** 404, no chapters
- **Expected:** a heading by reason
- **Fix and evidence:** Fixed

### QA-177. The floating room button covered Send

- **Status:** FIXED
- **Platform, module:** both; rooms
- **How to reproduce and what happened:** open a room with chat
- **Expected:** the field and the button are free
- **Fix and evidence:** There is no button while the room is open, reactions are shown at the top; a test

### QA-181. A folder did not accept a file: an empty file remained and "something went wrong"

- **Status:** FIXED
- **Platform, module:** Android; studio
- **How to reproduce and what happened:** save sound to Downloads in MuMu
- **Expected:** a clear refusal
- **Fix and evidence:** We offer another folder, and the empty file is removed. Saving to internal storage works

### QA-184. A quiet recording looked empty on the track although it had sound

- **Status:** FIXED
- **Platform, module:** both; studio
- **How to reproduce and what happened:** record a quiet phrase
- **Expected:** you can see where people speak
- **Fix and evidence:** The height is measured from the loudest place, a test in studio_test

### QA-188. Sites opened in the phone's language, not the app's

- **Status:** FIXED
- **Platform, module:** Android; browser
- **How to reproduce and what happened:** a phone in English, the app in Russian, YouTube
- **Expected:** YouTube in Russian
- **Fix and evidence:** The app's language is passed to the page and holds after rotation too

### QA-189. The Save icon almost merged with the orange button

- **Status:** FIXED
- **Platform, module:** Android; browser
- **How to reproduce and what happened:** open a video on a site
- **Expected:** the icon is visible
- **Fix and evidence:** A dark icon on a light button

### QA-194. When a link was opened, the header showed the name of the last site, not the open one

- **Status:** FIXED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** open a VK link after YouTube
- **Expected:** "VK Video"
- **Fix and evidence:** `_first` in web_player

### QA-195. In full screen subtitles hid under the buttons

- **Status:** FIXED
- **Platform, module:** Windows; your own video
- **How to reproduce and what happened:** open a video with subtitles in full screen
- **Expected:** the line is above the buttons
- **Fix and evidence:** The margin depends on the buttons

### QA-200. The Snowflake bridge does not connect on this network: 3 minutes at 10%

- **Status:** OPEN
- **Platform, module:** both; Access
- **How to reproduce and what happened:** Tor, Snowflake, Connect
- **Expected:** a connection
- **Fix and evidence:** On the same network obfs4, meek and Tor without a bridge work. The cause is probably the network; to be checked on another

### QA-206. After connecting a site you found, the list under it is empty

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** find a site by name and connect it: "nothing found"
- **Expected:** the ordinary list is visible
- **Fix and evidence:** The search is cleared

### QA-207. Sentences of a description stick together

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; title page
- **How to reproduce and what happened:** Senkuro descriptions: no space after a full stop
- **Expected:** spaces in place
- **Fix and evidence:** A space after the mark; ext_reason_test

### SEC-93. A background update went on directly if Access was turned on during it

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Android; Access
- **How to reproduce and what happened:** turn on Access during a channel update
- **Expected:** requests stop
- **Fix and evidence:** The setting is checked every second, and connections are broken. Not checked on a device

### SEC-94. Outside links opened in the ordinary browser without a warning

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** turn on Access, open an external link
- **Expected:** a question
- **Fix and evidence:** The window "Open in the ordinary browser?"

### SEC-95. Someone else's backup could set the server for new rooms

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; backup
- **How to reproduce and what happened:** restore someone else's backup with settings
- **Expected:** the server does not change
- **Fix and evidence:** room_server is not taken from a backup

### SEC-96. The port for a helper program is chosen in advance, and another could take it

- **Status:** OPEN
- **Platform, module:** both; Access
- **How to reproduce and what happened:** a race of a fraction of a second
- **Expected:** the port is certainly ours
- **Fix and evidence:** The window is very short, and a harmful program would already have to be on the computer

### QA-209. The chosen site is not visible in the row

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** choose the last site in the row
- **Expected:** the row stays on it
- **Fix and evidence:** The row scrolls to the chosen one

### QA-210. The cross in search resets the filters

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** a filter, search, the cross
- **Expected:** only the words are erased
- **Fix and evidence:** manga_test

### QA-211. A site's protection page gets into "Continue reading"

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Home
- **How to reproduce and what happened:** open a site with DDoS-Guard
- **Expected:** not saved
- **Fix and evidence:** Such pages are neither saved nor shown

### QA-212. A description begins with a rating and views

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; title page
- **How to reproduce and what happened:** InkStory, Blue Lock
- **Expected:** the plot first
- **Fix and evidence:** Lines without plot move to the end; ext_reason_test

### QA-219. pandachaika and spyfakku do not show pictures

- **Status:** OPEN
- **Platform, module:** Android; 18+ sites
- **How to reproduce and what happened:** open a chapter
- **Expected:** a picture
- **Fix and evidence:** The address leads to the device itself; we do not lift home network protection for the sake of two sites

### CR-124. The translation merged different items

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; filters
- **How to reproduce and what happened:** Popular and Most Views
- **Expected:** the site's own words
- **Fix and evidence:** filters_test

### CR-125. The second page was taken by an unfinished word; Popular ignored the filters but showed their number

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; catalog
- **How to reproduce and what happened:** scrolling
- **Expected:** an honest list
- **Fix and evidence:** The query is remembered, Popular resets the filters

### SEC-99. Someone else's site name could lead into the home network

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; Access
- **How to reproduce and what happened:** DNS answers 192.168.x.x
- **Expected:** dropped
- **Fix and evidence:** gate.dart, isHome; filters_test

### SEC-100. Access turned off before the sites

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; erasing data
- **How to reproduce and what happened:** "Delete all data"
- **Expected:** the sites first
- **Fix and evidence:** settings_screen.dart

### SEC-101. For up to a second after Access is turned on, a background check may go directly

- **Status:** OPEN
- **Platform, module:** both; background
- **How to reproduce and what happened:** turn it on during a check
- **Expected:** at once
- **Fix and evidence:** Asked once a second; a check already started then stops

### CR-128. If a title does not name its category, some works may remain

- **Status:** OPEN
- **Platform, module:** both; filters
- **How to reproduce and what happened:** sites with categories only
- **Expected:** everything removed
- **Fix and evidence:** The program subtracts the category's own list, but pages on the site may not match

### SEC-102. Genres of viewed works stayed in memory until closing

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; erasing data
- **How to reproduce and what happened:** "Delete all data"
- **Expected:** erased
- **Fix and evidence:** TagMemory.clear

### QA-221. After connecting MangaDex there are fifty languages under Connected

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; sites
- **How to reproduce and what happened:** connect MangaDex
- **Expected:** the chosen languages
- **Fix and evidence:** The rest are counted in one line

### CR-132. A site that names no genres at all is checked only by title

- **Status:** OPEN
- **Platform, module:** both; 18+ sites
- **How to reproduce and what happened:** about 25 sites of 386
- **Expected:** everything is checked
- **Fix and evidence:** Otherwise such sites would be empty

### QA-224. On a computer without a sound device the program may close after a second studio project

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; studio
- **How to reproduce and what happened:** the test program on a server without sound: open and close a project, open and close a second one — 0xC0000005 in libmpv-2.dll
- **Expected:** it works without sound
- **Fix and evidence:** mpv contacts a Windows sound library that the system has already unloaded. 1.4.2: the program keeps it loaded the whole time, CoIncrementMTAUsage in windows/runner/main.cpp. In the tests on a server without sound this removed the crash; the app itself has not been checked on a computer without sound

### QA-227. While one site is being connected, the list of connected sites cannot be read

- **Status:** READY_FOR_REVIEW
- **Platform, module:** Windows; sites
- **How to reproduce and what happened:** connect several sites at once
- **Expected:** the list can be read
- **Fix and evidence:** The engine refuses the whole list until the new site has its extension. 1.4.4: the request is repeated up to five times; found by a live run, no test of its own

## P4. Cosmetic

### SEC-15. Your own key lies in the database as plain text

- **Status:** DEFERRED
- **Platform, module:** both; settings
- **How to reproduce and what happened:** read koeshelf.sqlite
- **Expected:** protected storage
- **Fix and evidence:** On Android the system protects the file, and copying is off. On Windows the keys and spaces.json are readable by the same user: Windows encryption would protect a copy of the disk or a cloud folder. Not done, this is what remains

### SEC-16. Reading mode gives the page's full address to the picture host

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a Referer with parameters
- **Expected:** only the site's address
- **Fix and evidence:** Only the site's address is sent

### SEC-17. Without key.properties the APK is signed with a debug key

- **Status:** DEFERRED
- **Platform, module:** Android; build
- **How to reproduce and what happened:** package_android.ps1
- **Expected:** the owner's key
- **Fix and evidence:** The owner's key is needed: the app neither creates nor stores it

### CR-22. The fill of the Mine / Suggestions switch is broken

- **Status:** VERIFIED
- **Platform, module:** Windows; channels
- **How to reproduce and what happened:** the Narrators section
- **Expected:** an even fill
- **Fix and evidence:** The switch no longer stretches

### SEC-30. A member took the owner's name

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** call yourself "Host"
- **Expected:** another name
- **Fix and evidence:** A number is added; attack N-02

### SEC-31. A link could point to ws://127.0.0.1

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** such a link
- **Expected:** dropped
- **Fix and evidence:** Allowed only in tests

### QA-36. Deleting during a check gave "ready"

- **Status:** VERIFIED
- **Platform, module:** both; voices
- **How to reproduce and what happened:** delete while checking
- **Expected:** "no"
- **Fix and evidence:** Cancellation is checked before the mark is set

### SEC-37. A copy of someone else's topic silenced an honest host

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** the same topic
- **Expected:** the honest one is visible
- **Fix and evidence:** Each host has their own silence mark

### SEC-38. A relay's penalty was reset

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** a huge frame after 20 s
- **Expected:** do not connect
- **Fix and evidence:** The relay is disabled until a restart

### SEC-39. .broken copies multiplied

- **Status:** VERIFIED
- **Platform, module:** both; servers
- **How to reproduce and what happened:** start with a damaged file
- **Expected:** one copy
- **Fix and evidence:** The same copy is not created twice

### CR-38. "Recognising titles: 10 of 120" is unclear to a newcomer

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** first launch
- **Expected:** "Preparing narrations"
- **Fix and evidence:** "Preparing narrations: 10 of 120"

### SEC-48. Consent arrived with someone else's backup

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** import with settings
- **Expected:** a person gives consent
- **Fix and evidence:** Consent keys are not carried over

### SEC-49. Refusing translation was not remembered

- **Status:** VERIFIED
- **Platform, module:** both; translation
- **How to reproduce and what happened:** Cancel on every chapter
- **Expected:** one question
- **Fix and evidence:** The refusal is stored, the Translate button remains

### CR-54. Tile captions are cut off

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** the Sites section
- **Expected:** visible
- **Fix and evidence:** Shorter; large text gives one column

### CR-55. A site's heading is not translated

- **Status:** OPEN
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a book with translation
- **Expected:** a translation
- **Fix and evidence:** Postponed: it is a small nuisance

### QA-48. Restored tabs move to the top of history

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; browser
- **How to reproduce and what happened:** restart
- **Expected:** the old time
- **Fix and evidence:** 1.1.4: Reloading a tab is not a visit

### SEC-51. The book number "sid=77" was taken for a sign-in key

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a site with ?sid=
- **Expected:** the number is intact
- **Fix and evidence:** Short numeric values are not cut out

### SEC-52. DNS substitution between checking and downloading a picture

- **Status:** OPEN
- **Platform, module:** both; browser
- **How to reproduce and what happened:** a name server answers differently each time
- **Expected:** a connection to the checked address
- **Fix and evidence:** Address records are covered. The page does not see the answer, so the harm is small

### QA-54. White window screenshots during checks

- **Status:** OPEN
- **Platform, module:** Windows; test bench
- **How to reproduce and what happened:** the first screenshot of a window beyond the screen edge
- **Expected:** the window is drawn
- **Fix and evidence:** The tester's experiment: the first PrintWindow of a window beyond the screen edge or with the display off comes out white, and 0.3 s later it is normal; nobody saw a white window on the screen. life.py now discards the first screenshot. Two screenshots in a row at 21:02 are unexplained, and starting after a reboot was not checked

### SEC-66. "Delete all data" left autostart

- **Status:** VERIFIED
- **Platform, module:** Windows; settings
- **How to reproduce and what happened:** autostart, deletion
- **Expected:** removed
- **Fix and evidence:** The entry is deleted

### CR-75. Tile captions of different sizes

- **Status:** VERIFIED
- **Platform, module:** both; Home
- **How to reproduce and what happened:** a narrow screen
- **Expected:** the same
- **Fix and evidence:** Smaller margins and font

### QA-82. An unclear backup version caused a failure

- **Status:** VERIFIED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** version as a string
- **Expected:** clear text
- **Fix and evidence:** A check

### QA-83. Closing /read/1 stopped the reading of /read/12

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; reading aloud
- **How to reproduce and what happened:** two books
- **Expected:** not touched
- **Fix and evidence:** By code only

### QA-84. The background task updates the database schema without a copy first

- **Status:** OPEN
- **Platform, module:** Android; storage
- **How to reproduce and what happened:** an update with a background task
- **Expected:** a copy
- **Fix and evidence:** By code only, postponed

### QA-85. Anime titles in notifications are Russian in English mode too

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; notifications
- **How to reproduce and what happened:** language en
- **Expected:** English ones
- **Fix and evidence:** Fixed in 1.1.5, a test in anime_test

### QA-86. A page open for less than a second may be saved as its neighbour

- **Status:** OPEN
- **Platform, module:** both; reader
- **How to reproduce and what happened:** go back quickly
- **Expected:** the exact one
- **Fix and evidence:** By code only, not reproduced

### SEC-68. An unfinished request body held the connection

- **Status:** VERIFIED
- **Platform, module:** server; rooms
- **How to reproduce and what happened:** 500 requests with an incomplete body
- **Expected:** the connection is closed
- **Fix and evidence:** Requests with a body are closed at once: rooms do not need a body

### SEC-69. Many pictures just under the limit take 1.1–1.5 GB

- **Status:** OPEN
- **Platform, module:** both; pictures
- **How to reproduce and what happened:** a harmful page
- **Expected:** less memory
- **Fix and evidence:** The reviewer considered it acceptable

### CR-82. Warmer lit up black

- **Status:** VERIFIED
- **Platform, module:** both; reader
- **How to reproduce and what happened:** a dark page
- **Expected:** black stays black
- **Fix and evidence:** The colour is multiplied, not laid on top

### CR-83. After all episodes, the button "Find episode 25"

- **Status:** VERIFIED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** finish 25 of 25
- **Expected:** "Watch again"
- **Fix and evidence:** —

### QA-92. "Chapter 5 read online": two books pushed each other out

- **Status:** VERIFIED
- **Platform, module:** both; browser
- **How to reproduce and what happened:** two books of one site
- **Expected:** both in the list
- **Fix and evidence:** —

### QA-93. Continuing from the place did not ask about the watched episode

- **Status:** VERIFIED
- **Platform, module:** both; anime
- **How to reproduce and what happened:** open an episode from its place
- **Expected:** there is a question
- **Fix and evidence:** Checked by code only

### QA-102. With a busy processor the window stays white for long

- **Status:** OPEN
- **Platform, module:** Windows; startup
- **How to reproduce and what happened:** start right after a build
- **Expected:** a splash screen
- **Fix and evidence:** The same in 1.1.4 and 1.1.5, does not repeat when idle

### QA-114. Moving the clock forward shortens the wait after wrong codes

- **Status:** OPEN
- **Platform, module:** both; entry code
- **How to reproduce and what happened:** change the time
- **Expected:** the same wait
- **Fix and evidence:** Accepted: the app has no clock it could trust

### QA-144. Small things from the report, no. 24–33: a server's picture, the end of screen sharing, resetting settings, an old invitation, stopping a recording, a channel address, com.ua sites, a repeated site, Back in anime, the answer to a request

- **Status:** READY_FOR_REVIEW
- **Platform, module:** both; various
- **How to reproduce and what happened:** see the report
- **Expected:** fixed
- **Fix and evidence:** Only the code was checked

### SEC-76. Keys from bookmark addresses and an adult's settings got into a backup

- **Status:** FIXED
- **Platform, module:** both; backup
- **How to reproduce and what happened:** a backup
- **Expected:** they are not there
- **Fix and evidence:** The test sec114_test

### SEC-77. A damaged code record opened entry; compressed and huge room messages; a source page address in the home network; CI actions not pinned

- **Status:** FIXED
- **Platform, module:** both; various
- **How to reproduce and what happened:** see the description
- **Expected:** closed
- **Fix and evidence:** Only the code was checked

### QA-182. The microphone and speaker were named in English, and speakerphone was turned on in two places

- **Status:** FIXED
- **Platform, module:** Android; calls
- **How to reproduce and what happened:** "Sound and microphone"
- **Expected:** Russian names, one list
- **Fix and evidence:** The names were translated, the extra switch removed
