import 'dart:io' show Platform;

/// Сайты, которые мы открыли сами: список, главы и страница пришли. Проверка — `test/live/russian_sites_test.dart`.
/// Последняя проверка — 29.12.2026. Сайты меняются, поэтому это подсказка, с чего начать, а не обещание.
const _proven = {
  'all.comicfury',
  'all.dragonballmultiverse',
  'all.globalcomix',
  'all.leagueoflegends',
  'all.mangaclub',
  'all.mangadex',
  'all.mangamillion',
  'all.mangaplus',
  'all.namicomi',
  'all.xcomic',
  'all.xkcd',
  'all.webtoons',
  'en.asurascans',
  'en.atsumaru',
  'en.dynasty',
  'en.flamecomics',
  'en.mangadotnet',
  'en.mangafox',
  'en.mangahere',
  'en.mangakakalot',
  'en.mangapill',
  'en.mangatown',
  'en.weebcentral',
  'ru.acomics',
  'ru.astramanga',
  'ru.desu',
  'ru.inkstory',
  'ru.mangabuff',
  'ru.mangahub',
  'ru.mangalove',
  'ru.mangamen',
  'ru.mangapoisk',
  'ru.mangashi',
  'ru.ninegrid',
  'ru.puremanga',
  'ru.readmanga',
  'ru.rutoki',
  'ru.seimanga',
  'ru.selfmanga',
  'ru.senkuro',
  'ru.tomilolib',
  'ru.unicomics',
  'ru.usagi',
  'ru.wamanga',
  'ru.webfandom',
  'ru.yagamiproject',
  'ru.mangalib',
};

bool proven(String pkg) => _proven.contains(pkg.replaceFirst('eu.kanade.tachiyomi.extension.', ''));

/// Сайты, которые при нашей проверке не пустили приложение. Приложение за человека не отвечает,
/// поэтому в списке их нет: он ведёт туда, где вопросов не задают.
const _refuse = {'all.mangamulti', 'all.niadd', 'en.manganelo', 'ru.webofcomics'};

bool asksCheck(String pkg) {
  final p = pkg.replaceFirst('eu.kanade.tachiyomi.extension.', '');
  // MangaFire читается через страницу браузера: на компьютере её у расширения нет. Com-X на Android открылся сам.
  return _refuse.contains(p) || Platform.isWindows && const {'all.mangafire', 'ru.comx'}.contains(p);
}
