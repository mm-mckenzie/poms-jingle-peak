// Ported from Sources/Game/Scenes/MakerScene.swift: Maker World's map and the level maker.
// Browser additions: on a touch screen one finger draws, two fingers move the view, and the Eraser stands in for the
// right button; a level's name is typed into a text box there; "Paste a code" opens a box to paste into.
import { Color } from '../engine/color.js';
import { CGPath } from '../engine/cg.js';
import { P, S, R } from '../engine/geom.js';
import { Node, ShapeNode, CropNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex } from '../art/Palette.js';
import { Theme } from '../art/Theme.js';
import { UIArt, addMenuBackdrop } from '../art/UIArt.js';
import { PomNode } from '../art/PomArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TileLayer } from '../art/TileArt.js';
import { ActorViews } from '../views/ActorViews.js';
import { GameScene } from './GameScene.js';
import { askText } from '../platform/overlay.js';
import { MakerLevel, MakerShelf } from '../../core/Maker.js';
import { ActorRegistry } from '../../core/Registry.js';
import { TileMap } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
const { abs, min, max, floor } = Math;
const touch = () => globalThis.__pomTouch === true;
const same = (a, b) => JSON.stringify(a.toJSON()) === JSON.stringify(b.toJSON());

/// One thing on the maker's palette.
export class MakerTool {
  constructor(name, tile, kind, props = null) { this.name = name; this.tile = tile; this.kind = kind; this.props = props; }
  /// A little picture for the palette and the grid, about 64 px tall at scale 1.
  icon() {
    if (this.tile) return MakerTool.tileIcon(this.tile);
    switch (this.kind) {
    case null: case undefined: { const l = UIArt.label('✕', { size: 44, color: Palette.candyRed }); l.position.y = 16; return l; }
    case 'start': { const p = new PomNode(); p.setScale(0.55); const s = new Pom(Vec2.zero); s.body.onGround = true; p.sync(s, [], 0); return p; }
    case 'goal': { const g = sprite(EnemyArt.goal(), { size: S(50, 72) }); g.anchorPoint = P(0.5, 0); return g; }
    case 'rope': { const n = new Node(), l = ShapeNode.rect(R(-3, 0, 6, 64), 3); l.fillColor = Palette.gold; l.strokeColor = Palette.outline; n.addChild(l); return n; }
    default: {
      const a = ActorRegistry.make(this.kind, [0.5, 0], this.props ?? {});
      if (!a) return new Node();
      const n = ActorViews.make(a); n.zPosition = 0;
      const s = n.childNode('sprite');
      if (s) { const k = min(1, 64 / max(s.size.width, s.size.height)); n.setScale(k); if (s.anchorPoint.y > 0.3) s.position.y = s.size.height / 2; }
      for (const c of [...n.children]) if (c.constructor.name === 'LabelNode' || c.children.some(x => x.constructor.name === 'LabelNode')) c.removeFromParent();    // gift labels
      return n;
    } }
  }
  static tileIcon(t) {
    const colors = { '#': hex(0xA0673E), 'I': Palette.ice, '=': Palette.candyRed, '^': hex(0xBFD3EE), 'F': hex(0x8FD3F0) };
    const n = ShapeNode.rect(R(-26, 4, 52, 52), 6);
    n.fillColor = colors[t] ?? new Color(0.5, 0.5, 0.5, 1); n.strokeColor = Palette.outline; n.lineWidth = 3;
    if (t === '#') { const cap = ShapeNode.rect(R(-26, 42, 52, 14), 6); cap.fillColor = Palette.snowWhite; cap.strokeColor = Palette.outline; cap.lineWidth = 2; n.addChild(cap); }
    if (t === '^') { const p = new CGPath(); p.move(P(-22, 8)); p.addLine(P(-11, 48)); p.addLine(P(0, 8)); p.addLine(P(11, 48)); p.addLine(P(22, 8)); const s = new ShapeNode(p); s.fillColor = Color.WHITE; s.strokeColor = Palette.outline; s.lineWidth = 2; n.addChild(s); }
    if (t === '=') for (let x = -20; x < 26; x += 12) { const s = ShapeNode.rect(R(x, 8, 5, 44)); s.fillColor = Color.WHITE; s.strokeColor = Color.CLEAR; n.addChild(s); }
    return n;
  }
}
const T = (n, t, k, p) => new MakerTool(n, t, k, p);
MakerTool.eraser = T('Eraser', null, null);
MakerTool.all = [
  T('Ground', '#', null), T('Ice', 'I', null), T('Candy platform', '=', null), T('Spikes', '^', null), T('Frozen block', 'F', null),
  T('Start', null, 'start'), T('Finish', null, 'goal'), T('Lantern (checkpoint)', null, 'checkpoint'),
  T('Peppermint', null, 'peppermint'), T('Golden ornament (3 at most)', null, 'goldenOrnament'),
  T('Cocoa (a heart back)', null, 'cocoa'), T('Rope', null, 'rope', { length: 4 }),
  T('Marshmallow', null, 'marshmallow'),
  T('Gift: Gust Scarf', null, 'powerupGift', { power: 0 }), T('Gift: Rocket Sled', null, 'powerupGift', { power: 1 }),
  T('Gift: Sticky Mittens', null, 'powerupGift', { power: 2 }), T('Gift: Jingle Boots', null, 'powerupGift', { power: 3 }),
  T('Grumpy Gift', null, 'grumpyGift'), T('Holly Hedgehog', null, 'hollyHedgehog'), T('Jingle Bat', null, 'jingleBat'),
  T('Fruitcake Blob', null, 'fruitcakeBlob'), T('Nutcracker', null, 'nutcracker'), T('Penguin', null, 'penguin'),
  T('Squirrel', null, 'squirrel'), T('Gloomling', null, 'gloomling'), T('Tangle', null, 'tangle'),
  T('Seal', null, 'seal'), T('Snow Hare', null, 'snowHare'), T('Toy Soldier', null, 'toySoldier'),
  T('Tape Bug', null, 'tapeBug'), MakerTool.eraser,
];

