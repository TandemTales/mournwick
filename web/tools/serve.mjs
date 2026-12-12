// Local loopback-only preview for the packaged version. There is no backend.
import http from 'node:http';
import { spawn } from 'node:child_process';
import { createReadStream, statSync, readdirSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL(process.argv[3]==='--preview'?'../qa/preview/':'../site/', import.meta.url));
const port = Number(process.argv[2] ?? 8811);
const types = {
  '.html':'text/html; charset=utf-8', '.css':'text/css; charset=utf-8', '.js':'text/javascript; charset=utf-8',
  '.pck':'application/octet-stream', '.wasm':'application/wasm', '.png':'image/png', '.svg':'image/svg+xml',
  '.ttf':'font/ttf', '.txt':'text/plain; charset=utf-8', '.bin':'application/octet-stream',
  '.json':'application/json', '.ico':'image/x-icon', '.woff2':'font/woff2'
};
if (!Number.isInteger(port) || port < 1024 || port > 65535) throw new Error('Use a port from 1024 through 65535.');
const address = 'http://127.0.0.1:' + port + '/';
function launch() {
  if (process.platform==='win32' && process.argv.includes('--open')) {
    spawn('rundll32.exe',['url.dll,FileProtocolHandler',address],{stdio:'ignore',windowsHide:true,detached:true}).unref();
  }
}
const server = http.createServer((req, res) => {
  const reject = code => { res.writeHead(code); res.end(); };
  if (![ '127.0.0.1:' + port, 'localhost:' + port ].includes(req.headers.host)) return reject(403);
  if (!['GET', 'HEAD'].includes(req.method)) return reject(405);
  const url = req.url.split('?')[0];
  const file = url === '/' ? 'index.html' : url.slice(1);
  if (!/^\w[\w.-]*$/.test(file) || !Object.hasOwn(types,path.extname(file))) return reject(404);
  const full = path.join(root,file);
  const st = statSync(full, {throwIfNoEntry: false});
  if (!st?.isFile()) return reject(404);
  const tag = '"' + st.size + '-' + st.mtimeMs + '"';
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('X-Content-Type-Options','nosniff');
  res.setHeader('X-Mournwick','Web');
  res.setHeader('ETag', tag);
  if (req.headers['if-none-match'] === tag) return reject(304);
  res.setHeader('Content-Type',types[path.extname(file)]);
  res.setHeader('Content-Length',st.size);
  if (req.method === 'HEAD') return res.end();
  const stream = createReadStream(full);
  stream.on('error',() => res.destroy());
  res.on('close',() => stream.destroy());
  stream.pipe(res);
});
server.on('error', async err => {
  if (err.code==='EADDRINUSE' && process.argv.includes('--open')) {
    try {
      const reply=await fetch(address,{method:'HEAD',redirect:'error',signal:AbortSignal.timeout(2000)});
      if (reply.ok && reply.headers.get('X-Mournwick')==='Web') {
        console.log('Mournwick is already running at '+address);
        launch();
        return;
      }
    } catch {}
  }
  console.error(err.code === 'EADDRINUSE' ? 'Port ' + port + ' is already in use.' : err.message);
  process.exitCode = 1;
});
if (!readdirSync(root).includes('index.html')) throw new Error('Missing site/index.html. Build the game first.');
server.listen(port,'127.0.0.1',() => {
  console.log('Mournwick is ready at ' + address);
  console.log('Leave this window open while playing. Press Ctrl+C to stop the server.');
  launch();
});

