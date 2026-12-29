import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'proven_data.dart';

/// Сайты, которые мы открыли сами без входа: пришли список, главы, страница и картинка.
/// Проверка — `test/live/russian_sites_test.dart` и `scripts/dev/android_sites.dart`, 29.12.2026.
/// Сайты меняются, поэтому это подсказка, с чего начать, а не обещание.
final _open = (Platform.isAndroid ? androidOpen : windowsOpen).trim().split(' ').toSet();

/// Сайты, которые просят войти или пройти проверку. Приложение за человека не отвечает.
final _refuse = (Platform.isAndroid ? androidRefuse : windowsRefuse).trim().split(' ').toSet();

/// Молчат напрямую, но открылись через «Доступ»: их закрывает провайдер.
final _access = (Platform.isAndroid ? androidAccess : windowsAccess).trim().split(' ').toSet();

/// Сайты, которые сами называют себя сборниками про несовершеннолетних. Не предлагаем и не подключаем.
bool neverOffered(String pkg, String name, [String home = '']) =>
    RegExp(r'loli|shota|\bkodomo|ロリ|ショタ', caseSensitive: false).hasMatch('$pkg $name $home');

/// Такие метки в фильтрах не показываем ни на одном сайте.
bool neverTag(String name) =>
    RegExp(r'\bloli|\bshota|лоли|сётакон|шотакон|ロリ|ショタ', caseSensitive: false).hasMatch(name);

String _short(String pkg) => pkg.replaceFirst('eu.kanade.tachiyomi.extension.', '');

/// Тестовые сайты, которых в настоящем списке нет.
@visibleForTesting
bool Function(String pkg) provenInTest = (_) => false;

bool proven(String pkg) => _open.contains(_short(pkg)) || needsAccess(pkg) || provenInTest(pkg);
bool needsAccess(String pkg) => _access.contains(_short(pkg));
bool asksCheck(String pkg) => _refuse.contains(_short(pkg));
