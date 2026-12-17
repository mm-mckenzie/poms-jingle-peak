// Ported from Sources/Game/Art/swift.
import { Color } from '../engine/color.js';
import { CGPath, CGGradient } from '../engine/cg.js';
import { tc } from '../engine/texture.js';
import { P, S, R, V, rnd, range, CGAffineTransform } from '../engine/geom.js';
import { Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex, hash2 } from './Palette.js';
import { Tile } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';
import { NorthArt } from './NorthArt.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Pom the snowman: three snowballs, red pom-pom beanie, red-and-white striped scarf,
/// stick arms with red mittens, carrot nose, coal eyes and buttons. Faces right by default.
export class PomArt {
        static bottomBall() {
        return tc.sprite("pom.bottom", { size: S(64, 56) }, ((c) => {
            c.ellipse(R(4, 4, 56, 48), { fill: Palette.snowWhite })
            c.setFillColor(Palette.snowShadow)
            c.fillEllipse(R(12, 8, 40, 10))
        }))
    }
    static middleBall() {
        return tc.sprite("pom.middle", { size: S(50, 44) }, ((c) => {
            c.ellipse(R(4, 4, 42, 36), { fill: Palette.snowWhite })
            for (const y of [14.0, 26.0]) { c.circle(P(27, y), 3.5, { fill: Palette.coal, width: 0 }) }
        }))
    }
    static head() {
        return tc.sprite("pom.head", { size: S(44, 40) }, ((c) => {
            c.ellipse(R(4, 4, 36, 32), { fill: Palette.snowWhite })
            // smile: coal dots
            for (const [i, x] of [16.0, 21, 26, 31].entries()) {
                c.circle(P(x, 12 + (i === 1 || i === 2 ? -1.5 : 0)), 1.8, { fill: Palette.coal, width: 0 })
            }
            // rosy cheek
            c.setFillColor(hex(0xFFB3B3, 0.7))
            c.fillEllipse(R(30, 13, 7, 5))
        }))
    }
    static eyes(closed) {
        return tc.sprite(closed ? "pom.eyesC" : "pom.eyes", { size: S(24, 12) }, ((c) => {
            for (const x of [6.0, 17.0]) {
                if (closed) { c.line(P(x - 3, 5), P(x + 3, 5), { color: Palette.coal, width: 2.5 }) }
                else {
                    c.circle(P(x, 6), 3.5, { fill: Palette.coal, width: 0 })
                    c.circle(P(x + 1, 7.5), 1.2, { fill: Color.WHITE, width: 0 })
                }
            }
        }))
    }
    static nose() {
        return tc.sprite("pom.nose", { size: S(26, 14), anchor: P(0.1, 0.5) }, ((c) => {
            c.poly([P(3, 3), P(3, 11), P(23, 6)], { fill: Palette.carrot, width: 2.5 })
            c.line(P(9, 5), P(11, 7), { color: hex(0xC85F12), width: 1.5 })
        }))
    }
    static beanie() {
        return tc.sprite("pom.beanie", { size: S(48, 40), anchor: P(0.5, 0.1) }, ((c) => {
            let dome = new CGPath()
            dome.move(P(6, 8))
            dome.addCurve(P(42, 8), P(8, 32), P(40, 32))
            dome.close()
            c.fillStroke(dome, { fill: Palette.pomRed })
            c.roundRect(R(4, 3, 40, 9), 4, { fill: Palette.scarfWhite })
            c.circle(P(26, 30), 7, { fill: Palette.scarfWhite })
        }))
    }
    static scarfWrap() {
        return tc.sprite("pom.scarf", { size: S(50, 18) }, ((c) => {
            c.roundRect(R(3, 3, 44, 12), 6, { fill: Palette.pomRed })
            c.setFillColor(Palette.scarfWhite)
            for (let x = 9.0; x < 44; x += 10) { c.fill(R(x, 5, 4, 8)) }
        }))
    }
    static scarfTail() {
        return tc.sprite("pom.scarfTail", { size: S(16, 34), anchor: P(0.5, 0.95) }, ((c) => {
            c.roundRect(R(3, 3, 10, 29), 4, { fill: Palette.pomRed })
            c.setFillColor(Palette.scarfWhite)
            for (let y = 8.0; y < 30; y += 8) { c.fill(R(5, y, 6, 3)) }
        }))
    }
    static arm() {
        return tc.sprite("pom.arm", { size: S(34, 18), anchor: P(0.05, 0.5) }, ((c) => {
            c.line(P(2, 9), P(22, 9), { color: Palette.wood, width: 4 })
            c.line(P(14, 9), P(18, 14), { color: Palette.wood, width: 3 })
            c.ellipse(R(20, 3, 12, 12), { fill: Palette.pomRed, width: 2.5 })
            c.ellipse(R(24, 11, 5, 5), { fill: Palette.pomRed, width: 2 })
        }))
    }
    static rolledBall() {
        return tc.sprite("pom.roll", { size: S(64, 64) }, ((c) => {
            c.circle(P(32, 32), 27, { fill: Palette.snowWhite })
            c.setFillColor(Palette.snowShadow)
            c.fillEllipse(R(16, 12, 22, 10))
            c.roundRect(R(10, 34, 44, 9), 4, { fill: Palette.pomRed, width: 2.5 })
            c.circle(P(44, 22), 5, { fill: Palette.carrot, width: 2 })
            c.circle(P(22, 50), 5, { fill: Palette.scarfWhite, width: 2 })
        }))
    }
    static sled() {
        return tc.sprite("pom.sled", { size: S(104, 40), anchor: P(0.5, 0.15) }, ((c) => {
            // runner
            let r = new CGPath()
            r.move(P(8, 8)); r.addLine(P(86, 8))
            r.addCurve(P(98, 22), P(96, 8), P(100, 14))
            c.addPath(r); c.setStrokeColor(Palette.gold); c.setLineWidth(5); c.strokePath()
            c.roundRect(R(10, 14, 80, 14), 6, { fill: Palette.candyRed })
            c.setFillColor(Palette.scarfWhite)
            for (let x = 18.0; x < 88; x += 14) { c.fill(R(x, 16, 5, 10)) }
            // rocket
            c.roundRect(R(2, 22, 22, 12), 5, { fill: Palette.dusk })
            c.circle(P(92, 26), 4, { fill: Palette.gold, width: 2 })
        }))
    }
    static whipArc() {
        return tc.sprite("pom.whip", { size: S(84, 60), anchor: P(0.05, 0.5) }, ((c) => {
            let p = new CGPath()
            p.move(P(4, 30))
            p.addQuadCurve(P(80, 30), P(44, 62))
            c.addPath(p); c.setStrokeColor(Palette.outline); c.setLineWidth(14); c.strokePath()
            c.addPath(p); c.setStrokeColor(Palette.pomRed); c.setLineWidth(9); c.strokePath()
            c.setLineDash(0, [5, 9])
            c.addPath(p); c.setStrokeColor(Palette.scarfWhite); c.setLineWidth(9); c.strokePath()
            c.setLineDash(0, [])
            c.glow(P(78, 30), 14, { color: Color.WHITE, alpha: 0.8 })
        }))
    }
    static glideScarf() {
        return tc.sprite("pom.glide", { size: S(120, 40), anchor: P(0.5, 0.2) }, ((c) => {
            let p = new CGPath()
            p.move(P(6, 12))
            p.addCurve(P(114, 12), P(30, 40), P(90, 40))
            p.addCurve(P(6, 12), P(90, 24), P(30, 24))
            c.fillStroke(p, { fill: Palette.pomRed })
            c.setFillColor(Palette.scarfWhite)
            for (let x = 24.0; x < 100; x += 16) { c.fill(R(x, 22, 5, 8)) }
        }))
    }
    static chunk() {
        return tc.texture("pom.chunk", { size: S(14, 14) }, ((c) => c.circle(P(7, 7), 5, { fill: Palette.snowWhite, width: 2 })))
    }
    static footprint() {
        return tc.texture("pom.foot", { size: S(18, 8) }, ((c) => {
            c.setFillColor(Palette.snowShadow.withAlpha(0.9)); c.fillEllipse(R(1, 1, 16, 6))
        }))
    }
    static puff() {
        return tc.texture("pom.puff", { size: S(16, 16) }, ((c) => c.glow(P(8, 8), 8, { color: Color.WHITE, alpha: 0.9 })))
    }
}

