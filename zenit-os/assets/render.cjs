// Renderuje grafiki Zenit OS (logo PNG, tapety, znak wodny ekranu startowego).
// Użycie: node render.cjs <katalog_wyjściowy>
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const out = process.argv[2] || path.join(__dirname, 'build');
fs.mkdirSync(out, { recursive: true });
const logo = fs.readFileSync(path.join(__dirname, 'logo.svg'), 'utf8');

const wallpaper = (w, h) => `<!DOCTYPE html><html><body style="margin:0">
<div style="width:${w}px;height:${h}px;position:relative;overflow:hidden;background:
 radial-gradient(ellipse 55% 65% at 26% 74%, #2563eb 0%, transparent 62%),
 radial-gradient(ellipse 50% 58% at 74% 28%, #9333ea 0%, transparent 62%),
 radial-gradient(ellipse 70% 45% at 50% 105%, #0891b2 0%, transparent 70%),
 radial-gradient(circle at 50% 38%, rgba(251,191,36,.35) 0%, transparent 22%),
 linear-gradient(135deg, #070b1f, #160f38)">
 <svg viewBox="0 0 1000 562" preserveAspectRatio="none" style="position:absolute;inset:0;width:100%;height:100%">
  <path d="M-50 420 Q500 250 1050 420" fill="none" stroke="rgba(255,255,255,.10)" stroke-width="2"/>
  <path d="M-50 470 Q500 320 1050 470" fill="none" stroke="rgba(255,255,255,.07)" stroke-width="2"/>
  <path d="M-50 520 Q500 390 1050 520" fill="none" stroke="rgba(255,255,255,.05)" stroke-width="2"/>
 </svg>
</div></body></html>`;

const watermark = `<!DOCTYPE html><html><body style="margin:0;background:transparent">
<div id="c" style="display:inline-flex;align-items:center;gap:22px;padding:10px;font:600 54px 'Noto Sans','DejaVu Sans',sans-serif;color:#fff">
 <div style="width:96px;height:96px">${logo.replace('width="256" height="256"', 'width="96" height="96"')}</div>Zenit OS</div></body></html>`;

(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  for (const s of [16, 22, 24, 32, 48, 64, 128, 256, 512]) {
    await p.setViewportSize({ width: s, height: s });
    await p.setContent(`<html><body style="margin:0;background:transparent">${logo.replace('width="256" height="256"', `width="${s}" height="${s}"`)}</body></html>`);
    await p.screenshot({ path: path.join(out, `logo-${s}.png`), omitBackground: true });
  }
  for (const [w, h] of [[2560, 1440], [1920, 1080]]) {
    await p.setViewportSize({ width: w, height: h });
    await p.setContent(wallpaper(w, h));
    await p.screenshot({ path: path.join(out, `wallpaper-${w}x${h}.png`) });
  }
  await p.setViewportSize({ width: 600, height: 140 });
  await p.setContent(watermark);
  await (await p.$('#c')).screenshot({ path: path.join(out, 'watermark.png'), omitBackground: true });
  await b.close();
  console.log('OK ->', out);
})();
