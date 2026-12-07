import Foundation

// Famous battles of history, fought again on the ground of this world: two armies (infantry, archers, cavalry)
// under the legends who led them, set down near a chosen spot and left to fight it out. Nothing is scripted:
// numbers, ground, leaders and a few of each battle's own circumstances (the fire at Red Cliffs, the pass at
// Thermopylae, the songs of Chu round Gaixia) decide it, so history can be rewritten. A battle can also be
// set up freely: any legends, any numbers. When it ends the chronicle records it beside what really happened.
//
// The fighters are not residents: they come for the battle and are gone after it (the fallen are counted in
// the casualty ledger), so a battle never empties a town. The world goes on around it.

public enum FighterKind: Int, Codable, CaseIterable { case infantry = 0, archer, cavalry, general }

/// One of a battle's special circumstances.
public struct BattleTactic: Codable, Equatable {
    /// "fire" (at `at` seconds, `share` of the other side burns), "hold" (the side fights from a narrow front:
    /// takes `share` less damage), "charge" (its cavalry hits `share` harder), "volley" (its archers or guns hit
    /// `share` harder), "despair" (the other side starts with `share` morale), "reinforce" (`count` fresh
    /// troops of `kind` join the side at `at` seconds), "zeal" (its men hit `share` harder).
    public var kind: String
    public var side: Int
    public var at = 0.0, share = 0.0
    public var count = 0, unit = 0
    public var noteZh = "", noteEn = ""
}

public struct BattleSide: Codable, Equatable {
    public var zh: String, en: String
    public var color: String
    /// Legend keys of its commanders (the first leads).
    public var generals: [String]
    /// Infantry, archers, cavalry (soldiers on the field, already scaled down).
    public var infantry: Int, archers: Int, cavalry: Int
    public init(zh: String, en: String, color: String, generals: [String], infantry: Int, archers: Int, cavalry: Int) {
        self.zh = zh; self.en = en; self.color = color; self.generals = generals
        self.infantry = infantry; self.archers = archers; self.cavalry = cavalry
    }
}

public struct FamousBattle: Codable, Equatable {
    public var key: String
    public var zh: String, en: String
    public var year: Int
    public var placeZh: String
    public var sides: [BattleSide]
    public var tactics: [BattleTactic] = []
    /// Who won in history (0 or 1; -1 undecided), and what happened, in a line.
    public var historic: Int
    public var historyZh: String, historyEn: String
    public var yearLabel: String { year < 0 ? "前\(-year) 年" : "\(year) 年" }
}

public struct Fighter: Codable, Equatable {
    public var id: Int, side: Int, kind: FighterKind
    public var pos: Vec2                       // world pixels
    public var hp: Double, maxHP: Double
    public var atk: Double, range: Double, speed: Double, armour: Double, cooldown: Double
    public var ready = 0.0                     // time of the next blow
    public var target: Int?
    public var alive = true, fled = false
    public var legend: String?
    public var moved = 0.0                     // distance since the last blow (a cavalry charge)
    public var facing = Vec2(1, 0)
    public var striking = 0.0                  // time of the last blow (for the drawing)
    public var moving = false
}

public struct BattleRun: Codable {
    public var battle: FamousBattle
    public var fighters: [Fighter] = []
    public var t = 0.0
    public var morale: [Double] = [1, 1]
    public var startCount: [Int] = [0, 0]
    public var over = false
    public var winner: Int?
    public var fired: [Bool] = []
    public var origin = Vec2.zero
    public var axis = Vec2(1, 0)
    public var log: [String] = []
    public var rng = RNG(seed: 1)
    public var nextID = 1
    public var custom = false
    /// Battle time when it ended (the field stays to be seen a while, then clears).
    public var endT: Double?

    public func alive(_ side: Int) -> Int { fighters.filter { $0.side == side && $0.alive && !$0.fled }.count }
    public func fallen(_ side: Int) -> Int { fighters.filter { $0.side == side && !$0.alive }.count }
}

public struct BattleResult: Codable, Equatable {
    public var key: String, zh: String
    public var winner: Int?, historic: Int
    public var fallen: [Int], fled: [Int], start: [Int]
    public var at = 0.0, length = 0.0
    public var sides: [String]
}

extension Realm {
    public var battle: BattleRun? { get { battleBox } set { battleBox = newValue } }
}

