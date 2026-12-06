import Foundation

// Summoning legends (Legends.swift) with moon crystals, a currency earned only in play: a little every day,
// and by trading in moon ore or gold ore the traveller carries. No real money is involved anywhere.
//
// Rates per summon: PrimeGod 0.3%, God 1.2%, UR 6%, LR 20%, SP the rest. Guarantees: every 10th summon without
// a UR or better gives one; from the 74th summon without a God or better the chance climbs 6 points a summon
// and the 90th gives one for certain (a fifth of those are PrimeGod); the 300th without a PrimeGod gives one.
// The dice are the world's own (seed and summon count), so a world summons the same way every time.

public struct LegendCard: Codable, Equatable {
    public var key: String
    /// How many times this legend has been summoned (the first, then duplicates).
    public var copies = 1
    /// When first summoned (world time).
    public var first = 0.0
    /// The resident they became (an agent id), while alive.
    public var agent: Int?
    /// The nation that first summoned them (nil: the onlooker).
    public var by: Int?
}

public struct GachaPull: Codable, Equatable {
    public var key: String
    public var rarity: LegendRarity
    /// The first time this legend was summoned in this world.
    public var new: Bool
    /// Which guarantee brought it, if any: "ur10", "god90", "prime300".
    public var pity: String?
    public var at = 0.0
    /// The nation that summoned it (nil: the onlooker, through the summon panel).
    public var by: Int?
}

/// A summoner's count and guarantees (the onlooker's live in GachaState itself; each nation has its own).
public struct SummonPity: Codable, Equatable {
    public var pulls = 0, sinceUR = 0, sinceGod = 0, sincePrime = 0
}

public struct GachaState: Codable, Equatable {
    public static let cost = 160
    public static let startCrystals = 1600
    public static let perDay = 80
    public static let oreRates: [String: Int] = ["moon_ore": 40, "gold_ore": 25]
    public static let rates: [LegendRarity: Double] = [.primeGod: 0.003, .god: 0.012, .ur: 0.06, .lr: 0.20]

    public var crystals = GachaState.startCrystals
    public var pulls = 0
    public var sinceUR = 0, sinceGod = 0, sincePrime = 0
    public var cards: [String: LegendCard] = [:]
    /// The latest summons, newest last (at most 120).
    public var history: [GachaPull] = []
    /// The last game day crystals were paid for.
    public var paidDay: Int?
    /// Each nation's own crystals (from the gold and moon ore its people mine, and a little a day) and its own
    /// guarantees: nations summon legends by themselves (nationsSummonDaily).
    public var treasury: [Int: Int]?
    public var nationPity: [Int: SummonPity]?

    public init() {}
}

extension Realm {
    public var gacha: GachaState {
        get { gachaBox ?? GachaState() }
        set { gachaBox = newValue }
    }
}

extension Society {
    public var gacha: GachaState { realm.gacha }

    /// Moon crystals for each game day (paid at the turn of the day; the first day counts from the summons'
    /// first use).
    func gachaDaily() {
        let day = Int(world.time / MP.daySeconds)
        var g = realm.gacha
        if let last = g.paidDay, day > last { g.crystals += (day - last) * GachaState.perDay }
        g.paidDay = day
        realm.gacha = g
    }

    /// Trade ore the traveller carries for crystals; returns the crystals gained (0 if there was not enough ore).
    @discardableResult public func gachaTrade(_ ore: String, count: Int) -> Int {
        guard let rate = GachaState.oreRates[ore], count > 0 else { return 0 }
        let have = Int((realm.player.goods?[ore] ?? 0).rounded(.down))
        guard have >= count else { return 0 }
        realm.player.goods![ore]! -= Double(count)
        var g = realm.gacha
        g.crystals += count * rate
        realm.gacha = g
        return count * rate
    }

    /// Summon `n` legends (1 or 10) near `pos`; nil when there are not enough crystals.
    public func gachaSummon(_ n: Int, near pos: Vec2) -> [GachaPull]? {
        var g = realm.gacha
        if g.paidDay == nil { g.paidDay = Int(world.time / MP.daySeconds) }
        guard n > 0, g.crystals >= n * GachaState.cost else { realm.gacha = g; return nil }
        g.crystals -= n * GachaState.cost
        var out: [GachaPull] = []
        var pity = SummonPity(pulls: g.pulls, sinceUR: g.sinceUR, sinceGod: g.sinceGod, sincePrime: g.sincePrime)
        for _ in 0..<n { out.append(summonOne(&g, &pity, by: 0, near: pos)) }
        g.pulls = pity.pulls; g.sinceUR = pity.sinceUR; g.sinceGod = pity.sinceGod; g.sincePrime = pity.sincePrime
        if g.history.count > 120 { g.history.removeFirst(g.history.count - 120) }
        realm.gacha = g
        return out
    }

