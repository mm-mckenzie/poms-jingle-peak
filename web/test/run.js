// Unit tests for the browser's copy of the rules (the parts the replays don't cover). Usage: node web/test/run.js
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { SaveStore, decodeSave } from '../js/core/SaveData.js';
import { MakerLevel, MakerShelf } from '../js/core/Maker.js';
import { HubFeed } from '../js/core/Hub.js';
import { WorldManifest, LevelLoader } from '../js/core/LevelData.js';
import { Story, StoryPlayer } from '../js/core/Story.js';
import { Version } from '../js/core/Update.js';
import { WhatsNew } from '../js/core/WhatsNew.js';
import { LessonPlan, fillLesson, lessonConversation } from '../js/core/Lessons.js';
import { MenuLayout } from '../js/core/MenuLayout.js';
import { ActorRegistry } from '../js/core/Registry.js';
import { InputState } from '../js/core/Input.js';
import { LevelSession } from '../js/core/LevelSession.js';
import { Tuning } from '../js/core/Tuning.js';
import { PressCarry } from '../js/game/scenes/PressCarry.js';
import { devOptions } from '../js/game/platform/devOptions.js';
import { TileQuality, TileLayer } from '../js/game/art/TileArt.js';
import { specs as songSpecs, build as buildSong } from '../js/game/audio/Songs.js';

const root = join(dirname(fileURLToPath(import.meta.url)), '../..');
const res = p => readFileSync(join(root, 'Resources', p), 'utf8');
const manifest = new WorldManifest(JSON.parse(res('worlds.json')));
class Mem { constructor(o = {}) { this.m = new Map(Object.entries(o)); } getItem(k) { return this.m.has(k) ? this.m.get(k) : null; } setItem(k, v) { this.m.set(k, String(v)); } removeItem(k) { this.m.delete(k); } }
class Full extends Mem { setItem() { throw new Error('QuotaExceededError'); } }
class Off { getItem() { throw new Error('SecurityError'); } setItem() { throw new Error('SecurityError'); } removeItem() {} }

let pass = 0, fail = 0;
const tests = [];
const test = (name, f) => tests.push([name, f]);
const eq = (a, b, what = '') => { const x = JSON.stringify(a), y = JSON.stringify(b); if (x !== y) throw new Error(`${what} expected ${y}, got ${x}`); };
const ok = (v, what) => { if (!v) throw new Error(what || 'expected true'); };

// ── saves ──
test('a new player starts with nothing and the tutorial and World 1 open', () => {
  const s = new SaveStore(new Mem());
  ok(s.isUnlocked('w0-1', manifest), 'w0-1'); ok(s.isUnlocked('w1-1', manifest), 'w1-1'); ok(!s.isUnlocked('w1-2', manifest), 'w1-2 locked');
  eq(s.visibleWorlds(manifest), [0, 1]);
});
test('a save survives a reload, in the Mac shape', () => {
  const m = new Mem(), s = new SaveStore(m);
  s.recordClear('w1-1', new Set([2, 0]), 14); s.recordClear('w1-1', new Set([1]), 9);
  const t = new SaveStore(m);
  eq(t.data.levels['w1-1'], { cleared: true, ornaments: [0, 1, 2], bestPeppermints: 14 });
  ok(t.isUnlocked('w1-2', manifest));
});
test('a Mac save.json loads as is', () => {
  const mac = JSON.stringify({ version: 1, levels: { 'w1-1': { cleared: true, ornaments: [0], bestPeppermints: 3 } }, settings: { music: 0.5, sfx: 1, fullscreen: true, autoUpdate: false }, greetedVersion: '1.2.2' });
  const s = new SaveStore(new Mem({ 'poms-jingle-peak.save': mac }));
  eq(s.data.settings.music, 0.5); eq(s.data.arrivals, []); eq(s.data.levels['w1-1'].ornaments, [0]);
});
test('a broken or too-new save is set aside, not lost', () => {
  for (const raw of ['{not json', JSON.stringify({ version: 2 }), JSON.stringify({ levels: { a: { cleared: 'yes' } } })]) {
    const m = new Mem({ 'poms-jingle-peak.save': raw }), s = new SaveStore(m);
    eq(s.data.levels, {}); eq(m.getItem('poms-jingle-peak.save.bad'), raw); eq(m.getItem('poms-jingle-peak.save'), null);
  }
});
test('a full or switched-off storage still lets the game play, and says progress isn\'t kept', () => {
  const a = new SaveStore(new Full()); a.recordClear('w1-1', new Set(), 1); ok(!a.persistent, 'full'); ok(a.isCleared('w1-1'), 'kept in memory');
  const b = new SaveStore(new Off()); ok(!b.persistent, 'off'); b.recordClear('w1-1', new Set(), 1); ok(b.isCleared('w1-1'));
  const c = new SaveStore(null); ok(!c.persistent, 'none');
});
test('decodeSave fills defaults like Swift', () => eq(decodeSave({}).settings, { music: 0.7, sfx: 0.9, fullscreen: false, autoUpdate: true }));
test('Santa\'s quest: 66 ornaments, owed after quitting before the credits', () => {
  const s = new SaveStore(new Mem());
  eq(s.ornamentTally(manifest).total, 66);
  for (const w of manifest.worlds.filter(w => !w.isTutorial)) for (const l of w.levels) s.recordClear(l.id, new Set([0, 1]), 0);
  ok(s.finaleOwed(manifest), 'owed'); eq(s.finale(manifest), ['quest']); ok(!s.handOver(manifest), 'not all');
  for (const w of manifest.worlds.filter(w => !w.isTutorial)) for (const l of w.levels) s.recordClear(l.id, new Set([2]), 0);
  ok(s.handOver(manifest), 'all'); ok(s.data.rewardsUnlocked); ok(!s.finaleOwed(manifest));
});
test('arrivals and new lessons', () => {
  const s = new SaveStore(new Mem());
  for (const l of manifest.worlds[1].levels) s.recordClear(l.id, new Set(), 0);
  eq(manifest.worlds[s.arrival(manifest)].id, 'w2'); ok(s.newLessons(manifest).length >= 1, 'lesson for world 2');
  s.arrived('w2'); eq(s.arrival(manifest), null);
});