extension Society {
    // MARK: the battles

    static func S(_ zh: String, _ en: String, _ color: String, _ g: [String], _ inf: Int, _ arc: Int, _ cav: Int) -> BattleSide {
        BattleSide(zh: zh, en: en, color: color, generals: g, infantry: inf, archers: arc, cavalry: cav)
    }
    static func T(_ kind: String, _ side: Int, at: Double = 0, _ share: Double = 0, count: Int = 0, unit: Int = 0, _ zh: String, _ en: String) -> BattleTactic {
        BattleTactic(kind: kind, side: side, at: at, share: share, count: count, unit: unit, noteZh: zh, noteEn: en)
    }

    public static let famousBattles: [FamousBattle] = [
        FamousBattle(key: "chibi", zh: "赤壁之战", en: "Red Cliffs", year: 208, placeZh: "长江赤壁",
                     sides: [S("孙刘联军", "Sun–Liu alliance", "#d8483a", ["zhouyu", "zhugeliang"], 34, 16, 6),
                             S("曹军", "Cao Cao's army", "#3a5ad8", ["caocao"], 70, 20, 14)],
                     tactics: [T("fire", 0, at: 25, 0.35, "火攻：东风起，曹军战船连环起火", "Fire ships: the wind turns and Cao's chained fleet burns")],
                     historic: 0, historyZh: "孙刘联军火攻破曹，三分天下由此奠定。", historyEn: "The allies burned Cao Cao's fleet; China split three ways."),
        FamousBattle(key: "thermopylae", zh: "温泉关之战", en: "Thermopylae", year: -480, placeZh: "温泉关",
                     sides: [S("希腊联军", "Greek allies", "#c83a2a", ["leonidas", "themistocles"], 30, 6, 0),
                             S("波斯军", "Persian army", "#8a5ad8", [], 90, 40, 20)],
                     tactics: [T("hold", 0, 0.55, "据守隘口：斯巴达方阵正面极窄", "Holding the pass: the phalanx shows a narrow front")],
                     historic: 1, historyZh: "斯巴达三百勇士死守三日，终被包抄全歼。", historyEn: "The Spartans held three days and were surrounded at last."),
        FamousBattle(key: "cannae", zh: "坎尼会战", en: "Cannae", year: -216, placeZh: "坎尼",
                     sides: [S("迦太基", "Carthage", "#c89a3a", ["hannibal"], 40, 12, 18),
                             S("罗马", "Rome", "#c8323a", [], 80, 14, 8)],
                     tactics: [T("charge", 0, 0.6, "两翼包抄：迦太基骑兵合围罗马军团", "Double envelopment: Carthage's horse closes the ring")],
                     historic: 0, historyZh: "汉尼拔以少围多，罗马军团几乎全灭。", historyEn: "Hannibal encircled a larger army and all but destroyed it."),
        FamousBattle(key: "zama", zh: "扎马战役", en: "Zama", year: -202, placeZh: "扎马",
                     sides: [S("罗马", "Rome", "#c8323a", ["scipio"], 44, 12, 18),
                             S("迦太基", "Carthage", "#c89a3a", ["hannibal"], 50, 12, 8)],
                     tactics: [T("charge", 0, 0.4, "努米底亚骑兵倒戈相助罗马", "Numidian horse rides with Rome")],
                     historic: 0, historyZh: "西庇阿击败汉尼拔，第二次布匿战争结束。", historyEn: "Scipio beat Hannibal and ended the Second Punic War."),
        FamousBattle(key: "gaixia", zh: "垓下之战", en: "Gaixia", year: -202, placeZh: "垓下",
                     sides: [S("汉军", "Han", "#d8483a", ["hanxin", "liubang", "zhangliang"], 70, 20, 16),
                             S("楚军", "Chu", "#2a2a3a", ["xiangyu"], 36, 8, 12)],
                     tactics: [T("despair", 0, 0.55, "四面楚歌：楚军军心涣散", "Songs of Chu on every side: Chu's heart breaks")],
                     historic: 0, historyZh: "十面埋伏、四面楚歌，项羽乌江自刎。", historyEn: "Surrounded and despairing, Xiang Yu died by the Wu River."),
        FamousBattle(key: "gaugamela", zh: "高加米拉战役", en: "Gaugamela", year: -331, placeZh: "高加米拉",
                     sides: [S("马其顿", "Macedon", "#c89a3a", ["alexander"], 40, 10, 16),
                             S("波斯", "Persia", "#8a5ad8", [], 80, 30, 26)],
                     tactics: [T("charge", 0, 0.5, "伙友骑兵直取大流士", "The Companions ride straight for Darius")],
                     historic: 0, historyZh: "亚历山大以少胜多，波斯帝国由此崩溃。", historyEn: "Alexander beat a far larger army; Persia fell."),
        FamousBattle(key: "alesia", zh: "阿莱西亚之战", en: "Alesia", year: -52, placeZh: "阿莱西亚",
                     sides: [S("罗马", "Rome", "#c8323a", ["caesar"], 50, 14, 8),
                             S("高卢", "Gaul", "#3a8a4a", [], 90, 10, 14)],
                     tactics: [T("hold", 0, 0.35, "双重围墙：罗马军据工事而守", "Double walls: Rome fights from its works")],
                     historic: 0, historyZh: "恺撒内外两线作战，高卢投降。", historyEn: "Caesar fought on two fronts and Gaul surrendered."),
        FamousBattle(key: "mobei", zh: "漠北之战", en: "Mobei", year: -119, placeZh: "漠北",
                     sides: [S("汉军", "Han", "#d8483a", ["weiqing", "huoqubing"], 20, 16, 40),
                             S("匈奴", "Xiongnu", "#5a4a3a", [], 20, 24, 44)],
                     historic: 0, historyZh: "卫青、霍去病远击漠北，匈奴远遁。", historyEn: "Wei Qing and Huo Qubing struck deep; the Xiongnu fled north."),
        FamousBattle(key: "hattin", zh: "哈丁战役", en: "Hattin", year: 1187, placeZh: "哈丁",
                     sides: [S("萨拉丁", "Saladin", "#3a8a5a", ["saladin"], 50, 24, 20),
                             S("十字军", "Crusaders", "#e8e8e8", [], 50, 10, 16)],
                     tactics: [T("despair", 0, 0.65, "烈日无水：十字军焦渴难耐", "No water under the sun: the crusaders are parched")],
                     historic: 0, historyZh: "萨拉丁大胜，随后收复耶路撒冷。", historyEn: "Saladin won, and went on to take Jerusalem."),
        FamousBattle(key: "orleans", zh: "奥尔良解围战", en: "Orléans", year: 1429, placeZh: "奥尔良",
                     sides: [S("法军", "France", "#3a5ad8", ["joan"], 50, 16, 10),
                             S("英军", "England", "#c8323a", [], 40, 24, 6)],
                     tactics: [T("zeal", 0, 0.3, "贞德高举军旗，法军士气大振", "Joan raises the banner and France takes heart")],
                     historic: 0, historyZh: "贞德率军解围，百年战争形势逆转。", historyEn: "Joan lifted the siege and turned the Hundred Years' War."),
        FamousBattle(key: "beijing1449", zh: "北京保卫战", en: "Defence of Beijing", year: 1449, placeZh: "北京城外",
                     sides: [S("明军", "Ming", "#d8483a", ["yuqian"], 60, 30, 10),
                             S("瓦剌", "Oirat", "#5a4a3a", [], 30, 20, 40)],
                     tactics: [T("hold", 0, 0.3, "依城而战：火器与城墙", "Fighting from the walls, with guns")],
                     historic: 0, historyZh: "于谦临危受命，击退瓦剌。", historyEn: "Yu Qian took command in the crisis and drove the Oirat off."),
        FamousBattle(key: "nagashino", zh: "长筱之战", en: "Nagashino", year: 1575, placeZh: "设乐原",
                     sides: [S("织田·德川", "Oda–Tokugawa", "#d8b83a", ["nobunaga", "tokugawa"], 40, 36, 4),
                             S("武田", "Takeda", "#c8323a", [], 30, 6, 40)],
                     tactics: [T("volley", 0, 0.8, "三段击：铁炮轮番齐射", "Volley fire: muskets in turns behind the fence")],
                     historic: 0, historyZh: "铁炮队击溃武田骑兵，战争形态由此改变。", historyEn: "Massed muskets broke the Takeda cavalry and changed warfare."),
        FamousBattle(key: "sekigahara", zh: "关原之战", en: "Sekigahara", year: 1600, placeZh: "关原",
                     sides: [S("东军", "Eastern army", "#3a5ad8", ["tokugawa"], 50, 20, 14),
                             S("西军", "Western army", "#c8323a", [], 50, 20, 14)],
                     tactics: [T("reinforce", 0, at: 60, count: 24, unit: 0, "小早川倒戈：伏兵转攻西军", "Kobayakawa changes sides and falls on the West")],
                     historic: 0, historyZh: "小早川倒戈，德川家康赢得天下。", historyEn: "Kobayakawa turned, and Tokugawa won Japan."),
        FamousBattle(key: "austerlitz", zh: "奥斯特里茨战役", en: "Austerlitz", year: 1805, placeZh: "奥斯特里茨",
                     sides: [S("法军", "France", "#3a5ad8", ["napoleon"], 50, 20, 14),
                             S("俄奥联军", "Russia and Austria", "#2a8a4a", ["kutuzov"], 60, 20, 16)],
                     tactics: [T("zeal", 0, 0.25, "普拉岑高地中央突破", "Straight through the centre at the Pratzen")],
                     historic: 0, historyZh: "拿破仑大胜，被誉为军事杰作。", historyEn: "Napoleon's great victory, studied as a masterpiece."),
        FamousBattle(key: "borodino", zh: "博罗季诺战役", en: "Borodino", year: 1812, placeZh: "博罗季诺",
                     sides: [S("法军", "France", "#3a5ad8", ["napoleon"], 60, 24, 18),
                             S("俄军", "Russia", "#2a8a4a", ["kutuzov"], 60, 24, 16)],
                     tactics: [T("hold", 1, 0.25, "俄军据守棱堡", "The Russians hold their redoubts")],
                     historic: 0, historyZh: "法军惨胜夺地，俄军有序撤退，莫斯科随后失守。", historyEn: "France won the field at great cost; Russia withdrew in order."),
        FamousBattle(key: "waterloo", zh: "滑铁卢战役", en: "Waterloo", year: 1815, placeZh: "滑铁卢",
                     sides: [S("反法联军", "The allies", "#c8323a", [], 50, 20, 14),
                             S("法军", "France", "#3a5ad8", ["napoleon"], 56, 22, 18)],
                     tactics: [T("reinforce", 0, at: 80, count: 30, unit: 0, "普鲁士援军赶到", "The Prussians arrive")],
                     historic: 0, historyZh: "援军赶到，拿破仑最终失败。", historyEn: "The Prussians came, and Napoleon lost for good."),
        FamousBattle(key: "adwa", zh: "阿杜瓦战役", en: "Adwa", year: 1896, placeZh: "阿杜瓦",
                     sides: [S("埃塞俄比亚", "Ethiopia", "#3a8a3a", ["menelik2"], 80, 30, 20),
                             S("意大利", "Italy", "#3a5ad8", [], 40, 30, 4)],
                     historic: 0, historyZh: "埃塞俄比亚大胜，保住独立。", historyEn: "Ethiopia won and kept its independence."),
    ]

