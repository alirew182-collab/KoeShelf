"""Собирает docs/ISSUES.md из scripts/dev/issues.txt: одна строка — одна проблема, поля через « | »."""
import collections, pathlib
root = pathlib.Path(__file__).parents[2]
rows = [[c.strip() for c in l.split('|')] for l in (root / 'scripts/dev/issues.txt').read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
for r in rows:
    assert len(r) == 9, r
n = collections.Counter(r[2] for r in rows)
out = ['# Проблемы', '', 'Файл собирается командой `python -X utf8 scripts/dev/issues.py` из `scripts/dev/issues.txt`.', '',
       'Кто нашёл: SEC — проверка безопасности, QA — тестировщик, CR — критик продукта, DEV — разработчик. Первые трое работали отдельно от разработчика и код не меняли.', '',
       'Статусы: OPEN → IN_PROGRESS → READY_FOR_REVIEW → VERIFIED. Не прошла повторную проверку — REOPENED. DEFERRED — осознанно отложена, причина в решении. VERIFIED ставит только тот, кто проверял, а не автор исправления.', '',
       'Сейчас: ' + ', '.join(f'{k} — {v}' for k, v in sorted(n.items())) + '.', '']
for p, name in (('P0', 'Блокирует запуск или портит данные'), ('P1', 'Потеря работы или сломана основная функция'), ('P2', 'Заметно мешает'), ('P3', 'Мелочь'), ('P4', 'Косметика')):
    l = [r for r in rows if r[1] == p]
    if not l: continue
    out += [f'## {p}. {name}', '']
    for i, _, st, plat, mod, what, how, want, fix in l:
        out += [f'### {i}. {what}', '', f'- **Статус:** {st}', f'- **Платформа, модуль:** {plat}; {mod}', f'- **Как повторить и что было:** {how}', f'- **Ожидалось:** {want}', f'- **Решение и доказательство:** {fix}', '']
(root / 'docs/ISSUES.md').write_text('\n'.join(out), encoding='utf-8', newline='\n')
print(dict(n))
