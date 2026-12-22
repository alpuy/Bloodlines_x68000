# load_test.py zonas...: cuadros desde que se pide la zona hasta imagen visible, y pasos logicos entonces y 60 cuadros despues
import sys;sys.path.insert(0,'test');import os
AR=list(map(int,sys.argv[1:]));os.environ['MHZ']='10Mhz';src=open('test/compare.py').read();sys.argv=['x','0','0','1'];exec(src.split("for ar in range(lo")[0])
for ar in AR:
    x.l.retro_unserialize(xb,m);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];a0=v=None;z=0
    for f in range(3000):
        if x.w(0x109002)!=9:x.wr(0x10fb2a,struct.pack('>H',ar))
        if x.w(0x109002)==9 and a0 is None:a0=f;s0=x.w(0x109000)
        key(0x1d,x.w(0x109002)!=9 and f%60<6);x.want=a0 is not None;x.run()
        if a0 is not None and f>a0+20 and v is None and x.w(0x1090d0)>=3 and (x.frame[60:200].max(axis=2)>30).mean()>.12:v=f;s1=x.w(0x109000)
        if v and f==v+60:print(ar,'visible a los',v-a0,'cuadros; pasos hasta ahi',s1-s0,'y en los 60 siguientes',x.w(0x109000)-s1,flush=True);break
