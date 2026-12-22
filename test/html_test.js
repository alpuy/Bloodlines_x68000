const {chromium}=require('playwright');(async()=>{const b=await chromium.launch(),p=await b.newPage();await p.goto('file://'+process.argv[2]);
const w=p.waitForEvent('download');await p.setInputFiles('#f',process.argv[3]);await (await w).saveAs(process.argv[4]);console.log(await p.textContent('#m'));
await p.setInputFiles('#f',process.argv[5]);await p.waitForFunction(()=>/no es la/.test(document.getElementById('m').textContent));console.log(await p.textContent('#m'));await b.close()})()
