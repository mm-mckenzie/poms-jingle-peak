import SpriteKit

enum UIArt {
    /// Bold rounded label with a dark outline (stacked offset copies).
    static func label(_ text: String, size: CGFloat, color: SKColor = .white, outline: SKColor = Palette.outline) -> SKNode {
        let n = SKNode()
        let font = "Avenir-Black"
        let r = max(2, size / 14)
        for i in 0..<12 {
            let a = CGFloat(i) / 12 * 2 * .pi
            let l = SKLabelNode(fontNamed: font); l.text = text; l.fontSize = size; l.fontColor = outline
            l.verticalAlignmentMode = .center; l.position = CGPoint(x: cos(a) * r, y: sin(a) * r)
            n.addChild(l)
        }
        let top = SKLabelNode(fontNamed: font); top.text = text; top.fontSize = size; top.fontColor = color
        top.verticalAlignmentMode = .center; top.name = "top"
        top.zPosition = 0.5                     // always in front of its outline
        n.addChild(top)
        return n
    }

    /// Wrapped paragraph text.
    static func paragraph(_ text: String, size: CGFloat, width: CGFloat) -> SKLabelNode {
        let l = SKLabelNode(fontNamed: "Avenir-Heavy")
        l.text = text; l.fontSize = size; l.fontColor = .white
        l.numberOfLines = 0; l.preferredMaxLayoutWidth = width
        l.horizontalAlignmentMode = .center; l.verticalAlignmentMode = .center
        return l
    }

    /// Rounded clickable button.
    static func button(_ text: String, size: CGSize, fontSize: CGFloat, color: SKColor = Palette.candyRed) -> SKNode {
        let n = SKNode()
        n.addChild(TextureCache.shared.sprite("ui.button.\(Int(size.width))x\(Int(size.height)).\(color.description)", size: size) { c in
            c.roundRect(CGRect(x: 3, y: 3, width: size.width - 6, height: size.height - 6), size.height / 2 - 4, fill: color, width: 5)
            c.roundRect(CGRect(x: 14, y: size.height - 17, width: size.width - 28, height: 6), 3, fill: SKColor.white.withAlphaComponent(0.3), width: 0)
        })
        let l = label(text, size: fontSize); l.zPosition = 1; n.addChild(l)
        return n
    }

    static func panel(_ size: CGSize) -> SKSpriteNode {
        TextureCache.shared.sprite("ui.panel.\(Int(size.width))x\(Int(size.height))", size: size) { c in
            c.roundRect(CGRect(x: 4, y: 4, width: size.width - 8, height: size.height - 8), 28, fill: Palette.navy.withAlphaComponent(0.92), stroke: Palette.outline, width: 6)
            c.roundRect(CGRect(x: 14, y: 14, width: size.width - 28, height: size.height - 28), 20, fill: .clear, stroke: Palette.gold.withAlphaComponent(0.6), width: 3)
            // candy-cane corner accents
            for (x, y) in [(28.0, size.height - 28), (size.width - 28, size.height - 28)] {
                c.circle(CGPoint(x: x, y: y), 9, fill: Palette.candyRed, width: 3)
                c.circle(CGPoint(x: x, y: y), 3, fill: Palette.scarfWhite, width: 0)
            }
        }
    }

    /// A dark sheet with a soft round hole in the middle.
    static func lantern() -> SKTexture {
        TextureCache.shared.texture("fx.lantern", size: CGSize(width: 1000, height: 1000)) { c in
            let dark = SKColor(hex: 0x0B0820)
            let cs = CGColorSpaceCreateDeviceRGB()
            let cols = [dark.withAlphaComponent(0).cgColor, dark.withAlphaComponent(0.15).cgColor, dark.withAlphaComponent(0.8).cgColor, dark.cgColor] as CFArray
            let g = CGGradient(colorsSpace: cs, colors: cols, locations: [0, 0.45, 0.8, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: 500, y: 500), startRadius: 0, endCenter: CGPoint(x: 500, y: 500), endRadius: 135, options: .drawsAfterEndLocation)
        }
    }

