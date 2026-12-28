# нажимает в окне приложения, не трогая мышь человека: координаты со снимка 1600x1000
import ctypes as C,sys,time
from ctypes import wintypes as T
u=C.windll.user32; u.SetProcessDpiAwarenessContext(C.c_void_p(-4))
wait,x,y=float(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]); time.sleep(wait)
top=u.FindWindowW(None,'KoeShelf'); kids=[]
P=C.WINFUNCTYPE(C.c_bool,T.HWND,T.LPARAM)
def f(h,_):
    b=C.create_unicode_buffer(99); u.GetClassNameW(h,b,99)
    if b.value=='FLUTTERVIEW': kids.append(h)
    return True
u.EnumChildWindows(top,P(f),0)
r=T.RECT(); u.GetWindowRect(top,C.byref(r)); p=T.POINT(r.left+x,r.top+y); h=kids[0]; u.ScreenToClient(h,C.byref(p))
l=(p.y<<16)|(p.x&0xffff)
for m,w in ((0x200,0),(0x201,1),(0x202,0)): u.PostMessageW(h,m,w,l); time.sleep(.08)
print('нажато',p.x,p.y,r.right-r.left)