/// Maker World's map: eight slots, the community hub, and pasting a code from a friend.
export class MakerMapScene extends GameScene {
  static backAt = P(150, 675); static hubAt = P(500, 76); static pasteAt = P(780, 76);
  constructor(router) { super(router); this.selected = 0; this.lastAxis = null; this.message = null; this.t = 0; this.slotLayer = new Node(); this.busy = false; }
  slotCenter(i) { return P(205 + (i % 4) * 290, 480 - Math.trunc(i / 4) * 230); }
  didMove() {
    const r = this.router;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'wrapping');
    const add = (n, at) => { n.position = P(at.x, at.y); n.zPosition = 20; this.addChild(n); };
    add(UIArt.label('Maker World', { size: 56, color: Palette.gold }), P(640, 660));
    add(UIArt.button('◀ The Road North', 22, { size: S(260, 50) }), MakerMapScene.backAt);
    add(UIArt.button('Community', 28, { size: S(240, 58), color: Palette.holly }), MakerMapScene.hubAt);
    add(UIArt.button('Paste a code', 28, { size: S(240, 58), color: Palette.navy }), MakerMapScene.pasteAt);
    add(UIArt.label('Pick a slot to build a level. Maker levels never count toward ornaments.', { size: 21 }), P(640, 22));
    if (r.makerSlot != null) this.selected = r.makerSlot;
    this.drawSlots();
    r.audio?.playMusic('wrapping');
  }
  drawSlots() {
    const L = this.slotLayer;
    L.removeFromParent(); L.removeAllChildren(); this.addChild(L);
    this.router.makerShelf.slots.forEach((l, i) => {
      const c = this.slotCenter(i);
      const card = UIArt.panel(S(270, 200)); card.position = c; card.zPosition = 10; L.addChild(card);
      if (i === this.selected) { const ring = ShapeNode.rectOf(S(286, 216), 22); ring.strokeColor = Palette.gold; ring.lineWidth = 6; ring.position = P(c.x, c.y); ring.zPosition = 11; L.addChild(ring); }
      const put = (n, y) => { n.position = P(c.x, c.y + y); n.zPosition = 12; L.addChild(n); };
      put(UIArt.label(`Slot ${i + 1}`, { size: 20, color: Palette.gold }), 66);
      put(UIArt.label(l ? l.name : 'Empty', { size: l ? 25 : 26, color: l ? Palette.scarfWhite : new Color(0.75, 0.75, 0.75, 1) }), 12);
      put(UIArt.label(l ? `${l.width}×${l.height}` + (l.beaten ? '   Beaten ✓' : '') : (touch() ? 'Tap to make one' : 'Click to make one'), { size: 19, color: l?.beaten ? Palette.mint : new Color(0.8, 0.8, 0.8, 1) }), -40);
    });
  }
  say(text) {
    this.message?.removeFromParent();
    const m = UIArt.label(text, { size: 24, color: Palette.gold }); m.position = P(640, 140); m.zPosition = 30; this.addChild(m); this.message = m;
    m.run(A.sequence([A.wait(3), A.fadeOut(0.4), A.removeFromParent()]));
  }
  tick(input, dt) {
    this.t += dt;
    if (!(this.t > 0.2) || this.busy) return;
    const c = this.click, r = this.router;
    if (c) {
      const near = (p, w, h) => abs(c.x - p.x) < w && abs(c.y - p.y) < h;
      if (near(MakerMapScene.backAt, 130, 25)) { this.leave(); return; }
      if (near(MakerMapScene.hubAt, 120, 29)) { r.audio?.play('menuSelect'); r.goHub(); return; }
      if (near(MakerMapScene.pasteAt, 120, 29)) { this.paste(); return; }
      for (let i = 0; i < MakerShelf.count; i++) if (near(this.slotCenter(i), 135, 100)) { this.selected = i; this.open(); return; }
    }
    const ax = input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0), ay = input.moveY > 0.5 ? -1 : (input.moveY < -0.5 ? 1 : 0);
    if (this.lastAxis && (ax !== this.lastAxis[0] || ay !== this.lastAxis[1]) && (ax || ay)) {
      const n = this.selected + ax + ay * 4;
      if (n >= 0 && n < MakerShelf.count) { this.selected = n; r.audio?.play('menuMove'); this.drawSlots(); }
    }
    this.lastAxis = [ax, ay];
    if (r.input.confirmPressed || input.jumpPressed) this.open();
    else if (input.pausePressed) this.leave();
  }
  leave() { const r = this.router; r.audio?.play('menuSelect'); r.mapWorld = r.manifest.worlds.findIndex(w => w.id === 'w3'); r.goMap(); }
  open() {
    const r = this.router;
    r.audio?.play('menuSelect'); r.makerSlot = this.selected;
    if (!r.makerShelf.slots[this.selected]) r.makerShelf.save(MakerLevel.blank(), this.selected);
    r.goMaker(this.selected);
  }
  /// Browsers don't let a page read the clipboard by itself, so the code is pasted into a box.
  async paste() {
    const r = this.router;
    this.busy = true;
    const text = await askText({ title: 'Paste a level code', note: 'Paste the code a friend sent you (it starts with PJP1:).', placeholder: 'PJP1:…', multiline: true, ok: 'Play', input: r.input });
    this.busy = false;
    if (text == null) return;
    let level = null; try { level = await MakerLevel.from(text); } catch { level = null; }
    if (!level) { this.say(text === '' ? 'Paste a level code first.' : "That isn't a level code."); r.audio?.play('hurt'); return; }
    if (!level.start || !level.goal) { this.say('That level has no start or finish.'); return; }
    r.audio?.play('menuSelect');
    r.goMakerPlay({ level, slot: null, fromStart: true, fromHub: false });
  }
}

