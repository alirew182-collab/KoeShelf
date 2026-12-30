<p align="center"><img src="docs/images/banner.png" alt="KoeShelf"></p>

<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/%D0%A0%D1%83%D1%81%D1%81%D0%BA%D0%B8%D0%B9-E8A14D?style=for-the-badge" alt="Читать на русском"></a>
  <a href="README.en.md"><img src="https://img.shields.io/badge/English-2b2f36?style=for-the-badge" alt="Read in English"></a>
</p>

<p align="center">
  <a href="https://github.com/alirew182-collab/KoeShelf/releases/latest"><img src="https://img.shields.io/github/v/release/alirew182-collab/KoeShelf?style=flat-square&label=%D0%B2%D0%B5%D1%80%D1%81%D0%B8%D1%8F&color=E8A14D" alt=""></a>
  <img src="https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square" alt="Android">
  <img src="https://img.shields.io/badge/Windows-x64-0078D4?style=flat-square" alt="Windows">
  <img src="https://img.shields.io/badge/Flutter-3.50.4-02569B?style=flat-square" alt="Flutter">
</p>

Манга, манхва, маньхуа, ранобэ, аниме и озвучки в одном приложении. Без регистрации, рекламы и своего сервера: библиотека хранится у вас на устройстве.

## Скачать

| Устройство | Файл |
|---|---|
| Android, большинство телефонов | [APK arm64](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.2/KoeShelf-1.4.2-android-arm64-debugkey.apk) |
| Android, старые телефоны | [APK armv7](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.2/KoeShelf-1.4.2-android-armv7-debugkey.apk) |
| Windows 10 / 11 | [ZIP x64](https://github.com/alirew182-collab/KoeShelf/releases/download/v1.4.2/KoeShelf-1.4.2-windows-x64.zip) |

На Windows распакуйте архив и запустите `koeshelf.exe`. На Android разрешите установку из этого источника: приложения нет в Google Play, и подпись у него отладочная.

Все прежние версии лежат в [релизах](https://github.com/alirew182-collab/KoeShelf/releases). Что менялось: [CHANGELOG](docs/CHANGELOG.md).

## Как выглядит

| Главная | Фильтры: нужное и лишнее |
|---|---|
| ![](docs/images/home.png) | ![](docs/images/filters.png) |
| **Доступ, тёмная тема** | **Студия озвучки** |
| ![](docs/images/access.png) | ![](docs/images/studio.png) |

Обложки на снимках размыты намеренно.

## Что умеет

**Читать**
- Главы с сайтов через расширения Mihon, чтение без интернета после скачивания.
- Жанры, типы и категории можно искать и исключать, даже если сам сайт так не умеет.
- Свои файлы: EPUB, FB2, MOBI, DOCX, PDF, CBZ, TXT и другие.
- Перевод глав на устройстве.

**Смотреть**
- Аниме по сезонам и сериям, свои видео с выбором звуковой дорожки и субтитров.
- Русские озвучки манги и манхвы с YouTube через официальный плеер.
- «Продолжить» с того же места.

**Вместе**
- Комнаты для друзей: читать, смотреть и разговаривать. Приглашение ссылкой.

**Озвучить**
- Студия: запись по репликам, персонажи, субтитры, выгрузка WAV, SRT и VTT.
- Чтение вслух без интернета.

**Доступ**
- ByeDPI, Tor, свой WireGuard или прокси. Действует только внутри KoeShelf, другие программы не затрагивает.

## Нейросеть

По желанию нейросеть узнаёт произведение по названию видео и советует похожее. Нужен свой бесплатный ключ: «Настройки» → «Нейросеть». Без него подбор идёт по жанрам.

## Что важно знать

- Проверено на Windows 11 и в эмуляторе Android. На настоящем телефоне полной проверки ещё не было.
- Приложение ничего не хранит и не раздаёт. Сайты ведут другие люди, за их содержимое мы не отвечаем.
- Вход, оплату и проверки «я не робот» приложение не обходит. С YouTube ничего не скачивает.
- Сайты 18+ скрыты, пока вы сами их не включите.

## Собрать самому

Нужны Flutter 3.50.4, для Android — JDK 21 и Android SDK, для Windows — Visual Studio с C++ и ATL.

```powershell
flutter pub get
powershell -File scripts/link_plugins.ps1
flutter run
```

Программы для «Доступа» собирает `scripts/access/build.sh`, готовые файлы — `scripts/package_android.ps1 -Public` и `scripts/package_windows.ps1 -Public`. Подробнее: [устройство кода](docs/ARCHITECTURE.md), [окружение](docs/ENVIRONMENT.md), [ключи](docs/API_SETUP.md), [все документы](docs/README.md).

## Лицензии

Чужие библиотеки и их лицензии перечислены в [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Лицензия самого KoeShelf пока не выбрана.
