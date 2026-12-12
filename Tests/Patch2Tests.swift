import Foundation

// 1.1 Patch 2: moving platforms, conveyors, cannons, bells and gates, rising slush, penguins, and the updater.
func runPatch2Tests() {
    ActorRegistry.registerDefaults()
    let T = Tuning.tile
    func level(_ actors: String, rows: [String]? = nil, extra: String = "") -> LevelSession {
        LevelSession(def: makeDef(rows ?? longFloor, basicJSON(extra: #","actors":[\#(actors)]"# + extra)))
    }
    /// 60 columns, floor only under the first and last ten.
    let chasm = [String](repeating: String(repeating: ".", count: 60), count: 20)
        + [String](repeating: String(repeating: "#", count: 10) + String(repeating: ".", count: 40) + String(repeating: "#", count: 10), count: 5)

    // ── Moving platforms ──
    test("testGondolaCarriesPom") {
        let s = level(#"{"type":"gondola","at":[12,3],"props":{"w":4,"dx":10,"period":6}}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 14 * T, y: 3 * T + 4))
        sessRun(s, 30, held(), prev: &p)
        expect(s.pom.body.onGround, "stands on it"); let x0 = s.pom.body.box.center.x
        sessRun(s, sec(2.5), held(), prev: &p)
        expect(s.pom.body.box.center.x - x0 > 7 * T, "carried along (moved \((s.pom.body.box.center.x - x0) / T) tiles)")
        expectClose(s.pom.body.box.minY, 3 * T, tol: 0.01)
        let ev = sessRun(s, 2, held(jump: true), prev: &p)
        expect(ev.contains(.pom(.jumped)), "can jump off")
    }
    test("testVerticalGondolaKeepsPomOnBoardBothWays") {
        let s = level(#"{"type":"gondola","at":[12,3],"props":{"w":3,"dy":8,"period":4}}"#, rows: chasm); var p = InputState()
        s.pom = Pom(at: Vec2(x: 13.5 * T, y: 3 * T + 4)); sessRun(s, 12, held(), prev: &p)
        var off = 0, top = 0.0
        for _ in 0..<sec(8) { sessRun(s, 1, held(), prev: &p); if !s.pom.body.onGround { off += 1 }; top = max(top, s.pom.body.box.minY) }
        expect(off == 0, "left the platform for \(off) steps"); expect(top > 10.9 * T, "rode to the top (\(top / T))")
    }
    test("testPlatformsAreOneWay") {
        let s = level(#"{"type":"gondola","at":[12,3],"props":{"w":4}}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 14 * T, y: T)); sessRun(s, 3, held(), prev: &p)
        sessRun(s, sec(0.9), held(jump: true), prev: &p)
        expectClose(s.pom.body.box.minY, 3 * T, tol: 0.01, "jumped up through it and landed on top")
    }
    test("testTwinkleBlocksBlink") {
        let s = level(#"{"type":"twinkle","at":[12,3],"props":{"w":3,"period":4}}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 13.5 * T, y: 3 * T + 4)); sessRun(s, 60, held(), prev: &p)
        expect(s.pom.body.box.minY > 2.9 * T, "solid while lit")
        sessRun(s, sec(2.8), held(), prev: &p)
        expectClose(s.pom.body.box.minY, T, tol: 0.01, "falls when it goes dark")
    }
    test("testTwinkleGroupsTakeTurns") {
        let a = Twinkle(kind: "twinkle", at: .zero, props: ["period": 4]), b = Twinkle(kind: "twinkle", at: .zero, props: ["period": 4, "group": 1])
        for i in 0..<80 { let t = Double(i) / 10; expect(a.rect(t, ride: nil) != nil || b.rect(t, ride: nil) != nil, "one of them is always lit (t=\(t))") }
    }
    test("testStarWaitsForPomThenFliesAndComesBack") {
        let s = level(#"{"type":"rideStar","at":[10,5],"props":{"w":3,"dx":30,"dy":0,"speed":7}}"#, rows: chasm); var p = InputState()
        guard let star = s.actors.first(where: { $0 is Ride }) as? Ride else { expect(false); return }
        sessRun(s, sec(1), held(), prev: &p)
        expectClose(star.box.minX, 10 * T, tol: 0.01, "waits")
        s.pom = Pom(at: Vec2(x: 11.5 * T, y: 5 * T + 4)); sessRun(s, sec(4), held(), prev: &p)
        expect(star.box.minX > 30 * T && s.pom.body.onGround, "flies with Pom aboard")
        s.pom.kill(); sessRun(s, sec(1.2), held(), prev: &p)
        expectClose(star.box.minX, 10 * T, tol: 0.01, "back at the start after a respawn")
    }
    // ── Conveyors ──
    test("testConveyorMovesPom") {
        for (ch, dir) in [(">", 1.0), ("<", -1.0)] {
            let rows = [String](repeating: String(repeating: ".", count: 60), count: 8) + [String(repeating: ch, count: 60)]
            let s = level("", rows: rows); var p = InputState()
            s.pom = Pom(at: Vec2(x: 30 * T, y: T)); sessRun(s, sec(1), held(), prev: &p)
            expect((s.pom.body.box.center.x - 30 * T) * dir > 2 * T, "belt \(ch) carried him \(s.pom.body.box.center.x / T - 30)")
            let x0 = s.pom.body.box.center.x
            sessRun(s, sec(1), held(x: -dir), prev: &p)
            expect((s.pom.body.box.center.x - x0) * dir < -2 * T, "but he can run against it")
        }
    }
    // ── Party-popper cannons ──
    test("testPopperFiresPomAcrossTheChasm") {
        let s = level(#"{"type":"popper","at":[8,5],"props":{"angle":40,"time":0.9}}"#, rows: chasm); var p = InputState()
        s.pom = Pom(at: Vec2(x: 7 * T, y: 5 * T))
        let ev = sessRun(s, sec(0.7), held(x: 1), prev: &p)
        expect(ev.contains(.pom(.loaded)) && ev.contains(.pom(.fired)), "climbs in and is fired")
        sessRun(s, sec(0.6), held(), prev: &p)
        expect(s.pom.body.box.minY > 9 * T && s.pom.body.box.center.x > 13 * T, "flies in a straight line (\(s.pom.body.box.center.x / T), \(s.pom.body.box.minY / T))")
        sessRun(s, 2, held(jump: true), prev: &p)
        expect(s.pom.flight == nil, "Jump ends the flight early")
    }
    // ── Bells and gates ──
    let gate = #"{"type":"gate","at":[20,1],"props":{"id":1,"h":5}}"#
    test("testGateOpensWhenItsBellsRing") {
        let s = level(gate + #",{"type":"bell","at":[8,1],"props":{"id":1}},{"type":"bell","at":[12,1],"props":{"id":1}},{"type":"bell","at":[4,1],"props":{"id":2}}"#); var p = InputState()
        sessRun(s, 2, held(), prev: &p)
        expect(s.map.tile(20, 1).isSolid && s.map.tile(20, 5).isSolid, "shut")
        s.pom = Pom(at: Vec2(x: 8.5 * T, y: T)); let ev = sessRun(s, 5, held(), prev: &p)
        expect(ev.contains(.bell(1)), "rings when touched"); expect(s.map.tile(20, 1).isSolid, "one of two bells isn't enough")
        s.pom = Pom(at: Vec2(x: 12.5 * T, y: T)); sessRun(s, 5, held(), prev: &p)
        expect(!s.map.tile(20, 1).isSolid && !s.map.tile(20, 5).isSolid, "open")
        s.pom.kill(); sessRun(s, sec(1.2), held(), prev: &p)
        expect(!s.map.tile(20, 1).isSolid, "stays open after a respawn")
    }
    // ── Rising slush ──
    test("testSlushRisesOnceEnteredAndResets") {
        let s = level(#"{"type":"slush","at":[10,1],"props":{"w":10,"top":20,"speed":3}}"#, rows: chasm.map { _ in String(repeating: ".", count: 60) } + [String(repeating: "#", count: 60)]); var p = InputState()
        guard let sl = s.actors.first(where: { $0 is Slush }) as? Slush else { expect(false); return }
        s.pom = Pom(at: Vec2(x: 5 * T, y: T)); sessRun(s, sec(1), held(), prev: &p)
        expect(!sl.active, "waits for Pom")
        s.pom = Pom(at: Vec2(x: 14 * T, y: T)); let ev = sessRun(s, sec(3), held(), prev: &p)
        expect(ev.contains(.pom(.died)), "catches a dawdler")
        s.pom = Pom(at: Vec2(x: 5 * T, y: T)); s.lastCheckpoint = Vec2(x: 5 * T, y: T); sessRun(s, sec(1.5), held(), prev: &p)
        expect(!sl.active, "drains away after a respawn")
    }
    // ── Penguins ──
    test("testPenguinSlidesAndIsBeatable") {
        let s = level(#"{"type":"penguin","at":[20,1]}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 6 * T, y: T)); s.pom.invuln = 99
        guard let e = s.actors.first(where: { $0.kind == "penguin" }) else { expect(false); return }
        sessRun(s, sec(1), held(), prev: &p)
        expect(e.box.center.x < 17 * T, "slides toward Pom (\(e.box.center.x / T))")
        s.pom = Pom(at: Vec2(x: e.box.center.x, y: e.box.maxY + 40)); s.pom.body.vel.y = -300
        sessRun(s, 20, held(), prev: &p); expect(!e.alive, "stompable")
    }
    test("testPathfinderUsesPlatformsCannonsAndBells") {
        func def(_ actors: String, gateRows: [String]? = nil) -> LevelDefinition {
            makeDef(gateRows ?? chasm, #"{"id":"x","name":"X","theme":"village","music":"village","start":[3,5],"goal":[55,5],"actors":[\#(actors)]}"#)
        }
        expect(!Pathfinder.check(def(""), maxNodes: 60_000).complete, "a 40-tile chasm alone is impassable")
        expect(Pathfinder.check(def(#"{"type":"gondola","at":[11,5],"props":{"w":4,"dx":33,"period":12}}"#)).complete, "gondola")
        expect(Pathfinder.check(def(#"{"type":"rideStar","at":[10,5],"props":{"w":3,"dx":36,"speed":8}}"#)).complete, "star")
        expect(Pathfinder.check(def(#"{"type":"popper","at":[8,5],"props":{"angle":20,"time":2.4}}"#)).complete, "cannon")
        let flat = [String](repeating: String(repeating: ".", count: 60), count: 20) + [String](repeating: String(repeating: "#", count: 60), count: 5)
        let g = #"{"type":"gate","at":[30,5],"props":{"id":1,"h":16}}"#
        expect(!Pathfinder.check(def(g, gateRows: flat), maxNodes: 60_000).complete, "a gate with no bell never opens")
        let r = Pathfinder.check(def(g + #",{"type":"bell","at":[12,5],"props":{"id":1}}"#, gateRows: flat))
        expect(r.complete && r.legs.count == 2, "ring the bell, then walk through")
        let low = Pathfinder.check(def(g.replacingOccurrences(of: "16", with: "2") + #",{"type":"bell","at":[12,5],"props":{"id":1}}"#, gateRows: flat))
        expect(low.openGates == [30] && !low.complete, "a gate he can hop over makes its bell pointless")
    }

    // ── Updater ──
    test("testUpdatedCardShowsOnceAndOnlyAfterAnAutoUpdate") {
        expect(WhatsNew.shouldGreet(staged: "1.1.4", current: "1.1.4", greeted: ""), "first start after an auto-update")
        expect(WhatsNew.shouldGreet(staged: "1.1.5", current: "1.1.5", greeted: "1.1.4"), "every later update too")
        expect(!WhatsNew.shouldGreet(staged: "1.1.4", current: "1.1.4", greeted: "1.1.4"), "only once")
        expect(!WhatsNew.shouldGreet(staged: nil, current: "1.1.4", greeted: ""), "installed by hand")
        expect(!WhatsNew.shouldGreet(staged: "1.1.5", current: "1.1.4", greeted: ""), "downloaded but not installed yet")
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"version":1,"levels":{},"seenIntro":true}"#.utf8))
        expect(old.greetedVersion == "", "saves from before this still load")
    }
    test("testWhatsNewIsWrittenForThisRelease") {
        let plist = NSDictionary(contentsOfFile: "Resources/Info.plist")!
        expect(plist["CFBundleShortVersionString"] as? String == WhatsNew.version, "update WhatsNew.swift for this release")
        expect((1...3).contains(WhatsNew.lines.count), "the card fits three lines")
    }
    test("testVersionsCompareNumerically") {
        expect(Version("1.1.2")! > Version("1.1.1")!); expect(Version("1.10")! > Version("1.9.9")!)
        expect(Version("v1.2")! == Version("1.2.0")!); expect(Version("1.x") == nil); expect(Version("") == nil)
    }
    func feed(tag: String = "v1.2.0", url: String = "https://github.com/mm-mckenzie/poms-jingle-peak/releases/download/v1.2.0/P.dmg",
              digest: String = "\"sha256:\(String(repeating: "ab", count: 32))\"", extra: String = "") -> Data {
        Data(#"{"tag_name":"\#(tag)","name":"Pom's Jingle Peak 1.2"\#(extra),"assets":[{"name":"notes.txt","browser_download_url":"https://github.com/x","size":1},{"name":"P.dmg","size":1500000,"digest":\#(digest),"browser_download_url":"\#(url)"}]}"#.utf8)
    }
    test("testUpdateFeedFindsNewerRelease") {
        let u = UpdateFeed.parse(feed(), current: "1.1.2")
        expect(u?.version == "1.2.0" && u?.sha256 == String(repeating: "ab", count: 32) && u?.size == 1_500_000, "\(String(describing: u))")
        expect(UpdateFeed.parse(feed(), current: "1.2.0") == nil, "same version")
        expect(UpdateFeed.parse(feed(), current: "1.3") == nil, "never goes backwards")
    }
    test("testUpdateFeedRejectsAnythingSuspicious") {
        expect(UpdateFeed.parse(feed(url: "https://github.com/someone-else/game/releases/download/v1.2.0/P.dmg"), current: "1.0") == nil, "other repository")
        expect(UpdateFeed.parse(feed(url: "http://github.com/mm-mckenzie/poms-jingle-peak/releases/download/v1.2.0/P.dmg"), current: "1.0") == nil, "not https")
        expect(UpdateFeed.parse(feed(url: "https://github.com.evil.example/mm-mckenzie/poms-jingle-peak/releases/download/P.dmg"), current: "1.0") == nil, "look-alike host")
        expect(UpdateFeed.parse(feed(digest: "null"), current: "1.0") == nil, "no checksum")
        expect(UpdateFeed.parse(feed(digest: "\"sha256:zz\""), current: "1.0") == nil, "bad checksum")
        expect(UpdateFeed.parse(feed(extra: #","draft":true"#), current: "1.0") == nil, "draft")
        expect(UpdateFeed.parse(feed(extra: #","prerelease":true"#), current: "1.0") == nil, "pre-release")
        expect(UpdateFeed.parse(Data("<html>".utf8), current: "1.0") == nil, "not JSON")
    }
    test("testUpdateLocation") {
        expect(UpdateFeed.canReplace(appPath: "/Applications/Pom's Jingle Peak.app"))
        expect(!UpdateFeed.canReplace(appPath: "/Volumes/Pom's Jingle Peak/Pom's Jingle Peak.app"), "running from the disk image")
        expect(!UpdateFeed.canReplace(appPath: "/private/var/folders/x/AppTranslocation/y/d/Pom's Jingle Peak.app"), "translocated")
    }
    test("testInstallScriptSwapsTheAppAndRestoresOnFailure") {
        let fm = FileManager.default, dir = fm.temporaryDirectory.appendingPathComponent("poms-upd-\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true); defer { try? fm.removeItem(at: dir) }
        func app(_ n: String, _ text: String) throws -> String {
            let d = dir.appendingPathComponent(n); try fm.createDirectory(at: d, withIntermediateDirectories: true)
            try text.write(to: d.appendingPathComponent("v"), atomically: true, encoding: .utf8); return d.path
        }
        func sh(_ script: String, _ args: [String]) throws { let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", script, "sh"] + args; try p.run(); p.waitUntilExit() }
        let old = try app("Pom's Game.app", "old"), new = try app("stage/Pom's Game.app", "new")
        func read() -> String { (try? String(contentsOfFile: old + "/v", encoding: .utf8)) ?? "missing" }
        try sh(UpdateFeed.installScript, ["999999", dir.path + "/nothing.app", old, "0"])
        expect(read() == "old", "a missing update leaves the game alone (\(read()))")
        try sh(UpdateFeed.installScript, ["999999", new, old, "0"])
        expect(read() == "new", "swapped (\(read()))")
        let left = try fm.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix(".") }
        expect(left.isEmpty, "nothing left behind: \(left)")
    }
    test("testAutoUpdateSettingDefaultsOn") {
        let s = try JSONDecoder().decode(SaveData.self, from: Data(#"{"settings":{"music":0.5}}"#.utf8))
        expect(s.settings.autoUpdate)
    }

    // ── Level testing (the hidden panel) ──
    test("testInvinciblePomIsNeverHurtButStillFallsOutOfTheWorld") {
        let s = level("", rows: chasm); var p = InputState()
        s.invincible = true
        expect(!s.pom.hurt(), "shrugs off hits"); s.pom.kill()
        expect(s.pom.isAlive && s.pom.hearts == Tuning.maxHearts, "and crushers")
        s.pom = Pom(at: Vec2(x: 30 * T, y: 3 * T)); s.invincible = true
        let ev = sessRun(s, sec(4), held(), prev: &p)
        expect(ev.contains(.respawned), "a pit still sends him back")
        expect(!s.pom.hurt(), "still invincible after a respawn")
    }
    test("testStartingAtACheckpointRingsTheBellsBehindIt") {
        let s = level(#"{"type":"bell","at":[5,4],"props":{"id":1}},{"type":"gate","at":[30,1],"props":{"id":1,"h":4}},{"type":"bell","at":[35,4],"props":{"id":2}},{"type":"gate","at":[40,1],"props":{"id":2,"h":4}}"#, extra: #","checkpoints":[[8,1],[20,1]]"#)
        var p = InputState(); s.begin(atCheckpoint: 1); sessRun(s, 5, held(), prev: &p)
        expectClose(s.pom.body.box.center.x, 20.5 * T, tol: 1); expectClose(s.lastCheckpoint.x, 20.5 * T, tol: 1)
        let gates = s.actors.compactMap { $0 as? Gate }
        expect(gates[0].open, "its bell is behind him"); expect(!gates[1].open, "this bell is still ahead")
        s.begin(atCheckpoint: 99)   // no such checkpoint: stay put
        expectClose(s.lastCheckpoint.x, 20.5 * T, tol: 1)
    }
    test("testUpdatesInstallOnQuitOnlyWhenWanted") {
        expect(UpdateFeed.installsOnQuit(autoUpdate: true, ready: true))
        expect(!UpdateFeed.installsOnQuit(autoUpdate: false, ready: true), "switched off after the download")
        expect(!UpdateFeed.installsOnQuit(autoUpdate: true, ready: false))
    }
    test("testGiveUpReturnsToTheCheckpointEvenWhenInvincible") {
        let s = level("", extra: #","checkpoints":[[8,1]]"#); var p = InputState()
        s.begin(atCheckpoint: 0); s.invincible = true; s.pom.body.box.x += 900
        s.giveUp(); sessRun(s, sec(1.2), held(), prev: &p)
        expect(s.pom.isAlive); expectClose(s.pom.body.box.center.x, 8.5 * T, tol: 1)
    }
    test("testPowerUpsCannotBeJumpedOver") {
        let g = ActorRegistry.make(kind: "powerupGift", at: [10, 1], props: nil)!
        expect(g.box.h > 6 * T, "taller than any jump"); expectClose(g.box.minY, T, tol: 0.01)
    }
}
