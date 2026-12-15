import Foundation

/// What can be wrong with a maker level. `badCode`: a share code that is broken, too big or not a level at all.
public enum MakerProblem: Error, Equatable { case noStart, noGoal, badName, tooBig, tooMany, notBeaten, badCode }

/// A level built in Maker World. Rows of `tiles` are top first and use the same letters as the game's own level files.
/// `things` are placed by the grid cell they stand in ([column, row from the bottom]); a "checkpoint" thing is a lantern.
public struct MakerLevel: Codable, Equatable {
    public var name: String
    public var theme: String
    public var music: String
    public var width: Int
    public var height: Int
    public var tiles: [String]
    public var things: [LevelData.ActorSpec]
    public var ropes: [LevelData.RopeSpec]
    public var start: [Double]?
    public var goal: [Double]?
    /// Finished by its maker from the start since the last change: needed before it can be shared.
    public var beaten: Bool

    public static let minWidth = 20, maxWidth = 400, minHeight = 12, maxHeight = 30
    public static let maxThings = 600, maxRopes = 100, maxOrnaments = 3, maxCode = 60_000, maxName = 30
    public static let tileChars: Set<Character> = [".", "#", "I", "=", "^", "F"]
    /// Everything the palette offers.
    public static let kinds: Set<String> = ["peppermint", "goldenOrnament", "powerupGift", "checkpoint", "marshmallow", "cocoa",
        "grumpyGift", "hollyHedgehog", "jingleBat", "fruitcakeBlob", "nutcracker", "penguin", "squirrel", "gloomling", "tangle",
        "seal", "snowHare", "toySoldier", "tapeBug"]
    public static let looks = ["village", "caverns", "woods", "ridge", "boughs", "frost", "lights", "frozenSea", "tundra", "aurora", "gates", "wrapping", "hangar"]
    public static let tunes = ["village", "caverns", "woods", "ridge", "toyworks", "summit", "boughs", "candles", "hollow", "lights", "frost",
        "crown", "frozenSea", "tundra", "aurora", "flight", "gates", "wrapping", "hangar"]
    static let propKeys: Set<String> = ["power", "index", "facing", "range"]
    static let prefix = "PJP1:"

    public init(name: String, theme: String, music: String, width: Int, height: Int, tiles: [String],
                things: [LevelData.ActorSpec] = [], ropes: [LevelData.RopeSpec] = [], start: [Double]? = nil, goal: [Double]? = nil, beaten: Bool = false) {
        self.name = name; self.theme = theme; self.music = music; self.width = width; self.height = height; self.tiles = tiles
        self.things = things; self.ropes = ropes; self.start = start; self.goal = goal; self.beaten = beaten
    }

    /// An empty level with two rows of ground along the bottom.
    public static func blank(width: Int = 60, height: Int = 14) -> MakerLevel {
        let w = min(max(width, minWidth), maxWidth), h = min(max(height, minHeight), maxHeight)
        let rows = (0..<h).map { $0 >= h - 2 ? String(repeating: "#", count: w) : String(repeating: ".", count: w) }
        return MakerLevel(name: "New Level", theme: "village", music: "village", width: w, height: h, tiles: rows)
    }

    // ── editing (every change means it has to be beaten again) ──
    public func tile(_ c: Int, _ r: Int) -> Character {
        guard (0..<width).contains(c), (0..<height).contains(r) else { return "." }
        let row = tiles[height - 1 - r]; return row[row.index(row.startIndex, offsetBy: c)]
    }
    public mutating func setTile(_ c: Int, _ r: Int, _ ch: Character) {
        guard (0..<width).contains(c), (0..<height).contains(r), MakerLevel.tileChars.contains(ch), tile(c, r) != ch else { return }
        var row = Array(tiles[height - 1 - r]); row[c] = ch; tiles[height - 1 - r] = String(row)
        beaten = false
    }
    /// Puts something in a cell, in place of whatever was there. "start" and "goal" move the start and the finish.
    public mutating func place(_ t: LevelData.ActorSpec) {
        let c = t.at[0], r = t.at[1]
        guard (0..<Double(width)).contains(c), (0..<Double(height)).contains(r) else { return }
        switch t.type {
        case "start": start = [c, r]
        case "goal": goal = [c, r]
        case "rope":
            if ropes.count >= MakerLevel.maxRopes && !ropes.contains(where: { $0.at == [c, r] }) { return }
            ropes.removeAll { $0.at == [c, r] }; ropes.append(.init(kind: "climb", at: [c, r], length: t.props?["length"] ?? 4))
        default:
            guard MakerLevel.kinds.contains(t.type) else { return }
            if t.type == "goldenOrnament", things.filter({ $0.type == "goldenOrnament" && $0.at != [c, r] }).count >= MakerLevel.maxOrnaments { return }
            if things.count >= MakerLevel.maxThings && !things.contains(where: { $0.at == [c, r] }) { return }
            things.removeAll { $0.at == [c, r] }; things.append(t)
        }
        beaten = false
    }
    /// Clears a cell: a thing, rope, start or finish there if any, otherwise its tile.
    public mutating func erase(at c: Int, _ r: Int) {
        let cell = [Double(c), Double(r)], before = (things.count, ropes.count, start, goal)
        things.removeAll { $0.at == cell }; ropes.removeAll { $0.at == cell }
        if start == cell { start = nil }; if goal == cell { goal = nil }
        if before.0 == things.count && before.1 == ropes.count && before.2 == start && before.3 == goal { setTile(c, r, ".") } else { beaten = false }
    }

