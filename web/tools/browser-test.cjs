// Optional QA. Run against an already started server with Playwright and a
// local Chrome or Edge installation. Each test uses its own temporary profile.
const { chromium }=require('playwright');
const assert=require('node:assert/strict');
const {mkdirSync,readFileSync}=require('node:fs');
const path=require('node:path');
const dir=path.resolve(__dirname,'../qa/checks');
mkdirSync(dir,{recursive:true});
const source=name=>readFileSync(path.resolve(__dirname,'../game/code/'+name+'.gd'),'utf8');
const regions=[...source('chronicle').matchAll(/^\s*\["([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)", "/gm)].slice(0,8).map(m=>m.slice(1));
const tracks=[...source('album').matchAll(/^\s*\["\w+","([^"]+)","\w+",/gm)].map(m=>m[1]);
const port=Number(process.argv[2]||8811);
const engine=process.argv[3]||'chrome';
const subset=process.argv[4]||'all';
const url='http://127.0.0.1:'+port+'/';
const issues=[];
let page;
const wait=ms=>page.waitForTimeout(ms);
const shot=name=>page.screenshot({path:path.join(dir,engine+'-'+name+'.png')});
const key=async (...keys)=>{for(const k of keys){await page.keyboard.press(k);await wait(75)}};
const expectView=async name=>{
  try {
    await page.waitForFunction(title=>document.title===title &&
      document.querySelector('#curtain').classList.contains('ready'),[name,'Mournwick'].filter(Boolean).join(' · '),{timeout:20000});
  }catch(error){console.log('EXPECTED',name,'GOT',await page.title());await shot('error');throw error}
};
async function begin(browser) {
  page=await browser.newPage({viewport:{width:1024,height:576}});
  page.on('console',m=>{if(m.type()==='error'||m.type()==='warning'||m.text().match(/ERROR:|SCRIPT ERROR/)){
    issues.push(m.text());if(issues.length<14)console.error(m.text().slice(0,380));
  }});
  page.on('pageerror',e=>{issues.push(e.message);console.log(e.message)});
  page.on('response',resp=>{if(!resp.ok()&&resp.status()!=304)issues.push(resp.status()+' '+resp.url())});
  await page.goto(url);
  await expectView('');await wait(350);
}
async function stages(browser,district) {
  await begin(browser);
  await key('F2');await expectView('Chapter select');
  for(let j=0;j<district;j++) await key('ArrowDown');
  await key('Enter');
  const [title,...names]=regions[district];
  await expectView(title);
  for(let i=0;i<4;i++) {
    if(i)await key('ArrowDown');
    const number=4*district+i;
    await key(i%2?'F3':'Enter');
    await expectView(names[i]);
    await page.keyboard.down('ArrowRight');
    await key('Space','j','c');await wait(190);
    await page.keyboard.up('ArrowRight');
    await shot('stage-'+String(number+1).padStart(2,'0'));
    await key('Escape');await expectView(names[i]+' · Paused');
    await key('ArrowDown','ArrowDown','Enter');await expectView(title);
    console.log('Stage',number+1,names[i],'OK');
  }
  await key('Escape');await expectView('Chapter select');
  await key('Escape');await expectView('');
  await page.close();
}
async function music(browser){
  await begin(browser);
  await key('ArrowDown','ArrowDown','Enter');
  for(let i=0;i<tracks.length;i++) {
    if(i)await key('ArrowRight');
    await expectView(tracks[i]+' · Music room');
    await wait(245);
    if(i===1||i===17) {
      await page.mouse.click(450,470);await wait(800);await shot('album-'+i);
      await key('Space','F3','F3','Space');
    }
  }
  await key('Escape');await expectView('');
  console.log('Music room',tracks.length,'songs OK');
  await page.close();
}
(async()=>{
  assert.equal(regions.length,8);assert.equal(tracks.length,18);
  const browser=await chromium.launch({channel:engine,headless:true,args:['--enable-gpu','--ignore-gpu-blocklist']});
  try{
    for(let d=0;d<8;d++) if(['all','stages',String(d)].includes(subset))await stages(browser,d);
    if(['all','music'].includes(subset))await music(browser);
    assert.equal(issues.length,0,'Browser reported issues. '+issues.slice(0,2).join(', '));
    console.log('All requested browser checks passed.');
  }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});

