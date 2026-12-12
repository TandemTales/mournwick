const {chromium}=require('playwright');
const path=require('path');
(async()=>{
const b=await chromium.launch({channel:process.argv[3]||'chrome',headless:true, args:['--enable-gpu','--ignore-gpu-blocklist']});
try {
const page=await b.newPage({viewport:{width:1600,height:900}});
page.on('console',m=>{if(m.type()!=='log')console.log(m.type(),m.text().slice(0,200))});
page.on('pageerror',e=>console.log('ERR',String(e)));
const wait=t=>page.waitForTimeout(t);
await page.addInitScript(()=>{
  window.speakers=[];
  const f=AudioNode.prototype.connect;
  AudioNode.prototype.connect=function(d,...args){
    if (d===this.context.destination) window.speakers.push(this);
    return f.call(this,d,...args)
  };
  window.stamps=[];
  function tick(t){stamps.push(t);requestAnimationFrame(tick)}
  tick(performance.now());
});
const begin=Date.now();
await page.goto('http://127.0.0.1:'+(process.argv[2]||8812)+'/');
const view=async name=>page.waitForFunction(n=>document.title===n && document.querySelector('#curtain.ready'),[name,'Mournwick'].filter(Boolean).join(' · '),{timeout:15000});
await view('');
console.log('title ms',Date.now()-begin);
await wait(500);
await page.keyboard.press('ArrowDown');
await wait(300);
await page.evaluate(async()=>{
 let ctx=speakers[0].context;
 let code="class Meter extends AudioWorkletProcessor { process(input) {const values=input[0]?.[0]; let peak=0;if(values) for(let v of values)peak=Math.max(peak,Math.abs(v)); this.port.postMessage(peak);return true} };registerProcessor('meter',Meter)";
 await ctx.audioWorklet.addModule(URL.createObjectURL(new Blob([code],{type:'text/javascript'})));
 window.samples=[];
 const meter=new AudioWorkletNode(ctx,'meter');
 for(let n of speakers.slice())n.connect(meter);
 meter.port.onmessage=e=>samples.push(e.data);
 meter.connect(ctx.destination);
 window.rate=ctx.sampleRate;
 window.mark=()=>{let gaps=[],length=0,peak=0;for(let v of samples){peak=Math.max(peak,v);if(v===0)length++;else if(length){gaps.push(length);length=0}}
 if(length)gaps.push(length);
 const frames=stamps.slice(1).map((t,i)=>t-stamps[i]).sort((a,b)=>a-b);
 const maxSilence=128/rate*1000*Math.max(0,...gaps);
 const result={frames:stamps.length,frameMed:frames[Math.floor(frames.length*.5)]?.toFixed(1),p95:frames[Math.floor(frames.length*.95)]?.toFixed(1),longest:frames.at(-1)?.toFixed(1),peak:peak.toFixed(3),audioMs:Math.round(128*samples.length/rate*1000),silentMs:Math.round(gaps.reduce((a,b)=>a+b,0)*128/rate*1000),maxSilenceMs:Math.round(maxSilence)};
 stamps=[];samples=[];return result}
});
const report=async name=>console.log(name,await page.evaluate(()=>mark()));
await wait(2000);await report('title');
await page.keyboard.press('F2');await view('Chapter select');
for(let i=0;i<3;i++){await page.keyboard.press('ArrowDown');await wait(100)}
await page.keyboard.press('Enter');await view('The Saintworks');
await wait(550);await report('map');
await page.keyboard.press('F4');await view('Walkthroughs');
await page.keyboard.press('Enter');await view('The Great Flue · Walkthrough');await wait(450);
await report('load');
await wait(5530);await report('run');
await page.screenshot({path:path.join(__dirname,'timing-flue.png')});
await wait(7000);await report('run2');
await wait(6100);await report('run3');
}finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})

