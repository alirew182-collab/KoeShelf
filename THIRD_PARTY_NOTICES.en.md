# Third-party components

[Русский](THIRD_PARTY_NOTICES.md) · **English**

KoeShelf uses the libraries listed here. The full licence texts are built into the app:
Settings → About → Licences.

| Package | Version | Licence |
|---|---|---|
| [Flutter and Dart](https://flutter.dev) | 3.50.4 / 3.14.4 | BSD-3-Clause |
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
| [record](https://pub.dev/packages/record) | 7.2.0 | BSD-3-Clause |
| [sherpa_onnx](https://pub.dev/packages/sherpa_onnx) (with ONNX Runtime, MIT) | 2.0.4 | Apache-2.0 |
| [bip340](https://pub.dev/packages/bip340) | 0.3.1 | MIT |
| [cryptography](https://pub.dev/packages/cryptography) | 2.9.0 | Apache-2.0 |
| [crypto](https://pub.dev/packages/crypto) | 3.0.x | BSD-3-Clause |
| [pointycastle](https://pub.dev/packages/pointycastle) | 4.0.0 | MIT |
| [qr](https://pub.dev/packages/qr) | 4.0.1 | BSD-3-Clause |
| [flutter_webrtc](https://pub.dev/packages/flutter_webrtc) (with libwebrtc, BSD-3-Clause) | 1.8.0 | MIT |
| [bergamot-translator](https://github.com/browsermt/bergamot-translator) | 0.4.9 | MPL-2.0, unmodified |
| [Firefox translation dictionaries](https://github.com/mozilla/translations) (downloaded separately) | 2.1 | MPL-2.0 |
| [ffi](https://pub.dev/packages/ffi) | 2.2.0 | BSD-3-Clause |
| [Tesseract4Android](https://github.com/adaptech-cz/Tesseract4Android) | 4.9.0 | Apache-2.0 |
| [tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast) (rus, eng) | — | Apache-2.0 |
| [url_launcher](https://pub.dev/packages/url_launcher) | 6.3.3 | BSD-3-Clause |
| [webview_flutter](https://pub.dev/packages/webview_flutter) | 4.14.1 | BSD-3-Clause |
| [webview_flutter_android](https://pub.dev/packages/webview_flutter_android) | 4.14.1 | BSD-3-Clause |
| [webview_windows](https://pub.dev/packages/webview_windows) | 0.4.0, a modified copy in `third_party/webview_windows` | BSD-3-Clause |
| [window_manager](https://pub.dev/packages/window_manager) | 0.5.2 | MIT |
| [xml](https://pub.dev/packages/xml) | 6.6.1 | MIT |
| [workmanager](https://pub.dev/packages/workmanager) | 0.10.11 | MIT |
| [audio_session](https://pub.dev/packages/audio_session) | 0.2.4 | MIT |
| [wakelock_plus](https://pub.dev/packages/wakelock_plus) | 1.8.2 | BSD-3-Clause |

`media_kit_libs_video` comes with the libraries [mpv](https://mpv.io) and [FFmpeg](https://ffmpeg.org),
and `pdfrx` with [PDFium](https://pdfium.googlesource.com/pdfium/). They have their own licences (LGPL and BSD/Apache).
Before distributing publicly, check the LGPL terms for the built libraries.

## Programs of the Access tab

`scripts/access/build.sh` downloads them and checks them by SHA-256. The licence texts are in `assets/access/licenses`.

| Program | Version | Licence |
|---|---|---|
| [Tor](https://gitlab.torproject.org/tpo/core/tor) from the official Tor Expert Bundle | 0.4.9 (bundle 16.0.4) | BSD-3-Clause |
| [lyrebird](https://gitlab.torproject.org/tpo/anti-censorship/pluggable-transports/lyrebird) (obfs4, meek, Snowflake) | from the same bundle | BSD-2-Clause, dependencies have their own |
| [ByeDPI](https://github.com/hufrea/byedpi) | 0.17.3, built from source for Android | MIT |
| [wireproxy](https://github.com/windtf/wireproxy) with [wireguard-go](https://git.zx2c4.com/wireguard-go) (MIT) and [gVisor](https://gvisor.dev) (Apache-2.0) | 1.1.3, started through `native/koewg` | ISC |

KoeShelf is not connected with the Tor Project, Proton, Cloudflare or WireGuard and has not been reviewed by them. The names belong to their owners.

The [Onest](https://fonts.google.com/specimen/Onest) font is distributed under the SIL Open Font License 1.1
(text: `assets/fonts/OFL.txt`).

## Voices

When you press "Download voices", the app takes the [Supertonic 3](https://huggingface.co/Supertone/supertonic-3) model from Hugging Face:
the code is MIT, the model OpenRAIL-M. This licence forbids harmful use, including deception with synthetic speech.
The model is not part of the build.

## Data

Titles, descriptions and covers come from Shikimori and MangaDex, information about videos from YouTube.
The rights belong to their owners. Chapters are read from MangaDex with the translation team credited; they can be downloaded only for yourself, on a press.
Videos from YouTube are not downloaded.
