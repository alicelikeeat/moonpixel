import XCTest
@testable import MoonPixelCore

final class MazePeakTests: XCTestCase {
    /// A maze as old worlds saved it: ruin walls in a grid, a ruin floor.
    func oldMaze(_ w: OpenWorld, _ cx: Int, _ cy: Int) -> Data {
        let c = w.gen.generate(cx, cy)
        let ct = Content.shared
        for y in 0..<32 { for x in 0..<32 {
            let i = y * 32 + x
            c.layers[0][i] = ct.tid("ruin_floor")
            c.layers[2][i] = (x % 2 == 0 || y % 4 == 0) && !(x == 15 && y > 20) ? ct.tid("ruin_wall") : 0
        } }
        c.layers[2][16 * 32 + 16] = ct.tid("chest")
        c.modified = true
        return c.encoded()
    }

    func testMazeBecomesMountainWithPath() {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        // a chunk of ordinary lowland
        var cx = 0, cy = 0
        search: for y in 3..<40 { for x in 3..<40 {
            let e = w.gen.naturalElevation(x * 32 + 16, y * 32 + 16)
            if e > Biome.sea + 0.06 && e < Biome.mountainLevel - 0.15 && w.gen.volcano(near: x * 32 + 16, y * 32 + 16, radius: 60) == nil { cx = x; cy = y; break search }
        } }
        XCTAssertNotEqual(cx, 0)
        let base = Terrain3D.groundY(world: w, at: Vec2(Double(cx * 32 + 16) * 16, Double(cy * 32 + 16) * 16))
        XCTAssertEqual(w.adoptChunks([oldMaze(w, cx, cy)]), 1)
        let ct = Content.shared
        let c = w.chunk(cx, cy)
        XCTAssertFalse(c.layers[2].contains(ct.tid("ruin_wall")), "the maze walls are gone")
        XCTAssertEqual(c.layers[2][16 * 32 + 16], ct.tid("statue"), "a statue at the summit")
        let pathTiles = c.layers[1].filter { $0 == ct.tid("path") }.count
        XCTAssertGreaterThan(pathTiles, 80, "a path winds up")
        let top = Terrain3D.groundY(world: w, at: Vec2(Double(cx * 32 + 16) * 16, Double(cy * 32 + 16) * 16))
        XCTAssertGreaterThan(top - base, 4, "a mountain stands there (\(base) -> \(top))")
        // the path climbs all the way: from its foot to the summit, every step walkable and no big jumps
        let pts = Generator.peakPath()
        var prevY = Float(-1000)
        for (x, y) in pts {
            let wx = cx * 32 + Int(x.rounded(.down)), wy = cy * 32 + Int(y.rounded(.down))
            XCTAssertFalse(w.blocked(wx, wy), "path tile \(wx),\(wy) walkable")
            let h = Terrain3D.groundY(world: w, at: Vec2(Double(wx) * 16 + 8, Double(wy) * 16 + 8))
            if prevY > -999 { XCTAssertLessThan(abs(h - prevY), 1.3, "a gentle step") }
            prevY = h
        }
        XCTAssertGreaterThan(prevY, base + 4, "the path ends at the top")
        // it is still a mountain after saving and loading
        let saved = w.changedChunks()
        let w2 = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        w2.adoptChunks(saved)
        _ = w2.chunk(cx, cy)
        let top2 = Terrain3D.groundY(world: w2, at: Vec2(Double(cx * 32 + 16) * 16, Double(cy * 32 + 16) * 16))
        XCTAssertEqual(top2, top, accuracy: 0.01)
    }

    func testOrdinaryChunksUntouched() {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let c = w.gen.generate(3, 4); c.modified = true
        let before = c.layers
        w.adoptChunks([c.encoded()])
        XCTAssertEqual(w.chunk(3, 4).layers, before)
        XCTAssertTrue(w.gen.peaks.isEmpty)
    }
}
