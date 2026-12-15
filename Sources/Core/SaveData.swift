import Foundation

public struct SaveData: Codable, Equatable {
    public static let currentVersion = 1
    public struct LevelRecord: Codable, Equatable {
        public var cleared = false
        public var ornaments: [Int] = []
        public var bestPeppermints = 0
        public init() {}
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            cleared = try c.decodeIfPresent(Bool.self, forKey: .cleared) ?? false
            ornaments = try c.decodeIfPresent([Int].self, forKey: .ornaments) ?? []
            bestPeppermints = try c.decodeIfPresent(Int.self, forKey: .bestPeppermints) ?? 0
        }
    }
    public struct Settings: Codable, Equatable {
        public var music = 0.7
        public var sfx = 0.9
        public var fullscreen = false
        public var autoUpdate = true
        public init() {}
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            music = try c.decodeIfPresent(Double.self, forKey: .music) ?? 0.7
            sfx = try c.decodeIfPresent(Double.self, forKey: .sfx) ?? 0.9
            fullscreen = try c.decodeIfPresent(Bool.self, forKey: .fullscreen) ?? false
            autoUpdate = try c.decodeIfPresent(Bool.self, forKey: .autoUpdate) ?? true
        }
    }
    public var version = SaveData.currentVersion
    public var levels: [String: LevelRecord] = [:]
    public var settings = Settings()
    /// The last version whose "you've been updated" card was closed.
    public var greetedVersion = ""
    /// Lessons whose "new lesson" popup has been closed.
    public var announcedLessons: [String] = []
    /// Worlds whose arrival cutscene has been shown.
    public var arrivals: [String] = []
    /// Santa has asked for every golden ornament (after his fight and the credits).
    public var questGiven = false
    /// Every ornament went to Santa: Maker World and the Admin Panel are open for good.
    public var rewardsUnlocked = false
    /// The credits have rolled once, so now they can be skipped.
    public var creditsSeen = false

    public init() {}
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? SaveData.currentVersion
        levels = try c.decodeIfPresent([String: LevelRecord].self, forKey: .levels) ?? [:]
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
        greetedVersion = try c.decodeIfPresent(String.self, forKey: .greetedVersion) ?? ""
        announcedLessons = try c.decodeIfPresent([String].self, forKey: .announcedLessons) ?? []
        arrivals = try c.decodeIfPresent([String].self, forKey: .arrivals) ?? []
        questGiven = try c.decodeIfPresent(Bool.self, forKey: .questGiven) ?? false
        rewardsUnlocked = try c.decodeIfPresent(Bool.self, forKey: .rewardsUnlocked) ?? false
        creditsSeen = try c.decodeIfPresent(Bool.self, forKey: .creditsSeen) ?? false
    }
}

/// Loads/saves the player's progress. A broken or too-new file is set aside as save.json.bad.
public final class SaveStore {
    public let dir: URL
    public var data: SaveData
    var fileURL: URL { dir.appendingPathComponent("save.json") }

    public init(dir: URL) {
        self.dir = dir
        self.data = SaveData()
        let url = dir.appendingPathComponent("save.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        if let raw = try? Data(contentsOf: url),
           let d = try? JSONDecoder().decode(SaveData.self, from: raw),
           d.version <= SaveData.currentVersion {
            data = d
            data.version = SaveData.currentVersion
        } else {
            let bad = dir.appendingPathComponent("save.json.bad")
            try? FileManager.default.removeItem(at: bad)
            try? FileManager.default.moveItem(at: url, to: bad)
        }
    }

    /// Default location: ~/Library/Application Support/PomsJinglePeak
    /// (POMS_SAVE_DIR overrides it so automated runs never touch the player's progress.)
    public static func defaultDirectory() -> URL {
        if let d = ProcessInfo.processInfo.environment["POMS_SAVE_DIR"], !d.isEmpty { return URL(fileURLWithPath: d) }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("PomsJinglePeak")
    }

    public func save() {
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            try enc.encode(data).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("PomsJinglePeak: could not save: \(error)")
        }
    }

    public func recordClear(level: String, ornaments: Set<Int>, peppermints: Int) {
        var r = data.levels[level] ?? SaveData.LevelRecord()
        r.cleared = true
        r.ornaments = Array(Set(r.ornaments).union(ornaments)).sorted()
        r.bestPeppermints = max(r.bestPeppermints, peppermints)
        data.levels[level] = r
        save()
    }

