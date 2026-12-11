func runMathTests() {
    test("aabbIntersects") {
        let a = AABB(x: 0, y: 0, w: 10, h: 10)
        expect(a.intersects(AABB(x: 5, y: 5, w: 10, h: 10)))
        expect(!a.intersects(AABB(x: 10, y: 0, w: 5, h: 5)), "touching edge is not intersecting")
    }
    test("vecOps") {
        expect(Vec2(x: 1, y: 2) + Vec2(x: 3, y: 4) == Vec2(x: 4, y: 6))
        expect(Vec2(x: 1, y: 2) * 2 == Vec2(x: 2, y: 4))
    }
    test("aabbOffsetAndEdges") {
        let a = AABB(x: 1, y: 2, w: 3, h: 4).offsetBy(Vec2(x: 1, y: 1))
        expect(a.minX == 2 && a.maxX == 5 && a.minY == 3 && a.maxY == 7)
    }
}
