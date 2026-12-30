# Progress

[Русский](../PROGRESS.md) · **English**

| Date | What was done |
|---|---|
| 26.12.2026 | The foundation: catalog, channels, recognition, library, reader, downloads, players |
| 27.12.2026, before noon | Idle processor use 81–89 % → 0–1 %, Continue, browser, AI, YouTube without a key |
| 27.12.2026 | Audit, critic K1–K27, two languages, MangaDex chapters, tabs and reading mode, reading aloud, OCR, rooms, studio, guides |
| 27.12.2026 | Anime in the library, control over suggestions, automatic backups, one copy of the program per data folder |
| 27.12.2026, evening | Critic, security and tester: 110 findings, simplification, own servers, offline voices |

## Found in the live check on 27 December

- A MangaDex chapter did not open at all: loading a page waited for itself (`reader/book.dart`, `NetBook.read`). The tests did not see it, so a separate one was added.
- Reading mode showed Wikipedia's styles instead of the text (`sources/web_reader.dart`).
- Russian genres and author names remained in English mode.
- Rooms: `ref` was used while the screen was closing.
- Large type: Home overflowed.
