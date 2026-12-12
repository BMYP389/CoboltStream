// Small static server for the admin studio page. No dependencies.
// Usage: npm run studio
// Stop: Ctrl+C. Set PORT to change the port, set NO_OPEN=1 to skip the browser.
const http = require('http');
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const ROOT = path.resolve(__dirname, '..');
const WANTED_PORT = Number(process.env.PORT);
const START_PORT = Number.isInteger(WANTED_PORT) && WANTED_PORT > 0 ? WANTED_PORT : 4321;
const OPEN_BROWSER = process.env.NO_OPEN !== '1';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
  '.xml': 'application/xml; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
  '.woff2': 'font/woff2',
  '.mp3': 'audio/mpeg',
};

function send(res, status, filePath) {
  res.writeHead(status, {
    'Content-Type': TYPES[path.extname(filePath).toLowerCase()] || 'application/octet-stream',
    'Cache-Control': 'no-store',
  });
  res.end(fs.readFileSync(filePath));
}

function notFound(res) {
  const page = path.join(ROOT, '404.html');
  if (fs.existsSync(page)) return send(res, 404, page);
  res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
  res.end('Not found');
}

function resolveFile(pathname) {
  let rel;
  try {
    rel = decodeURIComponent(pathname);
  } catch {
    return null; // Bad percent-encoding: treat it as a missing page.
  }
  if (rel.endsWith('/')) rel += 'index.html';
  const file = path.resolve(ROOT, '.' + rel);
  if (file !== ROOT && !file.startsWith(ROOT + path.sep)) return null;
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) return null;
  return file;
}

function openBrowser(target) {
  const cmd =
    process.platform === 'win32'
      ? { file: 'cmd', args: ['/c', 'start', '', target] }
      : process.platform === 'darwin'
        ? { file: 'open', args: [target] }
        : { file: 'xdg-open', args: [target] };
  try {
    const child = spawn(cmd.file, cmd.args, { detached: true, stdio: 'ignore', windowsHide: true });
    child.on('error', () => {});
    child.unref();
  } catch {
    // The address is printed below, so a missing browser command is not fatal.
  }
}

function listen(port, triesLeft) {
  const server = http.createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      res.writeHead(405, { Allow: 'GET, HEAD' });
      return res.end();
    }
    const { pathname } = new URL(req.url, 'http://127.0.0.1');
    const file = resolveFile(pathname);
    if (!file) return notFound(res);
    try {
      send(res, 200, file);
    } catch (err) {
      console.error('read failed:', file, err.message);
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Read failed');
    }
  });

  server.on('error', (err) => {
    if (err.code === 'EADDRINUSE' && triesLeft > 0) {
      return listen(port + 1, triesLeft - 1);
    }
    console.error('server error:', err.message);
    process.exit(1);
  });

  server.listen(port, '127.0.0.1', () => {
    const address = `http://127.0.0.1:${server.address().port}/studio.html`;
    console.log('');
    console.log('CoboltStream studio is running.');
    console.log(`  Open: ${address}`);
    console.log('  Stop: Ctrl+C');
    console.log('');
    if (OPEN_BROWSER) openBrowser(address);
  });
}

listen(START_PORT, 10);
