/// The "you've been updated" card. Rewrite `name` and `lines` for every release (a test checks `version`).
public enum WhatsNew {
    public static let version = "1.3.0"
    public static let name = "1.3: The Road North"
    public static let lines = [
        "World 3, The Road North: 8 new levels, Jingle Boots, and a flight to the North Pole",
        "Free Santa, then find all 66 golden ornaments for his secret reward",
        "Snowman School is shorter: the basics, then one class for each world",
    ]

    /// True on the first start after the updater swapped the game. `staged` is the version of the copy it prepared
    /// (it stays in the cache until the next check), so installing a download by hand doesn't count.
    public static func shouldGreet(staged: String?, current: String, greeted: String) -> Bool {
        guard let s = staged.flatMap(Version.init), let c = Version(current) else { return false }
        return s == c && Version(greeted) != c
    }
}
