import Foundation

// Residents' levels (no upper limit): experience from every piece of work (chopping, mining, building, farming, foraging),
// faster where legends live (they teach), and a little every hour from the legends of their nation even
// when idle. A higher level mines faster and finds more ore; part of the moon ore and gold ore mined goes
// to the traveller's pack, to trade for moon crystals (Gacha.swift).

extension Society {
    static let workActs: Set<String> = ["chop", "mine", "build", "forage", "reap", "sow", "plant"]
    /// The level for an amount of experience: 1 at none, 10 at about 1000, 30 at about 10 000, and on without
    /// end (each level asks a little more than the one before).
    public static func level(xp: Double) -> Int { 1 + Int(min(1e15, max(0, xp) / 12).squareRoot()) }
    /// The experience a level begins at.
    public static func xpFor(level: Int) -> Double { let l = Double(max(1, level) - 1); return l * l * 12 }
    /// Where a summoned legend starts: by rarity, five more for each duplicate.
    public static func legendStartLevel(_ r: LegendRarity, copies: Int) -> Int {
        [10, 20, 30, 45, 60][r.rawValue] + 5 * max(0, copies - 1)
    }

    public func level(of a: Agent) -> Int { Society.level(xp: a.xp ?? 0) }

    /// How much the legends living in a nation teach: 0 with none; each counts by rarity (SP 1 ... PrimeGod 5),
    /// a tenth each, at most 3 (work then gives up to four times the experience).
    public func mentorship(_ nation: Int?) -> Double {
        guard let n = nation, let g = realm.gachaBox, !g.cards.isEmpty else { return 0 }
        var w = 0.0
        for key in g.cards.keys.sorted() {
            guard let card = g.cards[key], let l = Legends.byKey[key], let id = card.agent, let a = agents[id], a.alive, a.nation == n else { continue }
            w += [1.0, 1.5, 2, 3, 5][l.rarity.rawValue]
        }
        return min(3, w * 0.1)
    }

    func gainXP(_ a: Agent, _ amount: Double) {
        a.xp = (a.xp ?? 0) + amount * (1 + mentorship(a.nation))
    }

    /// Every hour each resident of a nation with legends learns a little from them, working or not.
    func legendsTeachHourly() {
        for n in realm.nations {
            let m = mentorship(n.id)
            guard m > 0 else { continue }
            for s in towns(of: n.id) { for id in s.members { if let a = agents[id], a.alive, a.legend == nil { a.xp = (a.xp ?? 0) + m * 2 } } }
        }
    }

    /// Mining speed: 1 at level 1, twice as fast at level 26, five times at 101, and on (a rock still takes
    /// at least a fifth of a second).
    public func mineSpeed(_ a: Agent) -> Double { min(30, 1 + 0.04 * Double(level(of: a) - 1)) }

    /// Ore turned up with the stone: iron often, gold and moon ore rarely, more often the higher the level.
    /// It goes to the town's store; a quarter of the gold and moon ore goes to the traveller's pack.
    func mineOre(_ a: Agent, _ s: Settlement) {
        let k = 1 + Double(level(of: a)) / 50
        for (ore, chance) in [("iron_ore", 0.25), ("gold_ore", 0.06), ("moon_ore", 0.03)] where rng.unit() < chance * k {
            let n = 1.0 + (rng.unit() < 0.3 * k ? 1 : 0)
            s.addGood(ore, n)
            treasuryGain(s.nation, ore: ore, count: n * 0.75)
            if ore != "iron_ore" {
                var goods = realm.player.goods ?? [:]
                goods[ore, default: 0] += n * 0.25
                realm.player.goods = goods
            }
        }
    }
}
