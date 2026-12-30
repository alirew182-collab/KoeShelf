# Mihon source API

[Русский](README.md) · **English**

Code from [Mihon](https://github.com/mihonapp/mihon) v0.21.3, Apache-2.0 (the `LICENSE` file): the source interface, network helpers and the class loader. Package names are kept, because extensions refer to them.

Changed for KoeShelf: Metro dependency injection, Compose annotations and the Cloudflare bypass were removed; `NetworkHelper` and `AppInfo` were simplified. `CloudflareInterceptor` is our own: extensions require a class with that name, but it does not pass a site's check, it reports it. The other files are unmodified.

It is built only into the Android version and is connected in `android/app/build.gradle.kts`.
