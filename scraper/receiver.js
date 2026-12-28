// Local receiver: the in-browser fetcher (running on hltv.org via the Claude Chrome extension)
// POSTs raw page HTML here, and we cache it to data/html/ so parsing can run offline.
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 8787;
const OUT_DIR = path.join(__dirname, '..', 'data', 'html');

const CORS = {
  'Access-Control-Allow-Origin': 'https://www.hltv.org',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, X-Page-Path',
  'Access-Control-Allow-Private-Network': 'true',
};

// /matches/2400581/m80-vs-100-thieves-...  ->  matches__2400581__m80-vs-100-thieves-....html
function fileNameFor(pagePath) {
  const clean = pagePath.replace(/^\/+/, '').replace(/[?&=]/g, '_').replace(/\//g, '__');
  return clean.slice(0, 200) + '.html';
}

http
  .createServer((req, res) => {
    if (req.method === 'OPTIONS') {
      res.writeHead(204, CORS);
      return res.end();
    }
    if (req.method === 'GET' && req.url.startsWith('/exists')) {
      const p = new URL(req.url, 'http://x').searchParams.get('path');
      const exists = fs.existsSync(path.join(OUT_DIR, fileNameFor(p)));
      res.writeHead(200, { ...CORS, 'Content-Type': 'application/json' });
      return res.end(JSON.stringify({ exists }));
    }
    // the next batch of paths to fetch, written by `node scraper/build-queue.js <mode> > data/queue.json`
    if (req.method === 'GET' && req.url === '/queue') {
      res.writeHead(200, { ...CORS, 'Content-Type': 'application/json' });
      return res.end(fs.readFileSync(path.join(__dirname, '..', 'data', 'queue.json')));
    }
    if (req.method === 'POST' && req.url === '/save') {
      const pagePath = req.headers['x-page-path'];
      let body = '';
      req.on('data', (c) => (body += c));
      req.on('end', () => {
        fs.mkdirSync(OUT_DIR, { recursive: true });
        const file = fileNameFor(pagePath);
        fs.writeFileSync(path.join(OUT_DIR, file), body);
        console.log(`saved ${file} (${body.length} bytes)`);
        res.writeHead(200, { ...CORS, 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true, file }));
      });
      return;
    }
    res.writeHead(404, CORS);
    res.end();
  })
  .listen(PORT, () => console.log(`receiver listening on http://localhost:${PORT}`));