    /// One summon for `by` (0 the onlooker, otherwise a nation), with that summoner's own guarantees; the
    /// dice are the world's (seed, summoner, their count). The card is the world's: a legend lives once.
    func summonOne(_ g: inout GachaState, _ p: inout SummonPity, by: Int, near pos: Vec2) -> GachaPull {
        var rng = RNG(seed: world.seed &* 31 &+ 90_917 &+ p.pulls &* 7919 &+ by &* 1_000_003)
        p.pulls += 1
        p.sinceUR += 1; p.sinceGod += 1; p.sincePrime += 1
        var rarity = LegendRarity.sp
        var pity: String?
        let roll = rng.unit()
        // the chance of God or better climbs after the 73rd summon without one
        let soft = p.sinceGod >= 74 ? Double(p.sinceGod - 73) * 0.06 : 0
        let pPrime = GachaState.rates[.primeGod]!, pGod = GachaState.rates[.god]! + soft
        if roll < pPrime { rarity = .primeGod }
        else if roll < pPrime + pGod { rarity = .god }
        else if roll < pPrime + pGod + GachaState.rates[.ur]! { rarity = .ur }
        else if roll < pPrime + pGod + GachaState.rates[.ur]! + GachaState.rates[.lr]! { rarity = .lr }
        if p.sincePrime >= 300 { rarity = .primeGod; pity = "prime300" }
        else if rarity < .god && p.sinceGod >= 90 { rarity = rng.unit() < 0.2 ? .primeGod : .god; pity = "god90" }
        else if rarity < .ur && p.sinceUR >= 10 { rarity = .ur; pity = "ur10" }
        if rarity >= .ur { p.sinceUR = 0 }
        if rarity >= .god { p.sinceGod = 0 }
        if rarity == .primeGod { p.sincePrime = 0 }
        let pool = Legends.of(rarity)
        let legend = pool[rng.index(pool.count)]
        let isNew = g.cards[legend.key] == nil
        var card = g.cards[legend.key] ?? LegendCard(key: legend.key, copies: 0, first: world.time)
        card.copies += 1
        if card.by == nil && by != 0 { card.by = by }
        // a legend lives in the world once: summoned again (or after they died) they come back
        if let a = card.agent.flatMap({ agents[$0] }), a.alive {
            // a duplicate: the legend already living here grows five levels
            a.xp = max(a.xp ?? 0, Society.xpFor(level: Society.legendStartLevel(legend.rarity, copies: card.copies)))
        } else if legend.rarity == .primeGod, let a = foundLegendRealm(legend, near: pos, copies: card.copies) {
            card.agent = a.id                         // a PrimeGod founds a city and a realm of their own
        } else { card.agent = arrive(legend, near: pos, copies: card.copies)?.id }
        g.cards[legend.key] = card
        let pull = GachaPull(key: legend.key, rarity: rarity, new: isNew, pity: pity, at: world.time, by: by == 0 ? nil : by)
        g.history.append(pull)
        return pull
    }

    /// The legend as a grown resident of the town nearest `pos` (nil when there is no town yet).
    func arrive(_ l: Legend, near pos: Vec2, copies: Int = 1) -> Agent? {
        let live = settlements.values.filter { !$0.abandoned }
        guard let s = live.min(by: { a, b in
            let da = a.center.center.distance(to: pos), db = b.center.center.distance(to: pos)
            return da != db ? da < db : a.id < b.id
        }) else { return nil }
        let a = newAgent(s, age: 30, female: l.female)
        a.nameZh = l.zh; a.nameEn = l.en; a.clanZh = ""; a.clanEn = ""
        a.look = l.look
        a.legend = l.key
        a.nation = s.nation
        a.xp = Society.xpFor(level: Society.legendStartLevel(l.rarity, copies: copies))
        a.job = l.role == .war ? "soldier" : (l.role == .research ? "builder" : "farmer")
        emit("legend_arrives", [s.nameZh.isEmpty ? s.nameEn : (zh ? s.nameZh : s.nameEn), zh ? l.zh : l.en, l.rarity.label], a.pos, nations: s.nation.map { [$0] } ?? [])
        return a
    }

    /// How much the legends living in a nation strengthen it in one field: 1 with none, at most 2.
    /// Each card gives its rarity's boost, and a quarter of it again for every duplicate (up to six).
    public func legendBoost(_ nation: Int, _ role: LegendRole) -> Double {
        guard let g = realm.gachaBox, !g.cards.isEmpty else { return 1 }
        var add = 0.0
        for key in g.cards.keys.sorted() {
            guard let card = g.cards[key], let l = Legends.byKey[key], l.role == role,
                  let id = card.agent, let a = agents[id], a.alive, a.nation == nation else { continue }
            add += l.rarity.boost * (1 + 0.25 * Double(min(6, card.copies - 1)))
        }
        return 1 + min(1, add + rulerBoost(nation, role))
    }