/// The level maker: the grid, a palette along the bottom, buttons along the top. Saves on every change.
export class MakerScene extends GameScene {
  static cell = 32; static gridY = 150; static gridH = 480;
  static get cols() { return Math.trunc(1280 / MakerScene.cell); }
  static get rows() { return Math.trunc(MakerScene.gridH / MakerScene.cell); }
  static shareYes = P(530, 232); static shareNo = P(770, 232);
  static buttons = [
    { id: 'back', text: '◀ Back', x: 70, w: 120 }, { id: 'name', text: 'Name', x: 230, w: 180 }, { id: 'look', text: 'Look', x: 410, w: 160 }, { id: 'music', text: 'Music', x: 580, w: 160 },
    { id: 'size', text: 'Size', x: 745, w: 150 }, { id: 'undo', text: 'Undo', x: 880, w: 100 }, { id: 'play', text: 'Play', x: 995, w: 110 }, { id: 'share', text: 'Share', x: 1112, w: 100 }, { id: 'delete', text: '🗑', x: 1225, w: 90 },
  ];
  static sizeButtons = [
    { id: 'wider', text: 'Wider', at: P(470, 400) }, { id: 'narrower', text: 'Narrower', at: P(810, 400) },
    { id: 'taller', text: 'Taller', at: P(470, 320) }, { id: 'shorter', text: 'Shorter', at: P(810, 320) }, { id: 'done', text: 'Done', at: P(640, 225) },
  ];
  constructor(router, slot) {
    super(router);
    this.slot = slot; this.level = router.makerShelf.slots[slot] ?? MakerLevel.blank();
    this.undo = []; this.tool = 0; this.scroll = P(0, 0);
    this.grid = new Node(); this.cursor = ShapeNode.rectOf(S(32, 32)); this.tiles = null;
    this.bar = new Node(); this.status = null; this.paletteNode = new Node(); this.shareAsk = null; this.sizeAsk = null;
    this.naming = null; this.deleteArmed = 0; this.t = 0; this.lastCell = null; this.wasDown = false; this.pressOnGrid = false; this.scrollWait = 0;
    this.gridContent = new CropNode(); this.panRest = P(0, 0); this.busy = false;
  }
  didMove() {
    const theme = Theme.named(this.level.theme), r = this.router;
    this.backgroundColor = theme.skyTop;
    this.sky = sprite({ color: theme.skyBottom, size: S(1280, MakerScene.gridH) }); this.sky.anchorPoint = P(0, 0); this.sky.position.y = MakerScene.gridY; this.sky.zPosition = -10; this.addChild(this.sky);
    this.grid.position = P(0, MakerScene.gridY); this.grid.zPosition = 1; this.addChild(this.grid);
    const mask = sprite({ color: Color.WHITE, size: S(1280, MakerScene.gridH) }); mask.anchorPoint = P(0, 0); this.gridContent.maskNode = mask;
    this.grid.addChild(this.gridContent);
    const cur = this.cursor; cur.strokeColor = Palette.gold; cur.lineWidth = 3; cur.fillColor = Palette.gold.withAlpha(0.15); cur.zPosition = 5; cur.isHidden = true; this.grid.addChild(cur);
    const shelf = sprite({ color: Palette.navy, size: S(1280, MakerScene.gridY) }); shelf.anchorPoint = P(0, 0); shelf.zPosition = 2; this.addChild(shelf);
    const top = sprite({ color: Palette.navy, size: S(1280, 720 - MakerScene.gridY - MakerScene.gridH) }); top.anchorPoint = P(0, 0); top.position.y = MakerScene.gridY + MakerScene.gridH; top.zPosition = 2; this.addChild(top);
    this.addChild(this.bar); this.bar.zPosition = 20; this.addChild(this.paletteNode); this.paletteNode.zPosition = 20;
    this.rebuild(); this.drawPalette();
    r.audio?.playMusic(this.level.music);
  }

