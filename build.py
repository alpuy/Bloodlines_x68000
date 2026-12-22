#!/usr/bin/env python3
"""Construye el port a partir de tu ROM.
Uso: python3 build.py rom.(zip|bin|md|gen)      resultado en build/"""
import os,re,shutil,struct,subprocess,sys,zipfile,zlib
H=os.path.dirname(os.path.abspath(__file__));B=os.environ.setdefault('BUILD',os.path.join(H,'build'))
P=os.environ.get('CROSS','m68k-linux-gnu-')
b=lambda f:os.path.join(B,f)
s=lambda f:os.path.join(H,'src',f)
def run(*a):
    r=subprocess.run(a,stdout=subprocess.PIPE,text=True)
    if r.returncode:sys.exit(r.stdout+'\nFallo: '+' '.join(a))
    return r.stdout
def tool(n,*a):return run(sys.executable,os.path.join(H,'tools',n),*a)
def asm(src,out,text,*extra,ld=()):
    run(P+'as','-m68000','--register-prefix-optional','-I',os.path.join(H,'src'),'-I',B,*extra,src,'-o',b(out+'.o'))
    run(P+'ld','-Ttext='+text,*ld,b(out+'.o'),'-o',b(out+'.elf'))
    run(P+'objcopy','-O','binary','-j','.text',b(out+'.elf'),b(out+'.bin'))
def rom(f):
    if zipfile.is_zipfile(f):
        with zipfile.ZipFile(f) as z:c=[z.read(n) for n in z.namelist() if z.getinfo(n).file_size==1<<20]
    else:c=[open(f,'rb').read()]
    for d in c:
        if zlib.crc32(d)==0xFB1EA6DF:return d
    sys.exit('La ROM no es la esperada: Bloodlines (USA), 1 MB, CRC32 FB1EA6DF.')
def main():
    if len(sys.argv)!=2:sys.exit(__doc__)
    d=rom(sys.argv[1]);os.makedirs(B,exist_ok=True)
    open(b('game.bin'),'wb').write(d);open(b('z80.bin'),'wb').write(d[0xec500:0xee500])   # driver de sonido
    print('traza');tool('trace.py');tool('classify.py')
    print('driver Z80 -> 68000');tool('z80to68k.py')
    print('motor');asm(s('port.s'),'port','0x130000',ld=['--section-start=.bss=0x140000'])
    sy={l.split()[2]:int(l.split()[0],16) for l in run(P+'nm',b('port.elf')).splitlines() if len(l.split())==3}
    for f in('port.s','sound_bss.s'):
        for n in re.findall(r'^(\w+):\s*\.ds\.[wl]',open(s(f)).read(),re.M):
            if sy[n]&1:sys.exit('Variable de palabra en direccion impar: '+n)
        for n in re.findall(r'^(\w+):\s*\.ds\.b\s+(?!1\b)\w',open(s(f)).read(),re.M):   # tablas: pueden leerse por palabras
            if sy[n]&1:sys.exit('Tabla de bytes en direccion impar: '+n)
    print('parcheador:',tool('patchrom.py').splitlines()[-1])
    port=open(b('port.bin'),'rb').read();n=(len(port)+1023)//1024
    asm(s('boot.s'),'boot','0x2000','--defsym','PORTSEC=%d'%n)
    boot=open(b('boot.bin'),'rb').read();assert len(boot)<=1024
    x=boot.ljust(1024,b'\0')+open(b('prog.bin'),'rb').read()+port
    assert len(x)<=1261568;x=x.ljust(1261568,b'\0');open(b('game.xdf'),'wb').write(x)
    n=(len(port)//4+1)*4;port=port.ljust(n,b'\0')               # ejecutable para disco duro
    for t in(0,1):                                             # la cabecera lleva el tamano total
        asm(s('hdd.s'),'hdd','0','--defsym','PORTLEN=%d'%(n-4),'--defsym','TOTAL=%d'%(0 if not t else size))
        size=os.path.getsize(b('hdd.bin'))+(1<<20)+n
    h=open(b('hdd.bin'),'rb').read();open(b('BLOOD.X'),'wb').write(h+open(b('prog.bin'),'rb').read()+port)
    tool('mkbps.py','game.xdf','castlevania_bloodlines_x68000.bps','1024');tool('mkbps.py','BLOOD.X','bloodlines_hdd.bps',str(len(h)));tool('mkhtml.py')
    os.makedirs(os.path.join(H,'html'),exist_ok=True)              # paginas que se publican
    for f,g in(('parcheador.html','parcheador_disquete.html'),('parcheador_hdd.html','parcheador_disco_duro.html')):shutil.copyfile(b(f),os.path.join(H,'html',g))
    print('build/game.xdf  CRC32 %08X'%zlib.crc32(x))
if __name__=='__main__':main()