    /// Every hour, the towns of a nation with prosperity legends gather extra food.
    func legendsHourly() {
        guard let g = realm.gachaBox, !g.cards.isEmpty else { return }
        legendsTeachHourly()
        legendRecruitHourly()
        legendsCrownHourly()
        for n in realm.nations {
            let b = legendBoost(n.id, .prosperity)
            guard b > 1 else { continue }
            for s in towns(of: n.id) { s.food += Double(s.members.count) * 0.05 * (b - 1) * 10 }
        }
    }

    /// The legend a resident is, if any.
    public func legend(of a: Agent) -> Legend? { a.legend.flatMap { Legends.byKey[$0] } }
}

extension Society {
    static let legendText: [String: (String, String)] = [
        "legend_arrives": ("%@ welcomes %@ (%@), summoned from history.", "%@ 迎来了从历史中召唤而来的 %@（%@）。"),
        "legend_realm": ("%@ founded %@ and a realm of their own.", "%@ 建立了%@，自立一国。"),
        "nation_summons": ("%@ summoned %@ legends; the best: %@.", "%@ 召唤了 %@ 位名人，最高为%@。"),
        "legend_crowned": ("%@ now rules %@.", "%@ 成为%@的统治者。"),
        "legend_recruits": ("%@ drew %@ people from %@.", "%@ 招揽了 %@ 人（来自%@）。"),
    ]
}

// MARK: PrimeGod realms

extension Society {
    /// A PrimeGod legend founds a city of their own on open land near `pos`, and a realm with it that no other
    /// PrimeGod's realm will ever make war on. They arrive with a few followers and draw more people in over
    /// time (legendRecruitHourly). Nil when there is no room (they then join the nearest town).
    func foundLegendRealm(_ l: Legend, near pos: Vec2, copies: Int) -> Agent? {
        let site = homeSite(from: pos.tile)
        guard !site.isNone else { return nil }
        let s = foundSettlement(site)
        s.nameZh = l.zh + "之城"; s.nameEn = "City of " + l.en
        s.food = 240; s.wood = 80; s.stone = 30
        var nat = Nation()
        nat.id = (realm.nations.map { $0.id }.max() ?? 0) + 1
        nat.nameZh = l.zh + "之国"; nat.nameEn = "Realm of " + l.en
        let colors = ["#fff3c4", "#ffd6f0", "#c4f0ff", "#d8ffc4", "#ffe0b0", "#e4d0ff", "#c8fff0", "#fff0d0"]
        nat.color = colors[(realm.nations.filter { $0.founder != nil }.count) % colors.count]
        nat.techCount = realm.nations.map { $0.techCount }.max() ?? 0      // they bring what the world knows
        nat.founder = l.key
        realm.nations.append(nat)
        for other in realm.nations where other.id != nat.id { realm.meet(nat.id, other.id, at: world.time) }
        s.nation = nat.id
        guard let a = arrive(l, near: s.center.center, copies: copies) else { return nil }
        a.nation = nat.id
        if let k = realm.ni(nat.id) { realm.nations[k].leader = a.id }
        // a few followers come with them
        for n in 0..<4 {
            let f = newAgent(s, age: rng.range(18, 40), female: n % 2 == 1)
            f.nation = nat.id
        }
        emit("legend_realm", [zh ? l.zh : l.en, s.name(zh: zh)], site.center, nations: [nat.id])
        refreshNations()
        return a
    }

    /// Every six game hours each PrimeGod city draws a household from the most crowded town of another realm
    /// (never from another PrimeGod realm): they walk over and take up its banner. A city grows to 40 people,
    /// 10 more for each duplicate of its founder's card.
    func legendRecruitHourly() {
        guard let g = realm.gachaBox, Int(world.time / (MP.daySeconds / 24)) % 6 == 0 else { return }
        let now = world.time
        for n in realm.nations where n.founder != nil {
            guard let home = towns(of: n.id).first else { continue }
            let cap = 40 + 10 * max(0, (g.cards[n.founder!]?.copies ?? 1) - 1)
            guard home.members.count < cap else { continue }
            let from = settlements.values.filter { s in
                !s.abandoned && s.members.count >= 8 && (s.nation.flatMap { realm.nation($0) }?.founder == nil)
            }.max { $0.members.count != $1.members.count ? $0.members.count < $1.members.count : $0.id > $1.id }
            guard let src = from else { continue }
            let leaders = Set(realm.nations.map { $0.leader })
            guard let head = src.members.compactMap({ agents[$0] }).first(where: { a in
                a.alive && a.legion == nil && a.legend == nil && !a.travelling && !leaders.contains(a.id) && a.age(now) >= 18 && a.age(now) < 50
            }) else { continue }
            var group = [head]
            if let p = agents[head.partner], p.alive, p.sid == src.id, p.legion == nil, !leaders.contains(p.id) { group.append(p) }
            for cid in head.children { if let c = agents[cid], c.alive, c.sid == src.id, c.age(now) < 14 { group.append(c) } }
            for a in group {
                move(a, to: home)
                a.nation = n.id
                a.task = nil; a.path = []
                a.travelling = true
                a.travelTo = world.findFree(near: home.center + TilePos(rng.int(-5, 5), rng.int(2, 6)), maxR: 8).center
            }
            emit("legend_recruits", [home.name(zh: zh), "\(group.count)", src.name(zh: zh)], home.center.center, nations: [n.id])
        }
    }
}