    static func caneMarker() -> SKSpriteNode {
        let s = PropArt.candyCane(); s.setScale(0.5); s.zRotation = -.pi / 2; s.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        return s
    }
}

/// Vertical menu with a candy-cane selection marker. Feed it input each frame.
final class MenuNode: SKNode {
    var items: [String]
    var labels: [SKNode] = []
    var selected = 0
    let marker = UIArt.caneMarker()
    let spacing: CGFloat
    let fontSize: CGFloat
    private var lastAxis = 0
    private var repeatTimer = 0.0
    weak var audio: AudioSystem?

    init(items: [String], fontSize: CGFloat = 40, spacing: CGFloat = 62) {
        self.items = items; self.fontSize = fontSize; self.spacing = spacing
        super.init()
        rebuild()
        addChild(marker)
    }
    required init?(coder: NSCoder) { fatalError() }

    func rebuild() {
        for l in labels { l.removeFromParent() }
        labels = items.enumerated().map { i, t in
            let l = UIArt.label(t, size: fontSize)
            l.position = CGPoint(x: 0, y: -CGFloat(i) * spacing)
            addChild(l); return l
        }
        move(0)
    }

    func setItem(_ i: Int, _ text: String) {
        items[i] = text
        let old = labels[i]; let l = UIArt.label(text, size: fontSize)
        l.position = old.position; addChild(l); old.removeFromParent(); labels[i] = l
        move(0)
    }

    func move(_ d: Int) {
        selected = (selected + d + items.count) % items.count
        for (i, l) in labels.enumerated() {
            (l.childNode(withName: "top") as? SKLabelNode)?.fontColor = i == selected ? Palette.gold : .white
            l.setScale(i == selected ? 1.08 : 1)
        }
        let w = CGFloat(items[selected].count) * fontSize * 0.33
        marker.position = CGPoint(x: -w - 40, y: -CGFloat(selected) * spacing)
        if d != 0 { audio?.play(.menuMove) }
    }

    /// Highlights the row under the mouse; returns the row that was clicked, if any.
    /// `side` is which half was clicked (-1 left, 1 right), for value rows.
    func mouse(pointer: CGPoint?, click: CGPoint?, from scene: SKNode) -> (row: Int, side: Int)? {
        let layout = MenuLayout(count: items.count, spacing: Double(spacing), halfWidth: 300)
        func row(_ p: CGPoint) -> Int? { let q = convert(p, from: scene); return layout.row(x: Double(q.x), y: Double(q.y)) }
        if let p = pointer, let r = row(p), r != selected { move(r - selected) }
        guard let c = click, let r = row(c) else { return nil }
        return (r, convert(c, from: scene).x < 0 ? -1 : 1)
    }

    /// Returns horizontal nudges (-1/0/1) for value items; handles vertical movement with key-repeat.
    @discardableResult
    func handle(_ input: InputState, dt: Double) -> Int {
        let axis = input.moveY > 0.5 ? -1 : (input.moveY < -0.5 ? 1 : 0)
        if axis != 0 && axis != lastAxis { move(axis); repeatTimer = 0.35 }
        else if axis != 0 { repeatTimer -= dt; if repeatTimer <= 0 { move(axis); repeatTimer = 0.12 } }
        lastAxis = axis
        let h = input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0)
        defer { lastH = h }
        return h != lastH ? h : 0
    }
    private var lastH = 0
}

/// Shared starry, snowy background for menu screens.
func addMenuBackdrop(to scene: SKScene, theme: String = "ridge") {
    let b = Backdrop(theme: Theme.named(theme))
    b.position = CGPoint(x: scene.size.width / 2, y: scene.size.height / 2)
    b.scroll(camera: CGPoint(x: 400, y: 360))
    scene.addChild(b)
    let snow = Snow.layers(intensity: 0.8, size: scene.size); snow.zPosition = 500
    scene.addChild(snow)
}
