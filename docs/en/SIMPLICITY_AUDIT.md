# Simplicity check, 1.2.0

[Русский](../SIMPLICITY_AUDIT.md) · **English**

28 December 2026. Done by an independent reviewer (a separate agent) that had not written the app. It read the code and screenshots and counted presses. **There were no living newcomers**, and nobody pressed anything on Android. Its score before the fixes was 7 out of 10, "accept with conditions". It did not look again at the fixes made after its remarks: the developer checked them with tests.

Another independent critic did a second full round: **7.5 out of 10, "accept with conditions"**, no serious errors. All six medium remarks and most minor ones were fixed; the developer checked the fixes. The score was given before them.

## Ten scenarios

| Scenario | Actions | Unclear place, error or extra step | Technical knowledge | Fix | Second check |
|---|---|---|---|---|---|
| First launch | 2 | None | None | Not needed | First launch test |
| Find a manga | 2 | Offline, "No connection" and "Nothing found" at the same time | None | One explanation and Retry | Search tests |
| Open a chapter and read | 3 | "Find in sources" led nowhere if there were no sources | There was: "repository", "extension" | The button is hidden while there is nowhere to search. "Add by link" and an explanation that it is optional | Title page and source tests |
| A room and inviting a friend | 5 | Could not start from a title page | None | "⋯ → Read and watch together" on the title page: 2 actions if there is already a server | Only the code was checked, there is no separate test |
| Start a conversation | 6 the first time, then 4 | "You can be heard" promised what the app does not know. The button showed the state, not the action | None | "Turn the microphone off", "the microphone picks up your voice" | A live connection on one PC, audibility not checked |
| Open a page and show it to a friend | 5 | The room promised that the friend would see the site by itself, but it has to be shown separately | None | The browser has a row "The room does not see this page" with a "Show to the room" button | Two windows on one PC before this row; the row itself by screen tests |
| Translate a page | 4 | Help described the earlier method | None | Help rewritten in two languages | Help test |
| Choose a voice and read aloud | 6 the first time, then 4 | None | None | Not needed | Narration tests |
| Create a server and give a link | 4 | None | None | Not needed | Server tests |
| The internet disappears | 0–1 | The error "Request failed" without a reason | None | It says what to check and what to do | Error test |

## What else was fixed following the critic

- The entry code is in plain view in the settings, not under Advanced. Your own server for calls moved from AI to Calls.
- Refusals are no longer silent: a short code, the wrong word when resetting, an empty field and a full name dictionary.
- Done in the name dictionary saves what was typed.
- Before downloading the translator over a mobile network the app asks, as it does before downloading voices.
- The button in Sources does not cover the text. On a narrow screen the open tab is fully visible.
- Help was extended: calls, screen sharing, what to do if the manga you want is missing.
- English: one word for one concept (narration, library, catalog, passcode).

## Second round: what was removed and changed

- Notifications from channels the app connected by itself are off.
- The view choice, pause mode and own-server field were removed from rooms: the field is visible only to those who set it up.
- Errors say "site" instead of "server", with no technical words. A chapter that did not open has Retry.
- "Hide 17+ anime" is in the ordinary settings. Continue on Home does not repeat the top card.
- Deleting a downloaded chapter asks for confirmation.

The second critic's count of actions: 1 — 2, 2 — 2–3, 3 — 3, 4 — 4–5 (2 from a title page), 5 — 5–6, then 3–4, 6 — 4, 7 — 2, then 0–1, 8 — about 6, then 1–2, 9 — 4, 10 — 0–1. The numbers follow the order of the table.

## What remains

- "Is everyone ready?" and the countdown in a room are similar and should be merged.
- Sources were left in plain view: the owner asked for them, although the catalog is enough for most people.
- In channels, on a narrow screen, Hidden is not fully visible: the bar has to be scrolled.
- On a phone all actions were counted from the code, not by hand.

## A check with a living newcomer, 10 minutes

Give the device to someone who has not seen the app. Do not prompt them. Write down where they stopped for more than 10 seconds.

1. Open the app and find any manga.
2. Read three pages and close it. Come back to the same place.
3. Translate a page from English.
4. Find the same title as a narration.
5. Invite me to read together.
6. Speak to me by voice and turn the microphone off.
7. Turn Wi-Fi off. What did the app tell you, and is it clear what to do?

Good: all seven things were done without prompts, and there was never a need to ask what a word means.

## A check on devices

On a POCO X6 Pro and a Samsung Tab A9, then on a laptop:

- [ ] Installing over 1.1.5: the shelf and reading places remain.
- [ ] Reading: turning pages, zoom, screen rotation, the Back button.
- [ ] On-device translation: the 35 MB download, time per page, heating.
- [ ] Downloading three chapters, then closing the app: a few minutes later the chapters are there.
- [ ] A call between phone and laptop on one Wi-Fi network, then over mobile internet.
- [ ] Bluetooth headphones and speakerphone.
- [ ] Sharing the screen from the laptop to the phone.
- [ ] A browser page shown to the room.
- [ ] The entry code: minimise and return after a minute, the Back button on the lock.
- [ ] Connecting a set of sources by link, installing and removing.
