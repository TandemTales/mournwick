// Start only the instrumented copy from qa/tour on a temporary loopback port.
const {chromium}=require('playwright');
const http=require('node:http');
const {readdirSync,createReadStream}=require('node:fs');
const {once}=require('node:events');
const assert=require('node:assert/strict');
const path=require('node:path');
const root=path.resolve(__dirname,'../qa/tour/qa/preview');
const allowed=new Set(readdirSync(root));
const server=http.createServer((req,res)=>{
 const name=req.url==='/'?'index.html':req.url.slice(1);
 if(!allowed.has(name)){res.writeHead(404);res.end();return}
 const type={'.html':'text/html; charset=utf-8','.js':'text/javascript','.svg':'image/svg+xml','.png':'image/png','.ttf':'font/ttf'};
 res.setHeader('Content-Type',type[path.extname(name)]||'application/octet-stream');
 const stream=createReadStream(path.join(root,name));
 res.on('close',()=>stream.destroy());stream.pipe(res);
});
async function test(browser,whole) {
 const page=await browser.newPage({viewport:{width:800,height:450}});
 const issues=[];
 await page.addInitScript(value=>{window.tourLetters=value},whole);
 const errors=msg=>{if(issues.length<5)console.error(msg);issues.push(msg)};
 let success, ending;
 page.on('console',line=>{
   const m=line.text();
   if(line.type()==='error'||m.includes('ERROR:')||m.includes('TEST FAILED'))errors(m);
   if(m.startsWith('TOUR'))console.log(m);
   if(m.startsWith('TOUR SUCCESS'))success=m;
   if(m.startsWith('TOUR Ending'))ending=m;
 });
 page.on('pageerror',e=>errors(e.message));
 await page.goto('http://127.0.0.1:'+server.address().port+'/');
 await page.locator('#curtain.ready').waitFor({state:'attached',timeout:25000});
 await page.keyboard.press('Enter');
 const start=Date.now();
 while(!success && issues.length===0 && Date.now()-start<240000)await page.waitForTimeout(300);
 await page.screenshot({path:path.resolve(__dirname,'../qa/tour-vigil-'+whole+'.png')});
 assert.equal(issues.length,0,issues[0]);
 assert(ending?.includes('stages 32  shrines 24'),ending || 'Missing epilogue');
 assert(success?.includes('stages 40'), 'Missing Vigil');
 await page.waitForTimeout(700);
 await page.close();
}
(async()=>{
 server.listen(0,'127.0.0.1');
 await once(server,'listening');
 const b=await chromium.launch({channel:process.argv[2]||'chrome',headless:true,args:['--enable-gpu','--ignore-gpu-blocklist']});
 try{await test(b,false);await test(b,true)}
 finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close());

