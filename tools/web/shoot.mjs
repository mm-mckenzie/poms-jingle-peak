// Renders the browser version in headless Chrome and saves PNGs, for comparing screens with the Mac game.
// Usage: node tools/web/shoot.mjs out.png "level=w1-1&no-lessons&frames=120" [more pairs…]
// Needs the local server (tools/web/serve.sh) and Google Chrome. Every run uses a throwaway save.
import { spawn } from 'node:child_process';
import { writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const CHROME = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const PORT = 9333 + Math.floor(Math.random() * 500);
const BASE = process.env.BASE ?? 'http://127.0.0.1:8123/';
const W = +(process.env.W ?? 1280), H = +(process.env.H ?? 720);
const pairs = process.argv.slice(2);
if (pairs.length < 2 || pairs.length % 2) { console.error('usage: node shoot.mjs out.png "query" [out2.png "query2" …]'); process.exit(2); }

const prof = mkdtempSync(join(tmpdir(), 'pomshot-'));
const chrome = spawn(CHROME, ['--headless=new', '--hide-scrollbars', '--mute-audio', `--remote-debugging-port=${PORT}`, `--user-data-dir=${prof}`,
  `--window-size=${W},${H}`, '--force-device-scale-factor=1', 'about:blank'], { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let targets;
for (let i = 0; i < 100; i++) { try { targets = await (await fetch(`http://127.0.0.1:${PORT}/json`)).json(); if (targets.length) break; } catch { } await sleep(100); }
const page = targets.find(t => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener('open', r, { once: true }));
let id = 0; const waiting = new Map(); const logs = [];
ws.addEventListener('message', ev => {
  const m = JSON.parse(ev.data);
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
  if (m.method === 'Runtime.exceptionThrown') logs.push('exception: ' + (m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text));
  if (m.method === 'Log.entryAdded' && m.params.entry.level === 'error') logs.push('log: ' + m.params.entry.text + ' ' + (m.params.entry.url ?? ''));
  if (m.method === 'Runtime.consoleAPICalled' && ['error', 'warning'].includes(m.params.type)) logs.push(m.params.type + ': ' + m.params.args.map(a => a.value ?? a.description).join(' '));
});
const send = (method, params = {}) => new Promise(r => { const i = ++id; waiting.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
await send('Runtime.enable'); await send('Page.enable'); await send('Log.enable');
await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
let bad = 0;
for (let i = 0; i < pairs.length; i += 2) {
  const [out, q] = [pairs[i], pairs[i + 1]];
  logs.length = 0;
  await send('Page.navigate', { url: `${BASE}?${q}&temp-save&no-fade&keep-playing` });
  let done = false;
  for (let k = 0; k < +(process.env.WAIT ?? 600) && !done; k++) { await sleep(100); const r = await send('Runtime.evaluate', { expression: 'globalThis.__pomDone === true' }); done = r.result?.result?.value === true; }
  const shot = await send('Page.captureScreenshot', { format: 'png' });
  writeFileSync(out, Buffer.from(shot.result.data, 'base64'));
  console.log(`${done ? 'ok' : 'TIMEOUT'} ${out}${logs.length ? '\n  ' + logs.join('\n  ') : ''}`);
  if (!done || logs.some(l => l.startsWith('exception'))) bad++;
}
ws.close(); chrome.kill(); await sleep(300); rmSync(prof, { recursive: true, force: true });
process.exit(bad ? 1 : 0);
