/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.1.4"
    public static let name = "1.1 Patch 4"
    public static let lines = [
        "The tall house after checkpoint 8 in Gingerbread Village is easier to climb",
        "Arrow signs no longer end up on the wrong side of a ceiling",
        "This message, so you always know when the game has updated itself",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
