# hdd_test.py BLOOD.X direccion_hex [mhz] [ram]: carga el .X como Human68k y comprueba que arranca
import sys,random;from x68 import *
d=open(sys.argv[1],'rb').read();A=int(sys.argv[2],16);mhz=sys.argv[3] if len(sys.argv)>3 else '25Mhz'
assert d[:2]==b'HU';tx,da,bs,rl=struct.unpack('>4I',d[12:28]);assert tx==len(d)-64 and da==bs==rl==0,(tx,len(d))
if len(sys.argv)>4:
    i=X.__init__;o=Core.__init__
    def ini(s,so,sy,op={},log=False):op['px68k_ramsize']=sys.argv[4];o(s,so,sy,{k:v.encode() if isinstance(v,str) else v for k,v in op.items()},log)
    Core.__init__=ini
x=X(mhz.encode(),d='/ipl_dos');x.want=False
random.seed(A);x.wr(0x3000,random.randbytes(0x1FC000));x.wr(0x1fff08,b'\0\0');x.wr(A,d[64:])
x.wr(0x1ffffc,struct.pack('>I',A));x.wr(0x1ffff8,b'GOGO');msg=[];last=0
L=C.c_uint32.from_address(x.base+x.sy['lint_n']);t1=None
for f in range(3300):
    x.run()
    if x.rd(0x1ffff8,4)==b'IOCS':
        q=struct.unpack('>5I',x.rd(0x1fffd0,20))
        if q[0]&0xff==0x21:msg.append(bytes(x.rd(q[4],70)).split(b'\0')[0].decode('latin1').strip('\x1a\r\n '))
        x.wr(0x1fffd0,b'\0\0\0\0');x.wr(0x1ffff8,b'\0\0\0\0');last=f
    if x.w(0x1fff08)==0xff00:print(hex(A),'sale al DOS:',msg);sys.exit()
    s=x.w(0x109000)
    if t1 is None and f-last>60 and x.w(0x109002)==0 and 0<s<20:t1=f-last;C.c_uint32.from_address(x.base+x.sy['lint_on']).value=1;L.value=0
    if t1:
        x.wr(x.syms['keymap']+0x1c,b'\0\xff' if f%60<6 and x.w(0x109002)!=9 else b'\0\0')
        if x.w(0x109002)==9 and x.w(0x1090d0)>=4:break
print(hex(A),mhz,msg,'primer paso %.1f s'%((t1 or -60)/60),'estado',x.w(0x109002),x.w(0x1090d0),'accesos malos',len([1 for i in range(min(L.value,500)) if struct.unpack('<I',x.mem('lint_tab',4,12*i+4))[0]!=0x138]))
x.wr(x.syms['keymap']+0x1c,b'\0\0')
for _ in range(200):x.run()
x.want=True;x.run();x.shot(SH+'/hdd_%x.png'%A,1)
