import SpriteKit

/// Types out a conversation, a word at a time, without words ever jumping to the next row.
final class TalkText: SKLabelNode {
    init(width: CGFloat) {
        super.init()
        numberOfLines = 0; preferredMaxLayoutWidth = width; horizontalAlignmentMode = .left; verticalAlignmentMode = .top
    }
    required init?(coder: NSCoder) { fatalError() }
    func show(_ text: String, letters: Int) {
        // The whole line is laid out from the start, with the rest unseen.
        let s = NSMutableAttributedString(string: text, attributes: [.font: NSFont(name: "Avenir-Heavy", size: 30) ?? .boldSystemFont(ofSize: 30), .foregroundColor: SKColor.white])
        let seen = String(text.prefix(letters)).utf16.count
        s.addAttribute(.foregroundColor, value: SKColor.clear, range: NSRange(location: seen, length: s.length - seen))
        attributedText = s
    }
    static func nameTag(_ who: Speaker) -> SKNode {
        UIArt.button(who.rawValue, size: CGSize(width: 210, height: 50), fontSize: 25, color: [Speaker.pom: Palette.candyRed, .nutmeg: Palette.pine, .drift: Palette.cloudDark, .star: TreeArt.gloom, .santa: Palette.holly][who]!)
    }
}

/// Nan's lesson, just below the hearts and ornaments (she talks about them) while the level waits. Same keys as a cutscene.
final class LessonPanel: SKNode {
    private(set) var player: StoryPlayer
    private let words = TalkText(width: 1000)
    private var tag: SKNode?, cued = -1, t = 0.0
    private let next: SKNode
    private static let skipAt = CGPoint(x: 480, y: 64)
    init(_ lesson: Lesson, pad: Bool) {
        player = StoryPlayer(lesson.conversation(pad: pad))
        next = UIArt.label(pad ? "Ⓐ Next" : "Enter: Next", size: 21, color: Palette.gold)
        super.init()
        zPosition = 1500
        let panel = UIArt.panel(CGSize(width: 1120, height: 190)); panel.position.y = 186; addChild(panel)
        words.position = CGPoint(x: -500, y: 234); words.zPosition = 1; addChild(words)
        let title = UIArt.label(lesson.title, size: 25, color: Palette.gold); title.position = CGPoint(x: 0, y: 258); title.zPosition = 2; addChild(title)
        next.position = CGPoint(x: 455, y: 118); next.zPosition = 2; addChild(next)
        let skip = UIArt.button(pad ? "Skip (Menu)" : "Skip (Esc)", size: CGSize(width: 160, height: 44), fontSize: 21, color: Palette.navy)
        skip.position = LessonPanel.skipAt; skip.zPosition = 2; addChild(skip)
        sync()
    }
    required init?(coder: NSCoder) { fatalError() }

    var speaking: Speaker? { player.done || player.lineFinished ? nil : player.line.who }
    /// `click` is in the panel's own coordinates. True when the lesson is over.
    func tick(confirm: Bool, skip: Bool, click: CGPoint?, dt: Double, audio: AudioSystem?) -> Bool {
        t += dt; player.tick(dt)
        let skipClicked = click.map { abs($0.x - LessonPanel.skipAt.x) < 80 && abs($0.y - LessonPanel.skipAt.y) < 22 } ?? false
        if skip || skipClicked { player.skip() }
        else if t > 0.3 && confirm { player.confirm() }        // a jump pressed on the way in doesn't count
        if player.done { audio?.play(.menuSelect); return true }
        if player.index != cued && cued >= 0 { audio?.play(.menuMove) }
        sync()
        return false
    }
    private func sync() {
        if player.index != cued {
            cued = player.index; tag?.removeFromParent()
            let n = TalkText.nameTag(player.line.who); n.position = CGPoint(x: -430, y: 272); n.zPosition = 3; addChild(n); tag = n
        }
        words.show(player.line.text, letters: player.shown)
        next.isHidden = !player.lineFinished
    }
}
