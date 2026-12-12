const {chromium}=require('playwright');
const http=require('node:http');
const {readdirSync,createReadStream}=require('node:fs');
const {once}=require('node:events');
const assert=require('node:assert/strict');
const path=require('node:path');
const root=path.resolve(__dirname,'delivery-'+process.argv[2]+'/site');
const allowed=new Set(readdirSync(root));
const base='/games/mournwick/';
const server=http.createServer((req,res)=>{
 if(!req.url.startsWith(base)){res.writeHead(404);res.end();return}
 const name=req.url.slice(base.length)||'index.html';
 if(!allowed.has(name)){res.writeHead(404);res.end();return}
 const type={'.html':'text/html; charset=utf-8','.js':'text/javascript','.svg':'image/svg+xml','.png':'image/png','.ttf':'font/ttf'};
 res.setHeader('Content-Type',type[path.extname(name)]||'application/octet-stream');
 const stream=createReadStream(path.join(root,name));
 res.on('close',()=>stream.destroy());stream.pipe(res);
});
(async()=>{
 server.listen(0,'127.0.0.1');await once(server,'listening');
 const b=await chromium.launch({channel:'chrome',headless:true,args:['--enable-gpu','--ignore-gpu-blocklist']});
 try{
  const page=await b.newPage({viewport:{width:1280,height:720}});
  const errors=[];
  const url='http://127.0.0.1:'+server.address().port+base;
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(m.type()==='error'||m.type()==='warning')errors.push(m.text())});
  page.on('request',req=>{if(req.url().startsWith('http')&&!req.url().startsWith(url))errors.push(req.url())});
  const settle=async name=>{await page.waitForFunction(title=>document.title===title&&document.querySelector('#curtain.ready'),[name,'Mournwick'].filter(Boolean).join(' · '),{timeout:30000})};
  const keys=async(...names)=>{for(const name of names){await page.keyboard.press(name);await page.waitForTimeout(150)}};
  await page.goto(url);await settle('');await page.waitForTimeout(400);await keys('Enter');await settle('Difficulty');await keys('Enter');await settle('Prologue');await keys('Escape');await settle('The Salt Road');
  await keys('Escape');await settle('The Salt Road · Paused');await keys('ArrowDown','ArrowDown','Enter');await settle('The Salt Road · Walkthroughs');await keys('Enter');await settle('The Salt Road · Walkthrough');await keys('ArrowRight','Enter','r');await settle('The Salt Road · Practice');await keys('Escape');await settle('The Salt Road · Paused');await keys('Escape');await settle('The Salt Road');
  await keys('Alt+Enter');await page.waitForTimeout(620);
  assert(await page.evaluate(()=>!!document.fullscreenElement));
  await page.keyboard.down('ArrowRight');await page.waitForTimeout(1120);await page.keyboard.up('ArrowRight');
  await page.screenshot({path:path.join(__dirname,'nested-play-'+process.argv[2]+'.png')});
  console.log('ZIP starts under subdirectory, skip intro, rehearsal takeover, retry and return, fullscreen. Errors',errors.length);
  if(errors.length) console.log(errors.slice(0,3));
  assert.equal(errors.length,0);
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close());