// ── maker ──
test('a code from the Mac opens, and a browser code is checked by the Mac too (fixtures)', async () => {
  const mac = await MakerLevel.from(readFileSync(join(root, 'tools/hub/fixtures/swift_code.txt'), 'utf8'));
  eq(mac.name, 'From Swift');
  const js = await MakerLevel.from(readFileSync(join(root, 'web/test/fixtures/js_code.txt'), 'utf8'));
  eq([js.name, js.theme, js.things.length], ['Made in a browser!', 'aurora', 3]);
});
test('hostile codes are refused', async () => {
  for (const c of ['', 'PJP1:', 'PJP2:abcd', 'PJP1:!!!!', 'PJP1:' + 'A'.repeat(70000)]) {
    let threw = false; try { await MakerLevel.from(c); } catch (e) { threw = e.kind === 'badCode'; } ok(threw, c.slice(0, 12));
  }
  const l = MakerLevel.blank(); l.name = 'x'; l.start = [1, 2]; l.goal = [400, 2];   // finish outside the grid
  let threw = false; try { await MakerLevel.from(await l.shareCode()); } catch { threw = true; } ok(threw, 'goal outside');
});
test('editing: three ornaments at most, Size refuses to cut anything off', () => {
  const l = MakerLevel.blank(60, 14);
  for (let i = 0; i < 5; i++) l.place({ type: 'goldenOrnament', at: [i, 5] });
  eq(l.things.length, 3);
  l.place({ type: 'goal', at: [55, 2] });
  ok(!l.resize(40, 14), 'goal in the way'); eq(l.width, 60);
  ok(l.resize(80, 16)); eq([l.width, l.height, l.tile(79, 0), l.tile(79, 1), l.tile(79, 2)], [80, 16, '#', '#', '.']);
});
test('a shelf keeps its good slots when one is broken', () => {
  const m = new Mem(), sh = new MakerShelf(m); const l = MakerLevel.blank(); l.name = 'Good';
  sh.save(l, 0); sh.save(l, 3);
  const raw = JSON.parse(m.getItem('poms-jingle-peak.maker')); raw[3].tiles = ['bad']; m.setItem('poms-jingle-peak.maker', JSON.stringify(raw));
  const back = new MakerShelf(m); eq(back.slots.map(s => s?.name ?? null), ['Good', null, null, null, null, null, null, null]);
});
test('names', () => { ok(MakerLevel.nameOK('Pom\'s Peak & Co!')); ok(!MakerLevel.nameOK('   ')); ok(!MakerLevel.nameOK('a'.repeat(31))); eq(MakerLevel.cleanName('Zalgo̴ <b>'), 'Zalgo b'); });
test('a maker level plays: lanterns, gifts and ornaments', () => {
  const l = MakerLevel.blank(); l.place({ type: 'start', at: [1, 2] }); l.place({ type: 'goal', at: [50, 2] });
  l.place({ type: 'checkpoint', at: [30, 2] }); l.place({ type: 'goldenOrnament', at: [20, 4] }); l.place({ type: 'powerupGift', at: [10, 2], props: { power: 3 } });
  const d = l.definition();
  eq(d.data.checkpoints, [[30, 2]]); eq(d.data.sections, [{ power: 'jingleBoots', start: [10, 2], endX: 59 }]);
  eq(d.data.actors.find(a => a.type === 'goldenOrnament').at, [20.5, 4.5]);
});

