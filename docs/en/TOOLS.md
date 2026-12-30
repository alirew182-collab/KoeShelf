# Tools

[Русский](../TOOLS.md) · **English**

Criteria: an official package, a free licence, support for Android and Windows, recent releases.

## In the app

| Package | Version | Licence |
|---|---|---|
| [archive](https://pub.dev/packages/archive) | 4.8.0 | MIT |
| [audio_service](https://pub.dev/packages/audio_service) | 0.18.19 | MIT |
| [cached_network_image](https://pub.dev/packages/cached_network_image) | 4.1.2 | MIT |
| [connectivity_plus](https://pub.dev/packages/connectivity_plus) | 7.3.2 | BSD-3-Clause |
| [dio](https://pub.dev/packages/dio) | 5.11.1 | MIT |
| [drift](https://pub.dev/packages/drift) | 2.36.0 | MIT |
| [drift_flutter](https://pub.dev/packages/drift_flutter) | 0.3.1 | MIT |
| [file_picker](https://pub.dev/packages/file_picker) | 13.6.3 | MIT |
| [flutter_cache_manager](https://pub.dev/packages/flutter_cache_manager) | 3.6.0 | MIT |
| [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) | 23.2.0 | BSD-3-Clause |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | 3.5.0 | MIT |
| [go_router](https://pub.dev/packages/go_router) | 18.2.1 | BSD-3-Clause |
| [html](https://pub.dev/packages/html) | 0.15.8 | MIT |
| [intl](https://pub.dev/packages/intl) | 0.20.3 | BSD-3-Clause |
| [material_ui](https://pub.dev/packages/material_ui) | 1.14.0 | BSD-3-Clause |
| [media_kit](https://pub.dev/packages/media_kit) | 1.2.6 | MIT |
| [media_kit_libs_video](https://pub.dev/packages/media_kit_libs_video) | 1.0.7 | MIT |
| [media_kit_video](https://pub.dev/packages/media_kit_video) | 2.0.1 | MIT |
| [path](https://pub.dev/packages/path) | 1.9.1 | BSD-3-Clause |
| [path_provider](https://pub.dev/packages/path_provider) | 2.1.7 | BSD-3-Clause |
| [pdfrx](https://pub.dev/packages/pdfrx) | 2.4.5 | MIT |
| [url_launcher](https://pub.dev/packages/url_launcher) | 6.3.3 | BSD-3-Clause |
| [webview_flutter](https://pub.dev/packages/webview_flutter) | 4.14.1 | BSD-3-Clause |
| [webview_flutter_android](https://pub.dev/packages/webview_flutter_android) | 4.14.1 | BSD-3-Clause |
| [webview_windows](https://pub.dev/packages/webview_windows) | 0.4.0 | BSD-3-Clause |
| [window_manager](https://pub.dev/packages/window_manager) | 0.5.2 | MIT |
| [record](https://pub.dev/packages/record) | 7.2.0 | BSD-3-Clause |
| [crypto](https://pub.dev/packages/crypto) | 3.0.8 | BSD-3-Clause |
| [ffi](https://pub.dev/packages/ffi) | 2.2.0 | BSD-3-Clause |
| [xml](https://pub.dev/packages/xml) | 6.6.1 | MIT |
| [workmanager](https://pub.dev/packages/workmanager) | 0.10.11 | MIT |
| [audio_session](https://pub.dev/packages/audio_session) | 0.2.4 | MIT |
| [wakelock_plus](https://pub.dev/packages/wakelock_plus) | 1.8.2 | BSD-3-Clause |

What for: drift — database, dio — network, riverpod — state, go_router — routes, media_kit — local video and sound, audio_service — lock screen controls, webview_* — the YouTube player, pdfrx — PDF, archive/xml/html — CBZ, EPUB and RSS, workmanager — background checks on Android, record — voice recording. Reading aloud and recognition come from the system; on Android, Tesseract4Android 4.9.0 (Apache-2.0) does the recognition. The room server `server/` is our own, written in Dart, and also runs inside the app.

## For development

- [Flutter](https://github.com/flutter/flutter) 3.50.4, the Dart analyser and formatter.
- [drift_dev](https://pub.dev/packages/drift_dev) and build_runner — generating database code.
- [ripgrep](https://github.com/BurntSushi/ripgrep) — searching instead of reading whole files.
- Python with Pillow — icons (`scripts/make_icons.py`).
- An Android 15 emulator (AVD `koeshelf`).

## Considered and not used

- AniList — the API terms do not suit such a catalog. Jikan did not answer when checked.
- Serena, Context7, Repomix — the project is small and ripgrep is enough; extra access and context are not needed.
- Local AI and voice models — heavy, and system voices are enough. Docker is needed only to host the room server and is not installed on this computer.
