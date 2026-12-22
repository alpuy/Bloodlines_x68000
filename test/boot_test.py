# boot_test.py game.xdf: arranque desde disquete y teclas reales
import sys;from x68 import *
from PIL import Image
img=open(sys.argv[1],'rb').read();x=X(b'25Mhz',d='/ipl_iocs');x.want=False
x.wr(0x2000,img[:1024]);x.wr(0x1ffffc,struct.pack('>I',0x2000));x.wr(0x1ffff8,b'GOGO')
n=0;f=0;last=0
while f<5200 and not(x.w(0x109002)==9 and f-last>300):
    x.run();f+=1
    if x.rd(0x1ffff8,4)==b'IOCS':
        d=struct.unpack('>5I',x.rd(0x1fffd0,20));r=0
        if d[0]&0xff==0x46:
            cy,hd,se=d[2]>>16&0xff,d[2]>>8&0xff,d[2]&0xff
            assert d[2]>>24==3 and d[1]==0x9070 and 1<=se<=8 and se-1+d[3]//1024<=8,[hex(q) for q in d]
            o=((cy*2+hd)*8+se-1)*1024;x.wr(d[4],img[o:o+d[3]]);n+=1
        elif d[0]&0xff==0x21:
            print('PRINT',bytes(x.rd(d[4],60)).split(b'\0')[0])
        elif d[0]==0xffffff8e:r=0x90
        x.wr(0x1fffd0,struct.pack('>I',r));x.wr(0x1ffff8,b'\0\0\0\0');last=f
    x.kb=set()
    if f==1500 or 40<f%100<60 and f<1400:x.kb={122}            # tecla durante la carga
    if f-last>50 and f%60<6 and x.w(0x109002)!=9:x.kb={13}
    if f-last>2500:break
km=x.syms['keymap']
def hold(k,n):
    x.kb=set(k)
    for _ in range(n):x.run()
print('lecturas',n,'cuadros',f,'estado',x.w(0x109002),x.w(0x1090d0))
if x.w(0x109002)==9:
    hold([],400)
    for nm,k in(('derecha',275),('izquierda',276),('abajo',274),('arriba',273),('X',120),('C',99),('Z',122),('Espacio',32),('Return',13),('ESC',27)):
        hold([k],8);v=x.rd(0x109060,1)[0];hold([],8);print(nm,'mando juego %02x -> suelta %02x'%(v,x.rd(0x109060,1)[0]))
    hold([27],8);print([ (hold([],15),'%02x'%x.rd(0x109060,1)[0],x.w(0x109000))[1:] for _ in range(6)])
