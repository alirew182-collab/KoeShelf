# Voices and narration

[Русский](../VOICE_SYSTEM.md) · **English**

The Voice screen (`/voices`): `lib/features/voices/voices_screen.dart`. Voice pack: `voice_pack.dart`.

## Which voices there are

| Kind | Where it works | Internet | Price |
|---|---|---|---|
| The app's pack: 10 voices, Russian and English | Android and Windows | Only for the download | 0 |
| System voices | Android and Windows, whichever are installed | Usually not needed | 0 |
| Your own recording | Studio | No | 0 |
| Cloud voices | Nowhere | — | Not connected |

The pack is Supertonic 3 (MIT code, model under OpenRAIL-M). The voices are invented. The names in the list were given by the app. The app has no way to copy a living person's voice.

## Installation

1. The screen shows the size (139 MB) and free space. If the device is low on memory, there is a warning. On a mobile network there is a separate question.
2. "Download voices". You can stop and continue from the same place.
3. Each file is checked against the size and SHA-256 recorded in the app. The address is pinned to one version. If they do not match, the file is deleted and downloaded once more, then an error is shown.
4. The program speaks a sample phrase. If that fails, the pack is not considered installed.

Only model data is downloaded; there are no executable files in it. The program runs it through the sherpa-onnx library, which is part of the build. Updating: with a new version, the app offers to download the pack again. Removing: Advanced on the same screen.

## Measured on the owner's computer, 27 December 2026

The model loads in 1.3 s. Speech is prepared 3.9 times faster than it plays, with one core enabled. Memory use is about 410 MB and is freed after two minutes of silence. Not measured on a phone.

## Where it is used

- Reader: Listen. A comic is first recognised on the device.
- "Read a text aloud": any text you paste.
- Studio: a voice for each character. "Match voices" hands out different voices, which you can then adjust.

## The studio step by step

Text, a file or frames on a comic → phrases → characters and voices → listen → redo one phrase, change the order, record your own voice, trim → save. Export: WAV, SRT and VTT subtitles, the whole project as one file. There is no MP3 or video: the built-in library cannot encode them.

Microphone recording starts only after you press Record and stays on the device.
