import XCTest
@testable import MoonPixelCore

final class FamousBattleTests: XCTestCase {
    func world() -> Society {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 2, per: 10)
        return s
    }

    func testCatalogueLegendsExist() {
        XCTAssertGreaterThanOrEqual(Society.famousBattles.count, 15)
        XCTAssertEqual(Set(Society.famousBattles.map { $0.key }).count, Society.famousBattles.count)
        for b in Society.famousBattles {
            XCTAssertEqual(b.sides.count, 2, b.key)
            XCTAssertTrue(b.historic == 0 || b.historic == 1, b.key)
            for side in b.sides { for g in side.generals { XCTAssertNotNil(Legends.byKey[g], "\(b.key): \(g)") } }
        }
    }

    func testBattleIsFoughtToAnEnd() {
        let s = world()
        let pop = s.agents.count
        XCTAssertTrue(s.startBattle(Society.famousBattle("gaixia")!, near: Vec2(0, 0)))
        let n = s.realm.battle!.fighters.count
        XCTAssertGreaterThan(n, 100)
        XCTAssertEqual(s.agents.count, pop, "the armies are not residents")
        for _ in 0..<3000 { s.tick(0.1); if s.realm.battle?.over ?? true { break } }
        let run = s.realm.battle!
        XCTAssertTrue(run.over, "ends within its time")
        XCTAssertGreaterThan(run.fallen(0) + run.fallen(1), 10, "people fell")
        XCTAssertEqual(s.realm.battleLog?.count, 1)
        // the field clears a while after
        for _ in 0..<500 { s.tick(0.1) }
        XCTAssertNil(s.realm.battle)
    }

    func testFreeBattleAndSave() throws {
        let s = world()
        let a = BattleSide(zh: "甲", en: "A", color: "#f00", generals: ["napoleon"], infantry: 20, archers: 5, cavalry: 5)
        let b = BattleSide(zh: "乙", en: "B", color: "#00f", generals: ["hanxin"], infantry: 20, archers: 5, cavalry: 5)
        XCTAssertTrue(s.startCustomBattle(sides: [a, b], near: .zero))
        for _ in 0..<50 { s.tick(0.1) }
        let data = try JSONEncoder().encode(s.realm.battle!)
        let back = try JSONDecoder().decode(BattleRun.self, from: data)
        XCTAssertEqual(back.fighters.count, s.realm.battle!.fighters.count)
        XCTAssertTrue(back.custom)
    }
}
