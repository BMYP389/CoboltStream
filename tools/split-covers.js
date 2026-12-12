// Move cover pictures out of catalog.json and various-artists.json into
// covers/tracks/<track-id>.jpg, and put the path in the JSON instead.
// Run: npm run covers   (the pre-commit hook runs it too)
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const DIR = path.join(ROOT, 'covers', 'tracks');
const FILES = ['catalog.json', 'various-artists.json'];
const EXT = { 'image/jpeg': 'jpg', 'image/jpg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };

let saved = 0;

function splitFile(name) {
  const file = path.join(ROOT, name);
  if (!fs.existsSync(file)) return 0;

  const text = fs.readFileSync(file, 'utf8');
  const data = JSON.parse(text);
  if (!Array.isArray(data.tracks) || data.tracks.length === 0) return 0;

  let count = 0;
  for (const track of data.tracks) {
    const cover = track.cover;
    if (typeof cover !== 'string' || !cover.startsWith('data:image/')) continue;

    const mime = cover.slice(5, cover.indexOf(';'));
    const ext = EXT[mime] || 'jpg';
    const id = String(track.id || '').replace(/[^A-Za-z0-9_-]/g, '_') || `cover-${count + 1}`;
    const rel = `covers/tracks/${id}.${ext}`;

    fs.mkdirSync(DIR, { recursive: true });
    fs.writeFileSync(path.join(ROOT, rel), Buffer.from(cover.split(',')[1], 'base64'));

    saved += cover.length;
    track.cover = rel;
    count += 1;
  }

  if (count > 0) {
    fs.writeFileSync(file, JSON.stringify(data, null, 2) + '\n');
    console.log(`${name}: moved ${count} cover${count === 1 ? '' : 's'} to covers/tracks/`);
  }
  return count;
}

let total = 0;
for (const name of FILES) total += splitFile(name);

if (total === 0) {
  console.log('covers: nothing to move, all covers are files or presets');
} else {
  console.log(`covers: ${total} moved, about ${Math.round(saved / 1024)} KB left the JSON files`);
}
