// Renders the SVGs to PNG with the preinstalled Chromium. Usage: node render.js
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const jobs = [
  ['logo/cropyard-icon.svg', 'logo/cropyard-icon-1024.png', 1024, 1024],
  ['logo/cropyard-icon-rounded.svg', 'logo/cropyard-icon-rounded-512.png', 512, 512],
  ['logo/cropyard-logo-horizontal.svg', 'logo/cropyard-logo-horizontal.png', 2400, 760],
  ['logo/android-adaptive-foreground.svg', 'logo/android-adaptive-foreground.png', 1024, 1024],
  ['logo/android-adaptive-background.svg', 'logo/android-adaptive-background.png', 1024, 1024],
  ['logo/play-feature-graphic.svg', 'logo/play-feature-graphic.png', 1024, 500],
  ['logo/cropyard-icon.svg', 'logo/play-store-icon-512.png', 512, 512],
];
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const [src, out, w, h] of jobs) {
    const svg = fs.readFileSync(path.join(__dirname, src), 'utf8');
    await page.setViewportSize({ width: w, height: h });
    await page.setContent(`<html><body style="margin:0;background:transparent">${svg.replace(/width="\d+" height="\d+"/, `width="${w}" height="${h}"`)}</body></html>`);
    await page.locator('svg').screenshot({ path: path.join(__dirname, out), omitBackground: true });
    console.log('wrote', out);
  }
  await browser.close();
})();
