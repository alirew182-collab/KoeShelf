import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'proven_data.dart';

/// Сайты, которые мы открыли сами без входа: пришли список, главы, страница и картинка.
/// Проверка — `test/live/russian_sites_test.dart` и `scripts/dev/android_sites.dart`; Windows — 30.12.2026, Android — 29.12.2026.
/// Сайты меняются, поэтому это подсказка, с чего начать, а не обещание.
final _open = (Platform.isAndroid ? androidOpen : windowsOpen).trim().split(' ').toSet();

/// Сайты, которые просят войти или пройти проверку. Приложение за человека не отвечает.
final _refuse = (Platform.isAndroid ? androidRefuse : windowsRefuse).trim().split(' ').toSet();

/// Молчат напрямую, но открылись через «Доступ»: их закрывает провайдер.
final _access = (Platform.isAndroid ? androidAccess : windowsAccess).trim().split(' ').toSet();

/// Сайты, где запретная метка стоит хотя бы на каждой шестой работе. Проверка 30.12.2026: `NEVER=1` в
/// `test/live/russian_sites_test.dart`, считались только числа.
const _mostly =
    'all.ahrigallery all.akuma all.asmhentai all.hentaiclap all.hentaiera '
    'all.hentaifox all.hentaipaw all.hentairox all.hentairun all.hentaizap '
    'all.rokuhentai en.hentaixcomic en.hm2d es.doujinhentai id.kanzenin '
    'id.sasangeyou en.allporncomic pt.superecchi vi.hentaivnreal vi.vinahentai';
final _mostlyNever = _mostly.split(' ').toSet();

/// Сборники про несовершеннолетних, по названию или по содержанию. Не предлагаем и не подключаем.
bool neverOffered(String pkg, String name, [String home = '']) =>
    _mostlyNever.contains(_short(pkg)) ||
    RegExp(r'loli|shota|\bkodomo|ロリ|ショタ', caseSensitive: false).hasMatch('$pkg $name $home');

/// Такие метки в фильтрах не показываем ни на одном сайте.
bool neverTag(String name) =>
    RegExp(r'\bloli|\bshota|лоли|сёта|шота|ロリ|ショタ', caseSensitive: false).hasMatch(name);

String _short(String pkg) => pkg.replaceFirst('eu.kanade.tachiyomi.extension.', '');

/// Тестовые сайты, которых в настоящем списке нет.
@visibleForTesting
bool Function(String pkg) provenInTest = (_) => false;

bool proven(String pkg) => _open.contains(_short(pkg)) || needsAccess(pkg) || provenInTest(pkg);
bool needsAccess(String pkg) => _access.contains(_short(pkg));
bool asksCheck(String pkg) => _refuse.contains(_short(pkg));