/// Animated Pom built from parts; position = bottom-center of his hitbox.
export class PomNode extends Node {
    constructor() {
        super()
        this.rig = new Node()           // squash/stretch, anchored at feet
        this.facingNode = new Node()    // mirrors for facing
        this.bottom = PomArt.bottomBall(); this.middle = PomArt.middleBall(); this.head = PomArt.head()
        this.eyes = PomArt.eyes(false); this.eyesClosed = PomArt.eyes(true)
        this.nose = PomArt.nose(); this.beanie = PomArt.beanie(); this.scarf = PomArt.scarfWrap()
        this.tail1 = PomArt.scarfTail(); this.tail2 = PomArt.scarfTail()
        this.armBack = PomArt.arm(); this.armFront = PomArt.arm()
        this.ball = PomArt.rolledBall(); this.sled = PomArt.sled(); this.whip = PomArt.whipArc(); this.glide = PomArt.glideScarf()
        this.plane = NorthArt.plane(); this.boots = NorthArt.boots()
        this.effectsLayer = null
        this.t = 0; this.blinkTimer = 3; this.stepTimer = 0; this.puffTimer = 2; this.squash = 1; this.sparkTimer = 0
        this.addChild(this.rig); this.rig.addChild(this.facingNode)
        this.bottom.position = P(0, 26)
        this.middle.position = P(0, 62)
        this.head.position = P(0, 92)
        this.eyes.position = P(5, 98); this.eyesClosed.position = P(5, 98)
        this.nose.position = P(10, 92)
        this.beanie.position = P(-1, 100)
        this.scarf.position = P(0, 77)
        this.tail1.position = P(-14, 78); this.tail2.position = P(-8, 76)
        this.armBack.position = P(-14, 64); this.armBack.xScale = -1; this.armBack.zRotation = -0.3
        this.armFront.position = P(12, 62); this.armFront.zRotation = -0.25
        this.whip.position = P(12, 70)
        this.glide.position = P(0, 118)
        this.sled.position = P(6, -4)
        this.ball.position = P(0, 28)
        this.plane.position = P(0, 24); this.boots.position = P(0, -2)
        const order = [this.sled, this.armBack, this.tail2, this.tail1, this.bottom, this.boots, this.middle, this.head, this.eyes, this.eyesClosed, this.nose, this.scarf, this.beanie, this.armFront, this.whip, this.glide, this.plane]
        order.forEach((n, i) => { n.zPosition = i; this.facingNode.addChild(n) })
        this.rig.addChild(this.ball)
        for (const n of [this.eyesClosed, this.ball, this.sled, this.whip, this.glide, this.plane, this.boots]) n.isHidden = true
    }

