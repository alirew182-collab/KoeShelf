<p align="center"><img src="docs/images/banner.png" alt="KoeShelf"></p>

<p align="center">
  <a href="https://github.com/alirew182-collab/KoeShelf/releases/latest"><img src="https://img.shields.io/github/v/release/alirew182-collab/KoeShelf?style=flat-square&label=version&color=E8A14D" alt=""></a>
  <img src="https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square" alt="Android">
  <img src="https://img.shields.io/badge/Windows-x64-0078D4?style=flat-square" alt="Windows">
  <img src="https://img.shields.io/badge/Flutter-3.50.4-02569B?style=flat-square" alt="Flutter">
</p>

<p align="center"><a href="README.md">Русский</a> · <b>English</b></p>

Manga, manhwa, manhua, light novels, anime and voice-overs in one app. No sign-up, no ads, no server of our own: your library stays on your device.

## Download

| Device | File |
|---|---|
| Android, most phones | [APK arm64](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.1/KoeShelf-1.4.1-android-arm64-debugkey.apk) |
| Android, older phones | [APK armv7](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.1/KoeShelf-1.4.1-android-armv7-debugkey.apk) |
| Windows 10 / 11 | [ZIP x64](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.1/KoeShelf-1.4.1-windows-x64.zip) |

On Windows, unpack the archive and run `koeshelf.exe`. On Android, allow installs from this source: the app is not on Google Play and is signed with a debug key.

All earlier versions are in [releases](https://github.com/alirew182-collab/KoeShelf/releases). What changed: [CHANGELOG](docs/CHANGELOG.md) (in Russian).

## Screenshots

| Home | Filters: include and exclude |
|---|---|
| ![](docs/images/home.png) | ![](docs/images/filters.png) |
| **Access, dark theme** | **Voice-over studio** |
| ![](docs/images/access.png) | ![](docs/images/studio.png) |

Covers are blurred on purpose.

## Features

**Read**
- Chapters from websites through Mihon extensions, offline reading once downloaded.
- Search by genre, type and category, or exclude them, even where the site itself cannot.
- Your own files: EPUB, FB2, MOBI, DOCX, PDF, CBZ, TXT and more.
- On-device chapter translation.

**Watch**
- Anime by season and episode, your own videos with audio track and subtitle choice.
- Voice-over channels from YouTube in the official player.
- Continue from where you stopped.

**Together**
- Rooms for friends: read, watch and talk. Invite with a link.

**Voice**
- Studio: line-by-line recording, characters, subtitles, WAV, SRT and VTT export.
- Offline read-aloud.

**Access**
- ByeDPI, Tor, your own WireGuard or proxy. Works only inside KoeShelf; other apps are untouched.

## AI

Optionally, AI recognises a title from a video name and suggests similar ones. It needs your own free key, added in Settings. Without it, suggestions are based on genres.

## Good to know

- Tested on Windows 11 and in an Android emulator. There has been no full test on a real phone yet.
- The app hosts and distributes nothing. The websites are run by other people, and we are not responsible for their content.
- The app does not bypass logins, payments or robot checks. It downloads nothing from YouTube.
- 18+ sites stay hidden until you turn them on.

## Build it yourself

You need Flutter 3.50.4, JDK 21 and the Android SDK for Android, and Visual Studio with C++ and ATL for Windows.

```powershell
flutter pub get
powershell -File scripts/link_plugins.ps1
flutter run
```

`scripts/access/build.sh` builds the Access tools; `scripts/package_android.ps1 -Public` and `scripts/package_windows.ps1 -Public` make the release files. More, in Russian: [architecture](docs/ARCHITECTURE.md), [environment](docs/ENVIRONMENT.md), [keys](docs/API_SETUP.md).

## Licences

Third-party libraries and their licences are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). KoeShelf itself has no licence yet.