    public static func famousBattle(_ key: String) -> FamousBattle? { famousBattles.first { $0.key == key } }

    // MARK: setting a battle down

    /// Fight `b` near `pos` (world pixels). `scale` multiplies the troops (1 as listed). Ends any battle running.
    @discardableResult public func startBattle(_ b: FamousBattle, near pos: Vec2, scale: Double = 1, custom: Bool = false) -> Bool {
        guard let site = battleSite(near: pos.tile) else { return false }
        var run = BattleRun(battle: b)
        run.custom = custom
        run.origin = site.center
        run.rng = RNG(seed: world.seed &+ Int(world.time * 10) &+ b.key.count &* 7919)
        // the armies face each other along a line through the site, turned by the world's time
        let a = run.rng.range(0, .pi)
        run.axis = Vec2(cos(a), sin(a))
        run.fired = Array(repeating: false, count: b.tactics.count)
        for (si, side) in b.sides.enumerated() {
            let dir = si == 0 ? -1.0 : 1.0
            let front = run.origin + run.axis * (dir * 14 * 16)
            let across = Vec2(-run.axis.y, run.axis.x)
            let n = { (x: Int) in max(x > 0 ? 1 : 0, Int((Double(x) * scale).rounded())) }
            var rows: [(FighterKind, Int)] = [(.infantry, n(side.infantry)), (.archer, n(side.archers))]
            let cav = n(side.cavalry)
            // infantry in front, archers behind, cavalry on the wings, generals at the back
            var row = 0
            for (kind, count) in rows where count > 0 {
                let perRow = max(8, Int(Double(count).squareRoot() * 2))
                for i in 0..<count {
                    let r = row + i / perRow, c = i % perRow
                    let off = Double(c - perRow / 2) * 1.3, back = Double(r) * 1.5 * dir
                    add(&run, side: si, kind: kind, at: front + across * (off * 16) + run.axis * (back * 16))
                }
                row += (count + perRow - 1) / perRow + 1
            }
            for i in 0..<cav {
                let wing = i % 2 == 0 ? 1.0 : -1.0
                let off = wing * (Double(max(8, Int(Double(max(1, rows.first?.1 ?? 8)).squareRoot() * 2))) * 0.65 + 2 + Double(i / 2 % 4) * 1.4)
                add(&run, side: si, kind: .cavalry, at: front + across * (off * 16) + run.axis * (Double(i / 8) * 1.6 * dir * 16))
            }
            for (gi, g) in side.generals.enumerated() {
                add(&run, side: si, kind: .general, at: front + run.axis * (Double(row + 1) * 1.5 * dir * 16) + across * (Double(gi) * 2.5 * 16), legend: g)
            }
            rows.removeAll()
            run.startCount[si] = run.fighters.filter { $0.side == si }.count
        }
        for t in b.tactics where t.kind == "despair" { run.morale[1 - t.side] = t.share }
        run.log.append(zh ? "\(b.zh)在此重演：\(b.sides[0].zh) 对 \(b.sides[1].zh)" : "\(b.en) is fought again: \(b.sides[0].en) against \(b.sides[1].en)")
        realm.battle = run
        emit("famous_battle", [b.zh, b.sides[0].zh, b.sides[1].zh], run.origin, result: b.key)
        return true
    }