  // ── drawing ──
  rebuild() {
    const L = this.level, cell = MakerScene.cell;
    this.gridContent.removeAllChildren();
    const world = new Node(); world.setScale(cell / Tuning.tile); world.position = P(-this.scroll.x * cell, -this.scroll.y * cell);
    this.gridContent.addChild(world);
    const lines = new ShapeNode(), p = new CGPath();
    for (let c = 0; c <= L.width; c++) { p.move(P(c * 64, 0)); p.addLine(P(c * 64, L.height * 64)); }
    for (let r = 0; r <= L.height; r++) { p.move(P(0, r * 64)); p.addLine(P(L.width * 64, r * 64)); }
    lines.path = p; lines.strokeColor = Color.WHITE.withAlpha(0.12); lines.lineWidth = 2; world.addChild(lines);
    try {
      const map = TileMap.fromAscii(L.tiles.join('\n'));
      this.tiles = new TileLayer(map, Theme.named(L.theme)); world.addChild(this.tiles);
      this.tiles.stream(P((this.scroll.x + MakerScene.cols / 2) * 64, (this.scroll.y + MakerScene.rows / 2) * 64));
    } catch { this.tiles = null; }
    const put = (n, at, z = 3) => { n.position = P((at[0] + 0.5) * 64, at[1] * 64); n.zPosition = z; world.addChild(n); };
    for (const th of L.things) put(new MakerTool('', null, th.type, th.props).icon(), th.at);
    for (const rp of L.ropes) { const l = ShapeNode.rect(R(-4, -rp.length * 64, 8, rp.length * 64 + 64)); l.fillColor = Palette.gold; l.strokeColor = Palette.outline; l.lineWidth = 2; put(l, rp.at); }
    if (L.start) { const n = MakerTool.all.find(t => t.kind === 'start').icon(); n.setScale(1.1); put(n, L.start, 4); }
    if (L.goal) { const n = sprite(EnemyArt.goal(), { size: S(100, 144) }); n.anchorPoint = P(0.5, 0); put(n, L.goal, 4); }
    this.drawBar();
  }
  drawBar() {
    const L = this.level;
    this.bar.removeAllChildren();
    for (const b of MakerScene.buttons) {
      let text = b.text;
      switch (b.id) {
      case 'name': text = this.naming != null ? this.naming + '▌' : L.name; break;
      case 'look': text = 'Look: ' + Theme.named(L.theme).id; break;
      case 'music': text = '♪ ' + L.music; break;
      case 'size': text = `${L.width}×${L.height}`; break;
      case 'delete': text = this.deleteArmed > 0 ? 'Sure?' : 'Delete'; break;
      }
      const n = UIArt.button(text, [...text].length > 12 ? 17 : 20, { size: S(b.w, 44),
        color: b.id === 'play' ? Palette.holly : (b.id === 'delete' ? Palette.candyRed : (this.naming != null && b.id === 'name' ? Palette.pine : Palette.navy)) });
      n.position = P(b.x, 690); this.bar.addChild(n);
    }
    this.status?.removeFromParent();
    const problems = L.problems(true).filter(p => p !== 'notBeaten');
    const words = { noStart: 'needs a Start', noGoal: 'needs a Finish', badName: 'needs a name (letters and numbers)', tooMany: 'has too many things' };
    const state = L.beaten ? 'Beaten ✓  Ready to share' : (!problems.length ? 'Finish it once from the start to share it' : 'This level ' + problems.map(p => words[p]).filter(Boolean).join(' and '));
    const s = UIArt.label(`${MakerTool.all[this.tool].name}   ·   ${state}`, { size: 20, color: L.beaten ? Palette.mint : Palette.gold });
    s.position = P(640, 645); s.zPosition = 21; this.addChild(s); this.status = s;
  }
  paletteSpot(i) { return P(52 + (i % 16) * 78, 110 - Math.trunc(i / 16) * 70); }
  drawPalette() {
    this.paletteNode.removeAllChildren();
    MakerTool.all.forEach((tl, i) => {
      const p = this.paletteSpot(i);
      const box = ShapeNode.rectOf(S(70, 62), 10);
      box.fillColor = i === this.tool ? Palette.gold.withAlpha(0.35) : Color.WHITE.withAlpha(0.08); box.strokeColor = i === this.tool ? Palette.gold : Color.CLEAR; box.lineWidth = 3;
      box.position = p; this.paletteNode.addChild(box);
      const icon = tl.icon(); icon.setScale(icon.xScale * 0.7); icon.position = P(p.x, p.y - 23); this.paletteNode.addChild(icon);
    });
  }

