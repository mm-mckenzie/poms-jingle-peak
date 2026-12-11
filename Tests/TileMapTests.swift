func runTileMapTests() {
    test("asciiBottomRowIsZero") {
        let m = try TileMap(ascii: "..\n#=")
        expect(m.tile(0, 0) == .solid); expect(m.tile(1, 0) == .oneWay); expect(m.tile(0, 1) == .empty)
        expect(m.width == 2 && m.height == 2)
    }
    test("outOfBounds") {
        let m = try TileMap(ascii: "#")
        expect(m.tile(-1, 0) == .solid); expect(m.tile(1, 0) == .solid)
        expect(m.tile(0, -1) == .empty); expect(m.tile(0, 5) == .empty)
    }
    test("unknownCharThrows") {
        do { _ = try TileMap(ascii: "x"); expect(false, "should throw") } catch {}
    }
    test("shortLinesPadded") {
        let m = try TileMap(ascii: "###\n#")
        expect(m.width == 3); expect(m.tile(2, 0) == .empty)
    }
    test("setAndCellRect") {
        var m = try TileMap(ascii: "B")
        m.set(0, 0, .empty); expect(m.tile(0, 0) == .empty)
        expect(m.cellRect(2, 1) == AABB(x: 128, y: 64, w: 64, h: 64))
        expect(Tile.ice.isSolid && Tile.ice.isSlippery && !Tile.oneWay.isSolid && !Tile.spikes.isSolid)
    }
}
