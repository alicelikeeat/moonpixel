import XCTest
@testable import MoonPixelCore

final class GachaTests: XCTestCase {
    func world() -> Society {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 2, per: 10)
        return s
    }

    func testCatalogue() {
        XCTAssertEqual(Set(Legends.all.map { $0.key }).count, Legends.all.count, "keys are unique")
        for r in LegendRarity.allCases { XCTAssertFalse(Legends.of(r).isEmpty, "\(r.label) has legends") }
        XCTAssertTrue(LegendRarity.primeGod > .god && LegendRarity.god > .ur && LegendRarity.ur > .lr && LegendRarity.lr > .sp)
        for l in Legends.all { XCTAssertLessThan(l.born, l.died, l.key); XCTAssertFalse(l.blurbZh.isEmpty) }
    }

    func testSummonCostsAndArrives() {
        let s = world()
        let before = s.agents.count
        XCTAssertEqual(s.gacha.crystals, GachaState.startCrystals)
        let got = s.gachaSummon(10, near: Vec2(0, 0))
        XCTAssertEqual(got?.count, 10)
        XCTAssertEqual(s.gacha.crystals, GachaState.startCrystals - 10 * GachaState.cost)
        XCTAssertTrue(got!.contains { $0.rarity >= .ur }, "ten summons hold a UR or better")
        XCTAssertGreaterThan(s.agents.count, before, "legends join the world")
        let legends = s.agents.values.filter { $0.legend != nil }
        XCTAssertEqual(legends.count, s.gacha.cards.count, "one resident a legend")
        XCTAssertNil(s.gachaSummon(10, near: Vec2(0, 0)), "not enough crystals left")
    }

    func testSameWorldSameSummons() {
        let a = world(), b = world()
        XCTAssertEqual(a.gachaSummon(10, near: .zero)?.map { $0.key }, b.gachaSummon(10, near: .zero)?.map { $0.key })
    }

    func testGuarantees() {
        let s = world()
        var g = s.realm.gacha
        g.crystals = 1_000_000
        s.realm.gacha = g
        var sinceGod = 0, maxSinceGod = 0, sinceUR = 0, maxSinceUR = 0
        var counts: [LegendRarity: Int] = [:]
        for _ in 0..<100 {
            for p in s.gachaSummon(10, near: .zero)! {
                counts[p.rarity, default: 0] += 1
                sinceGod = p.rarity >= .god ? 0 : sinceGod + 1
                sinceUR = p.rarity >= .ur ? 0 : sinceUR + 1
                maxSinceGod = max(maxSinceGod, sinceGod); maxSinceUR = max(maxSinceUR, sinceUR)
            }
        }
        XCTAssertLessThan(maxSinceGod, 90, "a God or better within 90")
        XCTAssertLessThan(maxSinceUR, 10, "a UR or better within 10")
        XCTAssertGreaterThan(counts[.sp] ?? 0, counts[.lr] ?? 0)
        XCTAssertGreaterThan(counts[.primeGod] ?? 0, 0, "1000 summons hold a PrimeGod")
        print("GACHA 1000 summons: \(LegendRarity.allCases.map { "\($0.label) \(counts[$0] ?? 0)" }.joined(separator: ", "))")
    }

    func testBoostAndTrade() {
        let s = world()
        var g = s.realm.gacha
        g.crystals = 1_000_000
        s.realm.gacha = g
        _ = s.gachaSummon(10, near: .zero)
        for _ in 0..<5 { _ = s.gachaSummon(10, near: .zero) }
        let nations = Set(s.agents.values.compactMap { $0.legend != nil ? $0.nation : nil })
        let any = nations.contains { n in LegendRole.allCases.contains { s.legendBoost(n, $0) > 1 } }
        XCTAssertTrue(any, "legends strengthen the nation they live in")
        for n in nations { for r in LegendRole.allCases { XCTAssertLessThanOrEqual(s.legendBoost(n, r), 2) } }
        s.realm.player.goods = ["moon_ore": 3]
        XCTAssertEqual(s.gachaTrade("moon_ore", count: 2), 80)
        XCTAssertEqual(s.gachaTrade("moon_ore", count: 2), 0, "only one left")
    }

    func testSavesAndLoads() throws {
        let s = world()
        _ = s.gachaSummon(10, near: .zero)
        let d = try JSONEncoder().encode(s.realm)
        let r = try JSONDecoder().decode(Realm.self, from: d)
        XCTAssertEqual(r.gacha, s.realm.gacha)
        let a = s.agents.values.first { $0.legend != nil }!
        let a2 = try JSONDecoder().decode(Agent.self, from: try JSONEncoder().encode(a))
        XCTAssertEqual(a2.legend, a.legend)
    }
}