    /// A battle of your own: legends and troops for each side.
    @discardableResult public func startCustomBattle(sides: [BattleSide], near pos: Vec2) -> Bool {
        guard sides.count == 2 else { return false }
        let b = FamousBattle(key: "custom", zh: "名人对决", en: "Legends' clash", year: 0, placeZh: "",
                             sides: sides, historic: -1, historyZh: "", historyEn: "")
        return startBattle(b, near: pos, custom: true)
    }

    public func stopBattle() { realm.battle = nil }

    /// Open ground for two armies: of the places round `t` (the spot itself, then two rings), the first with
    /// hardly anything in the way across 22 tiles (no town, no lake, no forest), else the clearest.
    func battleSite(near t: TilePos) -> TilePos? {
        var cands = [t]
        for r in [24, 48] { for k in 0..<8 { let a = Double(k) * .pi / 4; cands.append(TilePos(t.x + Int(cos(a) * Double(r)), t.y + Int(sin(a) * Double(r)))) } }
        var best: TilePos?, bestScore = Double.infinity
        for c in cands {
            var bad = 0, n = 0
            for dy in stride(from: -22, through: 22, by: 2) { for dx in stride(from: -22, through: 22, by: 2) where dx * dx + dy * dy <= 22 * 22 {
                n += 1
                let x = c.x + dx, y = c.y + dy
                if world.blocked(x, y) || !world.isLand(x, y) { bad += 1 }
            } }
            var score = Double(bad) / Double(max(1, n))
            if settlements.values.contains(where: { !$0.abandoned && ($0.center - c).lengthSquared < 30 * 30 }) { score += 0.3 }
            if score < bestScore { bestScore = score; best = c }
            if score < 0.04 { break }
        }
        guard let b = best, bestScore < 0.6 else { return nil }
        let f = world.findFree(near: b, maxR: 6)
        return f.isNone ? nil : f
    }