  // ── changes ──
  change(f) {
    const before = this.level.copy();
    f(this.level);
    if (same(this.level, before)) return;
    this.undo.push(before); if (this.undo.length > 50) this.undo.shift();
    this.router.makerShelf.save(this.level, this.slot);
  }
  cellAt(p) {
    const { gridY, gridH, cell } = MakerScene;
    if (!(p.y >= gridY && p.y < gridY + gridH)) return null;
    const c = floor(p.x / cell + this.scroll.x), r = floor((p.y - gridY) / cell + this.scroll.y);
    return c >= 0 && c < this.level.width && r >= 0 && r < this.level.height ? [c, r] : null;
  }
  apply(c, r, erase) {
    const tl = MakerTool.all[this.tool], old = this.level.copy();
    this.change(l => {
      if (erase || (tl.kind == null && tl.tile == null)) l.erase(c, r);
      else if (tl.tile) l.setTile(c, r, tl.tile);
      else if (tl.kind) l.place({ type: tl.kind, at: [c, r], props: tl.props });
    });
    const k = tl.kind, changed = !same(this.level, old);
    if (!changed && !erase && k && k !== 'start' && k !== 'goal') {
      if (k === 'goldenOrnament' && old.things.filter(t => t.type === 'goldenOrnament').length >= MakerLevel.limits.maxOrnaments) this.flash('3 golden ornaments at most');
      else if (old.things.length >= MakerLevel.limits.maxThings || (k === 'rope' && old.ropes.length >= MakerLevel.limits.maxRopes)) this.flash("That's as many as a level can hold");
    }
    if (changed) {
      if (tl.tile && !erase && JSON.stringify(this.level.things) === JSON.stringify(old.things) && this.tiles) {
        try { this.tiles.update(TileMap.fromAscii(this.level.tiles.join('\n')), [[c, r]]); this.drawBar(); } catch { this.rebuild(); }
      } else this.rebuild();
      this.router.audio?.play('menuMove');
    }
  }
  /// Two fingers on a touch screen move the view (in scene points; the grid moves a whole cell at a time).
  panBy(dx, dy) {
    if (this.naming != null || this.sizeAsk || this.shareAsk) return;
    const cell = MakerScene.cell;
    this.panRest = P(this.panRest.x - dx / cell, this.panRest.y - dy / cell);
    const sx = Math.trunc(this.panRest.x), sy = Math.trunc(this.panRest.y);
    if (!sx && !sy) return;
    this.panRest = P(this.panRest.x - sx, this.panRest.y - sy);
    const maxX = max(0, this.level.width - MakerScene.cols), maxY = max(0, this.level.height - MakerScene.rows);
    const next = P(min(maxX, max(0, this.scroll.x + sx)), min(maxY, max(0, this.scroll.y + sy)));
    if (next.x !== this.scroll.x || next.y !== this.scroll.y) { this.scroll = next; this.rebuild(); }
  }

