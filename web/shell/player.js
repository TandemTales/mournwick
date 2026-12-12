(() => {
  'use strict';
  const el = id => document.getElementById(id);
  const canvas = el('canvas'), curtain = el('curtain'), action = el('action');
  const $name = el('name'), detail = el('detail'), level = el('level'), rail = el('rail');
  const progress = new Map(), jobs = new Map(), present = new Set();
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const nextFrame = () => new Promise(r => requestAnimationFrame(r));
  let engine, needed = ['core', 'engine'], overlay = 0, ready = false, generation = 0;
  let foreground = [], background = [], running = 0, displayTimer = 0;
  for(let i=0;i<71;i++) {
    const mote=document.createElement('i');
    mote.style.cssText = 'left:'+(i*71.73%100)+'%;top:'+(i*39.41%114)+'%;animation-duration:'+(10+i*13.21%12)+'s;animation-delay:-'+(i*32.42%20)+'s';
    el('dust').append(mote);
  }
  function opening(title, keys, district=false) {
    generation++;
    clearTimeout(displayTimer);
    needed=keys;
    $name.textContent=title;
    action.hidden=true;
    curtain.classList.remove('message');
    curtain.classList.toggle('district',district);
    // A local or cached level switch normally needs no loading screen.
    if(district) displayTimer=setTimeout(()=>{curtain.classList.remove('ready')},190);
    else curtain.classList.remove('ready');
    render();
  }
  function render() {
    let size=0, loaded=0;
    for(const name of needed) {
      size+=files[name]?.[1] || 0;
      loaded+=progress.get(name) || 0;
    }
    if (!size || !action.hidden) return;
    const pct=Math.min(100,Math.floor(loaded/size*100));
    rail.setAttribute('aria-valuenow',pct);
    level.style.width=pct+'%';
    detail.textContent=pct<100 ? 'Loading  ·  '+pct+'%' : 'Opening…';
  }
  function hide() {
    clearTimeout(displayTimer);
    generation++;
    curtain.classList.add('ready');
    canvas.focus({preventScroll:true});
    needed=[];
  }
  function message(title, text, button, run) {
    generation++;
    clearTimeout(displayTimer);
    needed=[];
    $name.textContent=title;
    detail.textContent=text;
    curtain.className='message';
    action.textContent=button;
    action.hidden=!button;
    action.onclick=run;
    if(button) action.focus({preventScroll:true});
  }
  function failure(err, retry) {
    console.error(err);
    message('Mournwick','A game file could not be loaded. Check your connection and try again.','Retry',retry);
  }
  async function read(name) {
    const [url,length,expected,compressed]=files[name];
    for(let attempt=0;;attempt++) {
      const controller=new AbortController();
      let timeout;
      const reset=()=>{
        clearTimeout(timeout);
        timeout=setTimeout(()=>controller.abort(),30000);
      };
      try {
        reset();
        const response=await fetch(url,{cache:attempt?'reload':'default',signal:controller.signal});
        if(!response.ok) throw Error(url+' returned '+response.status);
        const reader=response.body.getReader(), bytes=new Uint8Array(length);
        let pos=0;
        while(true) {
          const {value,done}=await reader.read();
          if(done) break;
          reset();
          bytes.set(value,pos);
          pos+=value.byteLength;
          progress.set(name,pos);
          if(needed.includes(name)) render();
        }
        if(pos!==length) throw Error('Incomplete file '+url);
        if (globalThis.crypto?.subtle) {
          const actual=await crypto.subtle.digest('SHA-256',bytes);
          const hex=Array.from(new Uint8Array(actual),n=>n.toString(16).padStart(2,'0')).join('');
          if(hex!==expected) throw Error('Corrupt file '+url);
        }
        if(!compressed) return bytes.buffer;
        const stream=new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'));
        return await new Response(stream).arrayBuffer();
      } catch (err) {
        progress.delete(name);
        if(attempt>=2) throw err;
        await sleep(300*(attempt+1));
      } finally { clearTimeout(timeout) }
    }
  }
  // Only prefetch the next playable stage. Foreground requests for the map,
  // music room or practice have priority over speculative downloads.
  function pump() {
    while (running<(foreground.length?4:2)) {
      const key=foreground.shift() ?? background.shift();
      if(!key) return;
      const job=jobs.get(key);
      if (!job || job.active) continue;
      running++;
      job.active=true;
      read(key).then(bytes=>{
        engine.copyToFS('/packs/'+key+'.pck',bytes);
        present.add(key);
        job.resolve();
      }).catch(job.reject).finally(()=>{ running--;jobs.delete(key);pump() });
    }
  }
  function queue(key,urgent) {
    if(!Object.hasOwn(files,key) || present.has(key)) return Promise.resolve();
    let job=jobs.get(key);
    if(!job) {
      job={};
      job.promise=new Promise((resolve,reject)=>Object.assign(job,{resolve,reject}));
      jobs.set(key,job);
      (urgent?foreground:background).push(key);
    } else if(urgent && !job.active) {
      foreground.push(key);
    }
    return job.promise;
  }
  function requireFiles(json,title) {
    ready=false;
    const keys=JSON.parse(json);
    const remaining=keys.filter(k=>!present.has(k));
    opening(title,remaining,true);
    const ticket=generation;
    const promises=remaining.map(k=>queue(k,true));
    pump();
    Promise.all(promises).then(()=>{if(ticket===generation) ready=true}).catch(err=>{
      if(ticket===generation) failure(err,()=>requireFiles(json,title));
    });
  }
  // WebGL focus and OS focus are two distinct things. Some browsers also
  // suspend the entire animation loop in another tab. Remember time away
  // across that gap so even the first frame back can make the right choice.
  let awayStart=null, lastInterval=0;
  function away() { if(awayStart===null) awayStart=performance.now() }
  function back() {
    if(document.hidden || document.activeElement!==canvas || !document.hasFocus()) return;
    if(awayStart!==null) lastInterval=Math.max(lastInterval,performance.now()-awayStart);
    awayStart=null;
  }
  canvas.addEventListener('blur',away);
  window.addEventListener('blur',away);
  canvas.addEventListener('focus',back);
  window.addEventListener('focus',back);
  document.addEventListener('visibilitychange',()=>document.hidden?away():back());
  document.addEventListener('fullscreenchange',()=>{if(curtain.classList.contains('ready'))canvas.focus()});
  let wasmPromise;
  const api=window.Mournwick={
    started(){ overlay=1; },
    focusState(grace) {
      const missed=lastInterval;
      lastInterval=0;
      if(missed>=grace) return 2;
      if(awayStart===null) return 0;
      return performance.now()-awayStart>=grace ? 2 : 1;
    },
    describe(mode, headline){
      const subtitle = {title:'',play:'',watch:'Walkthrough',trial:'Practice',pause:'Paused',
        chapters:'Chapter select',guides:'Walkthroughs',routes:'',music:'Music room',
        intro:'Prologue',epilogue:'Epilogue',vigil:'The Vigil',controls:'How to play',
        bindings:'Custom controls'}[mode] ?? mode.charAt(0).toUpperCase()+mode.slice(1);
      document.title=[headline,subtitle,'Mournwick'].filter(Boolean).join(' · ');
      canvas.setAttribute('aria-label',document.title);
    },
    loadWasm(){return wasmPromise},
    warm(json){
      if(navigator.connection?.saveData) return;
      for (const key of JSON.parse(json)) queue(key,false).catch(()=>{});
      pump();
    },
    available(json){return JSON.parse(json).every(k=>present.has(k))},
    requireFiles,
    get readyToMount(){return ready},
    loaded(){ready=false;hide()},
    failedPack(name){
      ready=false;
      failure(new Error('Unable to mount '+name),()=>location.reload());
    },
    get isFull(){return !!document.fullscreenElement},
    setFull(enabled) {
      if (!!document.fullscreenElement===enabled) return;
      const change = enabled ? document.documentElement.requestFullscreen?.() : document.exitFullscreen?.();
      change?.catch(()=>canvas.focus());
    }
  };
  function reload(){ location.reload() }
  canvas.addEventListener('contextmenu',e=>e.preventDefault());
  canvas.addEventListener('webglcontextlost',e=>{
    e.preventDefault();
    message('Mournwick','The graphics device disconnected. Reload to return to your last checkpoint.','Reload',reload);
  });
  // Keep in-game shortcuts available without the browser search bar or
  // a page scroll. Do not suppress normal browser modifier shortcuts.
  window.addEventListener('keydown',event=>{
    if(document.activeElement!==canvas || event.ctrlKey || event.metaKey) return;
    if(['Space','ArrowLeft','ArrowRight','ArrowUp','ArrowDown','F2','F3','F4','F11'].includes(event.code)) event.preventDefault();
  },true);
  async function start() {
    if(location.protocol==='file:') {
      message('Mournwick','Run Play.cmd in the web folder or open this game through an HTTP server.','',null);
      return;
    }
    if(!window.Engine) throw Error('Missing local Godot runtime');
    const missing=Engine.getMissingFeatures({threads:false});
    if (missing.length || !globalThis.DecompressionStream) {
      message('Mournwick','Use a current browser with WebGL 2 and hardware acceleration enabled.','Retry',reload);
      return;
    }
    opening('Mournwick',['core','engine']);
    config.canvas=canvas;
    config.onExit=code=>{
      if(document.fullscreenElement) document.exitFullscreen().catch(()=>{});
      message('Mournwick',code?'The game stopped unexpectedly.':'Until the bell rings again.',code?'Reload':'Play again',reload);
    };
    engine=new Engine(config);
    wasmPromise=read('engine').then(buf=>new Response(buf,{headers:{'Content-Type':'application/wasm'}}));
    const [core]=await Promise.all([read('core'),wasmPromise]);
    await engine.init('index');
    wasmPromise=null;
    await engine.preloadFile(core,'index.pck');
    await engine.start({args:['--main-pack','index.pck']});
    const limit=performance.now()+20000;
    while(!overlay && performance.now()<limit) await nextFrame();
    if(!overlay) throw Error('The opening scene did not initialize');
    await nextFrame();await nextFrame();
    if (needed.includes('core')) hide();
  }
  start().catch(error=>failure(error,reload));
})();
