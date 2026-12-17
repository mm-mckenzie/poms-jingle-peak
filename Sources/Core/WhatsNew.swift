/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.3.1"
    public static let name = "1.3.1"
    public static let lines = [
        "Play in a browser too, even on a phone: mm-mckenzie.github.io/poms-jingle-peak",
        "In the browser, the game now fills the whole screen, whatever its shape",
        "In the browser, the ground no longer shows thin lines between its squares",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