final class LevelTests: XCTestCase {
    func testLevelsAndMining() {
        XCTAssertEqual(Society.level(xp: 0), 1)
        XCTAssertEqual(Society.level(xp: Society.xpFor(level: 30)), 30)
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 2, per: 10)
        for _ in 0..<1200 { s.tick(0.5) }
        let xp = s.agents.values.reduce(0.0) { $0 + ($1.xp ?? 0) }
        XCTAssertGreaterThan(xp, 0, "work gives experience")
        let a = s.agents.values.first!
        a.xp = Society.xpFor(level: 26)
        XCTAssertEqual(s.mineSpeed(a), 2, accuracy: 0.01)
    }

    func testLegendsTeach() {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 2, per: 10)
        var g = s.realm.gacha; g.crystals = 100_000; s.realm.gacha = g
        _ = s.gachaSummon(10, near: .zero)
        let legend = s.agents.values.first { $0.legend != nil }!
        XCTAssertGreaterThanOrEqual(s.level(of: legend), 10, "legends start high")
        if let n = legend.nation { XCTAssertGreaterThan(s.mentorship(n), 0, "and teach their nation") }
    }
}

final class PrimeGodRealmTests: XCTestCase {
    func testPrimeGodsFoundRealmsThatNeverFightEachOther() {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 3, per: 12)
        var founded: [Int] = []
        for _ in 0..<2 {
            var g = s.realm.gacha
            g.crystals = 100_000; g.sincePrime = 299
            s.realm.gacha = g
            let got = s.gachaSummon(1, near: .zero)!
            XCTAssertEqual(got[0].rarity, .primeGod)
            if let n = s.realm.nations.last, n.founder == got[0].key { founded.append(n.id) }
        }
        XCTAssertEqual(founded.count, 2, "each PrimeGod founds a realm")
        for id in founded { XCTAssertFalse(s.towns(of: id).isEmpty, "with a city") }
        s.declare(founded[0], on: founded[1])
        XCTAssertEqual(s.realm.relations[s.realm.ri(founded[0], founded[1])!].state, 0, "and they never go to war")
        let before = s.towns(of: founded[0]).first!.members.count
        for _ in 0..<(MP.daySeconds > 0 ? Int(MP.daySeconds) : 600) { s.tick(1) }
        XCTAssertGreaterThan(s.towns(of: founded[0]).first!.members.count, before, "they draw people in")
    }
}

final class NationSummonTests: XCTestCase {
    func testNationsSummonAndLegendsRule() {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 3, per: 12)
        var g = s.realm.gacha
        let n = s.realm.nations.first!.id
        g.treasury = [n: 1600]
        s.realm.gacha = g
        s.nationsSummonDaily()
        XCTAssertEqual(s.realm.gacha.history.filter { $0.by == n }.count, 10, "a nation with 1600 crystals summons ten")
        XCTAssertLessThan(s.realm.gacha.treasury?[n] ?? 0, 1600)
        XCTAssertEqual(s.gacha.crystals, GachaState.startCrystals, "the onlooker's crystals are untouched")
        s.legendsCrownHourly()
        let ruler = s.agents[s.realm.nation(n)!.leader]
        if s.agents.values.contains(where: { $0.legend != nil && $0.nation == n && $0.alive }) {
            XCTAssertNotNil(ruler?.legend, "a legend living in the nation takes the throne")
        }
    }
}

final class StorelessSaveTests: XCTestCase {
    func testChangedChunksRoundTrip() throws {
        let w = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        let s = Society(world: w, seed: 7)
        s.bootstrap(origin: TilePos(0, 0), villages: 2, per: 10)
        for _ in 0..<200 { s.tick(0.5) }
        let chunks = w.changedChunks()
        XCTAssertFalse(chunks.isEmpty, "towns change the ground")
        let ws = try JSONEncoder().encode(w.snapshot()), ss = try JSONEncoder().encode(s.snapshot())
        let w2 = OpenWorld(seed: 7, budget: MemoryBudget(overrideMB: 256))
        w2.restore(try JSONDecoder().decode(OpenWorld.Snapshot.self, from: ws))
        XCTAssertEqual(w2.adoptChunks(chunks), chunks.count)
        let s2 = Society(world: w2, seed: 7)
        s2.restore(try JSONDecoder().decode(Society.Snapshot.self, from: ss))
        XCTAssertEqual(s2.agents.count, s.agents.count)
        XCTAssertEqual(w2.time, w.time, accuracy: 1e-9)
        let t = s.settlements.values.first!.center
        XCTAssertEqual(w2.tile(0, t.x, t.y), w.tile(0, t.x, t.y))
        for _ in 0..<20 { s2.tick(0.5) }
    }
}
