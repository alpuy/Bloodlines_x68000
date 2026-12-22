import sys,struct;from lr import *
import os
T=os.path.dirname(os.path.abspath(__file__));B=os.environ.get('BUILD') or os.path.join(T,'..','build')
EMU=os.environ.get('EMU') or os.path.join(T,'..','emu');SH=os.path.join(B,'shots');os.makedirs(SH,exist_ok=True)
PX=EMU+'/px68k-libretro/px68k_libretro.so';GX=EMU+'/Genesis-Plus-GX/genesis_plus_gx_libretro.so'
def sw(b):
    a=bytearray(b);a[0::2],a[1::2]=a[1::2],a[0::2];return bytes(a)
class X(Core):
    def __init__(s,mhz=b'10Mhz',**k):
        super().__init__(PX,B+k.get('d','/ipl'),{'px68k_cpuspeed':mhz,'px68k_ramsize':b'2MB'})
        s.l.retro_load_game(None)
        s.run();s.mp=struct.unpack('<Q',s.mem('MEM',8))[0]
        s.syms={}
        for l in subprocess.run(['m68k-linux-gnu-nm',B+'/port.elf'],capture_output=True,text=True).stdout.splitlines():
            p=l.split()
            if len(p)==3:s.syms[p[2]]=int(p[0],16)
    def rd(s,a,n): 
        e=a&~1;b=sw(C.string_at(s.mp+e,(n+(a-e)+1)&~1));return b[a-e:a-e+n]
    def wr(s,a,b): C.memmove(s.mp+a,sw(b),len(b))
    def w(s,a): return struct.unpack('>H',s.rd(a if isinstance(a,int) else s.syms[a],2))[0]
    def l_(s,a): return struct.unpack('>I',s.rd(a if isinstance(a,int) else s.syms[a],4))[0]
    def boot(s):
        pg=open(B+'/prog.bin','rb').read();pt=open(B+'/port.bin','rb').read();pt+=b'\0'*(len(pt)&1)
        s.wr(0,pg);s.wr(0x130000,pt);s.wr(0x1ffffc,struct.pack('>I',0x130000));s.wr(0x1ffff8,b'GOGO')
def cpu(x):
    f=C.CFUNCTYPE(C.c_uint32,C.c_int)(x.base+x.sy['m68000_get_reg']);return f
def where(x,pc):
    s=sorted((v,k) for k,v in x.syms.items() if v<=pc);return s[-1][1]+'+%x'%(pc-s[-1][0]) if s and pc>=0x130000 else hex(pc)
