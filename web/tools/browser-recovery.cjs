// Browser-only cases: fake an interrupted response, retry, test focus grace,
// refresh immediately after a save and make sure Quit offers a way back.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const path=require('node:path');
(async()=>{
 const browser=await chromium.launch({channel:process.argv[3]||'chrome',headless:true,args:['--enable-gpu','--ignore-gpu-blocklist']});
 let page;
 try {
  const url='http://127.0.0.1:'+(process.argv[2]||8811)+'/';
  page=await browser.newPage({viewport:{width:1104,height:720}});
  let failures=0;
  const errors=[];
  const wait=t=>page.waitForTimeout(t);
  const view=async title=>page.waitForFunction(t=>document.title===t && document.querySelector('#curtain.ready'),[title,'Mournwick'].filter(Boolean).join(' · '),{timeout:16000});
  const key=async(...keys)=>{for(const k of keys){await page.keyboard.press(k);await wait(110)}};
  const shot=name=>page.screenshot({path:path.resolve(__dirname,'../qa/'+name+'.png')});
  page.on('pageerror',error=>errors.push(String(error)));
  page.on('console',s=>{if(s.type()==='error' && !s.text().includes('503') && !s.text().includes('Failed to load resource')) errors.push(s.text());if(s.text().includes('Pause '))console.log(s.text())});
  await page.route('**/art-atlas-*.bin',async r=>{
    failures++;if(failures<=3)await r.fulfill({status:503,body:''});else await r.continue()
  });
  await page.goto(url);await view('');await wait(400);
  await key('F2');
  await page.locator('#action').waitFor({state:'visible',timeout:12000});
  await shot('retry');await page.locator('#action').click();
  await view('Chapter select');assert.equal(failures,4);
  console.log('Retry from an interrupted map request succeeded');
  await key('Escape');await view('');
  await key('Enter');await view('Difficulty');
  await key('Enter');await view('Prologue');
  await key('Enter','Enter','Enter','Enter');await view('The Salt Road');
  const lose=async ms=>{
    await page.locator('#canvas').blur();await wait(ms);
    await page.locator('#canvas').focus();await wait(220);
    console.log('Focus interruption',ms,await page.title());
  };
  await wait(350);await lose(85);
  assert.equal(await page.title(),'The Salt Road · Mournwick');
  await lose(970);await view('The Salt Road · Paused');
  await shot('focus');
  await key('ArrowDown','ArrowDown','ArrowDown','ArrowDown','ArrowDown','Enter');await view('The Salt Road · Options');
  await key('ArrowDown','ArrowDown','ArrowDown','ArrowDown','ArrowDown','ArrowDown','Enter');
  await key('Escape','Escape');await view('The Salt Road');
  await lose(900);assert.equal(await page.title(),'The Salt Road · Mournwick');
  await key('Escape');await view('The Salt Road · Paused');
  await page.reload();await view('');await wait(400);
  await key('Enter');await view('The Salt Road');await wait(300);await lose(920);
  assert.equal(await page.title(),'The Salt Road · Mournwick');
  console.log('Save and focus preference survived refresh');
  await key('Escape','ArrowUp','Enter');await view('');
  await key('ArrowUp','Enter');await page.locator('#action').waitFor({state:'visible',timeout:9000});
  await shot('quit');
  await Promise.all([page.waitForNavigation(),page.locator('#action').click()]);await view('');await wait(380);
  await key('Enter');await view('The Salt Road');
  console.log('Quit and play again succeeded',errors.slice(0,2));
  assert.equal(errors.length,0);
 }catch(e) {
  if(page) {console.log('Last title',await page.title());await page.screenshot({path:path.resolve(__dirname,'../qa/recovery-error.png')})}
  throw e
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1})
