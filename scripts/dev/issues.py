"""Собирает docs/ISSUES.md и docs/en/ISSUES.md: одна строка — одна проблема, поля через « | ».

issues.txt — русский, issues.en.txt — английский (номер, проблема, повторение, ожидание, решение)."""
import collections, pathlib, re
root = pathlib.Path(__file__).parents[2]


def read(name, size):
    out = [[c.strip() for c in l.split('|')] for l in (root / 'scripts/dev' / name).read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
    for r in out:
        assert len(r) == size, r
    return out


rows = read('issues.txt', 9)
en = {r[0]: r[1:] for r in read('issues.en.txt', 5)}
assert [r[0] for r in rows] == list(en), 'issues.en.txt: ' + ', '.join(sorted({r[0] for r in rows} ^ set(en)) or ['порядок строк'])
n = collections.Counter(r[2] for r in rows)
count = ', '.join(f'{k} — {v}' for k, v in sorted(n.items())) + '.'

PLACES = {'обе': 'both', 'сервер': 'server', '«Доступ»': 'Access', 'Доступ': 'Access', 'English': 'English', 'аниме': 'anime', 'база': 'database', 'браузер': 'browser', 'вид': 'appearance',
          'гайды': 'guides', 'главная': 'Home', 'главы': 'chapters', 'голоса': 'voices', 'загрузки': 'downloads', 'запуск': 'startup', 'источники': 'sources', 'история': 'history', 'каналы': 'channels',
          'карточка': 'title page', 'карточка манги': 'manga title page', 'картинки': 'pictures', 'каталог': 'catalog', 'каталоги': 'catalogs', 'книги': 'books', 'код на вход': 'entry code',
          'комнаты': 'rooms', 'копии': 'backups', 'копия': 'backup', 'копия данных': 'backup', 'меню': 'menu', 'навигация': 'navigation', 'настройки': 'settings', 'нейросеть': 'AI', 'озвучки': 'narrations',
          'ошибки': 'errors', 'первый запуск': 'first launch', 'перевод': 'translation', 'перевод глав': 'chapter translation', 'плеер': 'player', 'поиск': 'search', 'полка': 'shelf', 'помощь': 'help',
          'приложение': 'app', 'разговор': 'calls', 'разное': 'various', 'распознавание': 'recognition', 'сайты': 'sites', 'сайты 18+': '18+ sites', 'сборка': 'build', 'своё видео': 'your own video',
          'серверы': 'servers', 'сообщения': 'messages', 'ссылки': 'links', 'статистика': 'statistics', 'стенд': 'test bench', 'стирание': 'erasing data', 'студия': 'studio', 'тексты': 'texts', 'тесты': 'tests',
          'уведомления': 'notifications', 'удаление': 'deletion', 'удаление данных': 'data deletion', 'фильтры': 'filters', 'фон': 'background', 'хранилище': 'storage', 'читалка': 'reader', 'читать': 'Read',
          'чтение вслух': 'reading aloud', 'язык': 'language', 'английский': 'English'}


def place(s):
    out = ', '.join(PLACES.get(p, p) for p in s.split(', '))
    assert not re.search('[а-яё]', out, re.I), 'PLACES: ' + s
    return out


RU = (['# Проблемы', '', '**Русский** · [English](en/ISSUES.md)', '', 'Файл собирается командой `python -X utf8 scripts/dev/issues.py` из `scripts/dev/issues.txt`.', '',
       'Кто нашёл: SEC — проверка безопасности, QA — тестировщик, CR — критик продукта, DEV — разработчик. Первые трое работали отдельно от разработчика и код не меняли.', '',
       'Статусы: OPEN → IN_PROGRESS → READY_FOR_REVIEW → VERIFIED. Не прошла повторную проверку — REOPENED. DEFERRED — осознанно отложена, причина в решении. VERIFIED ставит только тот, кто проверял, а не автор исправления.', '',
       'Сейчас: ' + count, ''],
      ('Блокирует запуск или портит данные', 'Потеря работы или сломана основная функция', 'Заметно мешает', 'Мелочь', 'Косметика'),
      ('Статус', 'Платформа, модуль', 'Как повторить и что было', 'Ожидалось', 'Решение и доказательство'))
EN = (['# Issues', '', '[Русский](../ISSUES.md) · **English**', '', 'This file is built by `python -X utf8 scripts/dev/issues.py` from `scripts/dev/issues.txt` and `scripts/dev/issues.en.txt`.', '',
       'Who found it: SEC — security review, QA — tester, CR — product critic, DEV — developer. The first three worked separately from the developer and did not change the code.', '',
       'Statuses: OPEN → IN_PROGRESS → READY_FOR_REVIEW → VERIFIED. If the second check failed: REOPENED. DEFERRED means postponed on purpose, with the reason in the fix. Only the person who checked sets VERIFIED, not the author of the fix.', '',
       'Now: ' + count, ''],
      ('Blocks startup or damages data', 'Lost work or a broken main function', 'A noticeable nuisance', 'Minor', 'Cosmetic'),
      ('Status', 'Platform, module', 'How to reproduce and what happened', 'Expected', 'Fix and evidence'))


def build(path, words, texts, places):
    out, names, f = list(words[0]), words[1], words[2]
    for k, name in enumerate(names):
        part = [r for r in rows if r[1] == f'P{k}']
        if not part: continue
        out += [f'## P{k}. {name}', '']
        for r in part:
            what, how, want, fix = texts(r)
            out += [f'### {r[0]}. {what}', '', f'- **{f[0]}:** {r[2]}', f'- **{f[1]}:** {places(r[3])}; {places(r[4])}', f'- **{f[2]}:** {how}', f'- **{f[3]}:** {want}', f'- **{f[4]}:** {fix}', '']
    (root / path).write_text('\n'.join(out), encoding='utf-8', newline='\n')


build('docs/ISSUES.md', RU, lambda r: r[5:], lambda s: s)
build('docs/en/ISSUES.md', EN, lambda r: en[r[0]], place)
print(dict(n))
