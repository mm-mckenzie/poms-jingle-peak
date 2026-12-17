// Plays the browser version with real (emulated) multi-touch on a phone-sized screen in headless Chrome and checks
// the touch controls: the stick moves Pom, Jump works while the stick is held, a tap pauses, the phone held upright
// shows the turn hint, and in Maker World a tap places and two fingers move the view.
// Usage: node tools/web/touchcheck.mjs [screenshot-dir]   (needs tools/web/serve.sh running and Google Chrome)
import { spawn } from 'node:child_process';
import { writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const CHROME = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const PORT = 9333 + Math.floor(Math.random() * 500), BASE = process.env.BASE ?? 'http://127.0.0.1:8123/';
const shots = process.argv[2] ?? null;
const prof = mkdtempSync(join(tmpdir(), 'pomtouch-'));
const chrome = spawn(CHROME, ['--headless=new', '--hide-scrollbars', '--mute-audio', `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`, 'about:blank'], { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let targets;
for (let i = 0; i < 100; i++) { try { targets = await (await fetch(`http://127.0.0.1:${PORT}/json`)).json(); if (targets.length) break; } catch { } await sleep(100); }
let ws, id = 0; const waiting = new Map(), errors = [];
/** A fresh tab (Chrome's touch emulation can get stuck after multi-touch, so each part of the check gets its own). */
async function newTab() {
  ws?.close();
  const t = await (await fetch(`http://127.0.0.1:${PORT}/json/new?about:blank`, { method: 'PUT' })).json();
  ws = new WebSocket(t.webSocketDebuggerUrl);
  await new Promise(r => ws.addEventListener('open', r, { once: true }));
  ws.addEventListener('message', ev => {
    const m = JSON.parse(ev.data);
    if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
    if (m.method === 'Runtime.exceptionThrown') errors.push(m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text);
  });
  await send('Runtime.enable'); await send('Page.enable');
  await send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
}
const send = (method, params = {}) => new Promise(r => { const i = ++id; waiting.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const js = async e => (await send('Runtime.evaluate', { expression: e, awaitPromise: true, returnByValue: true })).result?.result?.value;
const phone = (w, h) => send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 2, mobile: true, screenOrientation: w > h ? { type: 'landscapePrimary', angle: 90 } : { type: 'portraitPrimary', angle: 0 } });
const touch = (type, pts) => send('Input.dispatchTouchEvent', { type, touchPoints: pts.map(([x, y, i]) => ({ x, y, id: i, radiusX: 8, radiusY: 8, force: 1 })) });
const shot = async name => { if (!shots) return; const s = await send('Page.captureScreenshot', { format: 'png' }); writeFileSync(join(shots, name), Buffer.from(s.result.data, 'base64')); };
const open = async q => { await send('Page.navigate', { url: `${BASE}?${q}&temp-save&no-fade&keep-playing` }); for (let k = 0; k < 100; k++) { await sleep(100); if (await js('!!globalThis.__pom?.view?.scene')) break; } await sleep(700); };

await newTab();
const results = []; const check = (name, ok, detail = '') => results.push(`${ok ? 'ok  ' : 'FAIL'} ${name}${detail ? '  (' + detail + ')' : ''}`);

// ── a level, held sideways ──
await phone(844, 390);
await open('level=w1-1&no-lessons');
check('a phone counts as touch from the start', await js('globalThis.__pomTouch === true'));
const x0 = await js('__pom.view.scene.session.pom.body.box.x');
await touch('touchStart', [[150, 250, 1]]); await sleep(80);
await touch('touchMove', [[230, 250, 1]]); await sleep(900);
const x1 = await js('__pom.view.scene.session.pom.body.box.x');
check('the stick moves Pom right', x1 > x0 + 150, `x ${Math.round(x0)} → ${Math.round(x1)}`);
check('the buttons show while playing', await js("[...document.querySelectorAll('div')].some(d => d.textContent === 'Jump' && d.style.display === 'flex')"));
await shot('touch-level.png');
const [jx, jy] = await js('(() => { const s = __pom.router.touch.spots.jump; return [s.cx, s.cy]; })()');
await touch('touchStart', [[230, 250, 1], [jx, jy, 2]]);    // second finger on Jump, stick still held
let rose = false;
for (let k = 0; k < 10 && !rose; k++) { await sleep(40); rose = await js('__pom.view.scene.session.pom.body.vel.y > 200'); }
check('Jump works while the stick is held', rose);
await touch('touchEnd', []); await sleep(300);   // both fingers up
const xr = await js('__pom.view.scene.session.pom.body.box.x'); await sleep(400);
check('letting go stops Pom', Math.abs(await js('__pom.view.scene.session.pom.body.vel.x')) < 60);
// The pause button at the top centre.
const [px, py] = await js('(() => { const v = __pom.view; return [(v.ox + 640 * v.scale) / v.dpr, (v.oy + 30 * v.scale) / v.dpr]; })()');
await touch('touchStart', [[px, py, 3]]); await sleep(40); await touch('touchEnd', []); await sleep(400);
check('a tap on the pause button pauses', await js('__pom.view.scene.isPausedGame === true'));
check('the buttons hide while paused', await js("![...document.querySelectorAll('div')].some(d => d.textContent === 'Jump' && d.style.display === 'flex')"));
await shot('touch-paused.png');
// A key (Esc resumes) hides the buttons; the next touch brings them back.
await send('Input.dispatchKeyEvent', { type: 'keyDown', code: 'Escape', key: 'Escape' }); await sleep(60); await send('Input.dispatchKeyEvent', { type: 'keyUp', code: 'Escape', key: 'Escape' }); await sleep(300);
check('Esc resumes', await js('__pom.view.scene.isPausedGame === false'));
check('a key hides the touch buttons', await js("![...document.querySelectorAll('div')].some(d => d.textContent === 'Jump' && d.style.display === 'flex')"));
await touch('touchStart', [[600, 120, 4]]); await sleep(40); await touch('touchEnd', []); await sleep(200);
check('the next touch shows them again', await js("[...document.querySelectorAll('div')].some(d => d.textContent === 'Jump' && d.style.display === 'flex')"));

// ── upright ──
await phone(390, 844); await sleep(400);
check('a phone held upright shows the turn hint', await js("[...document.querySelectorAll('div')].some(d => d.textContent.includes('Turn your phone sideways') && d.style.display === 'flex')"));
check('…and the level pauses', await js('__pom.view.scene.isPausedGame === true'));
await shot('touch-upright.png');
await phone(844, 390); await sleep(400);
check('turning back hides the hint', await js("![...document.querySelectorAll('div')].some(d => d.textContent.includes('Turn your phone sideways') && d.style.display === 'flex')"));

// ── menus and Maker World ──
await newTab(); await phone(844, 390);
await open('');
check('the title says "Tap to start"', await js("JSON.stringify(__pom.view.scene, (k, v) => k === 'parent' || k === 'scene' || k === 'view' || k === 'router' ? undefined : v).includes('Tap to start')"));
await touch('touchStart', [[422, 200, 5]]); await sleep(40); await touch('touchEnd', []); await sleep(1200);
check('a tap on the title goes to the map', await js("__pom.view.scene.constructor.name === 'MapScene'"));
await open('scene=maker');
const cellTap = await js('(() => { const v = __pom.view; return [(v.ox + 20 * 32 * v.scale + 16 * v.scale) / v.dpr, (v.oy + (720 - 150 - 32 * 8 - 16) * v.scale) / v.dpr]; })()');
await touch('touchStart', [[cellTap[0], cellTap[1], 6]]); await sleep(40); await touch('touchEnd', []); await sleep(300);
check('a tap on the maker grid places ground', await js("__pom.view.scene.level.tile(20, 8) === '#'"));
const sx0 = await js('__pom.view.scene.scroll.x');
await touch('touchStart', [[500, 200, 7], [600, 200, 8]]); await sleep(30);
for (let k = 1; k <= 10; k++) { await touch('touchMove', [[500 - k * 25, 200, 7], [600 - k * 25, 200, 8]]); await sleep(20); }
await touch('touchEnd', []); await sleep(300);
const sx1 = await js('__pom.view.scene.scroll.x');
check('two fingers move the maker view', sx1 > sx0, `scroll ${sx0} → ${sx1}`);
check('…without drawing', await js("__pom.view.scene.level.tiles.join('').split('#').length - 1") === await js('__pom.view.scene.level.width * 2 + 1'));
await shot('touch-maker.png');
check('no errors on the page', errors.length === 0, errors.join(' | '));

console.log(results.join('\n'));
ws.close(); chrome.kill(); await sleep(300); rmSync(prof, { recursive: true, force: true });
process.exit(results.some(r => r.startsWith('FAIL')) ? 1 : 0);
