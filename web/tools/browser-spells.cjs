// Exercise the playable export through keyboard events only.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const path = require('node:path');

(async () => {
  const browser = await chromium.launch({ channel:process.argv[3] || 'chrome', headless:true,
    args:['--enable-gpu','--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport:{width:960,height:540} });
  const errors = [];
  const shot = name => page.screenshot({path:path.resolve(__dirname, '../qa/spells-'+name+'.png')});
  const wait = ms => page.waitForTimeout(ms);
  const view = async name => {
    const title = [name,'Mournwick'].filter(Boolean).join(' · ');
    await page.waitForFunction(t => document.title === t && document.querySelector('#curtain.ready'), title, { timeout:25000 });
    await wait(250);
  };
  const press = async (...keys) => {
    for (const key of keys) {
      await page.keyboard.press(key);
      await wait(115);
    }
  };
  const hold = async (keys,ms) => {
    for (const k of keys) await page.keyboard.down(k);
    await wait(ms);
    for (const k of keys) await page.keyboard.up(k);
  };
  const jump = async () => {
    await page.keyboard.down('ArrowRight');
    await page.keyboard.down('Space');
    await wait(295);
    await press('c');
    // Brake before landing so the dash cannot carry us off the far edge.
    await wait(300);
    await page.keyboard.up('ArrowRight');
    await wait(300);
    await page.keyboard.up('Space');
    await wait(200);
  };
  page.on('console',line => {
    if (line.type()==='error' || line.text().includes('ERROR:')) errors.push(line.text());
  });
  page.on('pageerror',err=>errors.push(err.message));
  try {
    await page.goto('http://127.0.0.1:'+(process.argv[2] || 8811)+'/');
    await view('');
    await press('Enter'); await view('Difficulty');
    await press('Enter'); await view('Prologue');
    await press('Escape'); await view('The Salt Road');
    await press('f');
    await hold(['ArrowRight'],610);
    await hold(['ArrowDown'],1250);
    await shot('arch');
    await press('w'); await view('The Candle Crypt');
    await shot('crypt');
    await hold(['ArrowRight'],365);
    await jump();
    await shot('ledge');
    await jump();
    await hold(['ArrowRight'],260);
    await wait(300);
    await shot('reward');
    await press('Escape','ArrowDown','ArrowDown','ArrowDown','Enter');
    await view('The Candle Crypt · Spellbook');
    // Winterbind is selectable only after the first hidden font.
    await press('ArrowDown','ArrowDown','ArrowDown','ArrowDown');
    await shot('learned');
    await press('Enter'); await view('The Candle Crypt');
    await press('f'); await shot('cast');
    await press('Escape','ArrowDown','ArrowDown','Enter');
    await view('The Salt Road');
    await press('Escape'); await view('The Salt Road · Paused');
    await wait(900);
    await page.reload(); await view('');
    await press('Enter'); await view('The Salt Road');
    await press('Escape','ArrowDown','ArrowDown','ArrowDown','Enter');
    await view('The Salt Road · Spellbook');
    await shot('reloaded');
    // From saved Winterbind go up three rows to Mend, a level 2 spell.
    await press('ArrowUp','ArrowUp','ArrowUp','Enter');
    await view('The Salt Road');
    await press('q');
    await shot('cycle');
    assert.deepEqual(errors,[]);
    console.log('Learned, equipped and cast Winterbind, returned, reloaded and equipped Mend.');
  } catch(error) {
    console.log(await page.title(),errors.slice(0,4));
    await shot('failure');
    throw error;
  } finally {
    await browser.close();
  }
})().catch(error=>{console.error(error);process.exitCode=1});
