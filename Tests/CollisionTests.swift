// Map helper: rows given top-to-bottom like the level files.
func mapOf(_ rows: [String]) -> TileMap { try! TileMap(ascii: rows.joined(separator: "\n")) }

func runCollisionTests() {
    test("testLandsOnFloor") {
        var map = mapOf(["....", "....", "####"])
        var b = Body(box: AABB(x: 70, y: 100, w: 44, h: 96), vel: Vec2(x: 0, y: -500))
        var landed = false
        for _ in 0..<60 { if Collision.move(&b, dt: 1.0 / 120, map: &map).landed { landed = true } }
        expect(landed); expect(b.onGround); expectClose(b.box.minY, 64)
    }
    test("testOneWayFromBelow") {
        var map = mapOf(["....", "....", "====", "....", "####"])
        var b = Body(box: AABB(x: 70, y: 64, w: 44, h: 50), vel: Vec2(x: 0, y: 1200))
        for _ in 0..<12 { _ = Collision.move(&b, dt: 1.0 / 120, map: &map) }
        expect(b.box.minY > 128, "passed up through one-way, y=\(b.box.minY)")
    }
    test("testOneWayLandsFromAbove") {
        var map = mapOf(["....", "....", "....", "====", "....", "####"])
        var b = Body(box: AABB(x: 70, y: 260, w: 44, h: 50), vel: Vec2(x: 0, y: -600))
        for _ in 0..<30 { _ = Collision.move(&b, dt: 1.0 / 120, map: &map) }
        expectClose(b.box.minY, 192); expect(b.onGround && b.groundTile == .oneWay)
    }
    test("testOneWayDropThrough") {
        var map = mapOf(["....", "....", "====", "....", "####"])
        var b = Body(box: AABB(x: 70, y: 128, w: 44, h: 50), vel: Vec2(x: 0, y: -300))
        for _ in 0..<30 { _ = Collision.move(&b, dt: 1.0 / 120, map: &map, dropThrough: true) }
        expectClose(b.box.minY, 64)
    }
    test("testWallStops") {
        var map = mapOf(["..#.", "..#.", "####"])
        var b = Body(box: AABB(x: 10, y: 64, w: 44, h: 96), vel: Vec2(x: 500, y: 0))
        var hit = false
        for _ in 0..<60 { if Collision.move(&b, dt: 1.0 / 120, map: &map).hitWall { hit = true } }
        expect(hit); expectClose(b.box.maxX, 128)
    }
    test("testHugeDtNoTunnel") {
        var map = mapOf(["....", "....", "....", "....", "####", "...."])
        var b = Body(box: AABB(x: 70, y: 200, w: 44, h: 96), vel: Vec2(x: 0, y: -1500))
        _ = Collision.move(&b, dt: 0.25, map: &map)
        expectClose(b.box.minY, 128)
    }
    test("testSledSpeedNoTunnel") {
        var map = mapOf(["....#.....", "....#.....", "##########"])
        var b = Body(box: AABB(x: 10, y: 64, w: 44, h: 96), vel: Vec2(x: 3600, y: 0))
        let r = Collision.move(&b, dt: 0.25, map: &map)
        expect(r.hitWall); expectClose(b.box.maxX, 256)
    }
    test("testSmashBreakable") {
        var map = mapOf(["..B.", "..B.", "####"])
        var b = Body(box: AABB(x: 60, y: 64, w: 44, h: 50), vel: Vec2(x: 600, y: 0))
        var smashed: [(Int, Int)] = []
        for _ in 0..<20 { smashed += Collision.move(&b, dt: 1.0 / 120, map: &map, smash: true).smashed }
        expect(smashed.count == 1, "smashed \(smashed.count)"); expect(map.tile(2, 1) == .empty)
        expect(map.tile(2, 2) == .breakable, "only the touched block breaks")
    }
    test("testIceGroundTile") {
        var map = mapOf(["....", "IIII"])
        var b = Body(box: AABB(x: 70, y: 64, w: 44, h: 96), vel: Vec2(x: 0, y: -10))
        _ = Collision.move(&b, dt: 1.0 / 120, map: &map)
        expect(b.groundTile == .ice && b.onGround)
    }
    test("testSpikesTouched") {
        var map = mapOf(["....", "^^^^", "####"])
        var b = Body(box: AABB(x: 70, y: 100, w: 44, h: 96), vel: Vec2(x: 0, y: -400))
        var t = false
        for _ in 0..<30 { if Collision.move(&b, dt: 1.0 / 120, map: &map).touchedSpikes { t = true } }
        expect(t)
    }
}
