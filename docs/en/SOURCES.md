# Sources and libraries

[Русский](../SOURCES.md) · **English**

Checked on 27 December 2026. The app's libraries with versions and licences are in [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).

## Projects named in the brief

| Project | Licence | Conclusion |
|---|---|---|
| [Syncplay](https://github.com/Syncplay/syncplay) | Apache-2.0 | Synchronises external players, written in Python. No code taken; our own protocol is easier to build in |
| ruszabarabov/open-watch-party | — | Not found on GitHub |
| [Read Aloud](https://github.com/Read-Aloud/read-aloud) | MIT | A browser extension. No code taken |
| [awaaz](https://github.com/Coding-Moves/awaaz) | MIT | A web app that needs heavy voice models. Not used |
| [Readability](https://github.com/mozilla/readability) | Apache-2.0 | We wrote our own reading mode: it needs picture strips and neighbouring chapters |

## Used for new features

| What | Licence | Why |
|---|---|---|
| [record](https://pub.dev/packages/record) 7.2.0 | BSD-3-Clause | Voice recording |
| [Tesseract4Android](https://github.com/adaptech-cz/Tesseract4Android) 4.9.0 | Apache-2.0 | Recognition on Android |
| [tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast), rus and eng | Apache-2.0 | Recognition models |
| Windows voices and OCR, Android TTS | part of the system | Reading aloud offline and free |
| [Supertonic 3](https://huggingface.co/Supertone/supertonic-3) | MIT, model under OpenRAIL-M | Voices, downloaded on request |
| [sherpa_onnx](https://pub.dev/packages/sherpa_onnx) 2.0.4 | Apache-2.0 | Running voices on the device |
| [bip340](https://pub.dev/packages/bip340), [cryptography](https://pub.dev/packages/cryptography) | MIT, Apache-2.0 | Signatures and encryption for servers |

## Where the data comes from

| Source | What we take | Limits |
|---|---|---|
| [Shikimori](https://shikimori.one) | Catalog, anime, Russian texts | Request rate |
| [MangaDex](https://api.mangadex.org/docs/) | Chapters, English descriptions | Credit MangaDex and the translation team, no ads or payment. We found neither explicit permission nor a ban on saving chapters in the rules |
| Reading sites (MANGA Plus, WEBTOON, Author.Today, Gutenberg and others, listed in `sources.dart`) | Opened in the browser as they are | Paid stays paid; content is not saved |
| Google AI (Gemini) | Translating page text, suggestions | After consent; the free allowance is shared per key |
| [Kitsu](https://kitsu.io) | English anime descriptions | — |
| YouTube | Channel feeds and the official player | We do not extract video or sound |
| Nostr relays | Delivering servers' encrypted messages | Run by others, no guarantees |
| Hugging Face | Voice files, once | The address is pinned, checksums are verified |