    public func isUnlocked(_ id: String, manifest: WorldManifest) -> Bool {
        guard let (w, l) = manifest.place(of: id) else { return false }
        if isCleared(id) { return true }
        if manifest.worlds[w].isTutorial {      // any order, or not at all: a lesson only waits for the world it belongs to
            guard let home = manifest.worlds[w].levels[l].world, let h = manifest.worlds.firstIndex(where: { $0.id == home }) else { return true }
            return isOpen(world: h, manifest: manifest)
        }
        if l > 0 { return isCleared(manifest.worlds[w].levels[l - 1].id) }
        // A world opens when the story world before it is finished; the tutorial never holds anything up.
        guard let before = manifest.worlds[..<w].last(where: { !$0.isTutorial }) else { return true }
        return before.levels.last.map { isCleared($0.id) } ?? true
    }
    func isCleared(_ id: String) -> Bool { data.levels[id]?.cleared == true }
    public func isOpen(world w: Int, manifest: WorldManifest) -> Bool {
        manifest.worlds.indices.contains(w) && manifest.worlds[w].levels.first.map { isUnlocked($0.id, manifest: manifest) } ?? false
    }
    /// The world to show on the map when the game has just started: where the player got to last, or the one after
    /// it if that is finished. Somebody new starts at the tutorial.
    public func homeWorld(_ m: WorldManifest) -> Int {
        guard let w = m.worlds.lastIndex(where: { $0.levels.contains { isCleared($0.id) } }) else { return 0 }
        return worldAfter(w, m)
    }
    /// The next world once this one is finished, otherwise this one.
    public func worldAfter(_ w: Int, _ m: WorldManifest) -> Int {
        m.worlds[w].levels.allSatisfy { isCleared($0.id) || !isUnlocked($0.id, manifest: m) } && isOpen(world: w + 1, manifest: m) ? w + 1 : w
    }
}

extension SaveStore {
    /// The worlds on the map. One that is still locked stays a secret.
    public func visibleWorlds(_ m: WorldManifest) -> [Int] { m.worlds.indices.filter { isOpen(world: $0, manifest: m) } }
    /// A world that has just been opened and whose arrival cutscene is still to come.
    public func arrival(_ m: WorldManifest) -> Int? {
        visibleWorlds(m).first { w in
            let world = m.worlds[w]
            return Story.arrivals[world.id] != nil && !data.arrivals.contains(world.id) && !world.levels.contains { isCleared($0.id) }
        }
    }
    public func arrived(at world: String) { if !data.arrivals.contains(world) { data.arrivals.append(world); save() } }
    /// Lessons that have opened along with a later world and haven't been announced or taken yet.
    public func newLessons(_ m: WorldManifest) -> [String] {
        guard let first = m.worlds.first(where: { !$0.isTutorial })?.id else { return [] }
        return m.worlds.filter(\.isTutorial).flatMap(\.levels).filter {
            $0.world != nil && $0.world != first && !isCleared($0.id) && !data.announcedLessons.contains($0.id) && isUnlocked($0.id, manifest: m)
        }.map(\.id)
    }
    public func announced(lessons: [String]) { data.announcedLessons += lessons; save() }

    // ── Santa's quest ──
    /// Golden ornaments found in the story worlds (Snowman School doesn't count), and which levels still hide some.
    public func ornamentTally(_ m: WorldManifest) -> (have: Int, total: Int, missing: [(id: String, count: Int)]) {
        let levels = m.worlds.filter { !$0.isTutorial }.flatMap(\.levels)
        var have = 0, missing: [(id: String, count: Int)] = []
        for l in levels {
            let got = Set(data.levels[l.id]?.ornaments ?? []).intersection(0..<3).count
            have += got
            if got < 3 { missing.append((l.id, 3 - got)) }
        }
        return (have, levels.count * 3, missing)
    }
    /// Gives Santa the ornaments. Only works with every one of them; the rewards then stay unlocked for good.
    @discardableResult public func handOver(_ m: WorldManifest) -> Bool {
        let t = ornamentTally(m)
        guard t.have == t.total else { return false }
        data.questGiven = true; data.rewardsUnlocked = true; save()
        return true
    }
    public enum Finale: Equatable { case quest, handOver }
    /// What follows the credits: Santa's quest the first time, and straight away the hand-over if every ornament is already found.
    /// Santa has been beaten but his quest was never given (the game was quit before the credits finished).
    public func finaleOwed(_ m: WorldManifest) -> Bool {
        guard !data.questGiven, !data.rewardsUnlocked, let boss = m.worlds.last(where: { !$0.isTutorial })?.levels.last?.id else { return false }
        return isCleared(boss)
    }
    public func finale(_ m: WorldManifest) -> [Finale] {
        guard !data.rewardsUnlocked else { return [] }
        let all = { let t = self.ornamentTally(m); return t.have == t.total }()
        if !data.questGiven { return all ? [.quest, .handOver] : [.quest] }
        return []
    }
    /// The level the map points at when a world is shown: the next lesson in the tutorial, elsewhere the furthest open level.
    public func startLevel(world w: Int, manifest m: WorldManifest) -> Int {
        let ids = m.worlds[w].levels.map(\.id)
        if m.worlds[w].isTutorial { return ids.firstIndex { !isCleared($0) && isUnlocked($0, manifest: m) } ?? ids.lastIndex { isUnlocked($0, manifest: m) } ?? 0 }
        return ids.lastIndex { isUnlocked($0, manifest: m) } ?? 0
    }
}
