// Take screenshots of a running dev server without opening a window.
//   node tools/shot.mjs --cast 2 --at 1.7,6.5 --out /tmp/shrine.png [--port 8139] [--size 1280x720] [--cam 0.3,-0.1] [--n 200000] [--query mockcam]
// --cast picks the domain (1 to 5; 0 leaves the idle demonstration running), --at lists the seconds after load to capture.
// Several times write out-1.png, out-2.png and so on. Console errors (shader compile errors included) are printed.
import { chromium } from 'playwright-core';

const args = {};
for (let i = 2; i < process.argv.length; i++) {
  if (!process.argv[i].startsWith('--')) continue;
  const value = process.argv[i + 1];
  args[process.argv[i].slice(2)] = value === undefined || value.startsWith('--') ? 'true' : value;
}
const port = args.port ?? '8139';
const [width, height] = (args.size ?? '1280x720').split('x').map(Number);
const times = (args.at ?? '6.5').split(',').map(Number);
const out = args.out ?? 'shot.png';
const query = new URLSearchParams();
if (args.cast) query.set('cast', args.cast);
if (args.cam) query.set('cam', args.cam);
if (args.n) query.set('n', args.n);
if (args.query) for (const flag of args.query.split(',')) query.set(flag, '');

const browser = await chromium.launch({
  channel: 'chrome',
  headless: true,
  args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist', '--enable-webgl', '--hide-scrollbars', '--mute-audio'],
});
const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: 1 });
const base = args.base ?? `http://127.0.0.1:${port}`;
const problems = [];
page.on('console', message => { if (message.type() === 'error') problems.push(message.text()); });
page.on('pageerror', error => problems.push(String(error)));
await page.goto(`${base}/?${query}`);
await page.waitForSelector('main canvas', { timeout: 15000 });
const started = Date.now();
for (const [i, at] of times.entries()) {
  await page.waitForTimeout(Math.max(0, at * 1000 - (Date.now() - started)));
  const file = times.length > 1 ? out.replace(/(\.\w+)$/, `-${i + 1}$1`) : out;
  await page.screenshot({ path: file });
  console.log(`saved ${file} at ${((Date.now() - started) / 1000).toFixed(2)}s`);
}
const fps = await page.evaluate(() => new Promise(resolve => {
  let frames = 0;
  const from = performance.now();
  const tick = () => { frames++; performance.now() - from < 1000 ? requestAnimationFrame(tick) : resolve(frames); };
  requestAnimationFrame(tick);
}));
console.log(`fps ${fps}`);
if (problems.length) console.log(`console errors:\n${[...new Set(problems)].join('\n').slice(0, 4000)}`);
await browser.close();
