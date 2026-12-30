# Reading and browsing together

[Русский](../SHARED_READING.md) · **English**

## What is transferred

The chapter, the page and the fraction within the page. It is a fraction, not pixels, so the place matches on screens of different sizes. Files and chapters are not transferred: everyone opens them on their own device. A chapter from a connected source opens if your friend has the same source. If they do not, the app says which one is needed.

## The same sites

The host tells the room the names and numbers of their connected sites: up to 20, without addresses, settings or 18+ sites. The participant sees the question "Connect the same sites?" and ticks the ones they want. Only what is in their own main site list is installed: a name from the room is someone else's words, not a download address. Each site is asked about once per room. When the host changes, the previous host's list is erased. A room on a version before 1.2.3 does not send the list, so there is no question.

## Roles

| | Creator | Host | Participant | Observer |
|---|---|---|---|---|
| Turns pages for everyone | when hosting | yes | no | no |
| Appoints a host, removes people, closes the room | yes, always | yes | no | no |
| Writes, speaks, reacts | yes | yes | yes | no |

The creator cannot be removed and takes control back with one button. The room checks permissions, not the participant's screen.

## Modes

"With everyone" follows the host, "On my own" reads separately. It always says who is in control.

## Shared browser

The host turns on "Browse with the room". The room receives page addresses without secrets, plus scrolling; the host's screen shows a warning with a Stop button the whole time. A participant agrees once for each site. Passwords, cookies and typed text are not transferred. Home addresses are not shown to the room.

## Screen sharing

A host who has joined the conversation picks a window or the whole screen and one of three quality levels. The picture goes directly to each person in the conversation, so six people at the "Sharp" level need up to 22 Mbit/s of upload. Before sharing, the app says that everything in the window is visible. Changing the host or leaving the conversation stops the sharing. You cannot control someone else's screen. Android cannot share yet, but it can watch.

## Checked

The same sites — `read_check`, 29 December 2026: two windows on one computer, the real site Desu. The friend had no sites: they agreed, the site connected, the host's chapter opened and page turning arrived. Not checked with a phone or over the internet.

Roles, place, a dropped connection, forged addresses, a chapter from a source — by the tests `rooms_test`, `room_client_test`, `shared_test`. Screen sharing — `call_check`: three participants on one computer, the picture reached the viewer. Shared browser — `browser_check`: two windows on one computer, navigation, place on the page, turning sharing off. PASS 28 December 2026. Not checked with Android or over the internet.
