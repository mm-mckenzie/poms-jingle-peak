/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.2.0"
    public static let name = "1.2: The Great Tree"
    public static let lines = [
        "World 2 is here! Climb the giant Christmas tree and heal the crooked star",
        "Six climbing stages, a new boss, and a new power-up: the Sticky Mittens",
        "New lesson in Snowman School: Tree Climbing (optional, as always)",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
