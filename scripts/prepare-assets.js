const fs = require('fs');
const path = require('path');
const sharp = require('sharp');

const root = path.join(__dirname, '..');
const wwwMerch = path.join(root, 'www', 'merch');
const flMerch = path.join(root, 'flutter_app', 'assets', 'merch');
const wwwIcons = path.join(root, 'www', 'icons');
const resOutBase = path.join(root, 'builds', 'android-icons');

fs.mkdirSync(wwwMerch, { recursive: true });
fs.mkdirSync(flMerch, { recursive: true });
fs.mkdirSync(wwwIcons, { recursive: true });
fs.mkdirSync(resOutBase, { recursive: true });

async function splitTwoSidedShirt(srcFile, splitX, frontName, backName) {
  const srcPath = path.join(root, 'assets', srcFile);
  const img = sharp(srcPath);
  const meta = await img.metadata();
  const { data } = await sharp(srcPath).raw().toBuffer({ resolveWithObject: true });
  const bg = { r: data[0], g: data[1], b: data[2], alpha: 1 };

  const makeSquare = async (left, width, outName) => {
    const cropped = await sharp(srcPath)
      .extract({ left, top: 0, width, height: meta.height })
      .resize(760, 760, { fit: 'contain', background: bg })
      .extend({ top: 20, bottom: 20, left: 20, right: 20, background: bg })
      .jpeg({ quality: 90 })
      .toBuffer();
    fs.writeFileSync(path.join(wwwMerch, outName), cropped);
    fs.writeFileSync(path.join(flMerch, outName), cropped);
  };

  await makeSquare(0, splitX, frontName);
  await makeSquare(splitX, meta.width - splitX, backName);
}

async function copySingleMerch(srcFile, outName) {
  const srcPath = path.join(root, 'assets', srcFile);
  const buf = await sharp(srcPath)
    .resize(800, 800, { fit: 'cover' })
    .jpeg({ quality: 90 })
    .toBuffer();
  fs.writeFileSync(path.join(wwwMerch, outName), buf);
  fs.writeFileSync(path.join(flMerch, outName), buf);
}

/**
 * Flood-fills neutral grey/white checkerboard pixels connected to image borders
 * so the mascot's rounded icon + ears/flowers remain crisp with transparent corners.
 */
async function extractCleanIconPng(srcFile) {
  const srcPath = path.join(root, 'assets', srcFile);
  const { data, info } = await sharp(srcPath).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const w = info.width;
  const h = info.height;
  const visited = new Uint8Array(w * h);
  const queue = new Int32Array(w * h);
  let head = 0;
  let tail = 0;

  const isCheckerPixel = (idx) => {
    const o = idx * 4;
    const r = data[o];
    const g = data[o + 1];
    const b = data[o + 2];
    const max = Math.max(r, g, b);
    const min = Math.min(r, g, b);
    return (max - min) <= 22 && min >= 170;
  };

  const push = (x, y) => {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    const idx = y * w + x;
    if (visited[idx]) return;
    if (!isCheckerPixel(idx)) return;
    visited[idx] = 1;
    queue[tail++] = idx;
  };

  for (let x = 0; x < w; x++) {
    push(x, 0);
    push(x, h - 1);
  }
  for (let y = 0; y < h; y++) {
    push(0, y);
    push(w - 1, y);
  }

  while (head < tail) {
    const idx = queue[head++];
    data[idx * 4 + 3] = 0;
    const x = idx % w;
    const y = (idx - x) / w;
    push(x - 1, y);
    push(x + 1, y);
    push(x, y - 1);
    push(x, y + 1);
  }

  // Soften 1px fringe on neighbors of transparent pixels
  for (let y = 1; y < h - 1; y++) {
    for (let x = 1; x < w - 1; x++) {
      const idx = y * w + x;
      if (visited[idx]) continue;
      if (visited[idx - 1] || visited[idx + 1] || visited[idx - w] || visited[idx + w]) {
        const o = idx * 4;
        const max = Math.max(data[o], data[o + 1], data[o + 2]);
        const min = Math.min(data[o], data[o + 1], data[o + 2]);
        if (max - min <= 26 && min >= 150) {
          data[o + 3] = 90;
        }
      }
    }
  }

  return sharp(data, { raw: { width: w, height: h, channels: 4 } }).png().toBuffer();
}

