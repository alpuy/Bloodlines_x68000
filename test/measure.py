# measure.py desde hasta: uso del VDP por zona en la Mega Drive
import sys,os,struct;from lr import *
from x68 import B,SH,GX
lo,hi=int(sys.argv[1]),int(sys.argv[2])
def pw(c,a,v): c.poke('work_ram',struct.pack('<H',v),a&0xffff)
def rw(c,a): return struct.unpack('<H',c.mem('work_ram',2,a&0xffff))[0]
c=Core(GX,B);c.load(B+'/game.bin')
n=c.l.retro_serialize_size();buf=C.create_string_buffer(n)
for f in range(790):
    c.keys={START} if f>300 and f%60<4 else set();c.want=False;c.run()
c.l.retro_serialize(buf,n)
for ar in range(lo,hi):
    c.l.retro_unserialize(buf,n);res=[]
    for f in range(1000):
        if rw(c,0x9002)!=9 : pw(c,0xfb2a,ar)
        c.keys={START} if f<300 and f%60<4 else {RIGHT} if f>500 else set()
        c.want=f==999;c.run()
        if f in(450,700,999):
            r=c.mem('reg',24);w=struct.unpack('<32768H',c.mem('vram',65536));vs=struct.unpack('<40H',c.mem('vsram',80))
            line=r[11]&3;hb=(r[13]&63)<<9
            out=[]
            for p,base in((0,(r[2]&0x38)<<9),(1,(r[4]&7)<<12)):
                H=[w[hb+(y*2 if line==3 else (y//8*16 if line==2 else 0))+p]&1023 for y in range(224)]
                runs=1+sum(H[i]!=H[i-1] for i in range(1,224))
                V=len({vs[i*2+p] for i in range(20)}) if r[11]&4 else 1
                hs=set();cnt=0;lo_=0
                for sy in range(0,224,8):
                    for sx in range(0,320,8):
                        x=(sx-H[sy])&511;y=(sy+vs[p])&511;e=w[base+(y>>3)*64+(x>>3)]
                        if e>>15: hs.add(e&0x7ff);cnt+=1
                        else: lo_+=1
                out.append('%s hi=%d uniq=%d runs=%d V=%d'%('AB'[p],cnt,len(hs),runs,V))
            sa=(r[5]&0x7f)<<8;i=0;ns=[0,0];pt=0;t=0
            while t<80:
                e=w[sa+i*4:sa+i*4+4];wd=(e[1]>>10&3)+1;hh=(e[1]>>8&3)+1
                ns[e[2]>>15]+=1;pt+=((wd+1)//2)*((hh+1)//2) if 0<(e[0]&1023)<352 else 0;t+=1;i=e[1]&127
                if not i:break
            wp={(w[0x5800+y*64+x]>>13) for y in range(4) for x in range(40)}
            res.append('%s | %s | spr %s pt=%d | hint %d/%d m4=%02x wv=%02x winpal %s'%(out[0],out[1],ns,pt,r[0]>>4&1,r[10],r[12],r[18],wp))
    print('AREA',ar,'9122=',rw(c,0x9122),'st',rw(c,0x9002));print('\n'.join('  '+x for x in dict.fromkeys(res)));c.shot(SH+'/ar%02d.png'%ar,1)
