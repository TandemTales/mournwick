const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const path=require('path');
const dir=__dirname;
(async()=>{
const b=await chromium.launch({channel:process.argv[3]||'chrome',headless:true, args:['--enable-gpu','--ignore-gpu-blocklist']});
try {
const page=await b.newPage({viewport:{width:1280,height:720}});
const errors=[];
page.on('console',m=>{if(m.type()==='error')errors.push(m.text()); if(errors.length<10)console.log(m.type(),m.text().slice(0,400))});
page.on('pageerror',e=>{errors.push(String(e));console.log('ERR',String(e))});
page.on('requestfailed',req=>console.log('failed',req.url()));
const sleep=t=>page.waitForTimeout(t);
const shot=async name=>{await page.screenshot({path:path.join(dir,'flow-'+name+'.png')})};
const press=async (...keys)=>{for(let k of keys){await page.keyboard.press(k);await sleep(185);await page.locator('#curtain.ready').waitFor({state:'attached',timeout:20000})}}
await page.addInitScript(()=>{
 window.meters=[]
 const f=AudioNode.prototype.connect
 AudioNode.prototype.connect=function(dest,...args) {
   if(dest===this.context.destination){
     const m=this.context.createAnalyser()
     m.fftSize=2048
     f.call(this,m)
     window.meters.push(m)
   }
   return f.call(this,dest,...args)
 }
 window.audioStatus=()=>window.meters.map(m=>{let a=new Float32Array(m.fftSize);m.getFloatTimeDomainData(a);return [m.context.state,m.context.currentTime,Math.max(...a)]})
});
await page.goto('http://127.0.0.1:'+(process.argv[2]||8812)+'/');
await page.locator('#curtain.ready').waitFor({state:'attached',timeout:30000});await sleep(440);
await press('F2','ArrowDown','ArrowDown','ArrowDown','Enter','F4','ArrowDown','Enter');
await sleep(3800);await shot('heart');console.log('Web audio', await page.evaluate(()=>window.audioStatus()));
await press('Enter','r','Escape','ArrowUp','Enter');await sleep(500);await shot('return');
await press('ArrowDown','ArrowDown','Enter','ArrowRight');await sleep(1800);await shot('music');
console.log('Music audio',await page.evaluate(()=>window.audioStatus()));
await press('Escape');await page.keyboard.press('Alt+Enter');await sleep(720);console.log('fullscreen',await page.evaluate(()=>!!document.fullscreenElement));await page.keyboard.press('Alt+Enter');await sleep(440);
await press('ArrowUp','ArrowUp','Enter','Enter','Enter','Enter','Enter','Enter');await sleep(600);await shot('campaign');
await press('Escape');await sleep(70);await page.reload();await page.locator('#curtain.ready').waitFor({state:'attached',timeout:30000});await sleep(550);await shot('resume');
console.log('Errors',errors.length);
assert.equal(errors.length,0);
}finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
