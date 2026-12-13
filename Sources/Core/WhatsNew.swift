/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.2.1"
    public static let name = "1.2 Patch 1"
    public static let lines = [
        "Snowman School lessons now open together with the world they prepare you for",
        "A popup tells you when a new lesson has been unlocked",
        "Candy Cane Woods: a peppermint trail shows the way over the marshmallow posts",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
