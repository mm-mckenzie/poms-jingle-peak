// Ported from the Mac game: the Community Levels screen, the Admin Panel, and fetching the hub list.
import { P, S } from '../engine/geom.js';
import { Node, ShapeNode } from '../engine/nodes.js';
import { Palette } from '../art/Palette.js';
import { UIArt, MenuNode, addMenuBackdrop } from '../art/UIArt.js';
import { GameScene } from './GameScene.js';
import { HubFeed } from '../../core/Hub.js';
import { MakerLevel } from '../../core/Maker.js';
const { abs, max } = Math;
const touch = () => globalThis.__pomTouch === true;

/// Reads the community hub's list. Only when the player opens Community; nothing is sent.
export async function hubFetch(url = HubFeed.index) {
  try {
    const ctl = new AbortController(), timer = setTimeout(() => ctl.abort(), 10000);
    const r = await fetch(url, { cache: 'no-store', signal: ctl.signal });
    clearTimeout(timer);
    if (!r.ok) return null;
    return await HubFeed.decode(await r.text());
  } catch { return null; }
}

/// Community levels: everyone's approved Maker World levels, read from the game's GitHub repo.
export class HubScene extends GameScene {
  static perPage = 8; static backAt = P(150, 675);
  constructor(router) {
    super(router);
    this.levels = null; this.failed = false; this.page = 0; this.selected = 0; this.lastAxis = 0; this.t = 0; this.list = new Node(); this.gone = false;
  }
  cardAt(i) { return P(345 + (i % 2) * 590, 520 - Math.trunc(i / 2) * 118); }
  didMove() {
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'wrapping');
    const add = (n, x, y) => { n.position = P(x, y); n.zPosition = 20; this.addChild(n); };
    add(UIArt.label('Community Levels', { size: 52, color: Palette.gold }), 640, 660);
    add(UIArt.button('◀ Maker World', 22, { size: S(230, 50) }), HubScene.backAt.x, HubScene.backAt.y);
    add(UIArt.label('Made by players, checked by a person before they go in. They never count toward ornaments.', { size: 19 }), 640, 22);
    this.list.zPosition = 20; this.addChild(this.list);
    this.draw();
    hubFetch(this.router.options.hubURL ?? HubFeed.index).then(got => {
      if (got) this.levels = got; else this.failed = true;
      this.draw();
    });
  }
  get pages() { return max(1, Math.ceil((this.levels?.length ?? 0) / HubScene.perPage)); }
  get onPage() { return (this.levels ?? []).slice(this.page * HubScene.perPage, (this.page + 1) * HubScene.perPage); }
  draw() {
    const list = this.list;
    list.removeAllChildren();
    const note = s => { const l = UIArt.label(s, { size: 30, color: Palette.scarfWhite }); l.position = P(640, 380); list.addChild(l); };
    if (!this.levels) { note(this.failed ? "Can't reach the hub right now" : 'Looking for levels…'); return; }
    if (!this.levels.length) { note('No levels yet. Make one and press Share!'); return; }
    this.onPage.forEach((l, i) => {
      const c = this.cardAt(i);
      const card = UIArt.panel(S(560, 100)); card.position = c; list.addChild(card);
      if (i === this.selected) { const ring = ShapeNode.rectOf(S(574, 114), 20); ring.strokeColor = Palette.gold; ring.lineWidth = 5; ring.position = P(c.x, c.y); list.addChild(ring); }
      const name = UIArt.label(l.name, { size: 28, color: Palette.scarfWhite }); name.position = P(c.x, c.y + 6); list.addChild(name);
      const by = UIArt.label(`by ${l.maker}`, { size: 19, color: Palette.gold }); by.position = P(c.x, c.y - 30); list.addChild(by);
    });
    if (this.pages > 1) {
      const p = UIArt.label(`Page ${this.page + 1} of ${this.pages}`, { size: 22, color: Palette.gold }); p.position = P(640, 66); list.addChild(p);
      for (const [d, text] of [[-1, '◀'], [1, '▶']]) {
        if (this.page + d < 0 || this.page + d >= this.pages) continue;
        const b = UIArt.button(text, 24, { size: S(64, 44) }); b.position = P(640 + d * 150, 72); list.addChild(b);
      }
    }
  }
  tick(input, dt) {
    this.t += dt;
    if (!(this.t > 0.2) || this.gone) return;
    const c = this.click, r = this.router;
    if (c) {
      if (abs(c.x - HubScene.backAt.x) < 115 && abs(c.y - HubScene.backAt.y) < 25) { this.leave(); return; }
      if (this.pages > 1 && abs(c.y - 72) < 24 && abs(abs(c.x - 640) - 150) < 34) { this.turn(c.x < 640 ? -1 : 1); return; }
      const i = this.onPage.findIndex((_, k) => abs(c.x - this.cardAt(k).x) < 280 && abs(c.y - this.cardAt(k).y) < 50);
      if (i >= 0) { this.selected = i; this.play(); return; }
    }
    const n = this.onPage.length;
    const axis = input.moveY > 0.5 ? -2 : (input.moveY < -0.5 ? 2 : (input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0)));
    if (axis !== this.lastAxis && axis !== 0 && n > 0) {
      const to = this.selected + axis;
      if (to >= 0 && to < n) this.selected = to; else if (abs(axis) === 1) { this.turn(axis); this.lastAxis = axis; return; }
      r.audio?.play('menuMove'); this.draw();
    }
    this.lastAxis = axis;
    if ((r.input.confirmPressed || input.jumpPressed) && n > 0) this.play();
    else if (input.pausePressed) this.leave();
  }
  turn(d) {
    const to = this.page + d;
    if (to < 0 || to >= this.pages) return;
    this.page = to; this.selected = 0; this.router.audio?.play('menuMove'); this.draw();
  }
  async play() {
    const e = this.onPage[this.selected]; if (!e) return;
    let level; try { level = await MakerLevel.from(e.code); } catch { return; }
    if (this.gone) return;
    this.gone = true;
    this.router.audio?.play('menuSelect');
    this.router.goMakerPlay({ level, slot: null, fromStart: true, fromHub: true });
  }
  leave() { this.gone = true; this.router.audio?.play('menuSelect'); this.router.goMakerMap(); }
}

