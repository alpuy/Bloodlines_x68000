# raster_test.py zona tecla(0-3) [mhz]: cuadros en que fallan los efectos de linea (se mide en la imagen)
import sys;from x68 import *
ar,tk=int(sys.argv[1]),int(sys.argv[2]);os.environ['MHZ']=sys.argv[3] if len(sys.argv)>3 else '10Mhz';sys.argv=['x','0','0','1'];exec(open(T+'/compare.py').read().split("for ar in range(lo")[0])
x.l.retro_unserialize(xb,m);x.mp=struct.unpack('<Q',x.mem('MEM',8))[0];x.want=False;l0=None;H=[];bad=[];
for f in range(3000):
    if x.w(0x109002)!=9:x.wr(0x10fb2a,struct.pack('>H',ar))
    if x.w(0x109002)==9 and x.w(0x1090d0)>=4 and l0 is None:l0=f
    key(0x63+tk,l0 is not None and 10<f-l0<30);key(0x1d,l0 is None and f%60<6)
    x.want=l0 is not None and f-l0>120;x.run()
    if x.want:H.append(x.frame[36:220,8:312].astype(np.int16).copy())
    if l0 is not None and f-l0>=360:break
# 24: la banda de arriba debe ser verde, no azul; 55: los haces deben estar inclinados
def mal(h):
    if ar==24:q=h[0:8].mean(axis=(0,1));return q[2]>q[1]+30
    a,b=(h[y:y+3].mean(axis=(0,2)) for y in(168,180));a=np.convolve(a,np.ones(8)/8,'valid');b=np.convolve(b,np.ones(8)/8,'valid')
    c=[np.corrcoef(a[20:-20],b[20+k:len(b)-20+k])[0,1] for k in range(-16,17)];return abs(int(np.argmax(c))-16)<4
b=[i for i,h in enumerate(H) if mal(h)];print('zona',ar,'sel',x.w('timsel'),os.environ['MHZ'],'cuadros',len(H),'malos',len(b),b[:14],flush=True)
