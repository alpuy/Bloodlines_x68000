# [WALK=1] bench.py 10Mhz N zonas...: velocidad y N rutinas mas caras por zona
# bench.py MHZ prof? areas...
import sys,bisect,re,collections;from x68 import *
mhz,verb=sys.argv[1],int(sys.argv[2]);AR=list(map(int,sys.argv[3:]))
src=open(T+'/compare.py').read();sys.argv=['x','0','0','1'];os.environ['MHZ']=mhz
exec(src.split("for ar in range(lo")[0])
P=np.ctypeslib.as_array((C.c_uint32*(1<<20)).from_address(x.base+x.sy['prof_tab']))
FL=C.c_uint32.from_address(x.base+x.sy['prof_flag']);FL.value=x.syms['idlelock'];PI=C.c_uint32.from_address(x.base+x.sy['prof_idle'])
sy=sorted((v,k) for k,v in x.syms.items() if 0x130000<=v<0x140000 and not re.match(r'^\.L|^L_|^Z\d',k));va=[v for v,k in sy]
N=240
WALK=os.environ.get('WALK')
for ar in AR:
    c.l.retro_unserialize(buf,n);t0=None;c.want=False
    for f in range(1500):
        if rw(0x9002)!=9:c.poke('work_ram',struct.pack('<H',ar),0xfb2a)
        pl=rw(0x9002)==9 and rw(0x90d0)>=4
        if pl and t0 is None:t0=f;l0=rw(0x9000)
        c.keys={START} if t0 is None and f%60<4 else ({RIGHT} if t0 is not None and 'RIGHT' in globals() else set());c.run()
        if t0 is not None and f-t0==N:break
    mf=60*((rw(0x9000)-l0)&0xffff)/N
    x.l.retro_unserialize(xb,m);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];l0=None;L.value=0;x.want=False;mn=99;qm=[];q=None
    for f in range(3000):
        if x.w(0x109002)!=9:x.wr(0x10fb2a,struct.pack('>H',ar))
        pl=x.w(0x109002)==9 and x.w(0x1090d0)>=4
        if pl and l0 is None:l0=q=x.w(0x109000);f0=f;P[:]=0;PI.value=0;fr=x.w("frame")
        key(0x1d,l0 is None and f%60<6)
        if l0 is not None and WALK:key(0x3d,(f//40)%4!=3);key(0x2c,f%50<8);key(0x2b,f%23<5)
        x.run()
        if l0 is not None:qm.append((x.l_('tqp')-x.syms['tileq'])//2)
        if l0 is not None and f>f0 and (f-f0)%30==0:v=x.w(0x109000);mn=min(mn,2*((v-q)&0xffff));q=v
        if l0 is not None and f-f0==N:break
    t=P.sum();r=collections.Counter();I=int(P[0x380//2:0x47c//2].sum())+PI.value;LG=max(1,(x.w(0x109000)-l0)&0xffff);t+=PI.value
    for i in np.nonzero(P)[0]:
        a=int(i)*2;r[sy[bisect.bisect_right(va,a)-1][1] if 0x130000<=a<0x140000 else 'juego']+=int(P[i])
    r['juego']-=I-PI.value
    print(ar,'MD %.0f'%mf,'X68 %.0f min %d dib %.0f'%(60*((x.w(0x109000)-l0)&0xffff)/N,mn,60*((x.w('frame')-fr)&0xffff)/N),'cola med %d vacia %d%%'%(np.mean(qm),100*np.mean(np.array(qm)==0)),'libre %d%%'%(100*I/t),'critico %dk'%((t-I)/LG/1000),' '.join('%s %.1f'%(k,v/LG/1000) for k,v in r.most_common(verb)),'lint',len([1 for i in range(min(L.value,500)) if LT[3*i+1]!=0x138]),flush=True)
