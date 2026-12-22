# Crea el aplicador en una sola pagina HTML
import base64
import os
B=os.environ.get('BUILD') or os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build');B=os.path.join(B,'')
b=base64.b64encode(open(B+'castlevania_bloodlines_x68000.bps','rb').read()).decode()
open(B+'parcheador.html','w').write('''<!DOCTYPE html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Bloodlines a X68000</title>
<style>body{font:17px/1.5 system-ui,sans-serif;max-width:36rem;margin:3rem auto;padding:0 1rem;background:#17131c;color:#eee}label{display:block;border:2px dashed #a44;border-radius:12px;padding:2.5rem 1rem;text-align:center;cursor:pointer}label.o{background:#2c1d26}input{margin-top:1rem;max-width:100%}#m{min-height:3rem;font-weight:600}small{color:#bbb}</style>
<h1>Castlevania Bloodlines para X68000</h1>
<p>Elige tu ROM de Mega Drive (ZIP, BIN, MD o GEN). Se crea el disquete XDF aqu\u00ed mismo: nada sale de tu equipo.</p>
<label id="d">Suelta aqu\u00ed la ROM o el\u00edgela<br><input type="file" id="f"></label><p id="m" role="status"></p>
<small>Necesita un X68000 con 2 MB de RAM; recomendado 16 MHz o m\u00e1s.</small>
<script>
const B="'''+b+'''";const P=Uint8Array.from(atob(B),c=>c.charCodeAt(0)),M=t=>document.getElementById('m').textContent=t;
const T=new Uint32Array(256).map((_,n)=>{for(let k=0;k<8;k++)n=n&1?0xEDB88320^(n>>>1):n>>>1;return n>>>0});
const crc=a=>{let c=~0;for(const x of a)c=T[(c^x)&255]^(c>>>8);return ~c>>>0},u32=(a,o)=>new DataView(a.buffer,a.byteOffset).getUint32(o,true),u16=(a,o)=>a[o]|a[o+1]<<8;
async function files(a){if(u32(a,0)!==0x04034b50)return[a];let e=a.length-22;while(e>=0&&u32(a,e)!==0x06054b50)e--;if(e<0)throw Error('ZIP da\u00f1ado.');let r=[],o=u32(a,e+16);
for(let i=u16(a,e+10);i--;){const m=u16(a,o+10),c=u32(a,o+20),z=u32(a,o+24),h=u32(a,o+42);if(z===1048576){const s=h+30+u16(a,h+26)+u16(a,h+28),q=a.slice(s,s+c);
r.push(m===0?q:new Uint8Array(await new Response(new Blob([q]).stream().pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer()))}o+=46+u16(a,o+28)+u16(a,o+30)+u16(a,o+32)}return r}
function bps(p,s){const L=p.length;if(crc(s)!==u32(p,L-12))return null;let i=4,n=()=>{let d=0,k=1;for(;;){const x=p[i++];d+=(x&127)*k;if(x&128)return d;k*=128;d+=k}};n();const o=new Uint8Array(n());i+=(q=>q)(0)+0;const ml=n();i+=ml;let w=0,a=0,b=0;
while(i<L-12){const v=n(),l=Math.floor(v/4)+1,c=v%4;if(c===0){o.set(s.subarray(w,w+l),w);w+=l}else if(c===1){o.set(p.subarray(i,i+l),w);i+=l;w+=l}else{let d=n();d=d%2?-Math.floor(d/2):d/2;if(c===2){a+=d;o.set(s.subarray(a,a+l),w);a+=l;w+=l}else{b+=d;for(let k=0;k<l;k++)o[w++]=o[b++]}}}
if(crc(o)!==u32(p,L-8))throw Error('Error al aplicar el parche.');return o}
async function go(f){if(!f)return;try{M('Trabajando\u2026');for(const s of await files(new Uint8Array(await f.arrayBuffer()))){const r=bps(P,s);if(r){const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([r]));a.download='castlevania_x68000.xdf';a.click();return M('Listo: castlevania_x68000.xdf est\u00e1 en tus descargas.')}}M('Esa ROM no es la esperada: Castlevania - Bloodlines (USA), 1 MB, CRC32 FB1EA6DF.')}catch(e){M('No se pudo: '+e.message)}}
const d=document.getElementById('d');document.getElementById('f').onchange=e=>go(e.target.files[0]);
d.ondragover=e=>{e.preventDefault();d.className='o'};d.ondragleave=()=>d.className='';d.ondrop=e=>{e.preventDefault();d.className='';go(e.dataTransfer.files[0])};
</script></html>''')
