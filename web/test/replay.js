// Replays every golden recording (made from the Mac rules by tools/web/record.sh) through the JavaScript rules
// and fails at the first sample that differs. Usage: node web/test/replay.js [level ids…]
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { LevelLoader } from '../js/core/LevelData.js';
import { LevelSession } from '../js/core/LevelSession.js';
import { InputState } from '../js/core/Input.js';
import { Tuning } from '../js/core/Tuning.js';

const root = join(dirname(fileURLToPath(import.meta.url)), '../..');
const res = join(root, 'Resources');
const read = async p => { const f = join(res, p); return existsSync(f) ? readFileSync(f, 'utf8') : null; };
const sha = files => { const h = createHash('sha256'); for (const f of files) if (existsSync(f)) h.update(readFileSync(f)); return h.digest('hex'); };

export function input(m) {
  const s = new InputState();
  s.moveX = (m & 2 ? 1 : 0) - (m & 1 ? 1 : 0); s.moveY = (m & 4 ? 1 : 0) - (m & 8 ? 1 : 0);
  s.jumpHeld = !!(m & 16); s.rollHeld = !!(m & 32); s.whipHeld = !!(m & 64); s.altJumpHeld = !!(m & 128); s.altRollHeld = !!(m & 256);
  return s;
}
const stateName = s => s.kind === 'climbing' || s.kind === 'swinging' ? `${s.kind}:${s.rope}` : s.kind;
function sample(s, step, full) {
  const b = s.pom.body;
  const d = { step, t: s.time, x: b.box.x, y: b.box.y, vx: b.vel.x, vy: b.vel.y, state: stateName(s.pom.state), hearts: s.pom.hearts,
    mints: s.peppermints, orn: [...s.ornaments].sort((a, c) => a - c), power: s.pom.power ?? '', done: s.completed,
    alive: s.actors.filter(a => a.alive).length, ax: s.actors.reduce((t, a) => t + a.box.x, 0), ay: s.actors.reduce((t, a) => t + a.box.y, 0),
    cx: s.lastCheckpoint.x, cy: s.lastCheckpoint.y, n: s.actors.length };
  if (s.view !== null) d.view = s.view;
  if (full) d.actors = s.actors.map(a => [a.kind, a.box.x, a.box.y, a.vel.x, a.vel.y, a.alive ? 1 : 0]);
  return d;
}
const close = (a, b, tol) => typeof a === 'number' && typeof b === 'number' ? Math.abs(a - b) <= tol : JSON.stringify(a) === JSON.stringify(b);
function compare(want, got) {
  for (const k of Object.keys(want)) {
    if (k === 'actors') {
      for (let i = 0; i < want.actors.length; i++) for (let j = 0; j < 6; j++)
        if (!close(want.actors[i][j], got.actors?.[i]?.[j], 0.01)) return `actor ${i} (${want.actors[i][0]}) field ${j}: mac ${want.actors[i][j]} js ${got.actors?.[i]?.[j]}`;
      continue;
    }
    const tol = k === 'ax' || k === 'ay' ? 0.01 * Math.max(1, want.n) : 0.01;
    if (!close(want[k], got[k], tol)) return `${k}: mac ${JSON.stringify(want[k])} js ${JSON.stringify(got[k])}`;
  }
  return null;
}

export async function replayLevel(id, golden) {
  const def = await LevelLoader.load(id, read);
  const failures = [];
  for (const run of golden.runs) {
    const s = new LevelSession(def);
    s.invincible = run.invincible;
    if (run.checkpoint >= 0) s.begin(run.checkpoint);
    let k = 0, n = 0, prev = new InputState(), bad = compare(run.samples[k++], sample(s, 0, true));
    outer: for (const [len, m] of run.inputs) for (let j = 0; j < len && !bad; j++) {
      const raw = input(m), i = raw.withEdges(prev); prev = raw;
      s.step(i, Tuning.step); n++;
      if (n % 30 === 0) { bad = compare(run.samples[k++], sample(s, n, n % 600 === 0)); if (bad) bad = `step ${n}: ${bad}`; }
      if (bad) break outer;
    }
    if (bad) failures.push(`${id} from ${run.checkpoint < 0 ? 'start' : 'checkpoint ' + run.checkpoint}${run.invincible ? ' (invincible)' : ''}: ${bad}`);
  }
  return failures;
}

const golden = join(root, 'web/test/golden');
const ids = process.argv.slice(2).length ? process.argv.slice(2) : readdirSync(golden).filter(f => f.endsWith('.json.gz')).map(f => f.replace('.json.gz', '')).sort();
const core = readdirSync(join(root, 'Sources/Core')).filter(f => f.endsWith('.swift')).sort().map(f => join(root, 'Sources/Core', f));
const coreHash = sha(core);
let fails = 0, runs = 0;
for (const id of ids) {
  const g = JSON.parse(gunzipSync(readFileSync(join(golden, `${id}.json.gz`))).toString());
  if (g.core !== coreHash) { console.log(`STALE ${id}: Sources/Core changed since recording; run tools/web/record.sh`); fails++; continue; }
  if (g.levelHash !== sha(['json', 'txt', 'arrows.json'].map(x => join(res, 'levels', `${id}.${x}`)))) { console.log(`STALE ${id}: level file changed; run tools/web/record.sh ${id}`); fails++; continue; }
  const f = await replayLevel(id, g);
  runs += g.runs.length;
  for (const m of f) console.log('FAIL ' + m);
  console.log(`${f.length ? 'FAIL' : 'ok  '} ${id}: ${g.runs.length - f.length}/${g.runs.length} runs match`);
  fails += f.length;
}
console.log(`\n${fails ? 'FAILED' : 'PASSED'}: ${runs} runs, ${fails} failing`);
process.exit(fails ? 1 : 0);
