// Split Godot 4.7's local, unencrypted v4 export into ordinary mountable packs.
// The asset payloads and path metadata are copied verbatim. No texture or
// audio transcodes. All emitted packs are parsed and rechecked before release.
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, readdirSync } from 'node:fs';
import { gzipSync, gunzipSync } from 'node:zlib';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

const root = fileURLToPath(new URL('../',import.meta.url));
const src = path.join(root,'qa','raw');
const out = path.resolve(process.argv[2] || path.join(root,'qa','preview'));
const file = n => path.join(out,n);
const read = name => readFileSync(path.join(src,name));
const hash = b => createHash('sha256').update(b).digest('hex');
const packed = read('index.pck');
const base = 112;
const align = n => Math.ceil(n/16)*16;
function entries(pck) {
  assert.equal(pck.toString('ascii',0,4),'GDPC');
  assert.equal(pck.readUInt32LE(4),4);
  assert.equal(pck.readUInt32LE(20),2);
  assert.equal(Number(pck.readBigUInt64LE(24)),base);
  let p = Number(pck.readBigUInt64LE(32));
  let count = pck.readUInt32LE(p);
  p += 4;
  const files = new Map();
  for(let k=0;k<count;k++) {
    const start = p, length = pck.readUInt32LE(p);
    p += 4;
    const name = pck.toString('utf8',p,p+length).replace(/\0+$/,'');
    p += length;
    const offset = base + Number(pck.readBigUInt64LE(p));
    const size = Number(pck.readBigUInt64LE(p+8));
    assert.equal(pck.readUInt32LE(p+32),0);
    assert(!files.has(name) && offset+size<=pck.length);
    const data = pck.subarray(offset,offset+size);
    const md5 = createHash('md5').update(data).digest();
    assert(md5.equals(pck.subarray(p+16,p+32)),name+' has an invalid checksum');
    p += 36;
    files.set(name,{name,data,header:pck.subarray(start,p)});
  }
  assert.equal(p,pck.length);
  return files;
}
function buildPack(items) {
  let directory = base, tableSize = 4;
  for(const f of items) { directory += align(f.data.length); tableSize += f.header.length; }
  const dest = Buffer.alloc(directory+tableSize);
  packed.copy(dest,0,0,base);
  dest.writeBigUInt64LE(BigInt(directory),32);
  dest.writeUInt32LE(items.length,directory);
  let pos=base, index=directory+4;
  for(const {header,data} of items) {
    data.copy(dest,pos);
    header.copy(dest,index);
    index += header.length;
    dest.writeBigUInt64LE(BigInt(pos-base),index-36);
    pos += align(data.length);
  }
  assert.equal(pos,directory);
  return dest;
}

const original=entries(packed), groups=new Map(), checked=new Set();
for (const f of original.values()) {
  const m = f.name.match(/^\.godot\/imported\/(\w+)\.(png|ogg)-[a-f\d]+\.(ctex|oggvorbisstr)$/);
  let group='core';
  if (m && !['cover','relics','vespers','rain'].includes(m[1])) group=(m[2]==='png'?'art-':'song-')+m[1];
  if(!groups.has(group)) groups.set(group,[]);
  groups.get(group).push(f);
}
mkdirSync(out,{recursive:true});
const manifest={};
function emit(name,raw,compress=false) {
  const bytes = compress ? gzipSync(raw,{level:9}) : raw;
  const digest = hash(bytes);
  const filename = name+'-'+digest.slice(0,14)+'.bin';
  writeFileSync(file(filename),bytes);
  const stored=readFileSync(file(filename));
  assert((compress ? gunzipSync(stored) : stored).equals(raw));
  manifest[name]=[filename,bytes.length,digest,compress];
}
for (const [group,items] of groups) {
  const block = buildPack(items);
  for(const [name,f] of entries(block)) {
    assert(!checked.has(name));
    assert(original.get(name).data.equals(f.data));
    checked.add(name);
  }
  emit(group,block,group==='core');
}
assert.equal(checked.size,original.size);
emit('engine',read('index.wasm'),true);
const config = JSON.parse(read('index.html').toString().match(/const GODOT_CONFIG = (.+);/)[1]);
assert(read('index.html').toString().includes('const GODOT_THREADS_ENABLED = false;'));
delete config.fileSizes;
const runtime=read('index.js').toString();
const wasmLine = /loadPromise = preloader\.loadPromise\(\x60\$\{loadPath\}\.wasm\x60, size, true\);/g;
assert.equal(runtime.match(wasmLine)?.length,1,'Review Godot engine loader after upgrades');
// Pass Godot the decompressed application/wasm response. Keeping gzip bytes
// in a .bin also works on hosts without custom MIME and encoding settings.
const js=runtime.replace(wasmLine,'loadPromise = window.Mournwick.loadWasm();');
const runtimeName='engine-'+hash(js).slice(0,14)+'.js';
writeFileSync(file(runtimeName),js);
for (const name of readdirSync(src)) {
  if (name.includes('.audio.') || name.endsWith('icon.png')) copyFileSync(path.join(src,name),file(name));
}
for (const name of ['Cinzel.ttf','Spectral-Italic.ttf']) copyFileSync(path.join(root,'game','type',name),file(name));
copyFileSync(path.join(root,'game','seal.svg'),file('seal.svg'));
copyFileSync(path.join(root,'shell','notices.txt'),file('notices.txt'));
const html=readFileSync(path.join(root,'shell','index.html'),'utf8')
  .replace('%GODOT_RUNTIME%',runtimeName)
  .replace('%GODOT_CONFIG%',JSON.stringify(config))
  .replace('%DELIVERY%',JSON.stringify(manifest))
  .replace('%BROWSER_JS%',()=>readFileSync(path.join(root,'shell','player.js'),'utf8'));
assert(!html.includes('%GODOT_'));
writeFileSync(file('index.html'),html);
console.log('Verified',checked.size,'unchanged Godot files in',groups.size,'packs.');
console.log('Cold load',manifest.core[1]+manifest.engine[1],'bytes of game and engine. Largest resource',Math.max(...Object.values(manifest).map(r=>r[1])),'bytes.');

