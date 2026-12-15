import Foundation

/// One level in the community hub. `id` is the number of the GitHub issue it was sent in.
public struct HubLevel: Equatable {
    public let id: Int
    public let name: String
    public let maker: String
    public let theme: String
    public let code: String
    public func level() throws -> MakerLevel { try MakerLevel.from(code: code) }
}

/// The community hub: a list of approved levels kept in the game's GitHub repo (hub/index.json),
/// and the link that sends a level in as a GitHub issue. Nothing here touches the network.
public enum HubFeed {
    public static let index = URL(string: "https://raw.githubusercontent.com/\(UpdateFeed.repo)/main/hub/index.json")!
    public static let maxLevels = 500, maxLink = 7500, maxNick = 24
    static let maxBytes = 40_000_000

    /// Every good entry, in order, at most `maxLevels`. Anything odd in an entry (wrong types, long names, a broken code)
    /// skips that entry; nil when it isn't a list at all (an error page, say), which the game treats as not reaching the hub.
    public static func decode(_ data: Data) -> [HubLevel]? {
        guard data.count <= maxBytes, let list = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else { return nil }
        let nickChars = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 _.-")
        var out: [HubLevel] = [], seen = Set<Int>()
        for item in list {
            guard out.count < maxLevels else { break }
            guard let e = item as? [String: Any], let id = e["id"] as? Int, !seen.contains(id),
                  let name = e["name"] as? String, MakerLevel.nameOK(name),
                  let maker = e["maker"] as? String, (1...maxNick).contains(maker.count), maker.unicodeScalars.allSatisfy(nickChars.contains),
                  let theme = e["theme"] as? String, MakerLevel.looks.contains(theme),
                  let code = e["code"] as? String, (try? MakerLevel.from(code: code)) != nil else { continue }
            seen.insert(id)
            out.append(HubLevel(id: id, name: name, maker: maker, theme: theme, code: code))
        }
        return out
    }

    /// The page that opens a ready-made GitHub issue for this level. `false`: the code was too long for a link,
    /// so it was left out and has to be pasted into the box by hand.
    public static func shareLink(_ level: MakerLevel) -> (URL, Bool) {
        let safe = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        func enc(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: safe) ?? "" }
        let base = "https://github.com/\(UpdateFeed.repo)/issues/new?template=level.yml&title=" + enc("Level: " + level.name)
        let full = base + "&code=" + enc(level.shareCode())
        return full.count <= maxLink ? (URL(string: full)!, true) : (URL(string: base)!, false)
    }
}
