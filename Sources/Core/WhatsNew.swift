/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.1.5"
    public static let name = "1.1 Patch 5"
    public static let lines = [
        "Story cutscenes when you start the first level and the boss (Esc skips them)",
        "Bells and rooms you could walk past are now part of the way forward",
        "Far fewer arrow signs, so the ones that are left matter",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
