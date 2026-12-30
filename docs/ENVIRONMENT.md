# Окружение

**Русский** · [English](en/ENVIRONMENT.md)

Windows 11 Home x64, 16 ГБ RAM, RTX 5060 Laptop.

| Компонент | Состояние |
|---|---|
| Flutter 3.50.4 / Dart 3.14.4 | `~/develop/flutter`, установлен для проекта |
| JDK 21.0.13 (Temurin) | `~/develop/jdk-21.0.13.1+2`, установлен для проекта |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk`: платформы 35–37, NDK r28c, эмулятор, образ API 35 x86_64 |
| Git, Node, Python 3.13, gh, ripgrep, WebView2 | были до проекта |
| Visual Studio Build Tools 2026 | компилятор C++, Windows SDK 26100, CMake, ATL |
| Docker, Ollama, LM Studio | нет, не нужны |

## Чего не хватает

Компоненты C++ установлены, Windows-версия собирается.

## Особенности

- Доступны все 16 ядер (раньше было включено одно). Для проверки Android стоит MuMu Player: Android 15, adb `127.0.0.1:16384`.
  Wi-Fi внутри него не выключать, через него идёт связь; без сети проверяют запретом сети одному приложению.
- Обзор сайтов на Android: сборка с `-t scripts/dev/android_sites.dart`, итоги в журнале строками `SITE`.
- Режим разработчика Windows выключен, поэтому ссылки на плагины создаёт `scripts/link_plugins.ps1`.
- Памяти мало для одновременной сборки APK, тестов и эмулятора: запускайте по очереди.
