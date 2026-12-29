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
};

bool proven(String pkg) => _proven.contains(pkg.replaceFirst('eu.kanade.tachiyomi.extension.', ''));

/// Сайты, которые при проверке просили подтвердить, что читает человек. Приложение за человека не отвечает,
/// поэтому в списке они отдельно: обычный путь ведёт туда, где вопросов не задают.
const _asks = {'all.mangafire', 'all.mangamulti', 'all.niadd', 'en.manganelo', 'ru.comx', 'ru.webofcomics'};

bool asksCheck(String pkg) => _asks.contains(pkg.replaceFirst('eu.kanade.tachiyomi.extension.', ''));
