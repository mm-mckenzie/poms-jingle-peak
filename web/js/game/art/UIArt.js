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
import { PropArt } from './PropArt.js';
import { Backdrop } from './BackdropArt.js';
import { Snow } from './Snow.js';
import { Theme } from './Theme.js';
import { MenuLayout } from '../../core/MenuLayout.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


export class UIArt {
    /// Bold rounded label with a dark outline (stacked offset copies).
    static label(text, { size, color = Color.WHITE, outline = Palette.outline } = {}) {
        let n = new Node()
        let font = "Avenir-Black"
        let r = max(2, size / 14)
        for (let i = 0; i < 12; i++) {
            let a = i / 12 * 2 * Math.PI
            let l = new LabelNode(font); l.text = text; l.fontSize = size; l.fontColor = outline
            l.verticalAlignmentMode = 'center'; l.position = P(cos(a) * r, sin(a) * r)
            n.addChild(l)
        }
        let top = new LabelNode(font); top.text = text; top.fontSize = size; top.fontColor = color
        top.verticalAlignmentMode = 'center'; top.name = "top"
        top.zPosition = 0.5                     // always in front of its outline
        n.addChild(top)
        return n
    }

    /// Wrapped paragraph text.
    static paragraph(text, { size, width } = {}) {
        let l = new LabelNode("Avenir-Heavy")
        l.text = text; l.fontSize = size; l.fontColor = Color.WHITE
        l.numberOfLines = 0; l.preferredMaxLayoutWidth = width
        l.horizontalAlignmentMode = 'center'; l.verticalAlignmentMode = 'center'
        return l
    }

    /// Rounded clickable button.
    static button(text, fontSize, { size, color = Palette.candyRed } = {}) {
        let n = new Node()
        n.addChild(tc.sprite(`ui.button.${Math.trunc(size.width)}x${Math.trunc(size.height)}.${color.description}`, { size: size }, ((c) => {
            c.roundRect(R(3, 3, size.width - 6, size.height - 6), size.height / 2 - 4, { fill: color, width: 5 })
            c.roundRect(R(14, size.height - 17, size.width - 28, 6), 3, { fill: Color.WHITE.withAlpha(0.3), width: 0 })
        })))
        let l = UIArt.label(text, { size: fontSize }); l.zPosition = 1; n.addChild(l)
        return n
    }

    static panel(size) {
        return tc.sprite(`ui.panel.${Math.trunc(size.width)}x${Math.trunc(size.height)}`, { size: size }, ((c) => {
            c.roundRect(R(4, 4, size.width - 8, size.height - 8), 28, { fill: Palette.navy.withAlpha(0.92), stroke: Palette.outline, width: 6 })
            c.roundRect(R(14, 14, size.width - 28, size.height - 28), 20, { fill: Color.CLEAR, stroke: Palette.gold.withAlpha(0.6), width: 3 })
            // candy-cane corner accents
            for (const [x, y] of [[28.0, size.height - 28], [size.width - 28, size.height - 28]]) {
                c.circle(P(x, y), 9, { fill: Palette.candyRed, width: 3 })
                c.circle(P(x, y), 3, { fill: Palette.scarfWhite, width: 0 })
            }
        }))
    }

    /// A dark sheet with a soft round hole in the middle.
    static lantern() {
        return tc.texture("fx.lantern", { size: S(1000, 1000) }, ((c) => {
            let dark = hex(0x0B0820)
            let cols = [dark.withAlpha(0), dark.withAlpha(0.15), dark.withAlpha(0.8), dark]
            let g = new CGGradient(cols, [0, 0.45, 0.8, 1])
            c.drawRadialGradient(g, P(500, 500), 0, P(500, 500), 135, 'drawsAfterEndLocation')
        }))
    }

    static caneMarker() {
        let s = PropArt.candyCane(); s.setScale(0.5); s.zRotation = -Math.PI / 2; s.anchorPoint = P(0.5, 0.5)
        return s
    }
}

/// Vertical menu with a candy-cane selection marker. Feed it input each frame.
export class MenuNode extends Node {
    constructor(items, fontSize = 40, spacing = 62) {
        super()
        this.items = [...items]; this.fontSize = fontSize; this.spacing = spacing
        this.labels = []; this.selected = 0; this.marker = UIArt.caneMarker()
        this.lastAxis = 0; this.repeatTimer = 0; this.lastH = 0; this.audio = null
        this.rebuild()
        this.addChild(this.marker)
    }

    rebuild() {
        for (const l of this.labels) l.removeFromParent()
        this.labels = this.items.map((t, i) => {
            const l = UIArt.label(t, { size: this.fontSize })
            l.position = P(0, -i * this.spacing)
            this.addChild(l); return l
        })
        this.move(0)
    }

    setItem(i, text) {
        this.items[i] = text
        const old = this.labels[i], l = UIArt.label(text, { size: this.fontSize })
        l.position = { ...old.position }; this.addChild(l); old.removeFromParent(); this.labels[i] = l
        this.move(0)
    }

    move(d) {
        this.selected = (this.selected + d + this.items.length) % this.items.length
        this.labels.forEach((l, i) => {
            const top = l.childNode('top'); if (top) top.fontColor = i === this.selected ? Palette.gold : Color.WHITE
            l.setScale(i === this.selected ? 1.08 : 1)
        })
        const w = [...this.items[this.selected]].length * this.fontSize * 0.33
        this.marker.position = P(-w - 40, -this.selected * this.spacing)
        if (d !== 0) this.audio?.play('menuMove')
    }

    /// Highlights the row under the mouse; returns the row that was clicked, if any, and
    /// `side`, which half was clicked (-1 left, 1 right), for value rows.
    mouse(pointer, click, scene) {
        const layout = new MenuLayout(this.items.length, this.spacing, 300)
        const row = p => { const q = this.convertFrom(p, scene); return layout.row(q.x, q.y) }
        if (pointer) { const r = row(pointer); if (r != null && r !== this.selected) this.move(r - this.selected) }
        if (!click) return null
        const r = row(click); if (r == null) return null
        return { row: r, side: this.convertFrom(click, scene).x < 0 ? -1 : 1 }
    }

    /// Returns horizontal nudges (-1/0/1) for value items; handles vertical movement with key-repeat.
    handle(input, dt) {
        const axis = input.moveY > 0.5 ? -1 : (input.moveY < -0.5 ? 1 : 0)
        if (axis !== 0 && axis !== this.lastAxis) { this.move(axis); this.repeatTimer = 0.35 }
        else if (axis !== 0) { this.repeatTimer -= dt; if (this.repeatTimer <= 0) { this.move(axis); this.repeatTimer = 0.12 } }
        this.lastAxis = axis
        const h = input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0)
        const out = h !== this.lastH ? h : 0
        this.lastH = h
        return out
    }
}

/// Shared starry, snowy background for menu screens.
export function addMenuBackdrop(scene, theme = "ridge") {
    const b = new Backdrop(Theme.named(theme))
    b.position = P(scene.size.width / 2, scene.size.height / 2)
    b.scroll(P(400, 360))
    scene.addChild(b)
    const snow = Snow.layers(0.8, { size: scene.size }); snow.zPosition = 500
    scene.addChild(snow)
}