// ── hub ──
test('hub list: junk entries are skipped, a non-list is "can\'t reach"', async () => {
  const code = readFileSync(join(root, 'tools/hub/fixtures/swift_code.txt'), 'utf8').trim();
  const list = [{ id: 1, name: 'Good', maker: 'pom_fan', theme: 'village', code }, { id: 1, name: 'Dup', maker: 'x', theme: 'village', code },
    { id: 2, name: 'Bad theme', maker: 'x', theme: 'mars', code }, { id: 3, name: 'Bad nick', maker: '<b>', theme: 'village', code }, { id: 4, name: 'No code', maker: 'x', theme: 'village', code: 'PJP1:zz' }];
  eq((await HubFeed.decode(JSON.stringify(list))).map(e => e.id), [1]);
  eq(await HubFeed.decode('<html>'), null); eq(await HubFeed.decode('{}'), null);
});
test('share link carries the code unless it is too long', async () => {
  const l = MakerLevel.blank(); l.name = 'Short';
  const a = await HubFeed.shareLink(l); ok(a.full && a.url.includes('&code=PJP1%3A'), a.url.slice(0, 120));
  const big = MakerLevel.blank(400, 30); big.name = 'Big';
  let seed = 7; const rnd = n => { seed = (seed * 1103515245 + 12345) % 2147483648; return Math.floor(seed / 2147483648 * n); };
  for (let c = 0; c < 400; c++) for (let r = 2; r < 30; r++) big.setTile(c, r, '.#I=^F'[rnd(6)]);
  const ks = [...MakerLevel.kinds].filter(k => k !== 'goldenOrnament'); for (let i = 0; i < 600; i++) big.place({ type: ks[rnd(ks.length)], at: [rnd(400), 2 + rnd(28)], props: { facing: rnd(2) ? 1 : -1, range: rnd(9) } });
  const b = await HubFeed.shareLink(big); ok(!b.full && !b.url.includes('code='), 'too long');
});

