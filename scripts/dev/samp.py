import ctypes as C, ctypes.wintypes as W, subprocess, sys, time, collections
k=C.WinDLL('kernel32',use_last_error=True); ps=C.WinDLL('psapi')
k.OpenThread.restype=k.OpenProcess.restype=k.CreateToolhelp32Snapshot.restype=W.HANDLE
exe,data,route,delay=sys.argv[1:5]
t0=time.time(); p=subprocess.Popen([exe,'--data='+data,'--route='+route]); time.sleep(float(delay))
class TE(C.Structure): _fields_=[('s',W.DWORD),('u',W.DWORD),('tid',W.DWORD),('pid',W.DWORD),('a',W.LONG),('b',W.LONG),('f',W.DWORD)]
def threads():
    h=W.HANDLE(k.CreateToolhelp32Snapshot(4,0)); e=TE(); e.s=C.sizeof(e); r=[]; ok=k.Thread32First(h,C.byref(e))
    while ok:
        if e.pid==p.pid: r.append(e.tid)
        ok=k.Thread32Next(h,C.byref(e))
    k.CloseHandle(h); return r
H={t:W.HANDLE(k.OpenThread(0x5A,False,t)) for t in threads()}
def cpu(h):
    a=[C.c_ulonglong() for _ in range(4)]; k.GetThreadTimes(h,*[C.byref(x) for x in a]); return (a[2].value+a[3].value)/1e7
a={t:cpu(h) for t,h in H.items()}; n0=time.time(); time.sleep(5); dt=time.time()-n0
d=sorted(((cpu(H[t])-a[t],a[t],t) for t in H),reverse=True)[:5]
ph=W.HANDLE(k.OpenProcess(0x410,False,p.pid)); arr=(C.c_void_p*1024)(); nd=W.DWORD(); ps.EnumProcessModulesEx(ph,arr,C.sizeof(arr),C.byref(nd),3)
class MI(C.Structure): _fields_=[('b',C.c_void_p),('s',W.DWORD),('e',C.c_void_p)]
M=[]
for i in range(nd.value//8):
    mi=MI(); nm=C.create_unicode_buffer(260); ps.GetModuleInformation(ph,C.c_void_p(arr[i]),C.byref(mi),C.sizeof(mi)); ps.GetModuleBaseNameW(ph,C.c_void_p(arr[i]),nm,260); M.append((mi.b or 0,mi.s,nm.value))
def mod(x):
    for b,s,n in M:
        if b<=x<b+s: return n
    return 'jit/aot'
import struct,bisect
def exports(path):
    b=open(path,'rb').read(); pe=struct.unpack_from('<I',b,60)[0]; ns=struct.unpack_from('<H',b,pe+6)[0]; os_=struct.unpack_from('<H',b,pe+20)[0]
    ed=struct.unpack_from('<I',b,pe+24+112)[0]; sec=[struct.unpack_from('<IIII',b,pe+24+os_+40*i+8) for i in range(ns)]
    def o(r):
        for vs,va,rs,rp in sec:
            if va<=r<va+max(vs,rs): return r-va+rp
    e=o(ed); nf,nn,af,an,ao=struct.unpack_from('<IIIII',b,e+20); r=[]
    for i in range(nn):
        x=o(struct.unpack_from('<I',b,o(an)+4*i)[0]); q=struct.unpack_from('<H',b,o(ao)+2*i)[0]
        r.append((struct.unpack_from('<I',b,o(af)+4*q)[0],b[x:b.index(0,x)].decode()))
    return sorted(r)
X=exports(r'C:\Windows\System32\win32u.dll'); XK=[x[0] for x in X]
def mod(x):
    for b,s_,n in M:
        if b<=x<b+s_:
            if n=='win32u.dll': return X[bisect.bisect_right(XK,x-b)-1][1]
            return n
    return 'jit/aot'
buf=C.create_string_buffer(1232+16); off=(16-C.addressof(buf)%16)%16; ctx=C.addressof(buf)+off
print(f'{time.time()-t0:.0f}s after start, window {dt:.1f}s')
for u,tot,t in d:
    c=collections.Counter()
    if u>0.1:
        for _ in range(250):
            C.memset(ctx,0,1232); C.c_uint.from_address(ctx+0x30).value=0x100001
            if k.SuspendThread(H[t])!=0xffffffff:
                if k.GetThreadContext(H[t],C.c_void_p(ctx)): c[mod(C.c_ulonglong.from_address(ctx+0xF8).value)]+=1
                k.ResumeThread(H[t])
            time.sleep(0.012)
    nm=C.c_wchar_p(); C.WinDLL('kernel32').GetThreadDescription(H[t],C.byref(nm))
    print(f'tid {t} [{nm.value}] {u/dt*100:.0f}% total {tot:.0f}s', c.most_common(5))
p.kill()
