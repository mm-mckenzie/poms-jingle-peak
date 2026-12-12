import AppKit
import CryptoKit
import Security

/// Keeps the game current from its own GitHub releases: looks for a newer one when the game starts, fetches and
/// checks it in the background, and swaps it in when the player clicks the title-screen button or quits.
/// Nothing about the player is sent. Off when "Auto Update" is off; older releases stay downloadable on GitHub.
final class Updater {
    enum State: Equatable {
        case idle, checking, upToDate
        case downloading(String)
        case ready(String)          // checked and staged; only needs the swap
        case manual(String)         // newer version exists but this copy can't replace itself
        case failed(String)
    }
    private(set) var state: State = .idle
    private var staged: URL?
    private var installing = false
    private let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("PomsJinglePeak-update")
    static var currentVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }

    /// The version of the copy the last update was installed from, if it is still in the cache.
    var stagedVersion: String? {
        let plist = folder.appendingPathComponent("new.app/Contents/Info.plist")       // not Bundle(url:), which remembers old answers
        return NSDictionary(contentsOf: plist)?["CFBundleShortVersionString"] as? String
    }

    private struct Problem: Error { let text: String; init(_ t: String) { text = t } }
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 20; c.httpAdditionalHeaders = ["User-Agent": "PomsJinglePeak-Updater"]
        return URLSession(configuration: c)
    }()

    /// `done` runs on the main thread when the check (and any download) has finished.
    func check(done: (() -> Void)? = nil) {
        switch state { case .checking, .downloading, .ready: done?(); return; default: break }
        state = .checking
        var req = URLRequest(url: UpdateFeed.latest); req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        session.dataTask(with: req) { [weak self] data, resp, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                guard let data, (resp as? HTTPURLResponse)?.statusCode == 200 else { self.state = .failed("Couldn't reach GitHub."); done?(); return }
                guard let info = UpdateFeed.parse(data, current: Updater.currentVersion) else {
                    try? FileManager.default.removeItem(at: self.folder)     // left over from the last update
                    self.state = .upToDate; done?(); return
                }
                let app = Bundle.main.bundleURL
                guard UpdateFeed.canReplace(appPath: app.path), FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path) else {
                    self.state = .manual(info.version); done?(); return
                }
                self.state = .downloading(info.version)
                self.fetch(info, done: done)
            }
        }.resume()
    }

    private func fetch(_ info: UpdateInfo, done: (() -> Void)?) {
        session.downloadTask(with: info.url) { [weak self] file, resp, _ in
            guard let self else { return }
            let result = Result { () throws -> URL in
                guard let file, (resp as? HTTPURLResponse)?.statusCode == 200 else { throw Problem("The download didn't finish.") }
                return try self.stage(file, info)
            }
            DispatchQueue.main.async {
                switch result {
                case .success(let app): self.staged = app; self.state = .ready(info.version)
                case .failure(let e): self.state = .failed((e as? Problem)?.text ?? "The update couldn't be prepared."); NSLog("PomsJinglePeak: update failed: \(e)")
                }
                done?()
            }
        }.resume()
    }

    /// Checks the downloaded disk image and copies the app out of it.
    private func stage(_ download: URL, _ info: UpdateInfo) throws -> URL {
        let fm = FileManager.default
        try? fm.removeItem(at: folder)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let dmg = folder.appendingPathComponent("update.dmg"), mount = folder.appendingPathComponent("mount"), out = folder.appendingPathComponent("new.app")
        try fm.moveItem(at: download, to: dmg)
        let bytes = try Data(contentsOf: dmg, options: .mappedIfSafe)
        guard bytes.count == info.size, SHA256.hash(data: bytes).map({ String(format: "%02x", $0) }).joined() == info.sha256 else { throw Problem("The download was damaged.") }
        try fm.createDirectory(at: mount, withIntermediateDirectories: true)
        try run("/usr/bin/hdiutil", ["attach", dmg.path, "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", mount.path])
        defer { try? run("/usr/bin/hdiutil", ["detach", mount.path, "-force"]) }
        guard let name = try fm.contentsOfDirectory(atPath: mount.path).first(where: { $0.hasSuffix(".app") }) else { throw Problem("The download has no game in it.") }
        try run("/usr/bin/ditto", [mount.appendingPathComponent(name).path, out.path])
        guard let b = Bundle(url: out), b.bundleIdentifier == Bundle.main.bundleIdentifier,
              let v = b.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String, Version(v) == Version(info.version) else { throw Problem("The download isn't the version it claims to be.") }
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(out as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate), nil) == errSecSuccess else { throw Problem("The download's signature is broken.") }
        return out
    }

    private func run(_ tool: String, _ args: [String]) throws {
        let p = Process(); p.executableURL = URL(fileURLWithPath: tool); p.arguments = args
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try p.run(); p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw Problem("\((tool as NSString).lastPathComponent) failed (\(p.terminationStatus)).") }
    }

    /// Hands over to a small script that waits for the game to quit, swaps the app and (optionally) reopens it.
    func install(relaunch: Bool) {
        guard case .ready = state, let staged, !installing else { return }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", UpdateFeed.installScript, "poms-update", String(ProcessInfo.processInfo.processIdentifier), staged.path, Bundle.main.bundlePath, relaunch ? "1" : "0"]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        do { try p.run(); installing = true } catch { state = .failed("The update couldn't be installed."); return }
        if relaunch { NSApp.terminate(nil) }
    }

    func openDownloadPage() { NSWorkspace.shared.open(UpdateFeed.page) }
}
