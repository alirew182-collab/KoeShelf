# Translation and recognition

[Русский](../TRANSLATION_SYSTEM.md) · **English**

## Translators

| | On the device | AI |
|---|---|---|
| What it is | Bergamot, the Firefox translator (Mozilla, MPL 2.0) | Gemini or your own service with a chat/completions interface |
| Languages | English ↔ Russian | English ↔ Russian |
| Internet | only to download it once | always |
| Key and price | not needed, free | a key; Google has a free limit |
| Space | 34 MB one way, 35 MB the other | — |
| Where the text goes | nowhere | to the chosen service, after separate consent |
| Speed on this computer | start and the first four lines 2.2 s, then 40 lines in 1.0 s | depends on the service |
| Weak point | more literal, may get the speaker's gender wrong, does not repair recognition errors | translates differently from one time to the next |

Memory was not measured. The on-device translator has not been run on Android.

## How one is chosen

Automatically: the device first, if the pack is downloaded; if it could not do it, the AI, but only once consent to it exists. In Advanced → Translation you can pick one method, download or remove the pack, and compare both translations of one phrase with measured times.

## How the on-device translator works

`lib/features/reader/device_translator.dart`. The engine is in `assets/translate` (npm package `@browsermt/bergamot-translator` 0.4.9, checksum matched with the registry); dictionaries are downloaded from Mozilla's server and checked against the size and SHA-256 recorded in the app. An invisible page does the work: a local address, a random port, a secret path. It closes after two idle minutes.

## Recognition

Windows uses the one built into the system, Android uses Tesseract. Manga is read right to left; the text can be corrected by hand and the correction is saved. Open shortcomings: CR-77, CR-84, CR-85, CR-87, CR-92, CR-93 in [ISSUES.md](ISSUES.md).

## What is missing

Memory of previous pages, and other languages.

## Name dictionary

Settings → Translation → Name dictionary, up to 200 "English — Russian" pairs. The code is `reader/terms.dart`. The on-device translator receives the name already in the target language, the AI receives a list of the names found on the page. After the dictionary is edited, pages are translated again.

## Checked

`device_translate_test` (a damaged file, lack of space, the choice and the fallback), `scripts/dev/device_translate_check.dart` on Windows: download, translation, unloading, a second start, removal — PASS 28 December 2026.
