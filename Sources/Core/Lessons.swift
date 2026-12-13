import Foundation

/// A stop on the tutorial levels: Nan Nutmeg waits there, the game pauses while she talks, and `hint` stays on
/// screen until the next lesson. Words in {braces} become the key or button the player is using.
public struct Lesson: Codable {
    public struct Line: Codable { public let who: String; public let text: String }
    /// [column, row Pom stands on].
    public let at: [Double]
    public let title: String
    public let hint: String
    public let lines: [Line]
    /// Nan stands this many tiles past the spot where the talk begins.
    public static let nanAhead = 4.0

    static let keys = ["move": "← → or A D", "jump": "Space", "roll": "X", "whip": "C", "up": "W or ↑", "down": "S or ↓", "pause": "Esc"]
    static let pad = ["move": "the stick", "jump": "Ⓐ", "roll": "Ⓧ", "whip": "Ⓑ", "up": "Up", "down": "Down", "pause": "Menu"]
    /// The words that may appear in braces.
    public static var words: Set<String> { Set(keys.keys) }
    public static func fill(_ text: String, pad usePad: Bool) -> String {
        (usePad ? pad : keys).reduce(text) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
    }
    public func conversation(pad: Bool) -> Cutscene {
        Cutscene(theme: "village", music: "map", lines: lines.map { StoryLine(Speaker(rawValue: $0.who) ?? .nutmeg, Lesson.fill($0.text, pad: pad)) })
    }
}

/// Decides when the next lesson begins. Each is given once per visit, even if Pom has to try again.
public struct LessonPlan {
    public let lessons: [Lesson]
    public private(set) var next = 0
    let climb: Bool
    public init(_ lessons: [Lesson], climb: Bool = false) { self.lessons = lessons; self.climb = climb }
    /// The lesson whose hint belongs on screen now.
    public var current: Lesson? { next > 0 ? lessons[next - 1] : nil }
    /// The lesson to start now, if Pom has just walked up to one. Starting further on skips the ones behind him.
    public mutating func due(_ pom: Pom) -> Lesson? {
        guard pom.isAlive, pom.body.onGround, !pom.isRolling else { return nil }
        let column = pom.body.box.center.x / Tuning.tile
        let row = (pom.body.box.minY / Tuning.tile).rounded()
        let found = climb ? lessons.lastIndex { row == $0.at[1] && column >= $0.at[0] && column < $0.at[0] + Lesson.nanAhead } : lessons.lastIndex { column >= $0.at[0] }
        guard let i = found, i >= next else { return nil }
        next = i + 1
        return lessons[i]
    }
}

/// Practice snow cannon: rolls big snowballs to the left until enough of them have been sent back. It counts as its
/// gate's bell.
public final class SnowLauncher: Bell, SnowballTarget {
    override public class var size: (w: Double, h: Double) { (96, 110) }
    static let period = 3.0, range = 12.0
    public private(set) var hits = 0
    public var needed: Int { Int(props["hits"] ?? 2) }
    var timer = 1.2
    /// 0…1 while it puffs itself up for the next snowball.
    public var puff: Double { rung ? 0 : max(0, 1 - timer / 0.6) }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let dx = box.center.x - world.pom.body.box.center.x
        guard !rung, dx > 0, dx < SnowLauncher.range * Tuning.tile else { timer = max(timer, 1.0); return }
        timer -= dt
        if timer <= 0 {
            timer = SnowLauncher.period
            let b = GiantSnowball(kind: "giantSnowball", at: Vec2(x: box.minX - 50, y: box.minY), props: [:])
            b.owner = self; b.vel.x = -400
            world.spawn(b)
        }
    }
    public func hit(world: ActorWorld) {
        guard !rung else { return }
        hits += 1
        if hits >= needed { ring(world) } else { world.emit(.jingle) }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}      // only snowballs count
    override public func whipped(world: ActorWorld) {}
}
