import Foundation

/// "1.2", "v1.2.0"… compared number by number.
public struct Version: Comparable, CustomStringConvertible {
    let parts: [Int]
    public init?(_ s: String) {
        let bits = (s.hasPrefix("v") ? String(s.dropFirst()) : s).split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !bits.isEmpty, bits.count <= 4, bits.allSatisfy({ $0 != nil && $0! >= 0 }) else { return nil }
        parts = bits.map { $0! }
    }
    private func at(_ i: Int) -> Int { i < parts.count ? parts[i] : 0 }
    public static func == (a: Version, b: Version) -> Bool { (0..<4).allSatisfy { a.at($0) == b.at($0) } }
    public static func < (a: Version, b: Version) -> Bool {
        for i in 0..<4 where a.at(i) != b.at(i) { return a.at(i) < b.at(i) }
        return false
    }
    public var description: String { parts.map(String.init).joined(separator: ".") }
}

public struct UpdateInfo: Equatable {
    public let version: String
    public let name: String
    public let url: URL
    public let sha256: String
    public let size: Int
}

/// The parts of updating that don't touch the network or the screen.
public enum UpdateFeed {
    static let repo = "mm-mckenzie/poms-jingle-peak"
    public static let latest = URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!
    public static let page = URL(string: "https://github.com/\(repo)/releases/latest")!
    static let maxSize = 200_000_000

    private struct Release: Decodable {
        struct Asset: Decodable { let name: String; let size: Int; let digest: String?; let browser_download_url: String }
        let tag_name: String; let name: String?; let draft: Bool?; let prerelease: Bool?; let assets: [Asset]
    }

    /// The release to install, or nil if there is nothing newer or anything about it looks wrong.
    /// Only a checksummed disk image from this game's own repository counts.
    public static func parse(_ data: Data, current: String) -> UpdateInfo? {
        guard let r = try? JSONDecoder().decode(Release.self, from: data), r.draft != true, r.prerelease != true,
              let new = Version(r.tag_name), let have = Version(current), new > have,
              let a = r.assets.first(where: { $0.name.hasSuffix(".dmg") }), a.size > 0, a.size <= maxSize,
              let url = URL(string: a.browser_download_url), url.scheme == "https", url.host == "github.com",
              url.path.hasPrefix("/\(repo)/releases/download/"), !url.path.contains(".."),
              let d = a.digest, d.hasPrefix("sha256:") else { return nil }
        let hex = String(d.dropFirst(7)).lowercased()
        guard hex.count == 64, hex.allSatisfy({ $0.isHexDigit }) else { return nil }
        return UpdateInfo(version: new.description, name: r.name ?? "version \(new)", url: url, sha256: hex, size: a.size)
    }

    /// False when the running copy can't be swapped (opened straight from the disk image, or moved aside by macOS).
    public static func canReplace(appPath: String) -> Bool {
        appPath.hasSuffix(".app") && !appPath.hasPrefix("/Volumes/") && !appPath.contains("/AppTranslocation/")
    }

    public static func installsOnQuit(autoUpdate: Bool, ready: Bool) -> Bool { autoUpdate && ready }

    /// $1 pid to wait for, $2 new app, $3 installed app, $4 "1" to reopen the game.
    /// The old copy is only removed once the new one is in place; if anything fails it is put back.
    public static let installScript = """
    n=0; while kill -0 "$1" 2>/dev/null && [ $n -lt 150 ]; do sleep 0.2; n=$((n+1)); done
    kill -0 "$1" 2>/dev/null && exit 1
    dir=$(dirname "$3"); new="$dir/.poms-update-new.app"; old="$dir/.poms-update-old.app"
    rm -rf "$new"
    if [ -d "$2" ] && /usr/bin/ditto "$2" "$new"; then
      rm -rf "$old"
      if mv "$3" "$old"; then
        if mv "$new" "$3"; then rm -rf "$old"; else mv "$old" "$3"; fi
      fi
    fi
    rm -rf "$new"
    [ "$4" = "1" ] && /usr/bin/open "$3"
    exit 0
    """
}
