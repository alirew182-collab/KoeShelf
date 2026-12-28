"""Тестовый сайт и репозиторий расширений на 127.0.0.1:45680. Запуск: test_site.py <папка repo>."""
import json, os, struct, sys, zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

REPO, LOG = sys.argv[1], []

def png(n, w=300, h=420):
    c = bytes((40 + n * 37 % 200, 60 + n * 71 % 180, 90 + n * 13 % 150))
    raw = b''.join(b'\0' + (c if y // 20 % 2 else b'\xff\xff\xff') * w for y in range(h))
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    return b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b'')

M = [{'id': i, 'title': f'Тест манга {i}', 'about': f'Тест описание {i}'} for i in range(1, 46)]

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, b, t='application/json', code=200):
        b = b if isinstance(b, bytes) else json.dumps(b, ensure_ascii=False).encode()
        self.send_response(code); self.send_header('content-type', t); self.send_header('content-length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        u = urlparse(self.path); q = {k: v[0] for k, v in parse_qs(u.query).items()}; p = u.path.strip('/').split('/')
        LOG.append(self.path)
        if p[0] == 'log': return self.out(LOG)
        if p[0] == 'down': return self.out({}, code=503)
        if p[0] == 'repo':
            f = os.path.join(REPO, *p[1:])
            return self.out(open(f, 'rb').read(), 'application/octet-stream') if '..' not in p and os.path.isfile(f) else self.out({}, code=404)
        if p[0] == 'list':
            l = [m for m in M if q.get('q', '').lower() in m['title'].lower()]
            if q.get('done'): l = l[:3]
            n = int(q.get('page', 1)); return self.out({'items': l[n * 20 - 20:n * 20], 'next': len(l) > n * 20})
        if p[0] in ('cover', 'img'): return self.out(png(sum(map(int, ''.join(c if c.isdigit() else ' ' for c in self.path).split()))), 'image/png')
        if p[0] == 'manga':
            m = dict(M[int(p[1]) - 1]); extra = int(os.environ.get('CHAPTERS', 14))
            m['chapters'] = [{'url': f'/chapter/{p[1]}/{n}', 'name': f'Глава {n}', 'n': n} for n in range(extra, 0, -1)]; return self.out(m)
        if p[0] == 'chapter': return self.out({'pages': [f'/img/{p[1]}/{p[2]}/{i}.png' for i in range(1, 6)]})
        self.out({}, code=404)

ThreadingHTTPServer(('127.0.0.1', 45680), H).serve_forever()
