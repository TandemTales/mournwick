const {chromium}=require('playwright');
const path=require('path');
const dir=__dirname;
(async()=>{
const b=await chromium.launch({channel:'chrome',headless:true, args:['--enable-gpu','--ignore-gpu-blocklist']});
try {
const page=await b.newPage({viewport:{width:1280,height:720}});
page.on('console',m=>console.log(m.type(),m.text().slice(0,400)));
page.on('pageerror',e=>console.log('ERR',String(e)));
page.on('requestfailed',req=>console.log('failed',req.url()));
const sleep=t=>page.waitForTimeout(t);
const shot=async name=>{await page.screenshot({path:path.join(dir,'quick-'+name+'.png')})};
await page.goto('http://127.0.0.1:'+(process.argv[2]||8811)+'/');
console.log(await page.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');return gl?.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)}));
await sleep(3600);await shot('start');
for(let i=0;i<6;i++){await page.keyboard.press('Enter');await sleep(500)}
await sleep(2500);await shot('salt');
await page.keyboard.down('ArrowRight');await sleep(1800);await page.keyboard.down('x');await sleep(1800);await page.keyboard.up('x');await page.keyboard.up('ArrowRight');
await shot('play');await page.keyboard.press('Escape');await sleep(350);await shot('pause');
console.log(await page.evaluate(async()=>await indexedDB.databases()));
}finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