    func add(_ run: inout BattleRun, side: Int, kind: FighterKind, at p: Vec2, legend key: String? = nil) {
        let spot = world.blocked(p.tile.x, p.tile.y) ? world.findFree(near: p.tile, maxR: 4).center : p
        var f: Fighter
        switch kind {
        case .infantry: f = Fighter(id: 0, side: side, kind: kind, pos: spot, hp: 10, maxHP: 10, atk: 2.0, range: 1.1, speed: 1.6, armour: 1.0, cooldown: 1.0)
        case .archer: f = Fighter(id: 0, side: side, kind: kind, pos: spot, hp: 7, maxHP: 7, atk: 1.3, range: 7.5, speed: 1.5, armour: 0.7, cooldown: 1.6)
        case .cavalry: f = Fighter(id: 0, side: side, kind: kind, pos: spot, hp: 14, maxHP: 14, atk: 2.4, range: 1.3, speed: 3.4, armour: 1.1, cooldown: 1.1)
        case .general:
            let r = Double(key.flatMap { Legends.byKey[$0] }?.rarity.rawValue ?? 0)
            f = Fighter(id: 0, side: side, kind: kind, pos: spot, hp: 60 * (1 + r * 0.5), maxHP: 60 * (1 + r * 0.5), atk: 4 * (1 + r * 0.3),
                        range: 1.4, speed: 2.2, armour: 1.5, cooldown: 0.9, legend: key)
        }
        f.id = run.nextID; run.nextID += 1
        f.facing = side == 0 ? run.axis : run.axis * -1
        f.ready = run.rng.range(0, f.cooldown)
        run.fighters.append(f)
    }