const MIPMAPS = [
  { dir: 'mipmap-mdpi', legacy: 48, adaptive: 108 },
  { dir: 'mipmap-hdpi', legacy: 72, adaptive: 162 },
  { dir: 'mipmap-xhdpi', legacy: 96, adaptive: 216 },
  { dir: 'mipmap-xxhdpi', legacy: 144, adaptive: 324 },
  { dir: 'mipmap-xxxhdpi', legacy: 192, adaptive: 432 },
];

async function generateAndroidVariant(srcFile, previewName, variantKey, bgColor) {
  const cleanPng = await extractCleanIconPng(srcFile);

  // 256x256 web preview
  await sharp(cleanPng)
    .resize(256, 256, { fit: 'contain', background: { r: 0, g: 0, b: 0, alpha: 0 } })
    .png()
    .toFile(path.join(wwwIcons, previewName));

  // Android mipmap resources
  const varDir = path.join(resOutBase, variantKey);
  for (const m of MIPMAPS) {
    const outDir = path.join(varDir, m.dir);
    fs.mkdirSync(outDir, { recursive: true });

    // Legacy square & round icons
    const legacyBuf = await sharp(cleanPng)
      .resize(m.legacy, m.legacy, { fit: 'contain', background: { r: 0, g: 0, b: 0, alpha: 0 } })
      .png()
      .toBuffer();
    fs.writeFileSync(path.join(outDir, 'ic_launcher.png'), legacyBuf);
    fs.writeFileSync(path.join(outDir, 'ic_launcher_round.png'), legacyBuf);

    // Adaptive foreground (mascot fitted inside safe zone ~74%)
    const fgInner = Math.round(m.adaptive * 0.74);
    const pad = Math.floor((m.adaptive - fgInner) / 2);
    const fgPadRight = m.adaptive - fgInner - pad;
    await sharp(cleanPng)
      .resize(fgInner, fgInner, { fit: 'contain', background: { r: 0, g: 0, b: 0, alpha: 0 } })
      .extend({
        top: pad,
        bottom: fgPadRight,
        left: pad,
        right: fgPadRight,
        background: { r: 0, g: 0, b: 0, alpha: 0 },
      })
      .png()
      .toFile(path.join(outDir, 'ic_launcher_foreground.png'));

    // Adaptive background solid/rich matching color
    await sharp({
      create: {
        width: m.adaptive,
        height: m.adaptive,
        channels: 4,
        background: bgColor,
      },
    })
      .png()
      .toFile(path.join(outDir, 'ic_launcher_background.png'));
  }
}

(async () => {
  await splitTwoSidedShirt('black.jpg', 606, 'tee-black-front.jpg', 'tee-black-back.jpg');
  await splitTwoSidedShirt('white.jpg', 611, 'tee-white-front.jpg', 'tee-white-back.jpg');
  await splitTwoSidedShirt('white1.jpg', 610, 'tee-white1-front.jpg', 'tee-white1-back.jpg');
  await copySingleMerch('sharf.jpg', 'scarf.jpg');
  await copySingleMerch('pencil.jpg', 'pencil.jpg');

  // Generate launcher-1, launcher-2, launcher-3 previews & Android mipmap sets:
  // icon1 -> launcher-1.png (dark / Cyber-Tashkent)
  // icon2 -> launcher-2.png (eco / Emerald Sprout - base icon.jpg)
  // icon3 -> launcher-3.png (sun / Sun Shield)
  await generateAndroidVariant('icon1.jpg', 'launcher-1.png', 'dark', '#0E2433');
  await generateAndroidVariant('icon2.jpg', 'launcher-2.png', 'eco', '#1B5E3C');
  await generateAndroidVariant('icon3.jpg', 'launcher-3.png', 'sun', '#1F7A52');

  console.log('All merch images and 3 launcher icon sets prepared successfully.');
})();
