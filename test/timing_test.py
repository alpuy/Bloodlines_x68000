# timing_test.py: las 4 temporizaciones (F1-F4) dan la misma imagen; registros del CRTC y cuadros por segundo
import sys;from x68 import *
os.environ['MHZ']='25Mhz';sys.argv=['x','0','0','1'];exec(open(T+'/compare.py').read().split("for ar in range(lo")[0])
x.l.retro_unserialize(xb,m);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];x.want=False;ref=None
for f in range(2500):
    if x.w(0x109002)==9 and x.w(0x1090d0)>=4:break
    key(0x1d,f%60<6);x.run()
key(0x1d,False)
for _ in range(120):x.run()
sz=x.l.retro_serialize_size();sb=C.create_string_buffer(sz);x.l.retro_serialize(sb,sz)
for k in range(4):
    x.l.retro_unserialize(sb,sz);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];x.want=False
    key(0x63+k,True)
    for _ in range(6):x.run()
    key(0x63+k,False);s0=x.w(0x109000)
    for _ in range(60):x.run()
    x.want=True;x.run();fr=x.frame.copy();cr=x.mem('CRTC_Regs',10);r=[cr[2*i]<<8|cr[2*i+1] for i in range(5)]
    if ref is None:ref=fr
    print('F%d'%(k+1),'sel',x.w('timsel'),'R00-R04',r,'pasos/60',x.w(0x109000)-s0,'imagen',fr.shape,'dif con F1 %.2f%%'%(100*(abs(fr.astype(int)-ref.astype(int)).max(axis=2)>40).mean()) if fr.shape==ref.shape else 'otro tamano',flush=True)
    x.shot(SH+'/tim%d.png'%(k+1),1)