    // MARK: fighting

    /// The battle's clock moves with the world's; in steps of a tenth of a second.
    func battleTick(_ dt: Double) {
        guard var run = realm.battle else { return }
        if run.over {
            run.t += min(dt, 1)
            if run.t > (run.endT ?? run.t) + 40 { realm.battle = nil } else { realm.battle = run }
            return
        }
        // at high world speeds the battle keeps its own pace (at most a second of fighting a step)
        var left = min(dt, 1.0)
        while left > 1e-9 { let h = min(0.1, left); stepBattle(&run, h); left -= h; if run.over { break } }
        realm.battle = run
    }

    func battleMult(_ run: BattleRun, _ side: Int, _ kind: String) -> Double {
        run.battle.tactics.filter { $0.kind == kind && $0.side == side }.reduce(1) { $0 + $1.share }
    }

    func stepBattle(_ run: inout BattleRun, _ dt: Double) {
        run.t += dt
        let T = 16.0                                   // pixels a tile
        // circumstances that come at their hour
        for (i, tac) in run.battle.tactics.enumerated() where !run.fired[i] && run.t >= tac.at {
            switch tac.kind {
            case "fire":
                run.fired[i] = true
                let foes = run.fighters.indices.filter { run.fighters[$0].side != tac.side && run.fighters[$0].alive && !run.fighters[$0].fled }
                for j in foes where run.rng.unit() < tac.share { run.fighters[j].hp = 0; run.fighters[j].alive = false }
                run.morale[1 - tac.side] = max(0, run.morale[1 - tac.side] - 0.25)
                run.log.append(zh ? tac.noteZh : tac.noteEn)
            case "reinforce":
                run.fired[i] = true
                let edge = run.origin + run.axis * ((tac.side == 0 ? -1 : 1) * 24 * T) + Vec2(-run.axis.y, run.axis.x) * (18 * T)
                for k in 0..<tac.count { add(&run, side: tac.side, kind: FighterKind(rawValue: tac.unit) ?? .infantry, at: edge + Vec2(Double(k % 6) * 1.4 * T, Double(k / 6) * 1.4 * T)) }
                run.morale[tac.side] = min(1, run.morale[tac.side] + 0.2)
                run.log.append(zh ? tac.noteZh : tac.noteEn)
            default:
                if !run.fired[i] && tac.at <= run.t && (tac.kind == "hold" || tac.kind == "charge" || tac.kind == "volley" || tac.kind == "zeal" || tac.kind == "despair") {
                    run.fired[i] = true
                    if !tac.noteZh.isEmpty { run.log.append(zh ? tac.noteZh : tac.noteEn) }
                }
            }
        }
        let routed = run.morale.map { $0 < 0.2 }
        // the living, by side, for finding foes
        let live = run.fighters.indices.filter { run.fighters[$0].alive && !run.fighters[$0].fled }
        let centre: [Vec2] = (0...1).map { s in
            let l = live.filter { run.fighters[$0].side == s }
            guard !l.isEmpty else { return run.origin }
            return l.reduce(Vec2.zero) { $0 + run.fighters[$1].pos } * (1 / Double(l.count))
        }
        // generals' presence: a side fights better near its leaders
        let generals = live.filter { run.fighters[$0].kind == .general }
        for i in live {
            var f = run.fighters[i]
            guard f.alive, !f.fled else { continue }
            let enemy = 1 - f.side
            if routed[f.side] {
                // broken: run from the enemy; gone once far enough
                let away = (f.pos - centre[enemy]).normalized
                f.pos = step(f.pos, toward: f.pos + away * T * 4, by: f.speed * 1.3 * T * dt)
                f.moving = true
                if f.pos.distance(to: run.origin) > 40 * T { f.fled = true }
                run.fighters[i] = f
                continue
            }
            // pick a foe: the nearest (cavalry look for archers first; archers keep their distance)
            if f.target == nil || !(run.fighters.indices.contains(f.target!) && run.fighters[f.target!].alive && !run.fighters[f.target!].fled) || Int(run.t * 10) % 5 == f.id % 5 {
                var best: Int?, bd = Double.infinity
                for j in live where run.fighters[j].side == enemy {
                    var d = run.fighters[j].pos.distance(to: f.pos)
                    if f.kind == .cavalry && run.fighters[j].kind == .archer { d *= 0.6 }
                    if d < bd { bd = d; best = j }
                }
                f.target = best
            }
            guard let ti = f.target else { f.moving = false; run.fighters[i] = f; continue }
            let foe = run.fighters[ti]
            let d = foe.pos.distance(to: f.pos) / T
            f.facing = (foe.pos - f.pos).normalized
            // generals stay back until the fighting comes to them
            if f.kind == .general && d > 5 && run.t < 40 { f.moving = false; run.fighters[i] = f; continue }
            if f.kind == .archer && d < 3 {
                f.pos = step(f.pos, toward: f.pos - f.facing * T * 3, by: f.speed * T * dt); f.moving = true
            } else if d > f.range {
                let water = !world.isLand(f.pos.tile.x, f.pos.tile.y)
                let before = f.pos
                f.pos = step(f.pos, toward: foe.pos, by: f.speed * (water ? 0.4 : 1) * T * dt)
                f.moved += before.distance(to: f.pos) / T
                f.moving = true
            } else {
                f.moving = false
                if run.t >= f.ready {
                    f.ready = run.t + f.cooldown * run.rng.range(0.85, 1.15)
                    f.striking = run.t
                    var dmg = f.atk * run.rng.range(0.7, 1.3)
                    if f.kind == .cavalry {
                        dmg *= battleMult(run, f.side, "charge")
                        if f.moved > 4 { dmg *= 2 }
                        f.moved = 0
                    }
                    if f.kind == .archer { dmg *= battleMult(run, f.side, "volley") }
                    dmg *= battleMult(run, f.side, "zeal")
                    // a general near: a quarter harder, more the rarer the legend
                    for g in generals where run.fighters[g].side == f.side && run.fighters[g].pos.distance(to: f.pos) < 10 * T {
                        let r = Legends.byKey[run.fighters[g].legend ?? ""]?.rarity.boost ?? 0.02
                        dmg *= 1.1 + r * 1.5
                        break
                    }
                    // the higher ground
                    let hf = Terrain3D.groundY(world: world, at: f.pos), ht = Terrain3D.groundY(world: world, at: foe.pos)
                    if hf > ht + 0.4 { dmg *= 1.2 }
                    dmg *= 0.5 + 0.5 * run.morale[f.side]
                    var target = run.fighters[ti]
                    target.hp -= dmg / target.armour / battleMult(run, target.side, "hold")
                    if target.hp <= 0 {
                        target.alive = false
                        let loss = target.kind == .general ? 0.22 : 1.2 / Double(max(10, run.startCount[target.side]))
                        run.morale[target.side] = max(0, run.morale[target.side] - loss)
                        if target.kind == .general, let l = target.legend.flatMap({ Legends.byKey[$0] }) {
                            run.log.append(zh ? "\(l.zh)阵亡" : "\(l.en) has fallen")
                        }
                    }
                    run.fighters[ti] = target
                }
            }
            run.fighters[i] = f
        }
        // morale mends slowly while a side is winning the exchange
        for s in 0...1 where !routed[s] { run.morale[s] = min(1, run.morale[s] + dt * 0.004) }
        // keep fighters apart
        if Int(run.t * 10) % 3 == 0 { separate(&run) }
        // the end: a side broken and gone, or worn down, or four minutes passed
        let a0 = run.alive(0), a1 = run.alive(1)
        let done0 = a0 == 0 || (routed[0] && a0 < run.startCount[0] / 4), done1 = a1 == 0 || (routed[1] && a1 < run.startCount[1] / 4)
        if done0 || done1 || run.t > 240 {
            run.over = true
            run.endT = run.t
            if done0 && !done1 { run.winner = 1 } else if done1 && !done0 { run.winner = 0 }
            else {
                let s0 = Double(a0) / Double(max(1, run.startCount[0])) * run.morale[0], s1 = Double(a1) / Double(max(1, run.startCount[1])) * run.morale[1]
                run.winner = abs(s0 - s1) < 0.05 ? nil : (s0 > s1 ? 0 : 1)
            }
            finishBattle(run)
        }
    }

