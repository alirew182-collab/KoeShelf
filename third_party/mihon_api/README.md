# API источников Mihon

**Русский** · [English](README.en.md)

Код [Mihon](https://github.com/mihonapp/mihon) v0.21.3, Apache-2.0 (файл `LICENSE`): интерфейс источников, сетевые
помощники и загрузчик классов. Имена пакетов сохранены: на них ссылаются расширения.

Изменено для KoeShelf: убраны внедрение зависимостей Metro, пометки Compose и обход проверок Cloudflare;
`NetworkHelper` и `AppInfo` упрощены. `CloudflareInterceptor` свой: расширения требуют
класс с этим именем, но проверку сайта он не проходит, а сообщает о ней. Остальные файлы — без правок.

Собирается только в Android-версию, подключён в `android/app/build.gradle.kts`.
