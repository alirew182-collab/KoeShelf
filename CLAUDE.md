# KoeShelf

Чтение, аниме, озвучки, комнаты и студия. Android и Windows, без общего сервера, бюджет 0.
Русский по умолчанию, английский — полный режим: каждая подпись через `tr()` и `assets/i18n/en.json`.

Начинай с `docs/PROJECT_STATE.md`, затем читай только файлы нужной задачи. Устройство кода —
`docs/ARCHITECTURE.md`, задачи — `docs/TASKS.md`, окружение — `docs/ENVIRONMENT.md`.

## Стек
Flutter, Riverpod, go_router, Drift/SQLite, Dio, media_kit, YouTube IFrame API.
Виджеты Material импортируются из `package:material_ui/material_ui.dart`.

## Команды
- Окружение в Git Bash: `. ~/develop/env.sh` (Flutter и JDK не в системном PATH).
- После `flutter pub get`: `powershell -File scripts/link_plugins.ps1`.
- После правки таблиц: `dart run build_runner build`.
- Проверка: `flutter analyze --no-pub`, `ft` (обёртка над `flutter test`), формат `dart format lib test`.
- Не запускай два `flutter test` одновременно: они блокируют `sqlite3.dll`.
- Живая проверка сервисов: `KOESHELF_LIVE=1 ft test/live`.
- APK собирай без `--no-pub`.

## Ограничения
- С YouTube не извлекать потоки и звук, не обходить квоты и не менять ключи по кругу.
- «Скачать» только для разрешённых прямых файлов. Ссылки и статистику не выдумывать.
- Ключи, подписи и `key.properties` не попадают в Git и в приложение.
- Файлы пользователя не удалять без явного подтверждения. Публикация — только с разрешения.
- Тесты не отключать, тестовые данные помечать словом «Тест».

## Экономия контекста
Сначала поиск, потом чтение нужных строк. Не читать `build/`, `.dart_tool/`, `*.g.dart`.
Полный вывод команд — в файл, в контекст только ошибки. После этапа обновлять `PROJECT_STATE.md`.