    func step(_ p: Vec2, toward q: Vec2, by d: Double) -> Vec2 {
        let v = q - p, l = v.length
        guard l > 1e-6 else { return p }
        let n = p + v * (min(d, l) / l)
        if !world.blocked(n.tile.x, n.tile.y) { return n }
        // round the obstacle: an eighth, a quarter, three eighths of a turn either way
        let u = v * (1 / l)
        for a in [0.785, -0.785, 1.571, -1.571, 2.356, -2.356] {
            let r = Vec2(u.x * cos(a) - u.y * sin(a), u.x * sin(a) + u.y * cos(a))
            let m = p + r * d
            if !world.blocked(m.tile.x, m.tile.y) { return m }
        }
        return p
    }

    func separate(_ run: inout BattleRun) {
        let idx = run.fighters.indices.filter { run.fighters[$0].alive && !run.fighters[$0].fled }
        var grid: [Int64: [Int]] = [:]
        for i in idx { let p = run.fighters[i].pos; grid[MP.chunkKey(Int(p.x / 16), Int(p.y / 16)), default: []].append(i) }
        for (_, cell) in grid where cell.count > 1 {
            for (k, i) in cell.enumerated() where k > 0 {
                let ang = Double(k) * 2.39996
                let q = run.fighters[i].pos + Vec2(cos(ang), sin(ang)) * 6
                if !world.blocked(q.tile.x, q.tile.y) { run.fighters[i].pos = q }
            }
        }
    }