    /// Changes the size, keeping everything where it is (rows stay put from the bottom; new ground carries on along
    /// the bottom). Refuses (false, nothing changed) if any tile or thing would be cut off.
    public mutating func resize(width w: Int, height h: Int) -> Bool {
        guard (MakerLevel.minWidth...MakerLevel.maxWidth).contains(w), (MakerLevel.minHeight...MakerLevel.maxHeight).contains(h) else { return false }
        let fits = { (a: [Double]) in a[0] < Double(w) && a[1] < Double(h) }
        guard things.allSatisfy({ fits($0.at) }), ropes.allSatisfy({ fits($0.at) }), start.map(fits) ?? true, goal.map(fits) ?? true else { return false }
        for r in 0..<height { for c in 0..<width where (c >= w || r >= h) && tile(c, r) != "." {
            if r < 2 && c >= w && (0..<2).allSatisfy({ tile(c, $0) == "#" }) && h >= 2 { continue }   // plain ground along the bottom
            return false
        } }
        guard w != width || h != height else { return true }
        let rows: [String] = (0..<h).reversed().map { r in
            String((0..<w).map { c -> Character in
                if c < width && r < height { return tile(c, r) }
                return r < 2 && c >= width && tile(width - 1, r) == "#" ? "#" : "."
            })
        }
        tiles = rows; width = w; height = h; beaten = false
        return true
    }

    // ── checking ──
    static let nameChars = CharacterSet.alphanumerics.subtracting(.nonBaseCharacters).union(CharacterSet(charactersIn: " '!?.,-&"))
    static func nameOK(_ n: String) -> Bool {
        let t = n.trimmingCharacters(in: .whitespaces)
        return !t.isEmpty && n.unicodeScalars.count <= maxName && n.unicodeScalars.allSatisfy { nameChars.contains($0) }
    }
    /// A typed name with anything not allowed taken out.
    public static func cleanName(_ n: String) -> String {
        String(String.UnicodeScalarView(n.unicodeScalars.filter { nameChars.contains($0) }.prefix(maxName)))
    }
    /// The grid is the shape it says it is (a saved slot can be read without any risk).
    var wellFormed: Bool {
        (MakerLevel.minWidth...MakerLevel.maxWidth).contains(width) && (MakerLevel.minHeight...MakerLevel.maxHeight).contains(height)
            && tiles.count == height && tiles.allSatisfy { $0.count == width && $0.allSatisfy(MakerLevel.tileChars.contains) }
            && things.count <= MakerLevel.maxThings && ropes.count <= MakerLevel.maxRopes
    }
    public func problems(forSharing: Bool) -> [MakerProblem] {
        var p: [MakerProblem] = []
        if start == nil { p.append(.noStart) }
        if goal == nil { p.append(.noGoal) }
        if !MakerLevel.nameOK(name) { p.append(.badName) }
        if !(MakerLevel.minWidth...MakerLevel.maxWidth).contains(width) || !(MakerLevel.minHeight...MakerLevel.maxHeight).contains(height) { p.append(.tooBig) }
        if things.count > MakerLevel.maxThings || ropes.count > MakerLevel.maxRopes { p.append(.tooMany) }
        if forSharing && !beaten { p.append(.notBeaten) }
        return p
    }
    /// Everything a code from someone else must satisfy before it is played.
    func valid() -> Bool {
        let w = Double(width), h = Double(height)
        func inside(_ a: [Double]) -> Bool { a.count == 2 && a.allSatisfy(\.isFinite) && (0..<w).contains(a[0]) && (0..<h).contains(a[1]) }
        guard (MakerLevel.minWidth...MakerLevel.maxWidth).contains(width), (MakerLevel.minHeight...MakerLevel.maxHeight).contains(height),
              tiles.count == height, tiles.allSatisfy({ $0.count == width && $0.allSatisfy(MakerLevel.tileChars.contains) }),
              things.count <= MakerLevel.maxThings, ropes.count <= MakerLevel.maxRopes,
              things.filter({ $0.type == "goldenOrnament" }).count <= MakerLevel.maxOrnaments,
              MakerLevel.nameOK(name), MakerLevel.looks.contains(theme), MakerLevel.tunes.contains(music),
              start.map(inside) ?? true, goal.map(inside) ?? true else { return false }
        for t in things {
            guard MakerLevel.kinds.contains(t.type), inside(t.at) else { return false }
            for (k, v) in t.props ?? [:] { guard MakerLevel.propKeys.contains(k), v.isFinite, abs(v) <= 1000 else { return false } }
        }
        for r in ropes { guard r.kind == "climb", inside(r.at), r.length.isFinite, (1...Double(height)).contains(r.length) else { return false } }
        return true
    }

