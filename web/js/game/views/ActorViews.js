// Ported from Sources/Game/Views/ActorViews.swift: maps actor kinds to nodes and keeps them in sync with the simulation.
import { Color } from '../engine/color.js';
import { CGPath } from '../engine/cg.js';
import { P, S } from '../engine/geom.js';
import { Node, SpriteNode, ShapeNode, EmitterNode, sprite as spriteNode } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex } from '../art/Palette.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { NorthArt } from '../art/NorthArt.js';
import { StoryArt } from '../art/StoryArt.js';
import { PomArt } from '../art/PomArt.js';
import { UIArt } from '../art/UIArt.js';
import { PowerText } from '../art/Powers.js';
import { powerFromGift } from '../../core/LevelData.js';
import { Platform, Bauble } from '../../core/Platforms.js';
import { Slush, Candle } from '../../core/ActorsMore.js';
import { OldDrift, GloomBeam } from '../../core/Boss.js';
import { cycleShare } from '../../core/ActorsNorth.js';
const { sin, cos, abs, min, max, atan2 } = Math;

export const PowerNames = { gustScarf: 'Gust Scarf', rocketSled: 'Rocket Sled', stickyMittens: 'Sticky Mittens', jingleBoots: 'Jingle Boots' };

export const ActorViews = {
  /// `tree`: the level is part of the great tree, where the goal is a light switch instead of a chimney.
  make(a, tree = false) {
    const n = new Node()
    const sprite = (tex, size, anchorY = 0) => { const s = spriteNode(tex, { size }); s.anchorPoint = P(0.5, anchorY); s.name = 'sprite'; return s }
    const W = a.box.w, H = a.box.h
    switch (a.kind) {
    case 'grumpyGift': n.addChild(sprite(EnemyArt.grumpyGift(0), S(72, 72))); break
    case 'hollyHedgehog': n.addChild(sprite(EnemyArt.hollyHedgehog(0), S(76, 62))); break
    case 'jingleBat': n.addChild(sprite(EnemyArt.jingleBat(0), S(96, 64))); break
    case 'fruitcakeBlob': n.addChild(sprite(EnemyArt.fruitcake(false), S(72, 62))); break
    case 'fruitcakeCrumb': n.addChild(sprite(EnemyArt.fruitcake(true), S(40, 34))); break
    case 'peppermint': n.addChild(sprite(EnemyArt.peppermint(), S(36, 36), 0.5)); break
    case 'goldenOrnament': n.addChild(sprite(EnemyArt.ornament(), S(56, 64), 0.5)); break
    case 'powerupGift': {
      const p = powerFromGift(a.props.power)
      n.addChild(sprite(EnemyArt.powerGift(p), S(130, 130), 0))
      const l = UIArt.label(PowerNames[p], { size: 26, color: PowerText.color(p) }); l.position.y = 152; n.addChild(l)
      break }
    case 'checkpoint':
      if (H > 1000) {     // in the sky: a hoop, and a faint line where it counts
        const beam = spriteNode({ color: Palette.gold.withAlpha(0.08), size: S(18, H) }); beam.anchorPoint = P(0.5, 0); beam.name = 'beam'; beam.zPosition = -1; n.addChild(beam)
        n.addChild(sprite(NorthArt.hoop(false), S(110, 200)))
      } else n.addChild(sprite(EnemyArt.checkpoint(false), S(64, 140)))
      break
    case 'goal': n.addChild(sprite(tree ? TreeArt.goal() : EnemyArt.goal(), S(140, 200))); break
    case 'sign': n.addChild(sprite(EnemyArt.sign(), S(64, 110))); break
    case 'giantSnowball': n.addChild(sprite(EnemyArt.snowball(), S(104, 104), 0.5)); break
    case 'fallingIcicle': n.addChild(sprite(EnemyArt.icicle(), S(36, 68))); break
    case 'avalanche': {
      const s = sprite(EnemyArt.avalancheFront(), S(260, 1600)); s.anchorPoint = P(1, 0.5)
      const wall = spriteNode({ color: Palette.snowWhite, size: S(3000, 1600) }); wall.anchorPoint = P(1, 0.5)
      wall.position.x = -250
      n.addChild(wall); n.addChild(s)
      break }
    case 'windZone': {
      const w = W, h = H
      const e = new EmitterNode()
      e.particleTexture = EnemyArt.windStreak()
      e.particleBirthRate = w / 64 * 14; e.particleLifetime = h / 420
      e.particlePositionRange = { dx: w, dy: 0 }; e.position = P(w / 2, 0)
      e.emissionAngle = Math.PI / 2; e.particleSpeed = 420; e.particleAlpha = 0.5; e.particleAlphaSpeed = -0.4
      e.particleScale = 0.7; e.particleScaleRange = 0.3
      n.addChild(e)
      const glow = spriteNode({ color: Color.WHITE.withAlpha(0.06), size: S(w, h) }); glow.anchorPoint = P(0, 0)
      n.addChild(glow)
      break }
    case 'oldDrift': {
      n.addChild(sprite(EnemyArt.oldDrift(0), S(240, 190), 0.12))
      const stars = spriteNode(EnemyArt.dizzyStars()); stars.size = { width: 150, height: 50 }
      stars.position.y = 185; stars.zPosition = 1; stars.name = 'stars'; stars.isHidden = true; n.addChild(stars)
      break }
    case 'marshmallow': n.addChild(sprite(EnemyArt.marshmallow(), S(96, 60))); break
    case 'cocoa': n.addChild(sprite(EnemyArt.cocoa(), S(64, 68))); break
    case 'nutcracker': n.addChild(sprite(EnemyArt.nutcracker(false), S(84, 108))); break
    case 'candyShot': n.addChild(sprite(EnemyArt.candyShot(), S(36, 36), 0.5)); break
    case 'crumble': n.addChild(sprite(EnemyArt.crumble(), S(70, 34), 1)); break
    case 'gondola': case 'cableCar': n.addChild(sprite(EnemyArt.gondola(W), S(W + 12, 120))); break
    case 'twinkle': {
      const g = Math.trunc(a.props.group ?? 0)
      n.addChild(sprite(EnemyArt.twinkle(W, g, true), S(W + 8, 40)))
      const ghost = spriteNode(EnemyArt.twinkle(W, g, false), { size: S(W + 8, 40) }); ghost.anchorPoint = P(0.5, 0); ghost.zPosition = -1; n.addChild(ghost)
      break }
    case 'rideStar': n.addChild(sprite(EnemyArt.star(W), S(W + 90, 110))); break
    case 'toyTrain': n.addChild(sprite(EnemyArt.train(W), S(W + 96, 120))); break
    case 'popper': { const s = sprite(EnemyArt.popper(), S(130, 90), 0.5); s.anchorPoint.x = 0.4; n.addChild(s); break }
    case 'bell': n.addChild(sprite(EnemyArt.bell(false), S(90, 116))); break
    case 'snowLauncher': n.addChild(sprite(EnemyArt.snowLauncher(), S(150, 130))); break
    case 'gate': {
      const g = a, h = g.height
      n.addChild(sprite(EnemyArt.gate(h), S(72, h * 64)))
      for (let i = 0; i < g.total; i++) { const b = ShapeNode.circle(9); b.strokeColor = Palette.outline; b.lineWidth = 3; b.name = `lamp${i}`; b.zPosition = 1; b.position = P(i * 26 - (g.total - 1) * 13, h * 32); n.addChild(b) }
      break }
    case 'slush': case 'gloomTide': {
      const s = a, w = s.width
      const body = spriteNode({ color: a.kind === 'gloomTide' ? TreeArt.gloomDark.withAlpha(0.92) : hex(0xFF8FB4).withAlpha(0.9), size: S(w, 4000) }); body.anchorPoint = P(0.5, 1); n.addChild(body)
      for (let i = 0; i < Math.trunc(w / 48); i++) { const b = ShapeNode.ellipseOf(S(66, 40)); b.fillColor = a.kind === 'gloomTide' ? TreeArt.gloom : Palette.snowWhite; b.strokeColor = Palette.outline; b.lineWidth = 3; b.name = `wave${i}`; b.zPosition = -0.5; b.position.x = i * 48 + 24 - w / 2; n.addChild(b) }
      break }
    case 'candle': {
      const w = W, h = H, count = Math.trunc(W / 64)
      const air = spriteNode({ color: Palette.windowGlow.withAlpha(0.1), size: S(w, h) }); air.anchorPoint = P(0, 0); air.name = 'air'; n.addChild(air)
      const e = new EmitterNode(); e.name = 'warmth'; e.particleTexture = EnemyArt.windStreak(); e.particleBirthRate = w / 64 * 9; e.particleLifetime = h / 300
      e.particlePositionRange = { dx: w, dy: 0 }; e.position = P(w / 2, 30); e.emissionAngle = Math.PI / 2; e.particleSpeed = 300; e.particleAlpha = 0.6; e.particleAlphaSpeed = -0.3 * 300 / h
      e.particleColor = Palette.windowGlow; e.particleColorBlendFactor = 1; e.particleScale = 0.7; e.particleScaleRange = 0.3; n.addChild(e)
      for (let i = 0; i < count; i++) {
        const v = i + Math.trunc(a.box.x / 64), x = (i + 0.5) * 64
        const s = spriteNode(TreeArt.candle(v), { size: S(64, 84) }); s.anchorPoint = P(0.5, 0); s.position.x = x; s.zPosition = 1; n.addChild(s)
        const f = spriteNode(TreeArt.flame(), { size: S(90, 100) }); f.anchorPoint = P(0.5, 0.18); f.position = P(x, TreeArt.candleTops[v % 3]); f.zPosition = 2; f.name = 'flame'; n.addChild(f)
      }
      break }
    case 'bauble': {
      const b = a, s = sprite(TreeArt.bauble(b.home.w, Math.trunc(b.home.x / 64)), S(b.home.w + 10, 120)); s.zPosition = 1
      const string = new ShapeNode(); string.name = 'string'; string.strokeColor = Palette.gold; string.lineWidth = 4; string.lineJoin = 'round'; n.addChild(string); n.addChild(s)
      const sprig = spriteNode(TreeArt.sprig(), { size: S(90, 49) }); sprig.name = 'sprig'; sprig.zPosition = 0.5; n.addChild(sprig)
      break }
    case 'skyLantern': n.addChild(sprite(TreeArt.lantern(W), S(W + 70, 160))); break
    case 'fairyLight': {
      const g = Math.trunc(a.props.group ?? 0), size = S(W + 40, 70)
      n.addChild(sprite(TreeArt.fairy(W, g, true), size))
      const ghost = spriteNode(TreeArt.fairy(W, g, false), { size }); ghost.anchorPoint = P(0.5, 0); ghost.zPosition = -1; n.addChild(ghost)
      break }
    case 'squirrel': n.addChild(sprite(TreeArt.squirrel(false), S(92, 92))); break
    case 'pinecone': n.addChild(sprite(TreeArt.pinecone(), S(44, 52), 0.5)); break
    case 'tangle': n.addChild(sprite(TreeArt.tangle(true), S(104, 104), 0.5)); break
    case 'gloomling': n.addChild(sprite(TreeArt.gloomling(), S(84, 84), 0.5)); break
    case 'crookedStar': n.addChild(sprite(TreeArt.star(0), S(220, 220), 0.48)); break
    case 'starBulb': n.addChild(sprite(TreeArt.bulb(false), S(120, 129), 0.11)); break
    case 'gloomShard': n.addChild(sprite(TreeArt.shard(), S(70, 50), 0.5)); break
    case 'gloomBeam':
      for (const [w, col] of [[1.0, TreeArt.gloom.withAlpha(0.75)], [0.6, TreeArt.gloomGlow], [0.25, Color.WHITE]]) { const s = spriteNode({ color: col, size: S(W * w, H) }); s.anchorPoint = P(0.5, 0); n.addChild(s) }
      break
    case 'penguin': n.addChild(sprite(EnemyArt.penguin(0), S(92, 64))); break
    // World 3
    case 'iceFloe': {
      const water = spriteNode({ color: hex(0x1C4E7A).withAlpha(0.6), size: S(W + 30, 10) }); water.name = 'water'; water.zPosition = 1
      n.addChild(sprite(NorthArt.floe(W), S(W + 8, 44), 0.9)); n.addChild(water)
      break }
    case 'seal': n.addChild(sprite(NorthArt.seal(true), S(80, 64))); break
    case 'snowHare': n.addChild(sprite(NorthArt.hare(0), S(70, 64))); break
    case 'gust': {
      const w = W, h = H, push = a.strength
      const e = new EmitterNode(); e.name = 'wind'; e.particleTexture = NorthArt.gustStreak()
      e.particleBirthRate = 0; e.particleLifetime = w / 700
      e.particlePositionRange = { dx: 0, dy: h }; e.position = P(push < 0 ? w : 0, h / 2)
      e.emissionAngle = push < 0 ? Math.PI : 0; e.particleSpeed = 700; e.particleAlpha = 0.6; e.particleScale = 0.8; e.particleScaleRange = 0.4
      n.addChild(e)
      break }
    case 'auroraBridge': {
      const c = Math.trunc(a.props.color ?? 0)
      n.addChild(sprite(NorthArt.bridge(W, { color: c }), S(W + 8, 34), 0.7))
      const ghost = ShapeNode.rectOf(S(W, 10), 5); ghost.strokeColor = NorthArt.auroraColors[c % 3].withAlpha(0.5)
      ghost.lineWidth = 2; ghost.name = 'ghost'; ghost.zPosition = -1; n.addChild(ghost)
      break }
    case 'toyPress': {
      const rod = spriteNode({ color: hex(0x8A8FA6), size: S(22, 900) }); rod.anchorPoint = P(0.5, 0); rod.position.y = 60; rod.zPosition = -1
      n.addChild(rod); n.addChild(sprite(NorthArt.pressHead(), S(108, 72)))
      break }
    case 'lever': n.addChild(sprite(NorthArt.lever(false), S(64, 80))); break
    case 'toySoldier': n.addChild(sprite(NorthArt.soldier(0), S(64, 88))); break
    case 'tapeBug': n.addChild(sprite(NorthArt.tapeBug(0), S(64, 46))); break
    case 'paperRolls': n.addChild(sprite(NorthArt.paperChute(), S(90, 96))); break
    case 'paperRoll': n.addChild(sprite(NorthArt.paperRoll(Math.trunc(a.spawnBox.minX / 64)), S(60, 60), 0.5)); break
    case 'ribbon': {
      const r = a, dx = r.props.dx ?? 0, dy = r.props.dy ?? 0
      const line = new ShapeNode(); const p = new CGPath(); p.move(P(0, 70)); p.addLine(P(dx, dy + 70)); line.path = p
      line.strokeColor = Palette.gold; line.lineWidth = 4; line.name = 'track'; line.zPosition = -1; n.addChild(line)
      n.addChild(sprite(NorthArt.ribbonSeat(W), S(W + 20, 90)))
      break }
    case 'gloomCloud': n.addChild(sprite(NorthArt.gloomCloud(), S(150, 104), 0.5)); break
    case 'icicleStorm': {
      const h = H
      const dust = new EmitterNode(); dust.name = 'dust'; dust.particleTexture = PomArt.puff(); dust.particleBirthRate = 0; dust.particleLifetime = h / 260
      dust.particlePositionRange = { dx: 60, dy: 0 }; dust.position.y = h; dust.emissionAngle = -Math.PI / 2; dust.particleSpeed = 260; dust.particleAlpha = 0.8
      dust.particleScale = 0.6; n.addChild(dust)
      for (let i = 0; i < 3; i++) { const s = spriteNode(EnemyArt.icicle(), { size: S(36, 68) }); s.anchorPoint = P(0.5, 0); s.name = `ice${i}`; s.position.x = (i - 1) * 24; n.addChild(s) }
      break }
    case 'gloomSanta': n.addChild(sprite(StoryArt.santa(true).texture, S(170, 218))); break
    case 'gloomPresent': n.addChild(sprite(NorthArt.gloomPresent(false), S(56, 56), 0.5)); break
    case 'shockwave': n.addChild(sprite(NorthArt.shockwave(), S(70, 52))); break
    default:
      console.warn(`PomsJinglePeak: no view for actor kind ${a.kind}`)
      n.addChild(spriteNode({ color: new Color(1, 0, 1), size: S(W, H) }))
    }
    n.zPosition = a.kind === 'windZone' || a.kind === 'candle' || a.kind === 'gust' ? -3 : (a.kind === 'avalanche' ? 80 : (a instanceof Slush ? 35 : (a instanceof Platform ? 8 : 10)))
    return n
  },

  /// `clock` is the level's own clock (platforms run on it); `t` only drives decoration.
  sync(n, a, t, clock) {
    n.isHidden = !a.alive && a.kind !== 'checkpoint'
    const b = a.box
    if (a.kind === 'windZone') { n.position = P(b.minX, b.minY); return }
    if (a.kind === 'avalanche') { n.position = P(b.maxX, 640); n.isHidden = !a.active || !a.alive; return }
    if (a instanceof Slush) {
      n.isHidden = !a.active
      n.position = P(a.left + a.width / 2, a.front)
      for (const c of n.children) if (c.name != null) c.position.y = sin(t * 4 + c.position.x * 0.03) * 7 - 4
      return
    }
    if (a instanceof Candle) {
      n.position = P(b.minX, b.minY)
      const g = a.glow(clock)
      for (const f of n.children) {
        if (f.name === 'flame') { f.yScale = g * (1 + 0.08 * sin(t * 13 + f.position.x)); f.xScale = g > 0 ? 1 : 0; f.isHidden = g === 0 }
        else if (f.name === 'air') f.alpha = g
        else if (f.name === 'warmth') f.particleBirthRate = g > 0 ? b.w / 64 * 9 : 0
      }
      return
    }
    if (a.kind === 'gloomBeam') { n.position = P(b.center.x, b.minY); n.xScale = min(1, a.age * 14) * min(1, max(0.05, (GloomBeam.time - a.age) * 8)); return }
    const s = n.childNode('sprite'); if (!s) return
    const ud = s.userData ??= {}
    switch (a.kind) {
    case 'peppermint': case 'goldenOrnament':
      n.position = P(b.center.x, b.center.y + sin(t * 3 + b.minX * 0.01) * 4)
      if (a.kind === 'goldenOrnament') s.zRotation = sin(t * 2) * 0.15
      break
    case 'giantSnowball':
      n.position = P(b.center.x, b.center.y)
      s.zRotation -= a.vel.x / 52 / 60
      break
    case 'powerupGift': n.position = P(b.center.x, b.minY + 8 + sin(t * 2.5) * 7); break
    case 'checkpoint': {
      const hoop = b.h > 1000
      n.position = P(b.center.x, b.minY)
      if (hoop) { s.position.y = a.spawnBox.minY - 40; const beam = n.childNode('beam'); if (beam) beam.alpha = 0.6 + 0.4 * sin(t * 3) }
      if (a.reached && ud.lit == null) { s.texture = hoop ? NorthArt.hoop(true) : EnemyArt.checkpoint(true); s.userData = { lit: true } }
      break }
    case 'fallingIcicle': {
      let x = b.center.x
      if (a.phase.k === 'shaking') x += sin(t * 60) * 2
      n.position = P(x, b.minY)
      break }
    case 'oldDrift': {
      const d = a, ph = d.phase
      n.position = P(b.center.x, b.minY + sin(t * 2) * 6)
      let mood = min(Math.trunc(d.hits / 2), 2)
      if (ph.k === 'defeated' || ph.k === 'done') mood = 3
      if (ud.mood !== mood) { s.texture = EnemyArt.oldDrift(mood); s.userData = { mood } }
      if (ph.k === 'tell' && ph.a === 'snowball') { const k = 1 + 0.2 * (1 - ph.t / OldDrift.tellTime); s.setScale(k); s.colorBlendFactor = 0 }   // inhale
      else if (ph.k === 'tell' && ph.a === 'swoop') { s.setScale(1); s.colorBlendFactor = 0.45; s.color = Palette.candyRed; s.zRotation = sin(t * 45) * 0.06; n.position.y += 40 * (1 - ph.t / OldDrift.tellTime) }
      else if (ph.k === 'swooping') { s.setScale(1); s.xScale = 0.9; s.yScale = 1.15; s.colorBlendFactor = 0.3; s.color = Palette.candyRed; s.zRotation = 0 }
      else if (ph.k === 'dizzy') { s.xScale = 1.12; s.yScale = 0.82; s.colorBlendFactor = 0; s.zRotation = sin(t * 6) * 0.07 }
      else if (ph.k === 'tell') { s.setScale(1); s.colorBlendFactor = 0.4 + 0.3 * sin(t * 30); s.color = Palette.ice }
      else if (ph.k === 'flinch') { s.setScale(1); s.zRotation = sin(t * 40) * 0.08; s.colorBlendFactor = 0.5; s.color = Color.WHITE }
      else { s.setScale(1); s.zRotation = 0; s.colorBlendFactor = 0 }
      const stars = n.childNode('stars'); if (stars) { stars.isHidden = !d.isDizzy; stars.position.x = sin(t * 5) * 14 }
      break }
    case 'snowLauncher':
      n.position = P(b.center.x, b.minY)
      s.xScale = 1 + 0.14 * a.puff; s.yScale = 1 - 0.1 * a.puff
      s.zRotation = a.rung ? -0.16 : 0; s.color = Palette.outline; s.colorBlendFactor = a.rung ? 0.45 : 0      // out of action
      break
    case 'marshmallow': {
      n.position = P(b.center.x, b.minY - 2)
      const q = a.squash, k = q < 0.5 ? cos(q * 25) * (0.5 - q) * 0.7 : 0
      s.xScale = 1 + k; s.yScale = 1 - k
      break }
    case 'gondola': n.position = P(b.center.x, b.minY - 4); break
    case 'cableCar':
      n.isHidden = a.rect(clock, a.rideTime) == null
      n.position = P(b.center.x, b.minY - 4)
      break
    case 'bauble': {
      const w = b.w / 2 - 8, h = a.hook
      n.position = P(b.center.x, b.minY - 88)
      const top = P(h.x - b.center.x, h.y - b.minY + 88), p = new CGPath()
      p.move(P(-w, 112)); p.addLine(top); p.addLine(P(w, 112))
      const sprig = n.childNode('sprig'); if (sprig) sprig.position = top
      const string = n.childNode('string'); if (string) string.path = p
      break }
    case 'skyLantern':
      n.isHidden = a.rect(clock, a.rideTime) == null
      n.position = P(b.center.x, b.maxY - 154 + (a.rideTime == null ? sin(t * 2.4) * 3 : 0))
      break
    case 'fairyLight': n.position = P(b.center.x, b.maxY - 48); s.alpha = a.glow(clock); break
    case 'squirrel':
      n.position = P(b.center.x, b.minY); s.xScale = a.facing >= 0 ? 1 : -1; s.texture = TreeArt.squirrel(a.aiming != null)
      if (a.aiming != null) n.position.x += sin(t * 40) * 2
      break
    case 'pinecone': n.position = P(b.center.x, b.center.y); s.zRotation = sin(t * 20) * 0.25; break
    case 'tangle':
      n.position = P(b.center.x, b.center.y + 2); s.zRotation = -b.center.x / 28
      s.texture = TreeArt.tangle(a.lit || a.warming && Math.trunc(t * 12) % 2 === 0)
      break
    case 'gloomling': n.position = P(b.center.x, b.center.y); s.xScale = a.facing >= 0 ? 1 : -1; s.yScale = 1 + 0.05 * sin(t * 5); break
    case 'starBulb': n.position = P(b.center.x, b.minY); s.texture = TreeArt.bulb(a.lit); s.setScale(a.lit ? 1 : 1 + 0.05 * sin(t * 6)); break
    case 'gloomShard': n.position = P(b.center.x, b.center.y); s.zRotation = atan2(a.vel.y, a.vel.x); break
    case 'crookedStar': {
      n.position = P(b.center.x, b.center.y); s.texture = TreeArt.star(a.hits)
      const k = a.phase.k
      if (k === 'tell') { s.setScale(1.1 + 0.05 * sin(t * 30)); s.zRotation = sin(t * 45) * 0.05 }
      else if (k === 'healing') { s.setScale(1); s.zRotation = sin(t * 12) * 0.2 }
      else { s.setScale(1); s.zRotation = sin(t * 1.5) * 0.1 }
      break }
    case 'twinkle': n.position = P(b.center.x, b.minY - 6); s.alpha = a.glow(clock); break
    case 'rideStar': case 'toyTrain': {
      n.isHidden = a.rect(clock, a.rideTime) == null
      const star = a.kind === 'rideStar'
      n.position = P(b.center.x + (star ? 0 : 42), b.minY + (star ? -48 : -24) + (a.rideTime == null ? sin(t * 3) * 3 : 0))
      break }
    case 'popper': {
      const p = a, k = p.sinceFired < 0 ? 0.85 : (p.sinceFired < 0.3 ? 1.25 - p.sinceFired * 0.8 : 1)
      n.position = P(b.center.x, b.center.y)
      s.zRotation = p.angle; s.xScale = k; s.yScale = 2 - k
      break }
    case 'bell':
      n.position = P(b.center.x, b.minY - 2)
      if (a.rung && !ud.rung) { s.texture = EnemyArt.bell(true); s.userData = { rung: true } }
      break
    case 'gate': {
      const g = a
      for (let i = 0; i < g.total; i++) { const l = n.childNode(`lamp${i}`); if (l) l.fillColor = i < g.total - g.waiting ? Palette.gold : Palette.navy }
      n.position = P(b.center.x, b.minY)
      if (g.open && !ud.open) { s.userData = { open: true }; n.run(A.group([A.scaleYTo(0.02, 0.45), A.fadeOut(0.5)])) }
      break }
    case 'cocoa': n.position = P(b.center.x, b.minY + sin(t * 2.5) * 4); break
    case 'candyShot': n.position = P(b.center.x, b.center.y); s.zRotation = -t * 8; break
    case 'nutcracker':
      n.position = P(b.center.x, b.minY)
      s.xScale = a.facing >= 0 ? 1 : -1
      s.texture = EnemyArt.nutcracker(a.windingUp)
      break
    // World 3
    case 'iceFloe': {
      const f = a, k = f.sunk(f.rideTime)
      n.isHidden = f.rect(clock, f.rideTime) == null && k >= 1
      n.position = P(b.center.x, b.maxY + sin(t * 2 + b.minX * 0.01) * 2 * (1 - k))
      s.alpha = 1 - 0.6 * k
      const water = n.childNode('water'); if (water) water.position.y = -30 + k * 26
      break }
    case 'seal': {
      const sl = a
      n.position = P(b.center.x, b.minY - 6)
      const up = sl.up || sl.surfacing
      if (ud.up !== up) { s.texture = NorthArt.seal(up); s.userData = { up } }
      s.xScale = sl.surfacing && !sl.up ? 1 + 0.06 * sin(t * 40) : 1
      break }
    case 'snowHare':
      n.position = P(b.center.x, b.minY)
      s.xScale = a.facing >= 0 ? 1 : -1; s.texture = NorthArt.hare(abs(a.vel.y) > 50 ? 1 : 0)
      break
    case 'auroraBridge': {
      const br = a, g = br.glow(clock)
      n.position = P(b.minX + b.w / 2, br.home.maxY)
      const w = br.rect(clock, null)?.w ?? 0
      s.alpha = g; s.xScale = max(0.01, w / br.home.w); s.position.x = -br.home.w / 2 * (1 - s.xScale)
      const ghost = n.childNode('ghost'); if (ghost) ghost.alpha = g > 0 ? 0 : 0.4 + 0.2 * sin(t * 3)
      break }
    case 'toyPress': n.position = P(b.center.x + (a.warning(a.age) ? sin(t * 60) * 3 : 0), b.minY); break
    case 'lever':
      n.position = P(b.center.x, b.minY - 2)
      if (a.rung && !ud.rung) { s.texture = NorthArt.lever(true); s.userData = { rung: true } }
      break
    case 'gust': {
      n.position = P(b.minX, b.minY)
      const wind = n.childNode('wind'); if (wind) wind.particleBirthRate = a.blowing(clock) ? b.h / 64 * 10 : (a.warning(clock) ? 3 : 0)
      break }
    case 'paperRoll': n.position = P(b.center.x, b.center.y); s.zRotation -= a.vel.x / 28 / 60; break
    case 'ribbon': {
      const r = a
      n.isHidden = r.rect(clock, r.rideTime) == null
      n.position = P(b.center.x, b.minY - 8)
      const track = n.childNode('track'); if (track) track.position = P(r.home.center.x - b.center.x, r.home.minY - b.minY)
      break }
    case 'gloomCloud': n.position = P(b.center.x, b.center.y); s.xScale = 1 + 0.04 * sin(t * 3); break
    case 'icicleStorm': {
      const st = a, h = b.h
      n.position = P(b.center.x, b.minY)
      const dust = n.childNode('dust'); if (dust) dust.particleBirthRate = st.warning(st.age) ? 14 : 0
      const share = cycleShare(st.age, a.props, 4)
      for (let i = 0; i < 3; i++) {
        const ice = n.childNode(`ice${i}`); if (!ice) continue
        if (st.falling(st.age)) { const k = (share - 0.5) / 0.25; ice.isHidden = false; ice.position.y = h - 40 - (h + 40) * min(1, k * 1.1 + i * 0.08) }
        else if (st.warning(st.age)) { ice.isHidden = false; ice.position.y = h - 40 + sin(t * 50 + i) * 3 }
        else ice.isHidden = true
      }
      break }
    case 'gloomSanta': {
      const g = a, ph = g.phase
      n.position = P(b.center.x, b.minY); s.xScale = a.facing >= 0 ? -1 : 1
      const free = ph.k === 'freed' || ph.k === 'done'
      if (ud.free !== free) { s.texture = StoryArt.santa(!free).texture; s.userData = { free } }
      if (ph.k === 'tell' && ph.a === 'stamp') { s.yScale = 0.86 + 0.14 * ph.t / 0.85; s.colorBlendFactor = 0.3; s.color = TreeArt.gloomGlow }
      else if (ph.k === 'tell' && ph.a === 'toss') { s.yScale = 1; s.zRotation = sin(t * 30) * 0.04; s.colorBlendFactor = 0 }
      else if (ph.k === 'resting') { s.yScale = 1 + 0.03 * sin(t * 3); s.zRotation = sin(t * 4) * 0.06; s.colorBlendFactor = 0.25; s.color = Color.WHITE }
      else if (ph.k === 'freed') { s.yScale = 1 + 0.06 * abs(sin(t * 8)); s.zRotation = 0; s.colorBlendFactor = 0 }
      else { s.yScale = 1; s.zRotation = 0; s.colorBlendFactor = 0 }
      break }
    case 'gloomPresent': {
      const gp = a
      n.position = P(b.center.x, b.center.y); s.zRotation = -t * (gp.returned ? 14 : 5)
      if (ud.back !== gp.returned) { s.texture = NorthArt.gloomPresent(gp.returned); s.userData = { back: gp.returned } }
      break }
    case 'shockwave': n.position = P(b.center.x, b.minY); s.yScale = 1 + 0.15 * sin(t * 20); break
    case 'crumble': {
      let x = b.center.x
      const ph = a.phase
      if (ph.k === 'whole') s.alpha = 1
      else if (ph.k === 'shaking') { s.alpha = 1; x += sin(t * 70) * 3 }
      else if (ph.k === 'gone') { const r = ph.t; s.alpha = r < 0.4 ? (1 - r / 0.4) * 0.6 : 0 }
      n.position = P(x, b.maxY + 2)
      break }
    default:
      n.position = P(b.center.x, b.minY)
      if (a.isEnemy) {
        s.xScale = (a.facing >= 0 ? 1 : -1) * abs(s.xScale)
        const frame = Math.trunc(t * 6) % 2
        switch (a.kind) {
        case 'grumpyGift': s.texture = EnemyArt.grumpyGift(frame); break
        case 'hollyHedgehog': s.texture = EnemyArt.hollyHedgehog(frame); break
        case 'penguin': s.texture = EnemyArt.penguin(frame); break
        case 'toySoldier': s.texture = NorthArt.soldier(frame); break
        case 'tapeBug': s.texture = NorthArt.tapeBug(Math.trunc(t * 10) % 2); break
        case 'jingleBat': s.texture = EnemyArt.jingleBat(Math.trunc(t * 10) % 2); break
        }
      }
    }
  },
};

