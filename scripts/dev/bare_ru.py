"""Русские строки в коде, которые не проходят через tr(): кандидаты в непереведённые подписи."""
import re, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
lit = re.compile(r"'(?:[^'\\\n]|\\.)*'|\"(?:[^\"\\\n]|\\.)*\"")
for f in sorted((root / 'lib').rglob('*.dart')):
    if f.name.endswith('.g.dart'): continue
    t = f.read_text('utf-8')
    code = re.sub(r"^\s*//.*$", '', t, flags=re.M)
    for m in lit.finditer(code):
        s = m[0]
        if not re.search('[а-яё]', s, re.I): continue
        before = code[max(0, m.start() - 160):m.start()]
        if re.search(r"\btrn?\(\s*$", before) or re.search(r"\bplural\([^;]*$", before): continue
        line = code[code.rfind('\n', 0, m.start()) + 1:m.start()]
        if re.search(r"debugPrint|RegExp|print\(", line): continue
        print(f"{f.relative_to(root).as_posix()}:{code[:m.start()].count(chr(10)) + 1}: {s[:110]}")
