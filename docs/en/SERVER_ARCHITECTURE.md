# My servers: how they work

[Русский](../SERVER_ARCHITECTURE.md) · **English**

A server is a place for friends, with rooms. A room is for reading, watching or talking together inside a server. Code: `lib/features/spaces/`; the room core is `server/lib/rooms.dart`.

## Why there is no server of our own on the internet

The project's budget is 0 and there is no shared server. Messages are delivered by public relays of the Nostr network. A relay sees that a device with a certain key sent something but does not see the content: it is encrypted on the device.

| Part | Where it lives |
|---|---|
| Members, roles, invitations | The owner's device. Only it makes decisions |
| A copy of the list of rooms and members | Relays, encrypted |
| An open room | The device of the person who opened it |
| Files, chapters, videos | Nowhere: only the place and commands are transferred, everyone opens the material themselves |

Default relays: `nos.lol`, `relay.primal.net`, `nostr.mom`, `offchain.pub` (`spaces.dart`, `defaultRelays`).

## How an invitation travels

1. The owner or a moderator creates a link, `koeshelf://join#…`, choosing its expiry and number of entries.
2. The link holds the server's public key, the invitation's random secret and relay addresses. It does not hold the key to the conversation.
3. The friend opens the link or pastes it in Together → "Join by link". Their device sends a request.
4. The owner's device checks for withdrawal, expiry, number of entries, bans and free places, and sends the key.

So **a new person gets in only while the owner's app is running**. Members who have already joined can meet in rooms without the owner.

## Roles

| Action | Guest | Member | Moderator | Admin | Owner |
|---|---|---|---|---|---|
| Enter a room | yes | yes | yes | yes | yes |
| Write | no | yes | yes | yes | yes |
| Open a room | no | if allowed | yes | yes | yes |
| Rooms, invitations, requests | no | no | yes | yes | yes |
| Remove, ban | no | no | lower roles only | lower roles only | anyone |
| Give a role | no | no | no | below their own | any except owner |
| Delete the server | no | no | no | no | yes |

One function, `can()` in `space.dart`, decides everything. What it does not list is forbidden.

## Access types

Public (by a permanent link), by invitation, with approval, closed. After someone is removed or leaves, the server's key changes and the former member cannot read anything new. They keep the old content they already received.

## Dropped connections

- A relay goes down: the others carry on, and the app returns to it by itself.
- A member disappears: their place in the room is held, and on return they get the current position at once.
- The person who opened the room leaves: the others see a message, and the room can be opened again.
- On Android the host's room lives while the app is on screen. There is a warning about this.

## Moving to another device

The owner saves a file with the key under a password and opens it through "Move your server here". A lost password cannot be recovered. Without the file and without the old device, nobody can manage the server.

Moving needs the internet: the app reads the latest state from the relays and issues a new key, so an old file cannot bring back removed people. Earlier invitation links stop working: create new ones. After the move you must remove the server from the previous device yourself.

## What the protection does not give
- A removed person remembers what they have already seen. They cannot read anything new: the key changes and their link is disabled.
- A member with the right to open rooms and a modified program can lure in people who have just started the app. If there are people you barely know on the server, let only moderators open rooms.
- On Windows the owner's key is in `spaces.json`, unencrypted: look after the data folder and its copies.
- Relays see the network address (IP), the time and the amount of data, but not the content.

## Limits

| What | Limit | Evidence |
|---|---|---|
| People in a room | 20 | Load on our own test relay: 20 participants, average delivery 231–254 ms, worst 603–797 ms |
| People on a server | 20 | More was not tested |
| Rooms on a server | 20 | A rule in the code and a test |
| Live invitations | 30 | A rule in the code and a test |

Three devices on one computer were tested through real public relays: a change of place took 158 ms on average, 259 ms at worst. Joining from other countries and mobile networks were not tested.

## Cost and dependence

Free. The relays belong to other people, work without promises and may impose limits or close. A server's relay list can be changed. Guaranteed availability would need a relay of our own: roughly one small rented server. That costs money and happens only if the project owner decides so.

## Other ways

- "Room without internet": a server on your own device for one Wi-Fi network.
- Your own room server: [server/README.en.md](../../server/README.en.md). Outside the home network only `https` is accepted.

## If you want a server that never turns off

Nothing paid exists now and nothing paid is being connected. Prices were taken from a search of the pages below on 28 December 2026; check them on the pages themselves before buying.

| Option | Price | What it gives | Limits |
|---|---|---|---|
| As now: Nostr relays and the owner's device | 0 | Roles, invitations, rooms, chat | Only the owner's running app lets new people in; relays are run by volunteers |
| Cloudflare Durable Objects, free plan | 0 | The server works without the owner's device | 100,000 requests and 13,000 GB-s a day, refused beyond that; needs the owner's account and new code |
| Cloudflare TURN: a relay for sound | 0 up to 1000 GB a month, then $0.05 per GB | Conversation on networks where the direct path is closed | Needs an account; your own server must issue temporary passwords |
| Your own Hetzner CX23 server | about €6 a month with IPv4 | The room core from `server/` and your own TURN | Updates and protection are up to the owner; in autumn 2026 the cheap plans were at times unavailable to order |
| LiveKit Cloud, Build plan | 0 | Conversations of more than six people | 5000 participant minutes and 50 GB a month; sound goes through someone else's server |

Advice: leave it as it is while it is enough for friends. The first sensible step is Durable Objects and TURN on the free plan. That needs a decision and an account from the project owner.

Sources: [Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing), [Cloudflare TURN](https://developers.cloudflare.com/realtime/turn/faq/), [Hetzner price adjustment](https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/), [availability of Hetzner plans](https://www.bitdoze.com/hetzner-cloud-cost-optimized-plans/), [LiveKit](https://livekit.com/pricing).
