# Environment

[Русский](../ENVIRONMENT.md) · **English**

Windows 11 Home x64, 16 GB RAM, RTX 5060 Laptop.

| Component | State |
|---|---|
| Flutter 3.50.4 / Dart 3.14.4 | `~/develop/flutter`, installed for the project |
| JDK 21.0.13 (Temurin) | `~/develop/jdk-21.0.13.1+2`, installed for the project |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk`: platforms 35–37, NDK r28c, emulator, API 35 x86_64 image |
| Git, Node, Python 3.13, gh, ripgrep, WebView2 | were there before the project |
| Visual Studio Build Tools 2026 | C++ compiler, Windows SDK 26100, CMake, ATL |
| Docker, Ollama, LM Studio | absent, not needed |

## What is missing

The C++ components are installed and the Windows version builds.

## Notes

- All 16 cores are available (only one was enabled before). MuMu Player is installed for checking Android: Android 15, adb `127.0.0.1:16384`. Do not turn off Wi-Fi inside it, the connection goes through it; offline work is checked by blocking the network for one app.
- Survey of sites on Android: a build with `-t scripts/dev/android_sites.dart`; results are in the log as `SITE` lines.
- Windows developer mode is off, so `scripts/link_plugins.ps1` creates the plugin links.
- There is not enough memory to build an APK, run tests and run the emulator at once: do them in turn.
