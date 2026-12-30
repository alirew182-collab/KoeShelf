"""Собирает lib/features/extensions/proven_data.dart из живых обходов.
python -X utf8 scripts/dev/proven.py windows=a.jsonl,повтор.jsonl android=b.txt,повтор.txt
Поздний файл поправляет ранний. С --add результаты дополняют то, что уже записано. Без входа и проверок: список, главы, страница и картинка пришли."""
import json, pathlib, re, sys
PRE = 'eu.kanade.tachiyomi.extension.'
REFUSE = {'check', 'webview', 'http403', 'http503', 'login'}
out = ['// Создан scripts/dev/proven.py из живых обходов, руками не править.', '']
opened = {}
args = sys.argv[1:]
had = {}
if '--add' in args:
    args.remove('--add')
    for var, text in re.findall(r"const (\w+) =(.*?);", pathlib.Path('lib/features/extensions/proven_data.dart').read_text('utf-8'), re.S):
        had[var] = set(' '.join(re.findall(r"'([^']*)'", text)).split())
for a in args:
    # windowsaccess=c.jsonl — тот же обход через «Доступ»; ставить после windows=.
    name, files = a.split('=')
    res = {}
    for f in files.split(','):
        for l in open(f, encoding='utf-8', errors='replace'):
            i = l.find('{')
            try:
                r = json.loads(l[i:])
            except Exception:
                continue
            # Раньше сайты 18+ только устанавливались: такая строка ничего не говорит о чтении.
            if 'pkg' not in r or r.get('adult') and 'step' not in r and 'image' not in r:
                continue
            k = r['pkg'].replace(PRE, '')
            # Открылся хоть раз — работает; причина отказа — последняя.
            if res.get(k) != 'ok':
                res[k] = 'ok' if r.get('ok') else str(r.get('error', '')).split(':')[0]
    if name.endswith('access'):
        base = name.removesuffix('access')
        res = {k: v for k, v in res.items() if k not in opened[base]}
        lists = ((base + 'Access', lambda v: v == 'ok'),)
    else:
        opened[name] = {k for k, v in res.items() if v == 'ok'} | {k for k in had.get(name + 'Open', ()) if k not in res}
        lists = ((name + 'Open', lambda v: v == 'ok'), (name + 'Refuse', lambda v: v in REFUSE))
    for var, want in lists:
        ks = sorted({k for k, v in res.items() if want(v)} | {k for k in had.get(var, ()) if k not in res})
        lines, cur = [], ''
        for k in ks:
            if len(cur) + len(k) > 100:
                lines.append(cur); cur = ''
            cur += k + ' '
        lines.append(cur)
        out.append(f'const {var} =\n' + '\n'.join(f"    '{x}'" for x in lines) + ';\n')
        print(var, len(ks))
# Платформу, которую сейчас не проверяли, переносим как есть.
if had:
    old = pathlib.Path('lib/features/extensions/proven_data.dart').read_text('utf-8')
    for m in re.finditer(r"const (\w+) =\n.*?;\n", old, re.S):
        if not any(x.startswith(f'const {m[1]} =') for x in out):
            out.append(m[0])
pathlib.Path('lib/features/extensions/proven_data.dart').write_text('\n'.join(out), 'utf-8', newline='\n')