    sync(pom, events, dt) {
        this.t += dt
        const t = this.t, b = pom.body.box
        this.position = P(b.center.x, b.minY)
        this.facingNode.xScale = pom.facing
        const rolling = pom.isRolling
        const swinging = pom.state.kind === 'swinging', climbing = pom.state.kind === 'climbing'
        this.facingNode.isHidden = rolling
        this.ball.isHidden = !rolling
        if (rolling) this.ball.zRotation -= pom.body.vel.x / 28 * dt

        for (const e of events) {
            if (e === 'landed') this.squash = 0.72
            else if (e === 'jumped' || e === 'doubleJumped' || e === 'wallJumped' || e === 'bounced') this.squash = 1.25
            else if (e === 'hurt') this.burstChunks()
        }
        this.squash += (1 - this.squash) * min(1, 12 * dt)
        this.rig.yScale = this.squash; this.rig.xScale = 1 / this.squash

        // Run bob / idle breathing
        const speed = abs(pom.body.vel.x)
        const grounded = pom.body.onGround
        const { middle, head, armFront, armBack } = this
        if (grounded && speed > 40) {
            const ph = t * (8 + speed / 60)
            middle.position.y = 62 + sin(ph) * 2
            head.position.y = 92 + sin(ph + 0.6) * 3
            armFront.zRotation = -0.25 + sin(ph) * 0.5
            armBack.zRotation = -0.3 - sin(ph) * 0.5
        } else {
            middle.position.y = 62 + sin(t * 2) * 1
            head.position.y = 92 + sin(t * 2 + 0.4) * 1.5
            armFront.zRotation = climbing || swinging ? 1.6 : -0.25 + sin(t * 2) * 0.08
            armBack.zRotation = climbing || swinging ? -1.6 : -0.3
        }
        for (const m of [armFront, armBack]) { m.color = Palette.holly; m.colorBlendFactor = pom.power === 'stickyMittens' ? 0.7 : 0; m.setScale(pom.power === 'stickyMittens' ? 1.3 : 1) }
        if (pom.clinging !== 0) {                  // both mittens flat against the wall
            this.facingNode.xScale = pom.clinging; armFront.zRotation = 0.5; armBack.zRotation = 0.2
            this.sparkle(P(b.center.x + pom.clinging * 24, b.minY + 66), Palette.mint)
        }
        this.eyes.position.y = head.position.y + 3; this.eyesClosed.position.y = this.eyes.position.y
        this.nose.position.y = head.position.y - 3; this.beanie.position.y = head.position.y + 12
        this.scarf.position.y = head.position.y - 15
        // Scarf tails flutter with speed.
        const flutter = min(1.4, speed / 400 + (grounded ? 0 : 0.6))
        this.tail1.zRotation = -flutter + sin(t * 14) * 0.15
        this.tail2.zRotation = -flutter * 0.8 + sin(t * 12 + 1) * 0.2
        this.tail1.position.y = this.scarf.position.y + 1; this.tail2.position.y = this.scarf.position.y - 1

        // Blink
        this.blinkTimer -= dt
        if (this.blinkTimer < 0) this.blinkTimer = rnd(3, 5)
        const blinking = this.blinkTimer < 0.12 || pom.state.kind === 'dead'
        this.eyes.isHidden = blinking; this.eyesClosed.isHidden = !blinking

        this.whip.isHidden = pom.whipTimer <= 0
        if (!this.whip.isHidden) this.whip.xScale = 0.6 + (1 - pom.whipTimer / Tuning.whipTime) * 0.5
        this.glide.isHidden = !(pom.power === 'gustScarf' && pom.gliding)
        if (!this.glide.isHidden) this.glide.zRotation = sin(t * 6) * 0.06
        this.plane.isHidden = pom.plane == null
        if (!this.plane.isHidden) { this.plane.zRotation = max(-0.25, min(0.25, pom.body.vel.y / 1600)); this.facingNode.xScale = 1 }
        this.boots.isHidden = pom.power !== 'jingleBoots'
        if (pom.stomping) this.sparkle(P(b.center.x, b.minY + 4), Palette.berry)
        this.sled.isHidden = pom.power !== 'rocketSled'
        if (!this.sled.isHidden) this.sparkle(P(b.center.x - pom.facing * 50, b.minY + 14), Palette.gold)
        this.alpha = pom.invuln > 0 ? (Math.trunc(t * 16) % 2 === 0 ? 0.35 : 1) : 1

        // Footprints and breath puffs
        this.stepTimer -= dt
        if (grounded && speed > 60 && this.stepTimer <= 0 && pom.body.groundTile !== Tile.ice && !rolling && pom.power !== 'rocketSled') {
            this.stepTimer = 0.18
            this.dropFootprint(P(b.center.x, b.minY + 2))
        }
        this.puffTimer -= dt
        if (grounded && speed < 20 && this.puffTimer <= 0 && pom.isAlive) {
            this.puffTimer = 2.4
            this.breathPuff(P(b.center.x + pom.facing * 26, b.minY + 92))
        }
    }

