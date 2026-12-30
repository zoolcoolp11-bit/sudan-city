// Generates the app icons (192 main, 432 adaptive foreground, 432 background)
// with zero dependencies. Runs in the Android build before Godot imports the project.
const fs = require("fs");
const zlib = require("zlib");

function crc32(buf) {
  let c, crc = 0xffffffff;
  for (let n = 0; n < buf.length; n++) {
    c = (crc ^ buf[n]) & 0xff;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    crc = (crc >>> 8) ^ c;
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const t = Buffer.from(type, "ascii");
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([t, data])), 0);
  return Buffer.concat([len, t, data, crc]);
}

function encodePNG(width, height, rgba) {
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (width * 4 + 1)] = 0;
    rgba.copy(raw, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk("IHDR", ihdr),
    chunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

const SKYLINE = [[34,320],[34,270],[58,270],[58,246],[82,246],[82,286],[106,286],[106,258],[130,258],[130,300],[156,300],[156,232],[178,232],[178,300],[254,300],[254,244],[276,244],[276,214],[300,214],[300,280],[324,280],[324,252],[348,252],[348,288],[372,288],[372,262],[398,262],[398,320]];
const TOWER = [[178,322],[196,282],[204,282],[204,140],[170,122],[168,112],[204,96],[262,112],[262,122],[228,140],[228,282],[236,282],[254,322]];

function inPoly(x, y, poly) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const xi = poly[i][0], yi = poly[i][1], xj = poly[j][0], yj = poly[j][1];
    if (((yi > y) !== (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) inside = !inside;
  }
  return inside;
}

function scenePixels(size, transparent, scale) {
  const SS = 2;
  const S = size * SS;
  const acc = new Float64Array(size * size * 4);
  const cxs = S / 2, cys = S / 2;
  const k = (S / 432) * scale;
  const mapX = x => cxs + (x - 216) * k;
  const mapY = y => cys + (y - 216) * k;
  const sunCx = mapX(216), sunCy = mapY(206), sunR = 66 * k;
  for (let py = 0; py < S; py++) {
    for (let px = 0; px < S; px++) {
      const dx = (px - cxs) / k + 216;
      const dy = (py - cys) / k + 216;
      let r = 0, g = 0, b = 0, a = 0;
      if (!transparent) {
        const t = Math.min(1, Math.max(0, dy / 432));
        r = 12 + (54 - 12) * t * t;
        g = 10 + (18 - 10) * t * t;
        b = 9 + (12 - 9) * t * t;
        a = 255;
      }
      const dist = Math.hypot(px - sunCx, py - sunCy) / (sunR / 66);
      const glow = Math.exp(-Math.pow(dist / 155, 2)) * 0.85;
      if (glow > 0.004) {
        const ga = Math.min(1, glow);
        r = r * (1 - ga) + 255 * ga * 0.92;
        g = g * (1 - ga) + 106 * ga * 0.92;
        b = b * (1 - ga) + 26 * ga * 0.92;
        if (transparent) a = Math.max(a, Math.round(255 * ga));
      }
      if (dist <= 66) {
        const inner = Math.max(0, 1 - dist / 66);
        r = 255; g = 150 + 70 * inner; b = 46 + 90 * inner; a = 255;
      }
      if (dy < 322 && dy > 150 && inPoly(dx, dy, SKYLINE)) {
        r = 24; g = 16; b = 11; a = 255;
      }
      if (inPoly(dx, dy, TOWER)) {
        r = 16; g = 11; b = 8; a = 255;
      }
      const ex = (dx - 216) / 32, ey = (dy - 114) / 14;
      const ed = Math.hypot(ex, ey);
      if (Math.abs(ed - 1) < 0.09 && dy < 135) {
        r = 255; g = 176; b = 70; a = 255;
      }
      if (dx > 214.6 && dx < 217.4 && dy > 52 && dy <= 100) {
        r = 255; g = 196; b = 96; a = 255;
      }
      if (((dx > 203.4 && dx < 204.6) || (dx > 227.4 && dx < 228.4)) && dy > 140 && dy < 282) {
        r = 235; g = 140; b = 50; a = 255;
      }
      const nileTop = 330 + 8 * Math.sin(dx * 0.045);
      if (dy > nileTop && dy < 430) {
        r = 14; g = 58; b = 84; a = 255;
      }
      for (let w = 0; w < 3; w++) {
        const yb = 352 + w * 22 + 5 * Math.sin(dx * 0.06 + w * 1.4);
        if (Math.abs(dy - yb) < (w === 0 ? 2.4 : 1.7) && dy > nileTop) {
          r = 86; g = 168; b = 198; a = Math.round(w === 0 ? 210 : 140);
        }
      }
      const o = (Math.floor(py / SS) * size + Math.floor(px / SS)) * 4;
      acc[o] += r; acc[o + 1] += g; acc[o + 2] += b; acc[o + 3] += a;
    }
  }
  const out = Buffer.alloc(size * size * 4);
  const n = SS * SS;
  for (let i = 0; i < size * size; i++) {
    out[i * 4] = Math.round(acc[i * 4] / n);
    out[i * 4 + 1] = Math.round(acc[i * 4 + 1] / n);
    out[i * 4 + 2] = Math.round(acc[i * 4 + 2] / n);
    out[i * 4 + 3] = Math.round(acc[i * 4 + 3] / n);
  }
  return out;
}

fs.writeFileSync("icon_192.png", encodePNG(192, 192, scenePixels(192, false, 1.0)));
fs.writeFileSync("icon_432.png", encodePNG(432, 432, scenePixels(432, true, 0.72)));
const bg = Buffer.alloc(432 * 432 * 4);
for (let y = 0; y < 432; y++) {
  const t = y / 432;
  const r = Math.round(12 + (44 - 12) * t * t);
  const g = Math.round(10 + (16 - 10) * t * t);
  const b = Math.round(9 + (12 - 9) * t * t);
  for (let x = 0; x < 432; x++) {
    const o = (y * 432 + x) * 4;
    bg[o] = r; bg[o + 1] = g; bg[o + 2] = b; bg[o + 3] = 255;
  }
}
fs.writeFileSync("icon_432_bg.png", encodePNG(432, 432, bg));
console.log("icons generated");