  tick(input, dt) {
    const r = this.router, click = this.click;
    this.t += dt;
    if (this.busy) return;
    if (this.deleteArmed > 0) { this.deleteArmed = max(0, this.deleteArmed - dt); if (this.deleteArmed === 0) this.drawBar(); }
    if (this.naming != null) {           // typing a name: letters, Delete, Enter to keep, Esc to cancel
      const typing = this.naming;
      let name = typing;
      for (const ch of r.input.takeTyped()) {
        if (ch === '\b') { const s = [...name]; s.pop(); name = s.join(''); } else name = MakerLevel.cleanName(name + ch);
      }
      if (r.input.confirmPressed || click) { this.naming = null; const n = name; this.change(l => { l.name = n; }); this.drawBar(); return; }
      if (input.pausePressed) { this.naming = null; this.drawBar(); return; }
      if (name !== typing) { this.naming = name; this.drawBar(); }
      return;
    }
    r.input.takeTyped();
    if (this.sizeAsk) {                     // the Size panel
      if (input.pausePressed || r.input.confirmPressed) { this.sizeAsk.removeFromParent(); this.sizeAsk = null; this.rebuild(); } else this.sizeClick(click);
      return;
    }
    if (this.shareAsk) {               // "Share this level?"
      const hit = (p, c) => abs(c.x - p.x) < 105 && abs(c.y - p.y) < 27;
      if (r.input.confirmPressed || (click && hit(MakerScene.shareYes, click))) {
        this.shareAsk.removeFromParent(); this.shareAsk = null; r.audio?.play('menuSelect');
        r.share(this.level).then(msg => this.flash(msg));
      } else if (input.pausePressed || (click && hit(MakerScene.shareNo, click))) {
        this.shareAsk.removeFromParent(); this.shareAsk = null; r.audio?.play('menuMove');
      }
      return;
    }
    if (r.input.takeUndo()) this.undoLast(true);
    if (input.pausePressed) { this.back(); return; }
    if (click && click.y > MakerScene.gridY + MakerScene.gridH) { this.button(click); return; }
    if (click && click.y < MakerScene.gridY) {
      const i = MakerTool.all.findIndex((_, k) => abs(click.x - this.paletteSpot(k).x) < 36 && abs(click.y - this.paletteSpot(k).y) < 31);
      if (i >= 0) { this.tool = i; r.audio?.play('menuMove'); this.drawPalette(); this.drawBar(); return; }
    }
    // Scrolling with the arrow keys.
    this.scrollWait -= dt;
    if ((input.moveX !== 0 || input.moveY !== 0) && this.scrollWait <= 0) {
      const maxX = max(0, this.level.width - MakerScene.cols), maxY = max(0, this.level.height - MakerScene.rows);
      const sx = input.moveX < 0 ? -1 : (input.moveX > 0 ? 1 : 0), sy = input.moveY < 0 ? -1 : (input.moveY > 0 ? 1 : 0);
      this.scroll = P(min(maxX, max(0, this.scroll.x + sx * 2)), min(maxY, max(0, this.scroll.y + sy)));
      this.scrollWait = 0.06; this.rebuild();
    }
    // Drawing on the grid: left button (or a finger) places, dragging paints tiles; the right button erases.
    // Only a press that began on the grid draws, so dragging in from the palette or the buttons does nothing.
    // A click is a new press, at the spot where the button went down (the mouse may have moved on since).
    const p = click ?? this.lastPointer ?? this.pointer;
    const down = this.leftHeld || this.rightHeld || click != null;
    if (click) this.lastCell = null;
    if (down && (!this.wasDown || click)) this.pressOnGrid = p ? this.cellAt(p) != null : false;
    if (!down) { this.pressOnGrid = false; this.lastCell = null; }
    this.wasDown = down;
    const at = p ? this.cellAt(p) : null;
    if (at) {
      const [c, rw] = at;
      this.cursor.isHidden = touch() && !down;
      this.cursor.position = P((c - this.scroll.x + 0.5) * MakerScene.cell, (rw - this.scroll.y + 0.5) * MakerScene.cell);
      const tl = MakerTool.all[this.tool], paints = tl.tile != null || tl.kind == null || this.rightHeld;
      const lc = this.lastCell;
      if (down && this.pressOnGrid && (!lc || lc[0] !== c || lc[1] !== rw) && (paints || !lc)) {
        // A quick drag skips cells between frames: fill in the line between them.
        const from = lc ?? [c, rw], n = max(abs(c - from[0]), abs(rw - from[1]));
        for (let i = n === 0 ? 0 : 1; i <= n; i++) {
          const k = n === 0 ? 0 : i / n;
          this.apply(from[0] + Math.round((c - from[0]) * k), from[1] + Math.round((rw - from[1]) * k), this.rightHeld);
        }
        this.lastCell = [c, rw];
      }
    } else this.cursor.isHidden = true;
  }
  undoLast(sound) {
    const prev = this.undo.pop(); if (!prev) return;
    this.level = prev; this.router.makerShelf.save(this.level, this.slot); this.clampScroll(); this.rebuild();
    if (sound) this.router.audio?.play('menuMove');
  }