// MARK: nations summon by themselves; legends lead

extension Society {
    /// Gold and moon ore mined in a nation's town is worth crystals to that nation (as the onlooker trades them).
    func treasuryGain(_ nation: Int?, ore: String, count: Double) {
        guard let n = nation, n != 0, let rate = GachaState.oreRates[ore] else { return }
        var g = realm.gacha
        var t = g.treasury ?? [:]
        t[n, default: 0] += Int((count * Double(rate)).rounded())
        g.treasury = t
        realm.gacha = g
    }

    /// Once a day each nation is paid 20 crystals a town, and summons when it can: ten at a time at 1600, or one
    /// when it has saved 160 and three days have passed since it last summoned. Legends come to its capital (or
    /// its largest town).
    func nationsSummonDaily() {
        var g = realm.gacha
        var t = g.treasury ?? [:]
        var pity = g.nationPity ?? [:]
        let day = Int(world.time / MP.daySeconds)
        for n in realm.nations where n.exileSince == nil && (n.status ?? 0) != 2 {
            let towns = self.towns(of: n.id)
            guard let seat = towns.first(where: { $0.id == n.capital }) ?? towns.max(by: { $0.members.count != $1.members.count ? $0.members.count < $1.members.count : $0.id > $1.id }) else { continue }
            t[n.id, default: 0] += 20 * towns.count
            var p = pity[n.id] ?? SummonPity()
            let lastDay = g.history.last(where: { $0.by == n.id }).map { Int($0.at / MP.daySeconds) } ?? -99
            let count = t[n.id]! >= 10 * GachaState.cost ? 10 : (t[n.id]! >= GachaState.cost && day - lastDay >= 3 ? 1 : 0)
            guard count > 0 else { pity[n.id] = p; continue }
            t[n.id]! -= count * GachaState.cost
            var best = LegendRarity.sp
            for _ in 0..<count { best = max(best, summonOne(&g, &p, by: n.id, near: seat.center.center).rarity) }
            pity[n.id] = p
            if best >= .god { emit("nation_summons", [n.name(zh: zh), "\(count)", best.zh], seat.center.center, nations: [n.id], result: best.label) }
        }
        if g.history.count > 300 { g.history.removeFirst(g.history.count - 300) }
        g.treasury = t
        g.nationPity = pity
        realm.gacha = g
    }

    /// The strongest legend living in a nation (by rarity, then level), if any.
    func bestLegend(of nation: Int) -> (Agent, Legend)? {
        var best: (Agent, Legend)?
        for a in agents.values where a.alive && a.nation == nation {
            guard let l = legend(of: a) else { continue }
            if let b = best {
                if l.rarity < b.1.rarity { continue }
                if l.rarity == b.1.rarity && (level(of: a), -a.id) <= (level(of: b.0), -b.0.id) { continue }
            }
            best = (a, l)
        }
        return best
    }

    /// Legends take the lead: the strongest legend of a nation becomes its ruler when they outrank the one
    /// ruling (an ordinary person, or a legend of lower rarity).
    func legendsCrownHourly() {
        for k in realm.nations.indices {
            let n = realm.nations[k]
            guard n.exileSince == nil, let best = bestLegend(of: n.id), best.0.id != n.leader else { continue }
            let (a, l) = best
            if let cur = agents[n.leader], cur.alive, let cl = legend(of: cur), cl.rarity >= l.rarity { continue }
            realm.nations[k].leader = a.id
            emit("legend_crowned", [zh ? l.zh : l.en, n.name(zh: zh)], a.pos, nations: [n.id])
        }
    }

    /// What a nation's ruler adds in their field (a legend ruling: a quarter more), and how readily a nation
    /// ruled by a legend of war goes to war (half again as readily).
    func rulerBoost(_ nation: Int, _ role: LegendRole) -> Double {
        guard let n = realm.nation(nation), let a = agents[n.leader], a.alive, let l = legend(of: a), l.role == role else { return 0 }
        return 0.25
    }
    func warZeal(_ nation: Int) -> Double { rulerBoost(nation, .war) > 0 ? 1.5 : 1 }
}
