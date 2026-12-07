// Копирует библиотеки карты и 3D в www/vendor, чтобы приложение работало без CDN.
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const nm = p => path.join(root, 'node_modules', p);
const out = path.join(root, 'www', 'vendor');
fs.mkdirSync(path.join(out, 'images'), { recursive: true });

const files = [
  ['leaflet/dist/leaflet.js', 'leaflet.js'],
  ['leaflet/dist/leaflet.css', 'leaflet.css'],
  ['leaflet-draw/dist/leaflet.draw.js', 'leaflet.draw.js'],
  ['leaflet-draw/dist/leaflet.draw.css', 'leaflet.draw.css'],
  ['@turf/turf/turf.min.js', 'turf.min.js'],
  ['three/build/three.min.js', 'three.min.js'],
  ['three/examples/js/controls/OrbitControls.js', 'OrbitControls.js'],
];
for (const [src, dst] of files) {
  fs.copyFileSync(nm(src), path.join(out, dst));
  console.log('✓', dst);
}
for (const dir of ['leaflet/dist/images', 'leaflet-draw/dist/images']) {
  const d = nm(dir);
  if (!fs.existsSync(d)) continue;
  for (const f of fs.readdirSync(d)) fs.copyFileSync(path.join(d, f), path.join(out, 'images', f));
}
console.log('Библиотеки скопированы в www/vendor');
