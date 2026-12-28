# life.py exe data route seconds shot : нагрузка по 3 с, снимок, закрытие, время выхода
import ctypes as C, ctypes.wintypes as W, subprocess, sys, time, os
u=C.WinDLL('user32'); g=C.WinDLL('gdi32'); k=C.WinDLL('kernel32'); u.SetProcessDPIAware()
for f in (u.GetWindowDC,g.CreateCompatibleDC,g.CreateCompatibleBitmap,g.SelectObject): f.restype=C.c_void_p
exe,data,route,sec,shot=sys.argv[1:6]
err=open(os.path.join(os.path.dirname(sys.argv[0]),'koe.log'),'wb')
p=subprocess.Popen([exe,'--data='+data,'--route='+route]+sys.argv[6:],stdout=err,stderr=err); t0=time.time(); T=lambda:time.time()-t0
def cpu():
    a=[C.c_ulonglong() for _ in range(4)]; k.GetProcessTimes(W.HANDLE(int(p._handle)),*[C.byref(x) for x in a]); return (a[2].value+a[3].value)/1e7
def win():
    L=[]
    @C.WINFUNCTYPE(W.BOOL,W.HWND,W.LPARAM)
    def cb(h,_):
        d=W.DWORD(); u.GetWindowThreadProcessId(h,C.byref(d)); c=C.create_unicode_buffer(80); u.GetClassNameW(h,c,80)
        if d.value==p.pid and c.value=='FLUTTER_RUNNER_WIN32_WINDOW': L.append(h)
        return True
    u.EnumWindows(cb,0); return L[0] if L else None
def snap(path):
    import zlib,struct
    h=win()
    if not h: print('no window'); return
    r=W.RECT(); u.GetWindowRect(h,C.byref(r)); w,hh=r.right-r.left,r.bottom-r.top
    d=u.GetWindowDC(h); m=g.CreateCompatibleDC(C.c_void_p(d)); b=g.CreateCompatibleBitmap(C.c_void_p(d),w,hh); g.SelectObject(C.c_void_p(m),C.c_void_p(b))
    # Первый снимок окна за краем экрана выходит белым: он только будит отрисовку.
    u.PrintWindow(h,C.c_void_p(m),2); time.sleep(.5); u.PrintWindow(h,C.c_void_p(m),2)
    bi=struct.pack('<IiiHHIIiiII',40,w,-hh,1,32,0,0,0,0,0,0); buf=C.create_string_buffer(w*hh*4)
    g.GetDIBits(C.c_void_p(m),C.c_void_p(b),0,hh,buf,C.create_string_buffer(bi),0)
    raw=bytearray(w*hh*3); s=buf.raw; raw[0::3]=s[2::4]; raw[1::3]=s[1::4]; raw[2::3]=s[0::4]
    rows=b''.join(b'\0'+bytes(raw[y*w*3:(y+1)*w*3]) for y in range(hh))
    ch=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',w,hh,8,2,0,0,0))+ch(b'IDAT',zlib.compress(rows,3))+ch(b'IEND',b''))
    print(f'{T():.0f}s shot visible={bool(u.IsWindowVisible(h))} {w}x{hh}')
# HIDE: окно за краем экрана, чтобы не мешать человеку
for _ in range(0 if os.environ.get('SHOW') else 40):
    time.sleep(.1)
    if win(): u.SetWindowPos(win(),0,-5000,100,0,0,0x15)
c=cpu(); t=T(); out=[]
while T()<float(sec):
    time.sleep(3)
    if p.poll() is not None: print(f'EXITED {p.returncode:#x} at {T():.0f}s'); break
    n=cpu(); m=T(); out.append(f'{m:.0f}s:{(n-c)/(m-t)*100:.0f}%'); c,t=n,m
print('cpu',' '.join(out))
if p.poll() is None:
    shot!='-' and (snap(shot+'a.png'),time.sleep(3),snap(shot+'b.png'))
    x=T(); u.PostMessageW(win(),0x10,0,0)
    try: p.wait(12); print(f'closed in {T()-x:.1f}s code {p.returncode:#x}')
    except subprocess.TimeoutExpired: print(f'STUCK ON CLOSE, cpu since {cpu()-c:.0f}s, window {win() and bool(u.IsWindowVisible(win()))}'); p.kill()
err.close(); print(open(err.name,encoding='utf-8',errors='replace').read()[-1500:])
