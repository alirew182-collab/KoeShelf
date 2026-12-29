"""Собирает lib/features/extensions/proven_data.dart из живых обходов.
python -X utf8 scripts/dev/proven.py windows=a.jsonl,повтор.jsonl android=b.txt,повтор.txt
Поздний файл поправляет ранний. Без входа и проверок: список, главы, страница и картинка пришли."""
import json, pathlib, sys
PRE = 'eu.kanade.tachiyomi.extension.'
REFUSE = {'check', 'webview', 'http403', 'http503', 'login'}
out = ['// Создан scripts/dev/proven.py из живых обходов, руками не править.', '']
opened = {}
for a in sys.argv[1:]:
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
            if 'pkg' not in r or r.get('adult'):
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
        opened[name] = {k for k, v in res.items() if v == 'ok'}
        lists = ((name + 'Open', lambda v: v == 'ok'), (name + 'Refuse', lambda v: v in REFUSE))
    for var, want in lists:
        ks = sorted(k for k, v in res.items() if want(v))
        lines, cur = [], ''
        for k in ks:
            if len(cur) + len(k) > 100:
                lines.append(cur); cur = ''
            cur += k + ' '
        lines.append(cur)
        out.append(f'const {var} =\n' + '\n'.join(f"    '{x}'" for x in lines) + ';\n')
        print(var, len(ks))
pathlib.Path('lib/features/extensions/proven_data.dart').write_text('\n'.join(out), 'utf-8', newline='\n')
