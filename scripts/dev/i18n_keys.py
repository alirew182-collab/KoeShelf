"""Собирает русские строки из tr() и plural() и показывает, чего нет в assets/i18n/en.json."""
import json, re, sys, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
keys = {}
lit = r"'((?:[^'\\]|\\.)*)'"
dq = r'"((?:[^"\\]|\\.)*)"'
un = lambda s: s.replace("\\'", "'").replace('\\n', '\n').replace('\\$', '$').replace('\\"', '"')
for f in sorted((root / 'lib').rglob('*.dart')):
    s = f.read_text('utf-8')
    for m in re.finditer(r"\btrn?\(\s*(?:%s|%s)" % (lit, dq), s): keys.setdefault(un(m[1] if m[1] is not None else m[2]), f.name)
    for m in re.finditer(r"\bplural\([^']*?%s,\s*%s,\s*%s" % (lit, lit, lit), s): keys.setdefault('|'.join(map(un, m.groups())), f.name)
extra = root / 'assets/i18n/extra_keys.txt'
have = json.loads((root / 'assets/i18n/en.json').read_text('utf-8')) if (root / 'assets/i18n/en.json').exists() else {}
miss = [k for k in keys if k not in have and re.search('[а-яё]', k, re.I)]
if '--check' in sys.argv: print(len(keys), 'строк, без перевода', len(miss)); sys.exit(bool(miss))
for i, k in enumerate(miss): print(i, k.replace('\n', '\\n'))