/// Draws a rope: tinsel for climbing ropes, a string of lights for swinging garlands.
export class RopeNode extends Node {
  constructor(rope) {
    super()
    this.kind = rope.kind; this.bulbs = []
    this.line = new ShapeNode()
    this.line.lineWidth = rope.kind === 'climb' ? 7 : 4
    this.line.strokeColor = rope.kind === 'climb' ? Palette.gold : Palette.holly
    this.line.lineCap = 'round'; this.line.lineJoin = 'round'
    this.addChild(this.line)
    const anchor = ShapeNode.circle(8)
    anchor.fillColor = Palette.navy; anchor.strokeColor = Palette.outline; anchor.lineWidth = 3
    anchor.position = P(rope.anchor.x, rope.anchor.y)
    this.addChild(anchor)
    if (rope.kind === 'swing') {
      const count = max(3, Math.trunc(rope.length / 40))
      for (let i = 0; i < count; i++) {
        const b = ShapeNode.circle(6)
        b.fillColor = [Palette.candyRed, Palette.gold, Palette.ice, Palette.holly][i % 4]
        b.strokeColor = Palette.outline; b.lineWidth = 2
        b.glowWidth = 4
        this.addChild(b); this.bulbs.push(b)
      }
    }
    this.zPosition = 5
  }

  sync(rope, t) {
    const a = P(rope.anchor.x, rope.anchor.y)
    let tip
    if (rope.kind === 'swing') { const p = rope.pendulum.tip(rope.anchor); tip = P(p.x, p.y) }
    else tip = P(a.x, a.y - rope.length)
    const path = new CGPath()
    path.move(a)
    if (rope.kind === 'climb') {
      let y = a.y, flip = 1
      while (y > tip.y) { y -= 12; path.addLine(P(a.x + 3 * flip, max(y, tip.y))); flip = -flip }
    } else path.addLine(tip)
    this.line.path = path
    this.bulbs.forEach((b, i) => {
      const f = (i + 1) / this.bulbs.length
      b.position = P(a.x + (tip.x - a.x) * f, a.y + (tip.y - a.y) * f)
      b.alpha = 0.7 + 0.3 * sin(t * 4 + i)
    })
  }
}