// ── story, lessons, menus, versions ──
test('every world and boss has its scene', () => { for (const id of ['w0-1', 'w1-1', 'w1-4', 'w2-1', 'w2-7', 'w3-1', 'w3-8']) ok(Story.scenes[id], id); });
test('story player types and moves on', () => {
  const p = new StoryPlayer(Story.santaQuest); eq(p.shown, 0); p.tick(0.1); eq(p.shown, 4); p.confirm(); ok(p.lineFinished); p.confirm(); eq(p.index, 1);
});
test('lessons fill in the keys and start in order', async () => {
  eq(fillLesson('Press {jump} then {whip}', false), 'Press Space then C'); eq(fillLesson('{jump}', true), 'Ⓐ');
  const def = await LevelLoader.load('w0-1', async p => res(p));
  const plan = new LessonPlan(def.data.lessons); ok(plan.lessons.length >= 5);
  const c = lessonConversation(def.data.lessons[0], false); ok(c.lines.length > 0 && !c.lines.some(l => l.text.includes('{')));
});
test('menu rows', () => { const m = new MenuLayout(4, 60, 200); eq(m.row(0, 0), 0); eq(m.row(0, -90), 2); eq(m.row(0, -30), 1); eq(m.row(250, 0), null); eq(m.row(0, -250), null); });
test('versions and the What\'s New card', () => {
  ok(Version.parse('v1.2.10').lt(Version.parse('1.3'))); ok(Version.parse('1.3').eq(Version.parse('1.3.0'))); eq(Version.parse('1.x'), null);
  ok(WhatsNew.shouldGreet('1.2.2')); ok(!WhatsNew.shouldGreet('')); ok(!WhatsNew.shouldGreet(WhatsNew.version));
});
test('on a 144 Hz screen a jump pressed on a refresh with no game step still happens', async () => {
  const def = await LevelLoader.load('w0-1', async p => res(p));
  const s = new LevelSession(def), carry = new PressCarry(), dt = 1 / 144, idle = new InputState();
  for (let i = 0; i < 60; i++) s.step(carry.feed(idle, dt, s.accumulator), dt);      // settle on the ground
  while (s.accumulator + dt >= Tuning.step - 1e-12) s.step(carry.feed(idle, dt, s.accumulator), dt);   // next refresh runs no step
  const press = new InputState(); press.jumpHeld = true; press.jumpPressed = true;
  s.step(carry.feed(press, dt, s.accumulator), dt);
  const held = new InputState(); held.jumpHeld = true;
  s.step(carry.feed(held, dt, s.accumulator), dt);
  ok(s.pom.body.vel.y > 0, `jumping: vy ${s.pom.body.vel.y}`);
});
test('a carried press is handed over once', () => {
  const c = new PressCarry(), p = new InputState(); p.whipPressed = true;
  c.feed(p, 0.001, 0);                                  // a refresh that runs no game step
  eq(c.feed(new InputState(), 0.01, 0).whipPressed, true);
  eq(c.feed(new InputState(), 0.01, 0).whipPressed, false);
});
test('address switches only work on the development machine', () => {
  const q = '?level=w3-8&defeat-boss&scene=ending3&hub-url=https://example.com/x.json';
  eq(JSON.stringify(devOptions(q, 'mm-mckenzie.github.io')), '{}');
  const local = devOptions(q, '127.0.0.1'); eq(local.level, 'w3-8'); eq(local.defeatBoss, true); eq(local.scene, 'ending3');
  eq(devOptions('?level=w1-1', 'localhost').level, 'w1-1');
});
test('a touch button tapped between two frames still counts', async () => {
  globalThis.addEventListener ??= () => {}; globalThis.document ??= { addEventListener() {} };
  const { InputManager } = await import('../js/game/platform/input.js');
  const m = new InputManager();
  m.tapTouch('jump');                 // finger down and up again before the next frame
  const a = m.poll(); eq(a.jumpPressed, true);
  const b = m.poll(); eq(b.jumpHeld, false);
});
test('ground tiles are drawn on whole pixels at any screen size (no lines between tiles)', () => {
  for (let s = 0.5; s <= 3; s += 0.0137) {
    const q = TileQuality.fit(s);
    ok(q >= 1 && q <= 2, `scale ${q}`);
    ok(Number.isInteger(Tuning.tile * q) && Number.isInteger(TileLayer.margin * q), `screen ${s.toFixed(3)} → tiles at ${q}`);
    ok(Math.abs(q - Math.max(1, Math.min(2, s))) <= 1 / 16 + 1e-9, `close to the screen: ${s} → ${q}`);
  }
});
test('every actor kind used in a level exists', async () => {
  const kinds = ActorRegistry.registeredKinds;
  for (const id of manifest.levelOrder) for (const a of JSON.parse(res(`levels/${id}.json`)).actors ?? []) ok(kinds.has(a.type), `${id}: ${a.type}`);
});
test('input edges', () => { const a = new InputState(); a.jumpHeld = true; const e = a.withEdges(new InputState()); ok(e.jumpPressed); ok(!a.withEdges(a).jumpPressed); });

// ── music ──
test('every song has the same notes as the Mac game (recorded from the Mac code)', () => {
  const mac = JSON.parse(readFileSync(join(root, 'web/test/fixtures/mac-songs.json'), 'utf8'));
  eq(Object.keys(songSpecs).sort(), Object.keys(mac).sort(), 'song names');
  for (const id of Object.keys(mac)) {
    const s = buildSong(songSpecs[id]), f = ns => ns.map(n => [n.beat, n.midi, n.len]);
    eq({ bass: f(s.bass), bells: f(s.bells), lead: f(s.lead), loopBeats: s.loopBeats }, mac[id], id);
  }
});

for (const [name, f] of tests) {
  try { await f(); pass++; } catch (e) { fail++; console.log(`FAIL ${name}: ${e.message}`); }
}
console.log(`PASS ${pass} / FAIL ${fail}`);
process.exit(fail ? 1 : 0);
