import Foundation

public enum PowerKind: String, Codable {
    case gustScarf, rocketSled
}

/// JSON sidecar for a level. Coordinates are tile units, y counted from the bottom.
public struct LevelData: Codable {
    public struct ActorSpec: Codable {
        public var type: String
        public var at: [Double]
        public var props: [String: Double]?
    }
    public struct RopeSpec: Codable {
        public var kind: String
        public var at: [Double]
        public var length: Double
    }
    public struct Section: Codable {
        public var power: PowerKind
        public var start: [Double]
        public var endX: Double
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
    /// Tutorial levels only.
    public var lessons: [Lesson]

    enum CodingKeys: String, CodingKey {
        case id, name, theme, music, snow, start, goal, checkpoints, actors, ropes, sections, boss, dark, lessons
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
    }
}

public struct WorldManifest: Codable {
    public struct Level: Codable { public let id: String; public let map: [Double] }
    public struct World: Codable {
        public let id: String; public let name: String; public let levels: [Level]
        /// Fully optional: every level is open from the start, and no other world waits for it.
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