/// Santa's reward: play any level from any checkpoint without unlocking it. Nothing is saved.
export class AdminPanelScene extends GameScene {
  constructor(router) { super(router); this.ids = []; this.names = []; this.checkpoints = []; this.settled = false; }
  get choice() { return this.router.adminChoice ??= { level: 'w1-1', checkpoint: null, invincible: false }; }
  didMove() {
    const r = this.router;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'toyworks');
    const p = UIArt.panel(S(940, 560)); p.position = P(640, 370); p.zPosition = 10; this.addChild(p);
    const title = UIArt.label('Admin Panel', { size: 56, color: Palette.gold }); title.position = P(640, 580); title.zPosition = 11; this.addChild(title);
    r.manifest.worlds.forEach((w, n) => w.levels.forEach((l, i) => {
      const d = r.level(l.id); if (!d) return;
      this.ids.push(l.id); this.names.push(`${w.isTutorial ? 'School ' : (n === 2 ? 'Tree ' : (n === 3 ? 'North ' : ''))}${i + 1}. ${d.data.name}`); this.checkpoints.push(d.data.checkpoints.length);
    }));
    this.list = new MenuNode(this.rows(), 36, 70);
    this.list.position = P(640, 490); this.list.zPosition = 11; this.list.audio = r.audio; this.addChild(this.list);
    const hint = UIArt.label(touch() ? 'Tap a side of a row to change it    Runs from here never change your progress' : '← → change    Enter or click to choose    Runs from here never change your progress', { size: 22 });
    hint.position = P(640, 135); hint.zPosition = 11; this.addChild(hint);
    r.audio?.playMusic('map');
  }
  get index() { const i = this.ids.indexOf(this.choice.level); return i >= 0 ? i : 0; }
  rows() {
    const c = this.choice;
    const start = c.checkpoint != null ? `Checkpoint ${c.checkpoint + 1} of ${this.checkpoints[this.index]}` : 'Beginning';
    return [`◀ ${this.names.length ? this.names[this.index] : ''} ▶`, `Start: ◀ ${start} ▶`, `Invincible: ${c.invincible ? 'On' : 'Off'}`, 'Play', 'Back to Title'];
  }
  change(row, d) {
    const c = this.choice;
    switch (row) {
    case 0: c.level = this.ids[(this.index + d + this.ids.length) % this.ids.length]; c.checkpoint = null; break;
    case 1: { const n = this.checkpoints[this.index] + 1, now = (c.checkpoint ?? -1) + 1, next = (now + d + n) % n; c.checkpoint = next === 0 ? null : next - 1; break; }
    default: c.invincible = !c.invincible;
    }
    this.router.audio?.play('menuMove');
    this.rows().forEach((t, i) => { if (this.list.items[i] !== t) this.list.setItem(i, t); });
  }
  tick(input, dt) {
    const r = this.router;
    if (!this.ids.length) { r.goTitle(); return; }
    const h = this.list.handle(input, dt);
    const settled = this.settled; this.settled = true;
    if (!settled) return;        // a direction still held from the last screen changes nothing
    if (r.input.backPressed) { r.goTitle(); return; }
    const clicked = this.list.mouse(this.pointer, this.click, this);
    if (clicked && clicked.row < 3) { this.change(clicked.row, clicked.side); return; }
    if (h !== 0 && this.list.selected < 3) { this.change(this.list.selected, h); return; }
    if (!(r.input.confirmPressed || input.jumpPressed || clicked)) return;
    switch (this.list.selected) {
    case 0: case 1: case 2: this.change(this.list.selected, 1); break;
    case 3: r.audio?.play('menuSelect'); r.goAdminRun({ ...this.choice }); break;
    default: r.audio?.play('menuSelect'); r.goTitle();
    }
  }
}
