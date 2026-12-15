import Foundation

public enum PowerKind: String, Codable {
    case gustScarf, rocketSled, stickyMittens, jingleBoots
    /// What a gift holds, from its `power` property.
    public init(gift v: Double?) {
        let v = v ?? 0
        self = v >= 3 ? .jingleBoots : (v >= 2 ? .stickyMittens : (v >= 1 ? .rocketSled : .gustScarf))
    }
}

/// JSON sidecar for a level. Coordinates are tile units, y counted from the bottom.
public struct LevelData: Codable {
    public struct ActorSpec: Codable, Equatable {
        public var type: String
        public var at: [Double]
        public var props: [String: Double]?
    }
    public struct RopeSpec: Codable, Equatable {
        public var kind: String
        public var at: [Double]
        public var length: Double
    }
    public struct Section: Codable {
        public var power: PowerKind
        public var start: [Double]
        public var endX: Double
        /// Climbing levels: the stretch ends at this row (and `endX` is only where the post stands).
        public var endY: Double?
        public var snow: Double?
    }

    public var id: String
    public var name: String
    public var theme: String
    public var music: String
    public var snow: Double
    public var start: [Double]
    public var goal: [Double]
    public var checkpoints: [[Double]]
    public var actors: [ActorSpec]
    public var ropes: [RopeSpec]
    public var sections: [Section]
    public var boss: Bool
    /// Column ranges where the lights are out and Pom carries a lantern.
    public var dark: [[Double]]
    /// The way on is up: progress goes by height instead of distance.
    public var climb: Bool
    /// Row ranges where the lights are out (climbing levels).
    public var darkRows: [[Double]]
    /// Tutorial levels only.
    public var lessons: [Lesson]
    /// Flying the little plane: the screen moves on by itself at `scroll` px/s.
    public var plane: Bool
    public var scroll: Double

    enum CodingKeys: String, CodingKey {
        case id, name, theme, music, snow, start, goal, checkpoints, actors, ropes, sections, boss, dark, lessons, climb, darkRows, plane, scroll
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        theme = try c.decode(String.self, forKey: .theme)
        music = try c.decode(String.self, forKey: .music)
        snow = try c.decodeIfPresent(Double.self, forKey: .snow) ?? 0.6
        start = try c.decode([Double].self, forKey: .start)
        goal = try c.decode([Double].self, forKey: .goal)
        checkpoints = try c.decodeIfPresent([[Double]].self, forKey: .checkpoints) ?? []
        actors = try c.decodeIfPresent([ActorSpec].self, forKey: .actors) ?? []
        ropes = try c.decodeIfPresent([RopeSpec].self, forKey: .ropes) ?? []
        sections = try c.decodeIfPresent([Section].self, forKey: .sections) ?? []
        boss = try c.decodeIfPresent(Bool.self, forKey: .boss) ?? false
        dark = try c.decodeIfPresent([[Double]].self, forKey: .dark) ?? []
        lessons = try c.decodeIfPresent([Lesson].self, forKey: .lessons) ?? []
        climb = try c.decodeIfPresent(Bool.self, forKey: .climb) ?? false
        darkRows = try c.decodeIfPresent([[Double]].self, forKey: .darkRows) ?? []
        plane = try c.decodeIfPresent(Bool.self, forKey: .plane) ?? false
        scroll = try c.decodeIfPresent(Double.self, forKey: .scroll) ?? 360
    }

    /// For the route checks: where Pom wears the Jingle Boots, a frozen block is something he stands on and can stomp
    /// down through, much like a candy-cane platform he drops through.
    public static func frozenAsPlatforms(_ map: inout TileMap, _ data: LevelData) {
        for s in data.sections where s.power == .jingleBoots && !data.climb {
            for c in max(0, Int(s.start[0]))...min(map.width - 1, Int(s.endX)) { for r in 0..<map.height where map.tile(c, r) == .frozen { map.set(c, r, .oneWay) } }
        }
    }

    /// How far into the level a spot is, in tiles: the column, or the row when climbing.
    public func progress(_ at: [Double]) -> Double { climb ? at[1] : at[0] }
    public func progress(_ p: Vec2) -> Double { (climb ? p.y : p.x) / Tuning.tile }
    func end(_ s: Section) -> Double { climb ? (s.endY ?? s.start[1]) : s.endX }
    /// The power-up stretch at this point of the way.
    public func section(at progress: Double) -> Int? { sections.firstIndex { progress >= self.progress($0.start) && progress < end($0) } }
    /// The power Pom holds there: the latest gift inside the stretch decides.
    public func power(at progress: Double) -> PowerKind? {
        guard let i = section(at: progress) else { return nil }
        let s = sections[i]
        let gift = actors.filter { $0.type == "powerupGift" && self.progress($0.at) >= self.progress(s.start) - 2 && self.progress($0.at) <= progress && self.progress($0.at) < end(s) }
            .max { self.progress($0.at) < self.progress($1.at) }
        return gift.map { PowerKind(gift: $0.props?["power"]) } ?? s.power
    }
}

public struct WorldManifest: Codable {
    public struct Level: Codable {
        public let id: String; public let map: [Double]
        /// Lessons only: the world it prepares for. It opens together with that world.
        public var world: String?
    }
    public struct World: Codable {
        public let id: String; public let name: String; public let levels: [Level]
        /// Fully optional: its levels can be taken in any order, and no other world waits for it.
        public var tutorial: Bool?
        public var isTutorial: Bool { tutorial == true }
    }
    public let worlds: [World]

    /// All level ids in play order.
    public var levelOrder: [String] { worlds.flatMap { $0.levels.map(\.id) } }
    /// Which world a level belongs to, and its place in it.
    public func place(of id: String) -> (world: Int, level: Int)? {
        for (w, world) in worlds.enumerated() { if let l = world.levels.firstIndex(where: { $0.id == id }) { return (w, l) } }
        return nil
    }
}

public struct LevelDefinition {
    public let data: LevelData
    public var map: TileMap
    /// Signposts along a proven route: [column, row, eighths of a turn from pointing right].
    public var arrows: [[Double]]
    public init(data: LevelData, map: TileMap, arrows: [[Double]] = []) { self.data = data; self.map = map; self.arrows = arrows }
}

public enum LevelLoader {
    public static func load(id: String, dir: URL) throws -> LevelDefinition {
        let levels = dir.appendingPathComponent("levels")
        let ascii = try String(contentsOf: levels.appendingPathComponent("\(id).txt"), encoding: .utf8)
        let json = try Data(contentsOf: levels.appendingPathComponent("\(id).json"))
        let arrows = (try? Data(contentsOf: levels.appendingPathComponent("\(id).arrows.json"))).flatMap { try? JSONDecoder().decode([[Double]].self, from: $0) } ?? []
        return LevelDefinition(data: try JSONDecoder().decode(LevelData.self, from: json), map: try TileMap(ascii: ascii), arrows: arrows.filter { $0.count == 3 })
    }

    public static func manifest(dir: URL) throws -> WorldManifest {
        try JSONDecoder().decode(WorldManifest.self, from: Data(contentsOf: dir.appendingPathComponent("worlds.json")))
    }
}