    dropFootprint(p) {
        const layer = this.effectsLayer; if (!layer) return
        const f = sprite(PomArt.footprint(), { size: S(18, 8) })
        f.position = p; f.zPosition = -1
        layer.addChild(f)
        f.run(A.sequence([A.wait(2.4), A.fadeOut(0.6), A.removeFromParent()]))
    }
    breathPuff(p) {
        const layer = this.effectsLayer; if (!layer) return
        const s = sprite(PomArt.puff(), { size: S(14, 14) })
        s.position = p; s.alpha = 0.8; s.zPosition = 50
        layer.addChild(s)
        s.run(A.sequence([A.group([A.moveBy(10, 22, 1.2), A.scaleTo(2.2, 1.2), A.fadeOut(1.2)]), A.removeFromParent()]))
    }
    burstChunks() {
        const layer = this.effectsLayer; if (!layer) return
        for (let i = 0; i < 8; i++) {
            const s = sprite(PomArt.chunk(), { size: S(12, 12) })
            s.position = P(this.position.x, this.position.y + 60); s.zPosition = 60
            layer.addChild(s)
            const dx = rnd(-90, 90), dy = rnd(40, 140)
            s.run(A.sequence([A.group([A.moveBy(dx, dy, 0.45), A.fadeOut(0.5)]), A.removeFromParent()]))
        }
    }
    sparkle(p, color) {
        const layer = this.effectsLayer; if (!layer) return
        this.sparkTimer -= 1 / 60
        if (this.sparkTimer > 0) return
        this.sparkTimer = 0.03
        const s = sprite(PomArt.puff(), { size: S(12, 12) })
        s.color = color; s.colorBlendFactor = 1; s.position = p; s.zPosition = 40
        layer.addChild(s)
        s.run(A.sequence([A.group([A.moveBy(rnd(-40, -10), rnd(-6, 14), 0.35), A.fadeOut(0.35)]), A.removeFromParent()]))
    }
}
