# Инструменты

**Русский** · [English](en/TOOLS.md)

Критерии: официальный пакет, бесплатная лицензия, поддержка Android и Windows, свежие релизы.

## В приложении

| Пакет | Версия | Лицензия |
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

Зачем: drift — база, dio — сеть, riverpod — состояние, go_router — маршруты, media_kit — локальное
видео и звук, audio_service — управление с экрана блокировки, webview_* — плеер YouTube, pdfrx — PDF,
archive/xml/html — CBZ, EPUB и RSS, workmanager — фоновые проверки на Android, record — запись голоса.
Чтение вслух и распознавание — системные; на Android распознаёт Tesseract4Android 4.9.0 (Apache-2.0).
Сервер комнат `server/` — свой, на Dart, работает и внутри приложения.

## Для разработки

- [Flutter](https://github.com/flutter/flutter) 3.50.4, анализатор и форматтер Dart.
- [drift_dev](https://pub.dev/packages/drift_dev) и build_runner — генерация кода базы.
- [ripgrep](https://github.com/BurntSushi/ripgrep) — поиск вместо чтения файлов целиком.
- Python с Pillow — иконки (`scripts/make_icons.py`).
- Эмулятор Android 15 (AVD `koeshelf`).

## Рассмотрено и не взято

- AniList — условия API не подходят для такого каталога. Jikan не отвечал при проверке.
- Serena, Context7, Repomix — проект небольшой, хватает ripgrep; лишний доступ и контекст не нужны.
- Локальные нейросети и модели голоса — тяжёлые, системных голосов хватает. Docker нужен только для
  размещения сервера комнат, на этом компьютере его нет.
