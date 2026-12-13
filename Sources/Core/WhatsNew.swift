/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.1.6"
    public static let name = "1.1 Patch 6"
    public static let lines = [
        "Snowman School: five tutorial levels where Nan Nutmeg teaches you everything",
        "Switch worlds on the map with ↑ ↓, or click the arrows at the bottom",
        "Updates now get a big popup as soon as the game finds one",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
