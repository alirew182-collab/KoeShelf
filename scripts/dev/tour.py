# tour.py exe data prefix route... : снимок каждого раздела, общий лист по 4
import subprocess,sys,os,re
from PIL import Image
exe,data,pre,*routes=sys.argv[1:]; life=os.path.join(os.path.dirname(__file__),'life.py'); shots=[]
for i,r in enumerate(routes):
    o=subprocess.run([sys.executable,life,exe,data,r,os.environ.get('SEC','6'),f'{pre}{i}_'],capture_output=True,text=True,errors='replace').stdout
    bad=[l for l in o.split('\n') if re.search('EXITED|STUCK|xception|rror|overflow',l)]
    print(r,re.findall(r'closed.*',o),bad[:4]); shots.append(f'{pre}{i}_b.png')
for k in range(0,len(shots),4):
    im=[Image.open(s) for s in shots[k:k+4] if os.path.exists(s)]
    if not im: continue
    w,h=im[0].size; w2,h2=w*3//4,h*3//4; sh=Image.new('RGB',(w2*2,h2*((len(im)+1)//2)))
    for j,x in enumerate(im): sh.paste(x.resize((w2,h2)),((j%2)*w2,(j//2)*h2))
    sh.save(f'{pre}sheet{k//4}.png')
