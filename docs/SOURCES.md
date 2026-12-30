# Источники и библиотеки

**Русский** · [English](en/SOURCES.md)

Проверено 27.12.2026. Библиотеки приложения с версиями и лицензиями — в `THIRD_PARTY_NOTICES.md`.

## Проекты из задания

| Проект | Лицензия | Вывод |
|---|---|---|
| [Syncplay](https://github.com/Syncplay/syncplay) | Apache-2.0 | Синхронизирует внешние плееры, написан на Python. Код не взят, свой протокол проще встроить |
| ruszabarabov/open-watch-party | — | На GitHub не найден |
| [Read Aloud](https://github.com/Read-Aloud/read-aloud) | MIT | Расширение браузера. Код не взят |
| [awaaz](https://github.com/Coding-Moves/awaaz) | MIT | Веб-приложение, нужны тяжёлые модели голоса. Не взято |
| [Readability](https://github.com/mozilla/readability) | Apache-2.0 | Режим чтения написан свой: нужны ленты картинок и соседние главы |

## Взято для новых функций

| Что | Лицензия | Зачем |
|---|---|---|
| [record](https://pub.dev/packages/record) 7.2.0 | BSD-3-Clause | Запись голоса |
| [Tesseract4Android](https://github.com/adaptech-cz/Tesseract4Android) 4.9.0 | Apache-2.0 | Распознавание на Android |
| [tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast), rus и eng | Apache-2.0 | Модели распознавания |
| Голоса и OCR Windows, TTS Android | часть системы | Чтение вслух без сети и оплаты |
| [Supertonic 3](https://huggingface.co/Supertone/supertonic-3) | MIT, модель OpenRAIL-M | Голоса, скачиваются по желанию |
| [sherpa_onnx](https://pub.dev/packages/sherpa_onnx) 2.0.4 | Apache-2.0 | Запуск голосов на устройстве |
| [bip340](https://pub.dev/packages/bip340), [cryptography](https://pub.dev/packages/cryptography) | MIT, Apache-2.0 | Подписи и шифрование серверов |

## Откуда данные

| Источник | Что берём | Ограничения |
|---|---|---|
| [Shikimori](https://shikimori.one) | Каталог, аниме, русские тексты | Частота запросов |
| [MangaDex](https://api.mangadex.org/docs/) | Главы, английские описания | Указывать MangaDex и команду перевода, без рекламы и оплаты. Прямого разрешения или запрета на сохранение глав в правилах не нашли |
| Сайты для чтения (MANGA Plus, WEBTOON, Author.Today, Gutenberg и другие, список в `sources.dart`) | Открываются в браузере как есть | Платное остаётся платным; содержимое не сохраняется |
| Нейросеть Google (Gemini) | Перевод текста страниц, советы | После согласия; бесплатный запас общий на ключ |
| [Kitsu](https://kitsu.io) | Английские описания аниме | — |
| YouTube | Ленты каналов и официальный плеер | Видео и звук не извлекаем |
| Узлы Nostr | Доставка зашифрованных сообщений серверов | Чужие, без гарантий |
| Hugging Face | Файлы голосов, один раз | Адрес закреплён, суммы сверяются |
