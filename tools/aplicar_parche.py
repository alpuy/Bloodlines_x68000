#!/usr/bin/env python3
"""Aplica el parche BPS a tu ROM de Mega Drive y crea el disquete de X68000.
Uso: python3 aplicar_parche.py  tu_rom.(zip|bin|md|gen)  [salida.xdf]"""
import sys,os,zipfile,zlib,struct
def bps(p,s):
    if p[:4]!=b'BPS1' or zlib.crc32(p[:-4])!=struct.unpack('<I',p[-4:])[0]: sys.exit('Parche dañado.')
    if zlib.crc32(s)!=struct.unpack('<I',p[-12:-8])[0]: return None
    i=4
    def num():
        nonlocal i
        d=0;k=1
        while 1:
            x=p[i];i+=1;d+=(x&127)*k
            if x&128:return d
            k<<=7;d+=k
    num();num();m=num();i+=m;o=bytearray();a=b=0
    while i<len(p)-12:
        v=num();n=(v>>2)+1;c=v&3
        if c==0:o+=s[len(o):len(o)+n]
        elif c==1:o+=p[i:i+n];i+=n
        else:
            d=num();d=-(d>>1) if d&1 else d>>1
            if c==2:a+=d;o+=s[a:a+n];a+=n
            else:
                b+=d
                for _ in range(n):o.append(o[b]);b+=1
    if zlib.crc32(o)!=struct.unpack('<I',p[-8:-4])[0]: sys.exit('Error al aplicar el parche.')
    return bytes(o)
if len(sys.argv)<2: sys.exit(__doc__)
f=sys.argv[1];c=[]
if zipfile.is_zipfile(f):
    with zipfile.ZipFile(f) as z:c=[z.read(n) for n in z.namelist() if z.getinfo(n).file_size==1<<20]
else:c=[open(f,'rb').read()]
p=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'castlevania_bloodlines_x68000.bps'),'rb').read()
for s in c:
    r=bps(p,s)
    if r:
        o=sys.argv[2] if len(sys.argv)>2 else 'castlevania_x68000.xdf'
        open(o,'wb').write(r);print('Creado',o);break
else: sys.exit('La ROM no es la esperada: Castlevania - Bloodlines (USA), CRC32 FB1EA6DF, 1 MB.')
