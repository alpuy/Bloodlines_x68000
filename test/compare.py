# MHZ=10Mhz compare.py desde hasta paso [cuadros]: imagen lado a lado con la Mega Drive
import sys,os,struct;from x68 import *
from PIL import Image,ImageDraw
import numpy as np
lo,hi,st=map(int,sys.argv[1:4]);T=int(sys.argv[4]) if len(sys.argv)>4 else 150
c=Core(GX,B);c.load(B+'/game.bin')
rw=lambda a:struct.unpack('<H',c.mem('work_ram',2,a&0xffff))[0]
n=c.l.retro_serialize_size();buf=C.create_string_buffer(n)
for f in range(790):
    c.keys={START} if f>300 and f%60<4 else set();c.want=False;c.run()
c.l.retro_serialize(buf,n)
x=X(os.environ['MHZ'].encode());x.boot();km=x.syms['keymap']
def key(k,on): x.wr(km+(k&~1),bytes([255 if on and not k&1 else 0,255 if on and k&1 else 0]))
L=C.c_uint32.from_address(x.base+x.sy['lint_n']);C.c_uint32.from_address(x.base+x.sy['lint_on']).value=1
LT=(C.c_uint32*1536).from_address(x.base+x.sy['lint_tab'])
for f in range(3000):
    key(0x1d,f%60<6 and f>300);x.want=False;x.run()
    if x.w(0x109002)==4 and x.w(0x109004)>=2:break
m=x.l.retro_serialize_size();xb=C.create_string_buffer(m);ok=x.l.retro_serialize(xb,m)
for ar in range(lo,hi,st):
    c.l.retro_unserialize(buf,n);t0=None;ga=None
    for f in range(1500):
        if rw(0x9002)!=9:c.poke('work_ram',struct.pack('<H',ar),0xfb2a)
        pl=rw(0x9002)==9 and rw(0x90d0)>=4
        if pl and t0 is None:t0=f
        c.keys={START} if t0 is None and f%60<4 else set()
        c.want=t0 is not None and f==t0+T;c.run()
        if c.want:ga=Image.fromarray(c.frame).copy();break
    x.l.retro_unserialize(xb,m);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];l0=None;gb=None;fr0=0;L.value=0
    for f in range(3000):
        if x.w(0x109002)!=9:x.wr(0x10fb2a,struct.pack('>H',ar))
        pl=x.w(0x109002)==9 and x.w(0x1090d0)>=4
        if pl and l0 is None:l0=x.w(0x109000);f0=f
        key(0x1d,l0 is None and f%60<6)
        x.want=l0 is not None and (x.w(0x109000)-l0)&0xffff>=T;x.run()
        if x.want:gb=Image.fromarray(x.frame).copy();break
    W=Image.new('RGB',(640,224))
    if ga:W.paste(ga.resize((320,224)),(0,0))
    if gb:W.paste(gb.resize((320,224)),(320,0))
    d=np.abs(np.asarray(W,dtype=int)[:,:320]-np.asarray(W,dtype=int)[:,320:]).max(2)
    ImageDraw.Draw(W).text((2,100),str(ar),fill=(255,255,0));W.save(SH+'/c'+os.environ['MHZ'][:2]+'_%02d.png'%ar)
    print(ar,'md',ga is not None,'x68',gb is not None,'dif>40: %.1f%%'%(100*(d>40).mean()),'fps %.0f'%(60*T/max(1,f-f0) if l0 else 0),'lint',len([1 for i in range(min(L.value,500)) if not(LT[3*i+1]==0x138 and LT[3*i]>=0x130000)]),[(hex(LT[3*i]),hex(LT[3*i+1]),LT[3*i+2]) for i in range(min(L.value,500)) if not(LT[3*i+1]==0x138 and LT[3*i]>=0x130000)][:3],flush=True)