    // ── share codes: "PJP1:" + base64url(raw DEFLATE(JSON)) ──
    public func shareCode() -> String {
        let enc = JSONEncoder(); enc.outputFormatting = .sortedKeys
        let json = (try? enc.encode(self)) ?? Data()
        let packed = ((try? (json as NSData).compressed(using: .zlib)) as Data?) ?? json
        return MakerLevel.prefix + packed.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
    public static func from(code raw: String) throws -> MakerLevel {
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard code.count <= maxCode, code.hasPrefix(prefix) else { throw MakerProblem.badCode }
        var b64 = code.dropFirst(prefix.count).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        guard b64.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "+" || $0 == "/") }) else { throw MakerProblem.badCode }
        while b64.count % 4 != 0 { b64 += "=" }
        guard let packed = Data(base64Encoded: b64),
              let json = try? (packed as NSData).decompressed(using: .zlib) as Data, json.count <= 2_000_000,
              let level = try? JSONDecoder().decode(MakerLevel.self, from: json), level.valid() else { throw MakerProblem.badCode }
        return level
    }

    // ── playing ──
    private struct Draft: Encodable {
        struct Stretch: Encodable { let power: PowerKind; let start: [Double]; let endX: Double }
        let id = "maker", name: String, theme: String, music: String, snow = 0.5
        let start: [Double], goal: [Double], checkpoints: [[Double]]
        let actors: [LevelData.ActorSpec], ropes: [LevelData.RopeSpec], sections: [Stretch]
    }
    /// The level as the game plays it: lanterns become checkpoints, each gift's power lasts until the next gift
    /// (or the end), and golden ornaments are numbered in the order they stand.
    public func definition() throws -> LevelDefinition {
        guard let s = start, let g = goal else { throw MakerProblem.noStart }
        var ornament = 0
        let actors: [LevelData.ActorSpec] = things.filter { $0.type != "checkpoint" }.sorted { ($0.at[0], $0.at[1]) < ($1.at[0], $1.at[1]) }.compactMap { t in
            guard t.type == "goldenOrnament" else { return t }
            defer { ornament += 1 }
            return ornament < MakerLevel.maxOrnaments ? .init(type: t.type, at: [t.at[0] + 0.5, t.at[1] + 0.5], props: ["index": Double(ornament)]) : nil
        }
        let gifts = things.filter { $0.type == "powerupGift" }.sorted { $0.at[0] < $1.at[0] }
        let stretches = gifts.enumerated().map { i, gft in
            Draft.Stretch(power: PowerKind(gift: gft.props?["power"]), start: gft.at, endX: i + 1 < gifts.count ? gifts[i + 1].at[0] - 1 : Double(width - 1))
        }
        let draft = Draft(name: name, theme: theme, music: music, start: s, goal: g,
                          checkpoints: things.filter { $0.type == "checkpoint" }.map(\.at).sorted { $0[0] < $1[0] },
                          actors: actors, ropes: ropes, sections: stretches)
        let data = try JSONDecoder().decode(LevelData.self, from: JSONEncoder().encode(draft))
        return LevelDefinition(data: data, map: try TileMap(ascii: tiles.joined(separator: "\n")))
    }
}

/// The 8 maker slots, kept in maker.json in the save folder. Written on every change.
public final class MakerShelf {
    public static let count = 8
    public let dir: URL
    public private(set) var slots: [MakerLevel?]
    var fileURL: URL { dir.appendingPathComponent("maker.json") }

    public init(dir: URL) {
        self.dir = dir
        // Each slot on its own: one that can't be read (or has a broken grid) is empty, the rest are kept.
        struct Slot: Decodable { let level: MakerLevel?; init(from d: Decoder) throws { level = try? MakerLevel(from: d) } }
        let read = (try? Data(contentsOf: dir.appendingPathComponent("maker.json"))).flatMap { try? JSONDecoder().decode([Slot].self, from: $0) } ?? []
        slots = (0..<MakerShelf.count).map { $0 < read.count ? read[$0].level.flatMap { $0.wellFormed ? $0 : nil } : nil }
    }
    public func save(_ level: MakerLevel?, slot: Int) {
        guard slots.indices.contains(slot) else { return }
        slots[slot] = level
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(slots) { try? data.write(to: fileURL, options: .atomic) }
    }
}
