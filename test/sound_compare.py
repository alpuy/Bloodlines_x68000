# correlacion de notas con la Mega Drive
import wave,sys;from x68 import *
import numpy as np
def rec(kind):
    if kind=='x':
        x=X(b'25Mhz');x.boot();km=x.syms['keymap'];g=lambda a:x.w(0x100000+a);k=lambda on:x.wr(km+0x1c,b'\0\xff' if on else b'\0\0');z=lambda:x.rd(0x121a00,1)[0]
    else:
        x=Core(GX,B);x.load(B+'/game.bin');g=lambda a:struct.unpack('<H',x.mem('work_ram',2,a))[0]
        def k(on):x.keys={START} if on else set()
        z=lambda:x.mem('zram',1,0x1a00)[0]
    x.want=False;x.keep=True;p=0;seg={};cur=None
    for f in range(4000):
        k(f>300 and f%60<6 and not(g(0x9002)==9 and g(0x90d0)>=4));x.run()
        v=z()
        if v!=cur:
            cur=v
            if v>=0xbd and v not in seg:seg[v]=sum(map(len,x.audio))//4
        if 0xc3 in seg and f>0 and sum(map(len,x.audio))//4-seg[0xc3]>44100*14:break
    a=np.frombuffer(b''.join(x.audio),'<i2').reshape(-1,2).astype(float).mean(1)
    return a,seg
def spec(a):
    n=4096;h=1024;w=np.hanning(n);F=np.abs(np.fft.rfft(np.stack([a[i:i+n]*w for i in range(0,len(a)-n,h)]),axis=1))
    fr=np.fft.rfftfreq(n,1/44100);b=np.round(12*np.log2(np.maximum(fr,1)/440)+69).astype(int)
    M=np.stack([F[:,b==m].sum(1) if (b==m).any() else np.zeros(len(F)) for m in range(45,108)],1)
    M=np.log1p(M);return M-M.mean(0)
if __name__=='__main__':
    import concurrent.futures as cf
    with cf.ProcessPoolExecutor(2) as ex:(mx,sx),(md,sd)=ex.map(rec,'xm')
    print('segmentos X',{hex(k):round(v/44100,1) for k,v in sx.items()},'MD',{hex(k):round(v/44100,1) for k,v in sd.items()})
    np.savez(SH+'/snd.npz',mx=mx,md=md)
    for c in sorted(set(sx)&set(sd)):
        A=spec(mx[sx[c]:sx[c]+44100*12]);B=spec(md[sd[c]:sd[c]+44100*12]);best=(-1,0)
        for lag in range(-30,31):
            a=A[max(0,lag):];b=B[max(0,-lag):];n=min(len(a),len(b))
            if n>60:best=max(best,(np.corrcoef(a[:n].ravel(),b[:n].ravel())[0,1],lag))
        ctl=max(np.corrcoef(A[:len(A)-60].ravel(),np.roll(B,-s,0)[:len(A)-60].ravel())[0,1] for s in(97,151,203)) if len(A)==len(B) else None
        print(hex(c),'corr %.3f lag %d control desfasado'%best,ctl,'rms',mx[sx[c]:sx[c]+44100*10].std(),md[sd[c]:sd[c]+44100*10].std())
        for sh in(-2,-1,1,2):
            a=A[max(0,best[1]):];b=np.roll(B,sh,1)[max(0,-best[1]):];n=min(len(a),len(b));print('   semitono',sh,'%.3f'%np.corrcoef(a[:n].ravel(),b[:n].ravel())[0,1])
