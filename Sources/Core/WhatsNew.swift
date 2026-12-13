/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.2.2"
    public static let name = "1.2 Patch 2"
    public static let lines = [
        "Candy Cane Woods: the marshmallow posts are much closer together, with an island to rest on",
        "New worlds stay a secret until you beat the boss before them",
        "A new cutscene shows the way to the next world",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
