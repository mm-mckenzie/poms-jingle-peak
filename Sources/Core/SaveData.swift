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
    public var seenIntro = false
    /// The last version whose "you've been updated" card was closed.
    public var greetedVersion = ""

    public init() {}
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? SaveData.currentVersion
        levels = try c.decodeIfPresent([String: LevelRecord].self, forKey: .levels) ?? [:]
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
        seenIntro = try c.decodeIfPresent(Bool.self, forKey: .seenIntro) ?? false
        greetedVersion = try c.decodeIfPresent(String.self, forKey: .greetedVersion) ?? ""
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
        let order = manifest.levelOrder
        guard let i = order.firstIndex(of: id) else { return false }
        if i == 0 || data.levels[id]?.cleared == true { return true }
        return data.levels[order[i - 1]]?.cleared == true
    }
}