  async button(c) {
    const b = MakerScene.buttons.find(b => abs(c.x - b.x) < b.w / 2 && abs(c.y - 690) < 24);
    if (!b) return;
    const r = this.router, L = this.level;
    r.audio?.play('menuSelect');
    switch (b.id) {
    case 'back': this.back(); break;
    case 'name':
      if (touch()) {          // a real text box, so the on-screen keyboard comes up
        this.busy = true;
        const name = await askText({ title: 'Name your level', note: 'Letters, numbers and a little punctuation.', value: L.name, maxLength: MakerLevel.limits.maxName, ok: 'Keep', input: r.input });
        this.busy = false;
        if (name != null) { const n = MakerLevel.cleanName(name); this.change(l => { l.name = n; }); this.drawBar(); }
      } else { this.naming = L.name; r.input.takeTyped(); this.drawBar(); }
      break;
    case 'look':
      this.change(l => { l.theme = MakerLevel.looks[(MakerLevel.looks.indexOf(l.theme) + 1) % MakerLevel.looks.length]; });
      this.backgroundColor = Theme.named(this.level.theme).skyTop; this.sky.color = Theme.named(this.level.theme).skyBottom; this.rebuild(); break;
    case 'music':
      this.change(l => { l.music = MakerLevel.tunes[(MakerLevel.tunes.indexOf(l.music) + 1) % MakerLevel.tunes.length]; });
      r.audio?.playMusic(this.level.music); this.drawBar(); break;
    case 'size': this.showSize(); break;
    case 'undo': this.undoLast(false); break;
    case 'play': {
      const p = L.problems(false)[0];
      if (p) {
        const say = { noStart: 'Put a Start somewhere first', noGoal: 'Put a Finish somewhere first', badName: 'Give the level a name first (press its name)', tooMany: 'There are too many things in it', tooBig: 'The level is the wrong size' };
        this.flash(say[p] ?? "This level can't be played yet"); return;
      }
      r.goMakerPlay({ level: L.copy(), slot: this.slot, fromStart: true, fromHub: false });
      break; }
    case 'share': {
      const p = L.problems(true);
      if (p.includes('noStart') || p.includes('noGoal')) this.flash('Put a Start and a Finish in first');
      else if (p.includes('badName')) this.flash('Give the level a name first (press its name)');
      else if (p.includes('notBeaten')) this.flash('Beat your level once from the Start, then share it');
      else if (p.length) this.flash('This level is too big to share');
      else this.askShare();
      break; }
    case 'delete':
      if (this.deleteArmed > 0) { r.makerShelf.save(null, this.slot); r.goMakerMap(); } else { this.deleteArmed = 3; this.drawBar(); }
      break;
    }
  }
  /// The Size panel: grow or shrink one side at a time. Shrinking never cuts anything off: it's refused instead.
  showSize() {
    this.sizeAsk?.removeFromParent();
    const n = new Node(); n.zPosition = 50;
    const dim = sprite({ color: new Color(0, 0, 0, 0.55), size: S(1280, 720) }); dim.anchorPoint = P(0, 0); n.addChild(dim);
    const card = UIArt.panel(S(700, 420)); card.position = P(640, 360); n.addChild(card);
    const t = UIArt.label(`Size: ${this.level.width} wide, ${this.level.height} tall`, { size: 32, color: Palette.gold }); t.position = P(640, 480); n.addChild(t);
    for (const b of MakerScene.sizeButtons) {
      const k = UIArt.button(b.text, 24, { size: S(b.id === 'done' ? 180 : 230, 54), color: b.id === 'done' ? Palette.holly : Palette.navy });
      k.position = b.at; n.addChild(k);
    }
    this.addChild(n); this.sizeAsk = n;
  }
  sizeClick(c) {
    if (!c) return;
    const b = MakerScene.sizeButtons.find(b => abs(c.x - b.at.x) < 115 && abs(c.y - b.at.y) < 27);
    if (!b) return;
    const r = this.router, lim = MakerLevel.limits;
    r.audio?.play('menuSelect');
    let w = this.level.width, h = this.level.height;
    switch (b.id) {
    case 'wider': w = min(lim.maxWidth, w + 20); break;
    case 'narrower': w = max(lim.minWidth, w - 20); break;
    case 'taller': h = min(lim.maxHeight, h + 2); break;
    case 'shorter': h = max(lim.minHeight, h - 2); break;
    default: this.sizeAsk?.removeFromParent(); this.sizeAsk = null; this.rebuild(); return;
    }
    if (w === this.level.width && h === this.level.height) { this.flash(`It can't go any ${b.id === 'wider' || b.id === 'taller' ? 'bigger' : 'smaller'} that way`, 268); return; }
    const l = this.level.copy();
    if (l.resize(w, h)) { this.change(x => { Object.assign(x, l.copy()); }); this.clampScroll(); this.rebuild(); this.showSize(); }
    else this.flash('Something is in the way at the edge. Clear it first!', 268);
  }
  clampScroll() { this.scroll = P(min(this.scroll.x, max(0, this.level.width - MakerScene.cols)), min(this.scroll.y, max(0, this.level.height - MakerScene.rows))); }
  askShare() {
    const n = new Node(); n.zPosition = 50;
    const dim = sprite({ color: new Color(0, 0, 0, 0.55), size: S(1280, 720) }); dim.anchorPoint = P(0, 0); n.addChild(dim);
    const card = UIArt.panel(S(760, 420)); card.position = P(640, 370); n.addChild(card);
    [[`Share “${this.level.name}”`, 34, Palette.gold],
     ['A new tab will open GitHub with your level ready to send.', 21, Palette.scarfWhite],
     ['You need a GitHub account for this. Ask a grown-up first!', 21, Palette.scarfWhite],
     ['A person checks every level before it goes in the hub.', 21, Palette.scarfWhite],
     ['Never write your real name or where you live.', 21, Palette.mint]].forEach(([text, size, color], i) => {
      const l = UIArt.label(text, { size, color }); l.position = P(640, 510 - i * 46 - (i > 0 ? 14 : 0)); n.addChild(l);
    });
    const yes = UIArt.button('Open GitHub', 24, { size: S(210, 54), color: Palette.holly }); yes.position = MakerScene.shareYes; n.addChild(yes);
    const no = UIArt.button('Cancel', 24, { size: S(180, 54), color: Palette.navy }); no.position = MakerScene.shareNo; n.addChild(no);
    this.addChild(n); this.shareAsk = n;
  }
  flash(text, y = 400) {
    const m = UIArt.label(text, { size: 26, color: Palette.gold }); m.position = P(640, y); m.zPosition = 60; this.addChild(m);
    m.run(A.sequence([A.wait(2.2), A.fadeOut(0.3), A.removeFromParent()]));
  }
  back() { this.router.audio?.play('menuSelect'); this.router.goMakerMap(); }
}
