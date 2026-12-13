/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.1.7"
    public static let name = "1.1 Patch 7"
    public static let lines = [
        "Snowman School is fully optional, and all five levels are open from the start",
        "Pick any lesson you like, in any order, or go straight to Jingle Peak",
        "Switch worlds on the map with ↑ ↓, or click the arrows at the bottom",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
