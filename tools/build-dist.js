// Builds the public site into dist/.
// The page comes from studio.html with the admin parts removed, so the
// published file holds no admin views, buttons or code.
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const dist = path.join(root, 'dist');

function fail(message) {
  console.error('build failed: ' + message);
  process.exit(1);
}

// Remove one element and its content by id. Nested tags of the same name are counted.
function removeElement(html, tag, id) {
  const open = new RegExp('<' + tag + '\\b[^>]*\\bid="' + id + '"[^>]*>', 'i');
  const found = open.exec(html);
  if (!found) return html;
  const start = found.index;
  const token = new RegExp('<' + tag + '\\b|</' + tag + '\\s*>', 'gi');
  token.lastIndex = start;
  let depth = 0;
  let hit;
  while ((hit = token.exec(html))) {
    depth += hit[0][1] === '/' ? -1 : 1;
    if (depth === 0) {
      return html.slice(0, start) + html.slice(hit.index + hit[0].length);
    }
  }
  fail('no closing tag for <' + tag + ' id="' + id + '">');
}

// Drop HTML comments, but keep everything inside <script> unchanged.
function stripComments(html) {
  let out = '';
  let i = 0;
  for (;;) {
    const start = html.indexOf('<script', i);
    if (start === -1) return out + html.slice(i).replace(/<!--[\s\S]*?-->/g, '');
    out += html.slice(i, start).replace(/<!--[\s\S]*?-->/g, '');
    const end = html.indexOf('</script>', start);
    if (end === -1) return out + html.slice(start);
    out += html.slice(start, end + 9);
    i = end + 9;
  }
}

const ADMIN_PARTS = [
  ['script', 'adminScript'],
  ['section', 'view-upload'],
  ['section', 'view-share'],
  ['button', 'navUploadBtn'],
  ['button', 'navShareBtn'],
  ['button', 'mobileNavUploadBtn'],
  ['button', 'mobileNavShareBtn'],
  ['div', 'modeSwitcherCard'],
  ['button', 'mobileModeBtn'],
  ['button', 'headerUploadBtn'],
  ['button', 'editProfileBtn'],
  ['button', 'emptyUploadBtn'],
  ['button', 'emptyVariousUploadBtn'],
  ['div', 'profileModal'],
  ['div', 'editTrackModal']
];

const COPIES = [
  'favicon.png',
  'og-image.jpg',
  'robots.txt',
  'sitemap.xml',
  'catalog.json',
  'various-artists.json',
  'assets',
  'tracks',
  'covers'
];

const source = path.join(root, 'studio.html');
if (!fs.existsSync(source)) fail('studio.html is missing');
if (!fs.existsSync(path.join(root, 'assets', 'tailwind.css'))) fail('assets/tailwind.css is missing');

let html = fs.readFileSync(source, 'utf8');

const flag = 'const PUBLIC_LISTENER_ONLY = false;';
if (!html.includes(flag)) fail('listener flag not found in studio.html');
html = html.replace(flag, 'const PUBLIC_LISTENER_ONLY = true;');

html = stripComments(html);
for (const [tag, id] of ADMIN_PARTS) html = removeElement(html, tag, id);
html = html.replace(/\n{3,}/g, '\n\n');

const left = ADMIN_PARTS.filter(([, id]) => html.includes('id="' + id + '"'));
if (left.length) fail('admin parts left in the page: ' + left.map(([, id]) => id).join(', '));
if (html.includes('const PUBLIC_LISTENER_ONLY = false;')) fail('listener flag is still false');

fs.rmSync(dist, { recursive: true, force: true });
fs.mkdirSync(dist, { recursive: true });
fs.writeFileSync(path.join(dist, 'index.html'), html);

for (const name of COPIES) {
  const from = path.join(root, name);
  if (!fs.existsSync(from)) fail('missing file to copy: ' + name);
  fs.cpSync(from, path.join(dist, name), { recursive: true });
}

const size = (fs.statSync(path.join(dist, 'index.html')).size / 1024).toFixed(0);
console.log('dist/index.html written: ' + size + ' KB');
console.log('copied: ' + COPIES.join(', '));
console.log('admin parts removed: ' + ADMIN_PARTS.length);
