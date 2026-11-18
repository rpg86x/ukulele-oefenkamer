// Tekent het logo van Ukelele Oefenkamer en schrijft icon.ico (16-256 px) en logo.png.
// Geen afhankelijkheden: eigen rasterizer met 4x4 supersampling en PNG-codering via zlib.
const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');

// Ontwerp in eenheden 0..1: ronde tegel in zeegroen, een houten ukelele schuin over het vlak met roze klankgat.
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
function rot(x, y) { const c = Math.cos(-0.6), s = Math.sin(-0.6), dx = x - 0.5, dy = y - 0.5; return [0.5 + dx * c - dy * s, 0.5 + dx * s + dy * c]; }
function sample(x, y) {
  if (Math.hypot(x - 0.5, y - 0.5) > 0.49) return null;
  let c = mix([0.07, 0.24, 0.24], [0.04, 0.13, 0.14], Math.hypot(x - 0.4, y - 0.35) * 1.4);
  const [u, v] = rot(x, y);
  // Hals en kop
  if (Math.abs(u - 0.5) < 0.045 && v > 0.08 && v < 0.5) c = v < 0.18 ? [0.36, 0.2, 0.09] : [0.55, 0.33, 0.16];
  // Body: twee cirkels, onder de grootste
  if (Math.hypot(u - 0.5, v - 0.72) < 0.2 || Math.hypot(u - 0.5, v - 0.5) < 0.14) c = mix([0.86, 0.6, 0.34], [0.62, 0.38, 0.17], Math.hypot(u - 0.44, v - 0.6) * 2.2);
  if (Math.hypot(u - 0.5, v - 0.6) < 0.065) c = [0.84, 0.2, 0.37];
  if (Math.abs(u - 0.5) < 0.055 && Math.abs(v - 0.8) < 0.012) c = [0.25, 0.14, 0.06];
  // Snaren
  for (const o of [-0.022, -0.008, 0.008, 0.022]) if (Math.abs(u - 0.5 - o) < 0.003 && v > 0.12 && v < 0.8) c = [0.97, 0.94, 0.88];
  return [...c, 1];
}

function render(size) {
  const ss = 4, px = Buffer.alloc(size * size * 4);
  for (let j = 0; j < size; j++) {
    for (let i = 0; i < size; i++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sj = 0; sj < ss; sj++) {
        for (let si = 0; si < ss; si++) {
          const s = sample((i + (si + 0.5) / ss) / size, (j + (sj + 0.5) / ss) / size);
          if (!s) continue;
          r += s[0] * s[3]; g += s[1] * s[3]; b += s[2] * s[3]; a += s[3];
        }
      }
      const o = (j * size + i) * 4, n = ss * ss;
      px[o] = a ? Math.round((r / a) * 255) : 0;
      px[o + 1] = a ? Math.round((g / a) * 255) : 0;
      px[o + 2] = a ? Math.round((b / a) * 255) : 0;
      px[o + 3] = Math.round((a / n) * 255);
    }
  }
  return px;
}

function png(size, rgba) {
  const chunk = (type, data) => {
    const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
    const td = Buffer.concat([Buffer.from(type), data]);
    const crc = Buffer.alloc(4); crc.writeUInt32BE(zlib.crc32(td) >>> 0);
    return Buffer.concat([len, td, crc]);
  };
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0); ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; ihdr[9] = 6; // 8 bit, RGBA
  const raw = Buffer.alloc((size * 4 + 1) * size);
  for (let y = 0; y < size; y++) rgba.copy(raw, y * (size * 4 + 1) + 1, y * size * 4, (y + 1) * size * 4);
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0)),
  ]);
}

// ICO-bestand met ingebedde PNG's (ondersteund sinds Windows Vista)
function ico(images) {
  const head = Buffer.alloc(6 + images.length * 16);
  head.writeUInt16LE(0, 0); head.writeUInt16LE(1, 2); head.writeUInt16LE(images.length, 4);
  let offset = head.length;
  images.forEach(({ size, data }, i) => {
    const e = 6 + i * 16;
    head[e] = size >= 256 ? 0 : size; head[e + 1] = size >= 256 ? 0 : size;
    head.writeUInt16LE(1, e + 4); head.writeUInt16LE(32, e + 6);
    head.writeUInt32LE(data.length, e + 8); head.writeUInt32LE(offset, e + 12);
    offset += data.length;
  });
  return Buffer.concat([head, ...images.map(x => x.data)]);
}

const images = [256, 64, 48, 32, 24, 16].map(size => ({ size, data: png(size, render(size)) }));
fs.writeFileSync(path.join(__dirname, 'icon.ico'), ico(images));
fs.writeFileSync(path.join(__dirname, 'logo.png'), images[0].data);
console.log('icon.ico en logo.png gemaakt');