    func finishBattle(_ run: BattleRun) {
        let b = run.battle
        let z = zh
        let name = { (s: Int?) -> String in s.map { z ? b.sides[$0].zh : b.sides[$0].en } ?? (z ? "不分胜负" : "no one") }
        let res = BattleResult(key: b.key, zh: b.zh, winner: run.winner, historic: b.historic,
                               fallen: [run.fallen(0), run.fallen(1)],
                               fled: [run.fighters.filter { $0.side == 0 && $0.fled }.count, run.fighters.filter { $0.side == 1 && $0.fled }.count],
                               start: run.startCount, at: world.time, length: run.t, sides: [b.sides[0].zh, b.sides[1].zh])
        var log = realm.battleLog ?? []
        log.append(res)
        if log.count > 60 { log.removeFirst(log.count - 60) }
        realm.battleLog = log
        let verdict: String
        if b.historic < 0 { verdict = "" }
        else if run.winner == b.historic { verdict = zh ? "，与史实相同" : ", as in history" }
        else { verdict = zh ? "，改写了历史！（史实：\(b.sides[b.historic].zh)胜）" : ", rewriting history! (in history \(b.sides[b.historic].en) won)" }
        emit("famous_battle_end", [b.zh, name(run.winner), verdict], run.origin, result: "\(run.fallen(0))/\(run.fallen(1))")
    }
}

extension Society {
    static let battleText: [String: (String, String)] = [
        "famous_battle": ("%@ is fought again: %@ against %@.", "%@在此重演：%@ 对 %@。"),
        "famous_battle_end": ("%@: %@ won%@", "%@：%@获胜%@"),
    ]
}
