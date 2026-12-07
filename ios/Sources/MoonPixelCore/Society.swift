import Foundation

/// A* over a square grid of walkable/solid cells (8 directions, no corner
/// cutting). Scratch buffers are reused between searches (generation stamps),
/// so a search allocates nothing but its result.
public final class PathGrid {
    public let size: Int
    public var solid: [Bool]
    private var g: [Float], came: [Int32], stamp: [Int32], closed: [Int32]
    private var heapF: [Float] = [], heapI: [Int32] = []
    private var gen: Int32 = 0
    public static var calls = 0, fails = 0, expanded = 0

    public init(size: Int) {
        self.size = size
        let n = size * size
        solid = [Bool](repeating: false, count: n)
        g = [Float](repeating: 0, count: n)
        came = [Int32](repeating: -1, count: n)
        stamp = [Int32](repeating: 0, count: n)
        closed = [Int32](repeating: 0, count: n)
        heapF.reserveCapacity(1024); heapI.reserveCapacity(1024)
    }

    public func path(from a: TilePos, to b: TilePos) -> [TilePos] {
        let n = size
        guard a.x >= 0, a.y >= 0, a.x < n, a.y < n, b.x >= 0, b.y >= 0, b.x < n, b.y < n else { return [] }
        if a == b { return [a] }
        gen &+= 1
        PathGrid.calls += 1
        let cur_gen = gen
        let start = a.y * n + a.x, goal = b.y * n + b.x
        heapF.removeAll(keepingCapacity: true); heapI.removeAll(keepingCapacity: true)
        g[start] = 0; came[start] = -1; stamp[start] = cur_gen
        heapF.append(0); heapI.append(Int32(start))
        var found = false
        var expandedHere = 0
        solid.withUnsafeBufferPointer { sol in
            while !heapI.isEmpty {
                // pop min
                let cur = Int(heapI[0])
                let lastF = heapF.removeLast(), lastI = heapI.removeLast()
                if !heapI.isEmpty {
                    var p = 0
                    let cnt = heapI.count
                    while true {
                        let l = 2 * p + 1
                        if l >= cnt { break }
                        let r = l + 1
                        let m = (r < cnt && heapF[r] < heapF[l]) ? r : l
                        if heapF[m] >= lastF { break }
                        heapF[p] = heapF[m]; heapI[p] = heapI[m]
                        p = m
                    }
                    heapF[p] = lastF; heapI[p] = lastI
                }
                if cur == goal { found = true; break }
                if closed[cur] == cur_gen { continue }
                closed[cur] = cur_gen
                PathGrid.expanded += 1
                expandedHere += 1
                if expandedHere > 3000 { break }      // give up on hopeless searches
                let cx = cur % n, cy = cur / n
                let gc = g[cur]
                var dy = -1
                while dy <= 1 {
                    var dx = -1
                    while dx <= 1 {
                        defer { dx += 1 }
                        if dx == 0 && dy == 0 { continue }
                        let nx = cx + dx, ny = cy + dy
                        if nx < 0 || ny < 0 || nx >= n || ny >= n { continue }
                        let ni = ny * n + nx
                        if closed[ni] == cur_gen || (sol[ni] && ni != goal) { continue }
                        if dx != 0 && dy != 0 && (sol[cy * n + nx] || sol[ny * n + cx]) { continue }
                        let ng = gc + (dx != 0 && dy != 0 ? 1.41 : 1.0)
                        if stamp[ni] != cur_gen || ng < g[ni] {
                            stamp[ni] = cur_gen; g[ni] = ng; came[ni] = Int32(cur)
                            let ddx = abs(nx - b.x), ddy = abs(ny - b.y)
                            let f = ng + Float(max(ddx, ddy)) + 0.41 * Float(min(ddx, ddy))
                            // push
                            heapF.append(f); heapI.append(Int32(ni))
                            var c = heapI.count - 1
                            while c > 0 {
                                let p = (c - 1) / 2
                                if heapF[p] <= f { break }
                                heapF[c] = heapF[p]; heapI[c] = heapI[p]
                                c = p
                            }
                            heapF[c] = f; heapI[c] = Int32(ni)
                        }
                    }
                    dy += 1
                }
            }
        }
        if !found { PathGrid.fails += 1; return [] }
        var out: [TilePos] = []
        var c = goal
        while c != start { out.append(TilePos(c % n, c / n)); c = Int(came[c]) }
        out.append(a)
        return out.reversed()
    }
}

public struct Thought: Codable { public var t: Double, k: String, a: [String] }

public struct AgentTask {
    public var act: String, target: TilePos, dur: Double, t = 0.0, stage = 0, bid = 0, cell = 0
}

public struct Look: Codable, Equatable {
    /// Asset id of an animated sprite made from a GIF or video; drawn instead of the built-in body.
    public var anim: String?
    public var skin = "#f2c8a4", hair = "#5a3a22", shirt = "#5a8ae8", pants = "#4a4a5a", shoes = "#5a3a2a", face = "", style = 0
    /// Asset id of the pixel portrait generated from a photo (optional: older saves have none).
    public var portrait: String?
    /// A character model (Characters.swift): a wayfarer, a knight, a merfolk... nil for the everyday figure.
    public var model: String?
    public init() {}
}

/// One autonomous villager (data; behaviour lives in Society).
public final class Agent: Codable {
    public var id = 0
    public var nameEn = "", nameZh = "", clanEn = "", clanZh = ""
    public var female = false
    public var birth = 0.0
    public var sid = 0, home = -1, partner = 0, mother = 0, father = 0
    public var children: [Int] = []
    public var pos = Vec2.zero
    public var hunger = 0.2, energy = 0.9, social = 0.3, health = 1.0, grief = 0.0
    public var dil = 0.5, soc = 0.5
    public var look = Look()
    public var job = ""
    public var rel: [Int: Double] = [:]
    public var thoughts: [Thought] = []
    public var pregnantDue = -1.0
    public var birthFather = 0
    public var lastBirth = -1e9
    public var travelling = false
    public var travelTo = Vec2.zero
    public var carryKind = ""
    public var carryN = 0.0
    /// National identity (1...3). Survives occupation, exile and unification. Optional so old saves load.
    public var nation: Int?
    public var hp: Double?
    /// Legion this soldier serves in.
    public var legion: Int?
    /// 0 infantry, 1 archer, 2 cavalry, 3 siege crew, 4 supply.
    public var unit: Int?
    /// Refugee until this time (integrates afterwards, or earlier when the player takes them in).
    public var refugee: Double?
    /// Boredom, 0...1. Taverns and festivals cure it.
    public var fun: Double?
    /// Who this person is courting, and since when.
    public var crush: Int?
    public var crushSince: Double?
    /// A soldier lent by a regional force while the traveller is near: the force (id) they go back to.
    public var lent: Int?
    /// Taken prisoner in a war (nobody is killed in war): the nation holding them, and the town they came from.
    public var captiveOf: Int?, captiveHome: Int?
    /// Married on this day (a wedding; nil for couples who paired before weddings, or not married).
    public var spouseSince: Double?
    /// Living in a landmark (home -3): the bed there (x, y).
    public var bedAt: [Int]?
    /// Where someone asleep in a bed stood before lying down (not saved: on loading they wake beside it).
    public var bedSide: Vec2?
    /// A summoned legend (Legends.swift: its key); nil for everyone else.
    public var legend: String?
    /// Experience from work (Levels.swift); nil is none yet.
    public var xp: Double?
    // transient
    public var prevPos = Vec2.zero
    public var facing = Vec2(0, 1)
    public var moving = false, sleeping = false, alive = true
    public var stunUntil = 0.0
    public var followUntil = 0.0
    public var task: AgentTask?
    public var path: [Vec2] = []
    public var pathI = 0
    public var thinkT = 0.0

    enum CodingKeys: String, CodingKey {
        case id, nameEn, nameZh, clanEn, clanZh, female, birth, sid, home, partner, mother, father, children, pos, hunger, energy, social,
             health, grief, dil, soc, look, job, rel, thoughts, pregnantDue, birthFather, lastBirth, travelling, travelTo, carryKind, carryN,
             nation, hp, legion, refugee, fun, crush, crushSince, unit, lent, captiveOf, captiveHome, spouseSince, bedAt, legend, xp
    }

    public init() {}
    public func age(_ now: Double) -> Double { (now - birth) / MP.year }
    public func stage(_ now: Double) -> String { let a = age(now); return a < 14 ? "child" : (a < 62 ? "adult" : "elder") }
    public func think(_ now: Double, _ key: String, _ args: [String] = []) {
        thoughts.append(Thought(t: now, k: key, a: args))
        if thoughts.count > 6 { thoughts.removeFirst() }
    }
    public var mood: Double {
        var m = 1.0 - hunger * 0.45 - (1 - energy) * 0.15 - social * 0.15 - grief * 0.3 - (fun ?? 0) * 0.08
        if home == -1 { m -= 0.12 }
        return min(1, max(0, m * health))
    }
    public func name(zh: Bool) -> String { zh ? clanZh + nameZh : nameEn + " " + clanEn }
}

public struct BuildCell: Codable { public var dx: Int, dy: Int, layer: Int, key: String, wood: Double, stone: Double }

public final class Building: Codable {
    public var id = 0, type = "", x = 0, y = 0, w = 0, h = 0
    public var cells: [BuildCell] = []
    public var next = 0, placed = 0
    public var retry: [Int] = []
    public var done = false
    public var residents: [Int] = []
    public var cap = 0
    /// Household that owns this house (optional so that older saves still load).
    public var owner: Int?
    public var door = TilePos(0, 0)
    /// The nation whose builders raised it: its roof keeps that style after the town changes hands.
    public var style: Int?
    /// Storeys the house has (nil: one). Each storey above the ground houses one more household.
    public var levels: Int?
    /// The households living on its upper storeys (the ground floor's is `owner`).
    public var upstairs: [Int]?
    public init() {}
}

public final class Settlement: Codable {
    public static let span = 96
    public var id = 0, nameEn = "", nameZh = ""
    public var center = TilePos(0, 0)
    public var founded = 0.0, lastFound = 0.0
    public var food = 0.0, wood = 0.0, stone = 0.0
    public var buildings: [Building] = []
    public var members: [Int] = []
    public var usedSlots = StringSet()
    public var graves = 0
    public var abandoned = false
    /// Nation that controls this place right now (0 while unassigned).
    public var nation: Int?
    /// 0...1+: how close the residents are to throwing the rulers out.
    public var unrest: Double?
    /// Ores, ingots, tools, weapons and everything else beyond food, wood and stone.
    public var goods: [String: Double]?
    /// Hours of work done at each station, and why a station is waiting.
    public var work: [String: Double]?
    public var pause: [String: String]?
    /// Name given by the player, when they founded or renamed the city.
    public var cityName: String?
    public var byPlayer: Bool?
    /// Nation whose capital this once was (kept as local memory and identity).
    public var formerCapital: Int?
    /// Legion besieging the city right now.
    public var siege: Int?
    /// Nation whose banners currently fly here (to notice any change of hands).
    public var flagOf: Int?
    /// A city of the regional layer shown here as a real town while the traveller is near (CivBridge.swift).
    public var fromCiv: Int?
    public var goodsFromCiv: [String: Double]?
    /// A war camp of a regional force (its id): the force's soldiers, set down near the town they came to take.
    public var campOf: Int?
    // refreshed by surveyTown
    public var fixtures: [String: Int] = [:]
    public var freeBeds: [TilePos] = []
    public var gates: [TilePos] = []
    public var walls: [TilePos] = []
    // transient
    public var nav: PathGrid?
    public var origin = TilePos(0, 0)
    var trees: [TilePos] = [], rocks: [TilePos] = [], berries: [TilePos] = []
    var claims: [TilePos: Int] = [:]
    var unreachable: Set<TilePos> = []
    var unreachT = 0.0
    var resT = 0.0, planT = 0.0, aiAcc = 0.0, cityT = 0.0

    enum CodingKeys: String, CodingKey { case id, nameEn, nameZh, center, founded, lastFound, food, wood, stone, buildings, members, usedSlots, graves, abandoned, nation, unrest, goods, work, pause, cityName, byPlayer, formerCapital, siege, flagOf, fromCiv, goodsFromCiv, campOf }
    public init() {}
    public func inArea(_ t: TilePos) -> Bool { t.x >= origin.x && t.y >= origin.y && t.x < origin.x + Settlement.span && t.y < origin.y + Settlement.span }
    public func building(_ id: Int) -> Building? { buildings.first { $0.id == id } }
    public func count(_ type: String, done: Bool = false) -> Int { buildings.filter { $0.type == type && ($0.done || !done) }.count }
    public var activeProject: Building? { buildings.first { !$0.done } }
    public func name(zh: Bool) -> String { zh ? nameZh : nameEn }
    func stock(_ k: String) -> Double { k == "food" ? food : (k == "wood" ? wood : stone) }
    func addStock(_ k: String, _ n: Double) { if k == "food" { food += n } else if k == "wood" { wood += n } else if k == "stone" { stone += n } }
}

/// A set of strings saved in sorted order, so the same world always gives the same file.
public struct StringSet: Codable, Equatable {
    public private(set) var items: Set<String> = []
    public init() {}
    public func contains(_ k: String) -> Bool { items.contains(k) }
    @discardableResult public mutating func insert(_ k: String) -> Bool { items.insert(k).inserted }
    @discardableResult public mutating func remove(_ k: String) -> String? { items.remove(k) }
    public var count: Int { items.count }
    public init(from d: Decoder) throws { items = Set(try d.singleValueContainer().decode([String].self)) }
    public func encode(to e: Encoder) throws { var c = e.singleValueContainer(); try c.encode(items.sorted()) }
}

public struct SocietyStats: Codable {
    public var battle: Int?
    /// Soldiers taken prisoner in war, and prisoners sent home again.
    public var captured: Int?, freed: Int?
    /// Weddings held, and prisoners (with their families) who stayed with their captors.
    public var weddings: Int?, defected: Int?
    public var crafted: Int?
    public var births = 0, deaths = 0, old = 0, hunger = 0, ill = 0, pairs = 0, buildings = 0, founded = 0, immigrants = 0, tilesPlaced = 0
}

/// Autonomous NPC society: needs, jobs, tile-by-tile construction, friendships,
/// couples, births, ageing, death, immigration and expeditions that found new
/// settlements. Local, seeded, rule/utility based -- no network, no cloud model.
public final class Society {
    public static let hour = MP.daySeconds / 24.0
    static let speed = 46.0
    public static var failActs: [String: Int] = [:]
    static let namesEn = ["Aren", "Bela", "Cato", "Dara", "Elin", "Faro", "Gwen", "Hale", "Iris", "Joss", "Kira", "Lorn", "Mira", "Nico", "Orla", "Penn", "Quin", "Rhea", "Sol", "Tess", "Ulan", "Vera", "Wyn", "Yara", "Zed", "Ash", "Bryn", "Cole", "Dawn", "Eben", "Fern", "Gale"]
    static let namesZh = ["岚", "禾", "青", "石", "月", "川", "竹", "溪", "松", "雨", "晴", "木", "星", "云", "叶", "砚", "舟", "霜", "朔", "棠", "原", "薇", "风", "遥", "泽", "灰", "岭", "炭", "晓", "岩", "蕨", "澜"]
    static let clansEn = ["Oakhand", "Riverun", "Stonefield", "Moonvale", "Ashgrove", "Brightwater", "Hollowell", "Thornwick", "Greyfen", "Summerlea", "Windmere", "Deepwood"]
    static let clansZh = ["橡", "江", "石田", "月谷", "梣", "明川", "空井", "荆", "灰泽", "夏原", "风湖", "深林"]
    static let townEn = ["Moonfall", "Reedmere", "Oakrest", "Stonebrook", "Ashford", "Brightmoor", "Fernhollow", "Willowend", "Frostgate", "Dunehaven", "Mistvale", "Larkfield", "Emberly", "Pinewatch", "Saltmarsh", "Goldlea"]
    static let townZh = ["月落", "苇湖", "橡息", "石溪", "梣渡", "明泽", "蕨谷", "柳尾", "霜门", "沙港", "雾谷", "雀田", "余烬", "松望", "盐沼", "金原"]
    public static let skins = ["#fbe0cc", "#f6d2b4", "#f2c8a4", "#e6b088", "#c98a62", "#a06a46"]
    public static let hairs = ["#3a3038", "#5a3a22", "#8a5a30", "#d8b068", "#c85a3a", "#e8a0b8", "#7a8ad8"]
    public static let shirts = ["#5a8ae8", "#ee6a7a", "#58b888", "#e8c050", "#a878e0", "#58bcd0", "#f09a58", "#8a90b0", "#f0a0c0", "#88c860"]
    static let pantsList = ["#4a4a5a", "#6a5a48", "#3a4a6a", "#5a3a4a"]

    public static let text: [String: (String, String)] = [
        "born": ("%@ was born in %@", "%@ 在%@出生了"), "died_old": ("%@ died of old age (%@)", "%@ 寿终正寝（%@ 岁）"),
        "died_hunger": ("%@ starved to death (%@)", "%@ 饿死了（%@ 岁）"), "died_ill": ("%@ died of illness (%@)", "%@ 因病去世（%@ 岁）"),
        "paired": ("%@ and %@ became a couple", "%@ 和 %@ 结为伴侣"), "built": ("%@ finished a %@", "%@ 建成了一座%@"),
        "founded": ("%@ settlers from %@ founded %@", "%@ 位来自%@的开拓者建立了%@"), "arrived": ("%@ wanderers joined %@", "%@ 位流浪者加入了%@"),
        "abandoned": ("%@ has been abandoned", "%@ 已被废弃"), "tech": ("The people discovered %@", "人们掌握了%@"),
        "school": ("school", "学校"), "workshop": ("workshop", "工坊"), "factory": ("factory", "工厂"), "lab": ("research lab", "研究所"),
        "ai_center": ("AI centre", "人工智能中心"),
        "house": ("house", "房屋"), "farm": ("farm", "农田"), "well": ("well", "水井"), "lights": ("lantern square", "灯火广场"),
        "job_": ("resting", "休息"), "job_child": ("child", "孩子"), "job_elder": ("elder", "长者"), "job_forager": ("forager", "采集者"),
        "job_woodcutter": ("woodcutter", "伐木工"), "job_miner": ("stonecutter", "采石工"), "job_farmer": ("farmer", "农夫"), "job_builder": ("builder", "建筑工"),
        "t_hungry": ("I'm so hungry... the stores are empty.", "好饿……仓库已经空了。"), "t_ate": ("A good meal.", "吃了顿饱饭。"),
        "t_chat": ("Had a nice talk with %@.", "和%@聊得很开心。"), "t_quarrel": ("Argued with %@.", "和%@吵了一架。"),
        "t_love": ("%@ and I are together now.", "我和%@在一起了。"), "t_child": ("Our child %@ was born!", "我们的孩子%@出生了！"),
        "t_grief": ("I miss %@.", "我很想念%@。"), "t_built": ("We finished building a %@.", "我们把%@盖好了。"), "t_home": ("I have a home now.", "我终于有家了。"),
        "t_new_land": ("We set out to found %@.", "我们出发去建立%@。"), "t_gift": ("A traveler gave me food. Kind soul.", "一位旅人送了我食物，真是好人。"),
        "t_work_forager": ("Picking berries for the stores.", "在给仓库采浆果。"), "t_work_woodcutter": ("Felling trees. We need timber.", "在伐木，我们需要木材。"),
        "t_work_miner": ("Breaking stone.", "在采石。"), "t_work_farmer": ("Tending the wheat.", "在照料麦田。"), "t_work_builder": ("Raising walls.", "在砌墙盖房。"),
        "s_hello": ("Hello, traveler.", "你好，旅行者。"), "s_friend": ("Good to see you again, friend!", "又见面了，朋友！"),
        "s_hungry": ("Do you have anything to eat? We are short of food.", "你有吃的吗？我们的粮食不够了。"), "s_tired": ("I can barely keep my eyes open.", "我困得睁不开眼了。"),
        "s_grief": ("I lost someone dear. Forgive my mood.", "我失去了亲人，请原谅我的情绪。"), "s_preg": ("We are expecting a child!", "我们要有孩子了！"),
        "s_nohome": ("I sleep by the fire for now. We are building more houses.", "我暂时睡在篝火旁，大家正在盖更多的房子。"),
        "s_child": ("Wanna play? I'm %@!", "要一起玩吗？我 %@ 岁啦！"),
        "s_elder": ("I have seen %@ winters. This village grew from a single campfire.", "我已经度过了 %@ 个冬天。这个村子是从一堆篝火发展起来的。"),
        "s_town": ("%@ has %@ people and %@ houses now.", "%@现在有 %@ 人、%@ 座房屋。"),
    ]

    /// Technologies the civilisation discovers on its own, in order.
    /// (key, English, Chinese, research cost)
    public static let techs: [(String, String, String, Double)] = [
        ("farming", "Farming", "农耕", 80), ("masonry", "Masonry", "石工", 180), ("writing", "Writing", "文字", 320),
        ("metalwork", "Metalworking", "冶金", 520), ("machinery", "Machinery", "机械", 840), ("electricity", "Electricity", "电力", 1300),
        ("manufacturing", "Advanced manufacturing", "先进制造", 1900), ("computing", "Computing", "计算机", 2600),
        ("ai", "Artificial intelligence", "人工智能", 3600),
    ]
    /// Buildings a technology unlocks: (tech key, building type, minimum population).
    static let techBuildings: [(String, String, Int)] = [
("masonry", "tavern", 12), ("masonry", "warehouse", 10), ("metalwork", "mine", 12), ("writing", "school", 10), ("metalwork", "workshop", 12), ("manufacturing", "factory", 14), ("computing", "lab", 14), ("ai", "ai_center", 14),
    ]
    /// Technology belongs to nations. `techCount` is the most advanced nation's level
    /// (what the HUD shows); inside settlement logic `has` asks the nation in charge.
    public var techCount: Int { realm.nations.map { $0.techCount }.max() ?? legacyTech }
    public var research: Double { realm.nations.max(by: { $0.techCount < $1.techCount })?.research ?? 0 }
    var legacyTech = 0
    // transport (transient: worked out again every step)
    var trackHold: [Int64: Int] = [:]
    var congestion: [Int64: Int] = [:]
    var vehicleBuckets: [Int64: [Vehicle]] = [:]
    public var vehicleEvents: [VehicleEvent] = []
    var trafficT = 0.0, workT = 0.0, errandT = 0.0
    var techCtx = 0
    /// Start a world in a later era: the first `n` technologies are already known.
    public func grantTech(_ n: Int) {
        legacyTech = max(legacyTech, min(Society.techs.count, n))
        for k in realm.nations.indices { realm.nations[k].techCount = max(realm.nations[k].techCount, legacyTech) }
    }

    public func has(_ tech: String) -> Bool {
        guard let i = Society.techs.firstIndex(where: { $0.0 == tech }) else { return false }
        if techCtx > 0, let n = realm.nation(techCtx) { return i < n.techCount }
        return i < techCount
    }
    public func techName(_ i: Int) -> String { i < 0 || i >= Society.techs.count ? "" : (zh ? Society.techs[i].2 : Society.techs[i].1) }
    /// 0...1 progress towards the next technology (1 when everything is known).
    public var researchProgress: Double { techCount >= Society.techs.count ? 1 : research / Society.techs[techCount].3 }
    func researchRate(of s: Settlement) -> Double {
        let adults = Double(s.members.count) * 0.7
        let boost = 1.0 + 0.6 * Double(s.count("school", done: true)) + 1.2 * Double(s.count("lab", done: true)) + 2.5 * Double(s.count("ai_center", done: true))
        return adults * 0.003 * boost
    }
    /// Research points per second produced by the whole world right now.
    public var researchRate: Double { settlements.values.filter { !$0.abandoned }.reduce(0) { $0 + researchRate(of: $1) } }

    func advanceResearch(_ dt: Double) {
        let cfg = realm.cfg
        for k in realm.nations.indices {
            let id = realm.nations[k].id
            if realm.nations[k].techCount >= Society.techs.count { continue }
            var rate = 0.0
            for s in towns(of: id) { rate += researchRate(of: s) }          // in id order: the same sum every run
            // knowledge spreads: nations behind the leader catch up faster; a unified era shares everything
            rate *= legendBoost(id, .research) * governance(id) * cfg.researchScale * (realm.nations[k].techCount < techCount ? cfg.catchUp : 1) * (realm.era == 1 ? cfg.unityResearch : 1)
            if realm.active("breakthrough", id, world.time) { rate *= cfg.breakthroughBoost }
            realm.nations[k].research += rate * dt
            while realm.nations[k].techCount < Society.techs.count && realm.nations[k].research >= Society.techs[realm.nations[k].techCount].3 {
                realm.nations[k].research -= Society.techs[realm.nations[k].techCount].3
                realm.nations[k].techCount += 1
                let first = realm.nations[k].techCount > legacyTech
                legacyTech = max(legacyTech, realm.nations[k].techCount)
                if first { emit("tech", [techName(realm.nations[k].techCount - 1)], towns(of: id).first?.center.center ?? .zero) }
                for s in settlements.values { s.planT = 0 }
            }
        }
    }

    /// Advanced manufacturing and AI change how a village works.
    func automation(_ s: Settlement, _ dt: Double) {
        let factories = Double(s.count("factory", done: true))
        if factories > 0 { s.wood += 0.03 * factories * dt; s.stone += 0.02 * factories * dt }
        if s.count("ai_center", done: true) > 0 {
            // AI-run farms: ripe wheat is harvested and replanted without anyone walking there
            s.aiAcc += dt
            if s.aiAcc >= 4 {
                s.aiAcc = 0
                for b in s.buildings where b.type == "farm" && b.done {
                    for dy in 0..<b.h { for dx in 0..<b.w where world.tile(2, b.x + dx, b.y + dy) == T["wheat_2"] {
                        world.setTile(2, b.x + dx, b.y + dy, T["wheat_0"]!)
                        s.food += 4
                    } }
                }
            }
        }
    }

    public let world: OpenWorld
    let content = Content.shared
    public var zh = false
    public var rng: RNG
    public internal(set) var agents: [Int: Agent] = [:]
    public internal(set) var settlements: [Int: Settlement] = [:]
    var nextID = 1, nextSID = 1, nextBID = 1
    public var minPopulation = 100
    /// Three nations, their wars and the player's standing (see Realm.swift).
    public var realm = Realm()
    var pendingFX: [WorldFX] = []
    var pressed = Set<TilePos>()
    var sprung: [TilePos] = []
    /// The underground layer, once someone has gone down.
    public internal(set) var under: OpenWorld?
    /// The open lands below, as last read from the nations (refreshed when their digging moves on).
    var underlandCache: (stamp: Int, zones: [UnderlandZone])?
    /// The same for the deep levels (by level, 2 ... 8).
    var deepCache: [Int: (stamp: Int, zones: [UnderlandZone])] = [:]
    /// Where each regional city's town will stand when it is shown (worked out once, for the map and for
    /// showing it: the map's mark and the town are in the same place). Not saved: worked out again.
    var citySites: [Int: TilePos] = [:]
    /// The deep levels under the underground (by depth 2 ... 8), made on first use.
    public internal(set) var deeps: [Int: OpenWorld] = [:]
    /// What `digDeep` last did, by level (a level in which nothing has moved costs nothing).
    var deepDone: [Int: Int] = [:]
    /// Where and how far the underlands were last carved into chunks already in use (so an unchanged hour costs nothing).
    var underlandDone: Int?
    /// Storeys above the surface, by number (1, 2, ...), created as someone builds up to them.
    public internal(set) var storeys: [Int: OpenWorld] = [:]
    var wardActive = false
    /// The nation that has just taken the traveller prisoner (read once by the scene).
    var travellerCaptor: Int?
    /// Where the player is, so companions can follow. Set by the scene; never saved.
    public var viewer: Vec2?
    /// Where the traveller has walked to (set by the game, not by the camera): regions around it are found.
    /// Saved in the civilisation layer as regions found, so it never needs saving itself.
    public var explorer: TilePos?
    public var stats = SocietyStats()
    public internal(set) var log: [(t: Double, text: String)] = []
    public var onEvent: ((String, String, Vec2) -> Void)?
    var hourAcc = 0.0, migrAcc = 0.0
    /// Simulation steps taken since this society was made (drives the spatial index).
    public private(set) var tickCount = 0
    /// Heavy town jobs run in the last step, and how many due ones had to wait for a later step.
    public private(set) var heavyLast = 0, heavyDeferred = 0
    var agentGrid = SpatialGrid()
    /// Agents were moved or removed outside a simulation step (a law, a cheat): rebuild the index.
    public func invalidateGrid() { agentGrid = SpatialGrid() }
    var T: [String: UInt8] = [:]

    public init(world: OpenWorld, seed: Int) {
        self.world = world
        rng = RNG(seed: seed)
        for k in ["tree_oak", "rock", "berry_bush", "berry_bush_empty", "wheat_0", "wheat_2", "farmland", "campfire", "chest", "crate",
                  "cobble_road", "path", "grave", "cactus"] { T[k] = content.tid(k) }
        world.onTileChanged.append { [weak self] x, y, _, _, _ in
            guard let self = self else { return }
            let t = TilePos(x, y)
            for s in self.settlements.values where s.nav != nil && s.inArea(t) {
                s.nav!.solid[(y - s.origin.y) * Settlement.span + (x - s.origin.x)] = self.world.blocked(x, y)
            }
        }
    }

    public func tx(_ key: String, _ args: [String] = []) -> String {
        guard let p = Society.text[key] ?? Society.realmText[key] ?? Society.familyText[key] ?? Society.legendText[key] ?? Society.battleText[key] else { return key }
        var s = zh ? p.1 : p.0
        for a in args { if let r = s.range(of: "%@") { s.replaceSubrange(r, with: a) } }
        return s
    }

    func emit(_ key: String, _ args: [String], _ pos: Vec2, nations: [Int] = [], city: Int? = nil, cause: String = "", result: String = "") {
        let t = tx(key, args)
        chronicle(key, t, pos, nations: nations, city: city, cause: cause, result: result)
        log.append((world.time, t))
        if log.count > realm.cfg.maxLog { log.removeFirst(log.count - realm.cfg.maxLog) }
        onEvent?(key, t, pos)
    }

    public func trimLog(_ n: Int) { if log.count > n { log.removeFirst(log.count - n) } }

    // MARK: setup
    @discardableResult func newAgent(_ s: Settlement, age: Double, female: Bool) -> Agent {
        let a = Agent()
        a.id = nextID; nextID += 1
        let ni = rng.index(Society.namesEn.count), ci = rng.index(Society.clansEn.count)
        a.nameEn = Society.namesEn[ni]; a.nameZh = Society.namesZh[ni]
        a.clanEn = Society.clansEn[ci]; a.clanZh = Society.clansZh[ci]
        a.female = female
        a.birth = world.time - age * MP.year
        a.sid = s.id
        a.dil = rng.range(0.2, 1.0); a.soc = rng.range(0.2, 1.0)
        a.look.skin = Society.skins[rng.index(Society.skins.count)]
        a.look.hair = Society.hairs[rng.index(Society.hairs.count)]
        a.look.shirt = Society.shirts[rng.index(Society.shirts.count)]
        a.look.pants = Society.pantsList[rng.index(Society.pantsList.count)]
        a.look.style = rng.index(4)
        a.look.model = CharacterModels.landPick(MP.h2(world.seed &+ 6060, a.id, 0))     // by the id: the dice stay as they were
        a.hunger = rng.range(0, 0.4); a.energy = rng.range(0.6, 1.0); a.social = rng.range(0, 0.6)
        a.thinkT = rng.unit() * 1.5
        let t = world.findFree(near: s.center + TilePos(rng.int(-5, 5), rng.int(2, 6)), maxR: 6)
        a.pos = t.center; a.prevPos = a.pos
        agents[a.id] = a
        s.members.append(a.id)
        return a
    }

    /// Towns stand farther apart in new worlds (with oceans): 1.6 times the old spacing.
    public var townSpread: Double { world.gen.oceans ? 1.6 : 1 }

    @discardableResult public func foundSettlement(_ center: TilePos) -> Settlement {
        let s = Settlement()
        s.id = nextSID; nextSID += 1
        let ni = (s.id - 1) % Society.townEn.count
        let suffix = s.id <= Society.townEn.count ? "" : " \(1 + (s.id - 1) / Society.townEn.count)"
        s.nameEn = Society.townEn[ni] + suffix; s.nameZh = Society.townZh[ni] + suffix
        s.center = center
        s.founded = world.time; s.lastFound = world.time
        settlements[s.id] = s
        attach(s)
        for dy in -2...2 { for dx in -2...2 {
            let x = center.x + dx, y = center.y + dy
            // only what grows or lies there is cleared: anything built (by the player or anyone) stays (Damage.swift)
            if let d = content.tile(world.tile(2, x, y)), d.built { continue }
            world.setTile(2, x, y, 0); world.setTile(3, x, y, 0)
            if world.isLand(x, y) && dx * dx + dy * dy <= 5 { world.setTile(1, x, y, T["cobble_road"]!) }
        } }
        world.setTile(2, center.x, center.y, T["campfire"]!)
        world.setTile(2, center.x - 2, center.y - 2, T["chest"]!)
        world.setTile(2, center.x + 2, center.y - 2, T["crate"]!)
        return s
    }

    func attach(_ s: Settlement) {
        let cx = s.center.x >> 5, cy = s.center.y >> 5
        s.origin = TilePos((cx - 1) * 32, (cy - 1) * 32)
        for dy in -1...1 { for dx in -1...1 { world.pin(cx + dx, cy + dy) } }
        let nav = PathGrid(size: Settlement.span)
        for y in 0..<Settlement.span { for x in 0..<Settlement.span {
            nav.solid[y * Settlement.span + x] = world.blocked(s.origin.x + x, s.origin.y + y)
        } }
        s.nav = nav
        s.resT = 0
    }

    func detach(_ s: Settlement) {
        let cx = s.center.x >> 5, cy = s.center.y >> 5
        for dy in -1...1 { for dx in -1...1 { world.unpin(cx + dx, cy + dy) } }
        s.nav = nil
    }

    public func bootstrap(origin: TilePos, villages: Int = 4, per: Int = 30) {
        realm.storeySet = realm.storeySet ?? []          // a world made now keeps the exact list of storeys built on
        var centers: [TilePos] = []
        for i in 0..<villages {
            let from = centers.isEmpty ? origin : centers[rng.index(centers.count)]
            var p = world.findSite(from: from, minR: centers.isEmpty ? 0 : 70 * townSpread, maxR: centers.isEmpty ? 40 : 140 * townSpread, salt: 900 + i * 7, avoid: centers, avoidDist: 64 * townSpread)
            if p.isNone { p = world.findSite(from: origin, minR: 0, maxR: 900 * townSpread, salt: 990 + i, avoid: centers, avoidDist: 64 * townSpread) }
            if p.isNone { continue }
            centers.append(p)
            let s = foundSettlement(p)
            s.food = Double(per) * 8; s.wood = 30; s.stone = 6
            var men: [Agent] = [], women: [Agent] = []
            for n in 0..<per {
                let r = rng.unit()
                let age = r < 0.22 ? rng.range(0, 13) : (r < 0.82 ? rng.range(16, 45) : rng.range(45, 72))
                let a = newAgent(s, age: age, female: n % 2 == 0)
                if age >= 20 && age < 50 { if a.female { women.append(a) } else { men.append(a) } }
            }
            for i2 in 0..<(min(men.count, women.count) / 2) { pair(men[i2], women[i2], announce: false) }
        }
        foundNations()
    }

    // MARK: tick
    public func tick(_ dt: Double) {
        if realm.liftBox != nil { playerLiftAssist(); liftsStep(dt) }
        if realm.transportBox != nil { transportTick(dt) }
        if realm.battleBox != nil { battleTick(dt) }
        let growDay = Int(world.time / MP.daySeconds)
        if realm.growDay == nil { realm.growDay = growDay } else if growDay > realm.growDay! { realm.growDay = growDay; cityGrowthDay(); if realm.gachaBox != nil { gachaDaily(); nationsSummonDaily() } }
        let growHour = Int(world.time / (MP.daySeconds / 24))
        if realm.growHour == nil { realm.growHour = growHour } else if growHour > realm.growHour! { realm.growHour = growHour; favorHour(); cityGrowthHour() }
        world.advance(dt)
        tickCount += 1
        // planning and resource scans are the heavy part of a town's work. When many fall due together
        // (a load, a new year of founding) they are spread over the next steps, most overdue first.
        // The cap depends only on the simulation, never on the frame time, so runs stay reproducible,
        // and it is always above the average demand, so no town is planned less often over time.
        let live = settlements.values.filter { !$0.abandoned }.sorted { $0.id < $1.id }
        for s in live { s.planT -= dt }
        let planCap = max(2, Int((dt * Double(live.count) / 6 * 1.5).rounded(.up)))
        let scanCap = max(1, Int((dt * Double(live.count) / 25 * 1.5).rounded(.up)))
        let planNow = Set(live.filter { $0.planT <= 0 }.sorted { $0.planT != $1.planT ? $0.planT < $1.planT : $0.id < $1.id }.prefix(planCap).map { $0.id })
        let scanNow = Set(live.filter { world.time >= $0.resT }.sorted { $0.resT != $1.resT ? $0.resT < $1.resT : $0.id < $1.id }.prefix(scanCap).map { $0.id })
        heavyLast = planNow.count + scanNow.count
        heavyDeferred = live.filter { $0.planT <= 0 }.count - planNow.count + live.filter { world.time >= $0.resT }.count - scanNow.count
        for s in live {
            techCtx = s.nation ?? 0
            if planNow.contains(s.id) { s.planT = 6; plan(s) }
            if scanNow.contains(s.id) { s.resT = world.time + 25; scan(s) }
            automation(s, dt)
        }
        techCtx = 0
        advanceResearch(dt)
        for id in agents.keys.sorted() { if let a = agents[id], a.alive { update(a, dt) } }
        techCtx = 0
        realmTick(dt)
        hourAcc += dt
        while hourAcc >= Society.hour { hourAcc -= Society.hour; hourly(); realmHourly() }
        migrAcc += dt
        if migrAcc >= MP.year * 0.1 {
            migrAcc = 0
            immigration()
            for s in settlements.values where !s.abandoned { world.survey(center: TilePos(s.center.x >> 5, s.center.y >> 5), count: 24) }
            world.maintain()
        }
    }

    public var livingSettlements: Int { settlements.values.filter { !$0.abandoned }.count }

    // MARK: settlement brain
    func scan(_ s: Settlement) {
        var trees: [TilePos] = [], rocks: [TilePos] = [], berries: [TilePos] = []
        // resources nobody could reach are ignored for a while instead of being retried forever
        if world.time > s.unreachT { s.unreachable.removeAll(); s.unreachT = world.time + 600 }
        let inner = 6
        for y in inner..<(Settlement.span - inner) { for x in inner..<(Settlement.span - inner) {
            let wx = s.origin.x + x, wy = s.origin.y + y
            let o = world.tile(2, wx, wy)
            if o == 0 || s.unreachable.contains(TilePos(wx, wy)) { continue }
            if o == T["berry_bush"] { berries.append(TilePos(wx, wy)) }
            else if o == T["rock"] { rocks.append(TilePos(wx, wy)) }
            else if let t = content.tile(o), t.natural && (t.big || o == T["cactus"]) { trees.append(TilePos(wx, wy)) }
        } }
        s.trees = trees; s.rocks = rocks; s.berries = berries
        s.claims = s.claims.filter { agents[$0.value] != nil }
    }

    func footprintOK(_ s: Settlement, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> Bool {
        if !s.inArea(TilePos(x - 2, y - 2)) || !s.inArea(TilePos(x + w + 2, y + h + 2)) { return false }
        for b in s.buildings where x - 1 < b.x + b.w && x + w + 1 > b.x && y - 1 < b.y + b.h && y + h + 1 > b.y { return false }
        for yy in (y - 1)...(y + h) { for xx in (x - 1)...(x + w) {
            if !world.isLand(xx, yy) { return false }
            let g = world.tile(0, xx, yy)
            if content.tile(g)?.built == true || g == T["farmland"] { return false }
            let o = world.tile(2, xx, yy)
            if o != 0, content.tile(o)?.natural == false { return false }
            // never on a street, railway or any other way, nor on land kept for one
            if realm.transportBox != nil && (wayKind(at: TilePos(xx, yy)) != nil || isCorridor(TilePos(xx, yy))) { return false }
        } }
        return true
    }

    func freeSlot(_ s: Settlement, _ w: Int, _ h: Int, type: String = "house") -> TilePos {
        var cands: [TilePos] = []
        for gy in -4...4 { for gx in -4...4 where gx != 0 || gy != 0 { cands.append(TilePos(gx, gy)) } }
        // each kind of city has its own plan: strongholds put their soldiers on the side facing the enemy,
        // farming towns ring themselves with fields, traders keep the market on the square, the palace stands
        // on it. Houses and workshops fill in nearest the centre (workshops placed towards the rocks starved
        // the mines in the long-run tests, so industry keeps to the centre).
        let score = slotScore(s, type)
        let ranked = cands.map { ($0, score($0)) }.sorted { $0.1 != $1.1 ? $0.1 < $1.1 : ($0.0.y * 16 + $0.0.x) < ($1.0.y * 16 + $1.0.x) }
        for (g, _) in ranked {
            let key = "\(g.x),\(g.y)"
            if s.usedSlots.contains(key) { continue }
            let x = s.center.x + g.x * 9 - w / 2, y = s.center.y + g.y * 8 - h / 2
            // never over the flag pole on the square (a life-sized hall is wider than its slot); the slot stays
            // free for something smaller
            let pole = s.center + TilePos(0, -3)
            if pole.x >= x && pole.x < x + w && pole.y >= y && pole.y < y + h { continue }
            s.usedSlots.insert(key)
            if footprintOK(s, x, y, w, h) { return TilePos(x, y) }
        }
        return .none
    }

    static let militaryTypes: Set<String> = ["barracks", "watchtower", "fortress"]

    /// Lower is better. Depends only on the town, its neighbours and its rocks, so it is reproducible.
    func slotScore(_ s: Settlement, _ type: String) -> (TilePos) -> Double {
        let focus = cityFocus(s)
        func toward(_ p: TilePos?) -> (Double, Double) {
            guard let p = p else { return (0, 0) }
            let d = Vec2(Double(p.x - s.center.x), Double(p.y - s.center.y))
            return d.length < 1 ? (0, 0) : (d.x / d.length, d.y / d.length)
        }
        var bias: (TilePos) -> Double = { _ in 0 }
        if Society.militaryTypes.contains(type) {
            let enemy = settlements.values.filter { !$0.abandoned && $0.nation != s.nation }
                .min { let a = ($0.center - s.center).lengthSquared, b = ($1.center - s.center).lengthSquared; return a != b ? a < b : $0.id < $1.id }
            let e = toward(enemy?.center)
            bias = { g in -6 * (Double(g.x) * e.0 + Double(g.y) * e.1) }
        } else if type == "farm" || type == "granary" || type == "windmill" {
            if focus == "agricultural" { return { g in 40 - Double(g.lengthSquared) } }      // the outer ring is the field belt
            bias = { _ in 3 }
        } else if type == "market" || type == "palace" {
            return { g in Double(g.lengthSquared) * 0.5 - 10 }                                  // on the square
        }
        return { g in Double(g.lengthSquared) + bias(g) }
    }

    @discardableResult func queue(_ s: Settlement, _ type: String) -> Bool {
        let b = Building()
        b.type = type
        var w = type == "house" ? 7 : (type == "farm" ? 12 : 6), h = type == "farm" ? 8 : (type == "house" ? 6 : 5)     // a house 14 x 12 m, a field 24 x 16 m
        if let spec = Society.roomSpecs[type] ?? Society.landmarkSpecs[type] { w = spec.w; h = spec.h }
        var pos = TilePos(0, 0)
        if type == "well" {
            pos = s.center + TilePos(3, 3); w = 1; h = 1
            b.cells = [BuildCell(dx: 0, dy: 0, layer: 2, key: "", wood: 0, stone: 0), BuildCell(dx: 0, dy: 0, layer: 2, key: "well", wood: 0, stone: 8)]
        } else if type == "lights" {
            pos = s.center + TilePos(-4, -4); w = 9; h = 9
            for c in [(0, 0), (8, 0), (0, 8), (8, 8)] {
                b.cells.append(BuildCell(dx: c.0, dy: c.1, layer: 2, key: "", wood: 0, stone: 0))
                b.cells.append(BuildCell(dx: c.0, dy: c.1, layer: 2, key: "lantern_post", wood: 2, stone: 1))
            }
        } else {
            pos = freeSlot(s, w, h, type: type)
            if pos.isNone { return false }
            for dy in 0..<h { for dx in 0..<w {
                if world.tile(2, pos.x + dx, pos.y + dy) != 0 { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: "", wood: 0, stone: 0)) }
                if world.tile(3, pos.x + dx, pos.y + dy) != 0 { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 3, key: "", wood: 0, stone: 0)) }
            } }
        }
        if type == "farm" {
            for dy in 0..<h { for dx in 0..<w { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 0, key: "farmland", wood: 0, stone: 0)) } }
            for dy in 0..<h { for dx in 0..<w { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: "wheat_0", wood: 0, stone: 0)) } }
            b.door = pos + TilePos(w / 2, h)
        } else if type == "house" {
            b.cap = 4
            let stone = has("masonry") && s.stone > 24
            let wall = stone ? "wall_stone" : "wall_wood"
            let cx = pos.x + w / 2, cy = pos.y + h / 2
            // the door in the middle of the side facing the town's centre
            var dd = TilePos(w / 2, h - 1), out = TilePos(0, 1)
            if abs(s.center.y - cy) >= abs(s.center.x - cx) {
                if s.center.y < cy { dd = TilePos(w / 2, 0); out = TilePos(0, -1) }
            } else {
                dd = s.center.x < cx ? TilePos(0, h / 2) : TilePos(w - 1, h / 2)
                out = s.center.x < cx ? TilePos(-1, 0) : TilePos(1, 0)
            }
            for dy in 1..<(h - 1) { for dx in 1..<(w - 1) { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 0, key: "wood_floor", wood: 0, stone: 0)) } }
            for dy in 0..<h { for dx in 0..<w where dx == 0 || dy == 0 || dx == w - 1 || dy == h - 1 {
                if TilePos(dx, dy) == dd { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: "door_wood", wood: 1, stone: 0)) }
                else { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: wall, wood: stone ? 0 : 1, stone: stone ? 1 : 0)) }
            } }
            let farY = out.y < 0 ? h - 2 : 1                    // the far side from the door
            let farX = out.x < 0 ? w - 2 : 1
            // inside: two beds against the far wall, a table with chairs and a flower pot (from offcuts: only the
            // beds take timber; the kitchens, stores and books of a town are in its own buildings); nothing right
            // behind the door
            let inside = dd + TilePos(-out.x, -out.y)
            var taken: Set<TilePos> = [inside, TilePos(1, h / 2), TilePos(w - 2, h / 2)]
            func put(_ x: Int, _ y: Int, _ key: String, wood: Double) {
                let t = TilePos(x, y)
                guard x > 0, y > 0, x < w - 1, y < h - 1, !taken.contains(t) else { return }
                taken.insert(t)
                b.cells.append(BuildCell(dx: x, dy: y, layer: 2, key: key, wood: wood, stone: 0))
            }
            put(farX, farY, "bed", wood: 2); put(w - 1 - farX, farY, "bed", wood: 2)
            let midY = h / 2, midX = w / 2
            put(midX, midY, "table", wood: 0); put(midX - 1, midY, "chair", wood: 0); put(midX + 1, midY, "chair", wood: 0)
            put(midX - 1, farY, "flower_pot", wood: 0)          // (the middle of each end wall stays free: a stair up goes there)
            // the front: windows either side of the door (glass when the town builds in stone)
            if stone {
                b.cells = b.cells.map { c in
                    guard c.layer == 2, c.key == wall else { return c }
                    let alongFront = (out.y != 0 && c.dy == dd.y && abs(c.dx - dd.x) == 2) || (out.x != 0 && c.dx == dd.x && abs(c.dy - dd.y) == 2)
                    var c2 = c; if alongFront { c2.key = "wall_glass" }; return c2
                }
            }
            b.door = pos + dd + out
        }
        if let spec = Society.roomSpecs[type] ?? Society.landmarkSpecs[type] {
            let wallKey = styledWall(s, spec.wall)
            // public buildings: a walled room facing the square with its signature equipment; the door is
            // on the side towards the centre, like a house's, so the way in is where the art shows it
            let cx = pos.x + w / 2, cy = pos.y + h / 2
            var dd = TilePos(w / 2, h - 1), out = TilePos(0, 1)
            if abs(s.center.y - cy) >= abs(s.center.x - cx) {
                if s.center.y < cy { dd = TilePos(w / 2, 0); out = TilePos(0, -1) }
            } else {
                dd = s.center.x < cx ? TilePos(0, h / 2) : TilePos(w - 1, h / 2)
                out = s.center.x < cx ? TilePos(-1, 0) : TilePos(1, 0)
            }
            for dy in 1..<(h - 1) { for dx in 1..<(w - 1) { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 0, key: spec.floor, wood: 0, stone: 0)) } }
            for dy in 0..<h { for dx in 0..<w where dx == 0 || dy == 0 || dx == w - 1 || dy == h - 1 {
                if TilePos(dx, dy) == dd { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: "door_wood", wood: 1, stone: 0)) }
                else { b.cells.append(BuildCell(dx: dx, dy: dy, layer: 2, key: wallKey, wood: wallKey == "wall_wood" || wallKey == "fence" ? 1 : 0, stone: wallKey == "wall_wood" || wallKey == "fence" ? 0 : 1)) }
            } }
            let inside = dd + TilePos(-out.x, -out.y)
            for f in spec.items where f.0 < w - 1 && f.1 < h - 1 {
                // nothing is put right behind the door, so the entrance is never blocked
                if TilePos(f.0, f.1) == inside { continue }
                let key = f.2 == "banner" ? "banner_\(Society.bannerTile(s.nation ?? 1))" : f.2
                b.cells.append(BuildCell(dx: f.0, dy: f.1, layer: 2, key: key, wood: 2, stone: 2))
            }
            b.door = pos + dd + out
        }
        b.id = nextBID; nextBID += 1
        b.x = pos.x; b.y = pos.y; b.w = w; b.h = h
        b.style = s.nation
        s.buildings.append(b)
        return true
    }

    struct RoomSpec { let w: Int, h: Int, wall: String, floor: String, items: [(Int, Int, String)] }
    static let roomSpecs: [String: RoomSpec] = [
"tavern": RoomSpec(w: 8, h: 6, wall: "wall_wood", floor: "wood_floor", items: [(1, 1, "barrel"), (2, 2, "table"), (4, 2, "chair"), (4, 1, "kitchen")]),
        // a church 20 x 28 m: the altar at the far end with lamps and flowers, two rows of pews down the nave
        "church": RoomSpec(w: 10, h: 14, wall: "wall_stone", floor: "stone_floor", items: [(5, 1, "altar"), (4, 1, "flower_pot"), (6, 1, "flower_pot"), (1, 1, "lantern_post"), (8, 1, "lantern_post"),
            (2, 4, "chair"), (3, 4, "chair"), (6, 4, "chair"), (7, 4, "chair"), (2, 6, "chair"), (3, 6, "chair"), (6, 6, "chair"), (7, 6, "chair"),
            (2, 8, "chair"), (3, 8, "chair"), (6, 8, "chair"), (7, 8, "chair"), (2, 10, "chair"), (3, 10, "chair"), (6, 10, "chair"), (7, 10, "chair")]),
        "warehouse": RoomSpec(w: 8, h: 6, wall: "wall_wood", floor: "wood_floor", items: [(1, 1, "chest"), (2, 1, "chest"), (4, 1, "crate"), (1, 3, "crate"), (4, 3, "barrel")]),
        "mine": RoomSpec(w: 6, h: 5, wall: "wall_stone", floor: "stone_floor", items: [(2, 2, "stairs_down"), (4, 1, "crate"), (1, 1, "torch")]),
        "school": RoomSpec(w: 8, h: 6, wall: "wall_stone", floor: "wood_floor", items: [(1, 1, "bookshelf"), (2, 2, "desk"), (4, 2, "desk")]),
        "workshop": RoomSpec(w: 8, h: 6, wall: "wall_wood", floor: "stone_floor", items: [(1, 1, "anvil"), (4, 1, "workbench"), (3, 2, "furnace")]),
        "factory": RoomSpec(w: 12, h: 8, wall: "wall_brick", floor: "stone_floor", items: [(1, 1, "chimney"), (3, 1, "machine"), (5, 1, "machine"), (2, 3, "machine"), (6, 3, "crate")]),
        "lab": RoomSpec(w: 8, h: 6, wall: "wall_stone", floor: "stone_floor", items: [(1, 1, "server"), (4, 1, "server"), (2, 2, "desk")]),
        "ai_center": RoomSpec(w: 12, h: 8, wall: "wall_stone", floor: "stone_floor", items: [(1, 1, "server"), (2, 1, "server"), (5, 1, "server"), (6, 1, "antenna"), (3, 3, "ai_core")]),
    ]

    /// Household id: couples share one, children belong to a parent's, everyone else has their own.
    func household(_ a: Agent, _ now: Double) -> Int {
        if a.age(now) < 16 {
            for pid in [a.mother, a.father] where pid != 0 {
                if let p = agents[pid], p.sid == a.sid { return household(p, now) }
            }
        }
        if a.partner != 0, let p = agents[a.partner], p.sid == a.sid { return min(a.id, p.id) }
        return a.id
    }

    func plan(_ s: Settlement) {
        let living = s.members.compactMap { agents[$0] }
        s.members = living.map { $0.id }
        if living.isEmpty {
            s.abandoned = true
            detach(s)
            emit("abandoned", [s.name(zh: zh)], s.center.center)
            return
        }
        let pop = living.count
        let now = world.time
        s.food = min(s.food, 40 + Double(pop) * 14 + realm.cfg.granaryFood * Double(s.count("granary", done: true)))
        var workers = living.filter { $0.stage(now) == "adult" && !$0.travelling && $0.legion == nil && $0.refugee == nil }
        // households: every family gets a house of its own
        var households: [Int: [Agent]] = [:]
        for a in living { households[household(a, now), default: []].append(a) }
        let houses = s.buildings.filter { $0.type == "house" }
        for b in houses where b.owner != nil && households[b.owner!] == nil { b.owner = nil }
        for b in houses {
            b.residents = []
            if let up = b.upstairs { let keep = up.filter { households[$0] != nil }; b.upstairs = keep.isEmpty ? nil : keep }
        }
        for hid in households.keys.sorted() {
            let members = households[hid]!
            var hb = houses.first { $0.owner == hid || ($0.upstairs ?? []).contains(hid) }
            if hb == nil, let free = houses.first(where: { $0.done && $0.owner == nil }) { free.owner = hid; hb = free }
            // no house of their own: a storey of someone else's, where one stands empty
            if hb == nil, let up = houses.first(where: { $0.done && ($0.upstairs ?? []).count < ($0.levels ?? 1) - 1 }) { up.upstairs = (up.upstairs ?? []) + [hid]; hb = up }
            for m in members where m.home != -3 {                 // (those living in a landmark keep their bed there)
                let newHome = (hb?.done ?? false) ? hb!.id : -1
                if newHome >= 0 && m.home != newHome { m.think(now, "t_home") }
                m.home = newHome
            }
            hb?.residents += members.map { $0.id }
        }
        // beds anyone built on a proper floor take in those still without a house
        var spare = s.freeBeds.count
        for a in living where a.home == -2 { a.home = -1 }
        for a in living where a.home == -1 && spare > 0 { a.home = -2; spare -= 1 }
        let homeless = living.filter { $0.home == -1 }.count
        let open = s.buildings.filter { !$0.done }.count
        if open < 2 {
            let farmsWanted = Int((Double(pop) / (has("farming") ? 12 : 9)).rounded(.up))
            if s.count("farm") < farmsWanted && s.count("farm") * 3 <= s.count("house") { queue(s, "farm") }
            // a capital with a roof for most of its people raises its palace before more houses
            else if isCapital(s) && s.count("palace") == 0 && has("masonry") && pop >= 12 && houses.count * 2 >= households.count && s.wood >= 20 { queue(s, "palace") }
            // not enough homes: once the town has a few houses it builds upwards (a storey on the lowest
            // finished house, paid in wood and stone) rather than spreading; else another house on the ground
            else if houses.reduce(0, { $0 + ($1.levels ?? 1) }) < households.count && homeless > 0 {
                if !(houses.count >= 4 && addStorey(s, houses)) { queue(s, "house") }
            }
            else if pop >= 14 && s.count("well") == 0 { queue(s, "well") }
            else if (pop >= 22 || has("electricity")) && s.count("lights") == 0 { queue(s, "lights") }
            else if let tb = Society.techBuildings.first(where: { has($0.0) && pop >= $0.2 && s.count($0.1) == 0 }) { queue(s, tb.1) }
            else if let lm = wantedLandmark(s, pop: pop), s.wood >= 20 { queue(s, lm) }
            // a church once the town has its workshops and landmarks under way (it never holds those back)
            else if pop >= 30 && s.count("church") == 0 && s.wood >= 20 { queue(s, "church") }
        }
        let n = workers.count
        let project = s.activeProject
        var needWood = 10.0, needStone = 4.0
        if let p = project, p.next < p.cells.count { for i in p.next..<p.cells.count { needWood += p.cells[i].wood; needStone += p.cells[i].stone } }
        var quota = ["builder": 0, "woodcutter": 0, "miner": 0, "farmer": 0, "forager": 0]
        if project != nil { quota["builder"] = min(5, max(1, 1 + n / 7)) }
        quota["woodcutter"] = min(n, max(1, Int(Double(n) * (s.wood < needWood ? 0.3 : 0.1))))
        quota["miner"] = min(n, max(0, Int(Double(n) * (s.stone < needStone ? 0.18 : 0.04))))
        quota["farmer"] = min(s.count("farm", done: true) * 2, Int(Double(n) * 0.4))
        if s.food < Double(pop) * 4 {
            quota["woodcutter"] = min(quota["woodcutter"]!, 1 + n / 10)
            quota["builder"] = min(quota["builder"]!, 2)
        }
        workers.sort { $0.id < $1.id }
        var pending: [Agent] = []
        for a in workers {
            if let q = quota[a.job], q > 0 { quota[a.job] = q - 1 } else { pending.append(a) }
        }
        for a in pending {
            a.job = s.food < Double(pop) * 8 ? "forager" : (s.wood < 80 ? "woodcutter" : (project != nil ? "builder" : "forager"))
            for j in ["builder", "farmer", "woodcutter", "miner"] where quota[j]! > 0 { quota[j]! -= 1; a.job = j; break }
        }
        for a in living where a.stage(now) != "adult" { a.job = "" }
        // a town that has outgrown itself (people without a bed, or simply too many) sends settlers out to
        // found a new home on good land; a crowded nation does so sooner
        let crowded = (realm.nation(s.nation ?? 0)?.pressure ?? 0) > realm.cfg.expansionPressure
        let roofless = living.filter { $0.home == -1 && $0.stage(now) != "child" && $0.legion == nil && !$0.travelling }.count
        let full = (roofless >= 8 && pop >= 24) || pop >= (crowded ? 24 : 34)
        // not from a town under siege, nor while its nation is at war: people stay to hold what they have
        let threatened = s.siege != nil || realm.atWar(s.nation ?? 0)
        if full && !threatened && now - s.lastFound > 1.5 * MP.year && livingSettlements < world.budget.maxSettlements && agents.count < world.budget.maxAgents {
            expedition(s, living)
        }
    }

    func expedition(_ s: Settlement, _ living: [Agent]) {
        s.lastFound = world.time
        let site = homeSite(from: s.center)
        if site.isNone { return }
        var group: [Agent] = []
        let now = world.time
        func add(_ a: Agent) { if !group.contains(where: { $0 === a }) { group.append(a) } }
        for a in living {
            if group.count >= 9 { break }
            let age = a.age(now)
            if age < 17 || age > 42 || a.travelling || a.legion != nil || group.contains(where: { $0 === a }) { continue }
            add(a)
            // family goes along only if they live in this town and are free to leave
            if let p = agents[a.partner], p.sid == s.id, p.legion == nil, !p.travelling { add(p) }
            for cid in a.children { if let c = agents[cid], c.age(now) < 14, c.sid == s.id, c.legion == nil { add(c) } }
        }
        if group.count < 5 { return }
        let ns = foundSettlement(site)
        ns.nation = expeditionNation(group, s)
        let food = min(s.food * 0.3, Double(group.count) * 8), wood = min(s.wood * 0.3, 30)
        s.food -= food; s.wood -= wood
        ns.food = food + Double(group.count) * 3; ns.wood = wood + 10
        for a in group {
            move(a, to: ns)
            a.task = nil; a.path = []
            a.travelling = true
            a.travelTo = world.findFree(near: site + TilePos(rng.int(-4, 4), rng.int(2, 5)), maxR: 6).center
            a.think(now, "t_new_land", [ns.name(zh: zh)])
        }
        stats.founded += 1
        emit("founded", ["\(group.count)", s.name(zh: zh), ns.name(zh: zh)], site.center)
    }

    /// Where settlers go: of a few places on open land, the most liveable one, with water near, good soil,
    /// timber about, not too far from home.
    func homeSite(from c: TilePos) -> TilePos {
        let avoid = settlements.values.filter { !$0.abandoned }.map { $0.center }
        var best: (TilePos, Double)?
        for k in 0..<4 {
            let p = world.findSite(from: c, minR: 70 * townSpread, maxR: 190 * townSpread, salt: 2000 + nextSID * 13 + k * 101, avoid: avoid, avoidDist: 70 * townSpread)
            if p.isNone { continue }
            var score = 0.0
            var water = false
            for (dx, dy) in [(0, 30), (30, 0), (0, -30), (-30, 0), (20, 20), (-20, -20), (20, -20), (-20, 20)] {
                let e = world.gen.climate(p.x + dx, p.y + dy).0
                if e < Biome.sea || world.gen.isRiver(p.x + dx, p.y + dy, e) { water = true }
            }
            if water { score += 1 }
            let (_, temp, moist) = world.gen.climate(p.x, p.y)
            score += max(0, 1 - abs(temp - 0.55) * 1.8) + moist * 0.6
            score -= Double((p - c).lengthSquared).squareRoot() / 400
            if best == nil || score > best!.1 { best = (p, score) }
        }
        return best?.0 ?? .none
    }

    func leaveHome(_ a: Agent, _ s: Settlement) {
        if a.home >= 0, let b = s.building(a.home) { b.residents.removeAll { $0 == a.id } }
        a.bedAt = nil
        a.home = -1
    }

    func immigration() {
        if agents.count >= minPopulation || world.time < realm.immigrationHold { return }
        guard let best = settlements.values.filter({ !$0.abandoned }).min(by: { $0.members.count != $1.members.count ? $0.members.count < $1.members.count : $0.id < $1.id }) else { return }
        let n = rng.int(3, 6)
        for i in 0..<n { newAgent(best, age: rng.range(17, 34), female: i % 2 == 0).nation = best.nation }
        best.food += Double(n) * 6
        stats.immigrants += n
        emit("arrived", ["\(n)", best.name(zh: zh)], best.center.center)
    }

    // MARK: agent brain
    func update(_ a: Agent, _ dt: Double) {
        a.prevPos = a.pos
        a.moving = false
        guard let s = settlements[a.sid] else { return }
        techCtx = s.nation ?? 0
        a.fun = min(1, (a.fun ?? 0) + dt / (1.2 * MP.daySeconds))
        if world.time < a.stunUntil { return }                       // held by a word, frozen, or caught in a gravity well
        if world.time < a.followUntil, let v = viewer, a.legion == nil {
            // keeping the player company
            let to = v - a.pos
            if to.length > 26 { a.pos = a.pos + to.normalized * min(to.length - 24, Society.speed * 1.3 * dt); a.moving = true; a.facing = to.normalized }
            a.task = nil; a.path = []
            return
        }
        if let lid = a.legion, let lg = realm.legion(lid), lg.state != 0 { follow(a, lg, dt); return }
        a.hunger = min(1, a.hunger + dt / (0.45 * MP.daySeconds))
        a.social = min(1, a.social + dt / (0.6 * MP.daySeconds))
        a.grief = max(0, a.grief - dt / (1.5 * MP.year))
        if a.sleeping { a.energy = min(1, a.energy + dt / (0.3 * MP.daySeconds)) }
        else { a.energy = max(0, a.energy - dt / (0.75 * MP.daySeconds)) }
        if a.hunger >= 1 {
            a.health -= dt / (0.6 * MP.daySeconds)
            if a.health <= 0 {
                // near the traveller hunger weakens but does not kill
                if favored(town: a.sid) { a.health = 0.05 } else { die(a, "hunger"); return }
            }
        } else { a.health = min(1, a.health + dt / MP.daySeconds) }
        if a.travelling {
            let to = a.travelTo - a.pos
            let step = Society.speed * 1.2 * dt
            a.moving = true
            a.facing = to.normalized
            if to.length <= step { a.pos = a.travelTo; a.travelling = false } else { a.pos = a.pos + a.facing * step }
            return
        }
        if s.nav == nil { return }
        if a.task == nil {
            a.thinkT -= dt
            if a.thinkT > 0 { return }
            a.thinkT = (0.6 + rng.unit() * 0.8) / (1 + min(2, Double(level(of: a)) / 50))     // the experienced decide quicker
            decide(a, s)
            if a.task == nil { return }
        }
        run(a, s, dt)
    }

    func standTile(_ s: Settlement, _ a: Agent, _ target: TilePos, beside: Bool) -> TilePos {
        if !beside && !world.blocked(target.x, target.y) { return target }
        var best = TilePos.none
        var bestD = Int.max
        let me = a.pos.tile
        for d in [(0, 1), (1, 0), (-1, 0), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)] {
            let t = TilePos(target.x + d.0, target.y + d.1)
            if s.inArea(t) && !world.blocked(t.x, t.y) {
                let dd = (t - me).lengthSquared
                if dd < bestD { bestD = dd; best = t }
            }
        }
        return best
    }

    @discardableResult func go(_ a: Agent, _ s: Settlement, _ target: TilePos, _ act: String, _ dur: Double, bid: Int = 0, cell: Int = 0, beside: Bool = false) -> Bool {
        let stand = standTile(s, a, target, beside: beside)
        if stand.isNone || !s.inArea(stand) { return false }
        var from = a.pos.tile
        // (out of bed: from beside it, never sent back to the square)
        if let side = a.bedSide, world.blocked(from.x, from.y) { a.pos = side; a.prevPos = side; from = side.tile; a.bedSide = nil }
        if !s.inArea(from) || world.blocked(from.x, from.y) {
            from = world.findFree(near: s.center + TilePos(0, 3), maxR: 8)
            a.pos = from.center
        }
        let ids = s.nav!.path(from: from - s.origin, to: stand - s.origin)
        if ids.isEmpty { Society.failActs[act, default: 0] += 1; return false }
        a.path = ids.map { ($0 + s.origin).center }
        a.pathI = 1
        a.task = AgentTask(act: act, target: target, dur: dur, bid: bid, cell: cell)
        return true
    }

    /// The bed someone sleeps in tonight, if they have one: in their own house the household's beds are
    /// shared out (a couple in the first, the others in turn, two to a bed at most when there are more people
    /// than beds); a homeless villager takes a free bed in town; a landmark's resident their own.
    func bedFor(_ a: Agent, _ s: Settlement) -> TilePos? {
        let bed = content.tid("bed")
        if a.home >= 0, let hb = s.building(a.home), hb.done {
            var beds: [TilePos] = []
            for y in hb.y..<(hb.y + hb.h) { for x in hb.x..<(hb.x + hb.w) where world.tile(2, x, y) == bed { beds.append(TilePos(x, y)) } }
            guard !beds.isEmpty else { return s.freeBeds.isEmpty ? nil : s.freeBeds[a.id % s.freeBeds.count] }
            let family = s.members.compactMap { agents[$0] }.filter { $0.home == a.home }.sorted { $0.id < $1.id }
            // couples first (one bed each couple), then everyone else one by one
            var slots: [Int: Int] = [:], next = 0
            for m in family where slots[m.id] == nil {
                slots[m.id] = next
                if m.partner != 0, family.contains(where: { $0.id == m.partner }) { slots[m.partner] = next }
                next += 1
            }
            return beds[(slots[a.id] ?? 0) % beds.count]
        }
        if a.home == -3, let b = a.bedAt, b.count == 2 { return TilePos(b[0], b[1]) }
        if !s.freeBeds.isEmpty { return s.freeBeds[a.id % s.freeBeds.count] }
        return nil
    }

    /// Up from a bed: back to the floor beside it (the bed itself is not a place to stand).
    func getUp(_ a: Agent) {
        if let p = a.bedSide { a.pos = p; a.prevPos = p }
        else if world.tile(2, a.pos.tile.x, a.pos.tile.y) == content.tid("bed") {
            // (asleep in bed when the world was saved: the place beside it is not kept, so the nearest free floor)
            let t = world.findFree(near: a.pos.tile, maxR: 3)
            a.pos = t.center; a.prevPos = a.pos
        }
        a.bedSide = nil
    }

    func decide(_ a: Agent, _ s: Settlement) {
        let now = world.time
        let st = a.stage(now)
        if a.sleeping { getUp(a) }
        a.sleeping = false
        if a.carryN > 0, go(a, s, s.center, "deliver", 0.4) { return }
        if a.hunger > 0.55 {
            if s.food >= 1 {
                if go(a, s, s.center, "eat", 1.5) { return }
                if a.hunger > 0.85 { s.food -= 1; a.hunger -= 0.6; return }
            } else if st != "child", work(a, s, "forager") { a.think(now, "t_hungry"); return }
        }
        if (world.isNight && a.energy < 0.85) || a.energy < 0.15 {
            // to bed: a bed of their own home (a couple shares one), a free bed in town, their bed in a landmark;
            // they walk to its side and lie down on it. Only someone with no bed at all sleeps on the ground.
            if let bed = bedFor(a, s), go(a, s, bed, "sleep", 9999, beside: true) { return }
            var spot = s.center + TilePos(a.id % 5 - 2, 3 + a.id % 2)
            if a.home >= 0, let hb = s.building(a.home), hb.done { spot = TilePos(hb.x + 2 + a.id % 2, hb.y + 2) }
            if go(a, s, spot, "sleep", 9999) { return }
        }
        // a wedding to go to (the couple, their family and friends), or Sunday service at the church
        if a.task == nil, ceremony(a, s) { return }
        if st == "child" { wander(a, s, 7, "play"); return }
        if a.legion != nil { wander(a, s, 9, "patrol"); return }
        if a.refugee != nil { wander(a, s, 12, "idle"); return }
        let h = world.hour
        if a.social > 0.7 || (h > 17 && a.social > 0.35) || (st == "elder" && rng.unit() < 0.5) {
            if go(a, s, s.center + TilePos(rng.int(-4, 4), rng.int(-4, 4)), "social", 3) { return }
        }
        if (a.fun ?? 0) > 0.6 && h > 16, let tv = s.buildings.first(where: { $0.type == "tavern" && $0.done }) {
            if go(a, s, TilePos(tv.x + 2 + a.id % 3, tv.y + 2 + a.id % 2), "revel", 4) { a.fun = 0; if rng.unit() < 0.3 { a.think(now, "t_revel") }; return }
        }
        if st == "adult" && !a.job.isEmpty && work(a, s, a.job) { return }
        if st == "elder" && rng.unit() < 0.4 && work(a, s, "forager") { return }
        // nothing else to do: grown-ups go mining or cutting wood rather than idle about
        if st == "adult" && a.legion == nil && (work(a, s, "miner") || work(a, s, "woodcutter")) { return }
        wander(a, s, 6, "idle")
    }

    func wander(_ a: Agent, _ s: Settlement, _ radius: Int, _ act: String) {
        var base = s.center
        if a.home >= 0, let hb = s.building(a.home) { base = hb.door }
        for _ in 0..<4 {
            let t = base + TilePos(rng.int(-radius, radius), rng.int(-radius, radius))
            if s.inArea(t) && !world.blocked(t.x, t.y) && go(a, s, t, act, rng.range(1, 3)) { return }
        }
    }

    func nearest(_ a: Agent, _ s: Settlement, _ list: [TilePos], _ valid: (TilePos) -> Bool) -> TilePos {
        if list.isEmpty { return .none }
        var best = TilePos.none
        var bestD = Int.max
        let me = a.pos.tile
        let n = list.count
        let start = rng.index(n)
        for k in 0..<min(n, 40) {
            let t = list[(start + k * 7) % n]
            if s.claims[t] != nil || !valid(t) { continue }
            let d = (t - me).lengthSquared
            if d < bestD { bestD = d; best = t }
        }
        return best
    }

    func isTree(_ p: TilePos) -> Bool {
        let o = world.tile(2, p.x, p.y)
        return o != 0 && (content.tile(o)?.big == true || o == T["cactus"])
    }

    func work(_ a: Agent, _ s: Settlement, _ job: String) -> Bool {
        switch job {
        case "builder":
            guard let b = s.activeProject else { return work(a, s, "woodcutter") }
            var idx = -1
            if !b.retry.isEmpty { idx = b.retry.removeLast() } else if b.next < b.cells.count { idx = b.next }
            if idx < 0 { return false }
            var cell = b.cells[idx]
            if s.wood < cell.wood && s.stone >= cell.wood + cell.stone + 2 {
                // no timber left: build this piece from stone instead
                cell.stone += cell.wood
                cell.wood = 0
                if cell.key == "wall_wood" { cell.key = "wall_stone" }
                b.cells[idx] = cell
            }
            if s.wood < cell.wood || s.stone < cell.stone {
                if idx != b.next { b.retry.append(idx) }
                return work(a, s, s.wood < cell.wood ? "woodcutter" : "miner")
            }
            let target = TilePos(b.x + cell.dx, b.y + cell.dy)
            let solid = !cell.key.isEmpty && content.solid[Int(content.tid(cell.key))]
            if !go(a, s, target, "build", has("machinery") ? 0.5 : 1.2, bid: b.id, cell: idx, beside: solid) {
                if idx != b.next { b.retry.append(idx) } else { b.next = idx + 1; b.retry.insert(idx, at: 0) }
                return false
            }
            if idx == b.next { b.next = idx + 1 }
            s.wood -= cell.wood; s.stone -= cell.stone
            return true
        case "woodcutter":
            let t = nearest(a, s, s.trees, isTree)
            if !t.isNone {
                if go(a, s, t, "chop", 5) { s.claims[t] = a.id; return true }
                s.trees.removeAll { $0 == t }       // unreachable (e.g. across water)
                s.unreachable.insert(t)
            } else if s.trees.count < 12 {
                // forestry: plant saplings around the village so timber never runs out for good
                for _ in 0..<6 {
                    let ang = rng.unit() * 2 * Double.pi, rad = rng.range(12, 30)
                    let p = TilePos(s.center.x + Int(cos(ang) * rad), s.center.y + Int(sin(ang) * rad))
                    if !s.inArea(p) || s.claims[p] != nil || !canPlant(p) { continue }
                    let g = world.tile(0, p.x, p.y)
                    if content.tile(g)?.built == true || g == T["farmland"] { continue }
                    if s.buildings.contains(where: { p.x >= $0.x - 1 && p.x <= $0.x + $0.w && p.y >= $0.y - 1 && p.y <= $0.y + $0.h }) { continue }
                    if go(a, s, p, "plant", 2) { s.claims[p] = a.id; return true }
                }
            }
        case "miner":
            let t = nearest(a, s, s.rocks) { self.world.tile(2, $0.x, $0.y) == self.T["rock"] }
            if !t.isNone {
                if go(a, s, t, "mine", 6 / mineSpeed(a)) { s.claims[t] = a.id; return true }
                s.rocks.removeAll { $0 == t }
                s.unreachable.insert(t)
            }
        case "farmer":
            for b in s.buildings where b.type == "farm" && b.done {
                for dy in 0..<b.h { for dx in 0..<b.w {
                    let t = TilePos(b.x + dx, b.y + dy)
                    if s.claims[t] != nil { continue }
                    let o = world.tile(2, t.x, t.y)
                    if (o == T["wheat_2"] || o == 0) && go(a, s, t, o != 0 ? "reap" : "sow", 2) { s.claims[t] = a.id; return true }
                } }
            }
            return work(a, s, "forager")
        case "forager":
            let t = nearest(a, s, s.berries) { self.world.tile(2, $0.x, $0.y) == self.T["berry_bush"] }
            if !t.isNone {
                if go(a, s, t, "forage", 3) { s.claims[t] = a.id; return true }
                s.berries.removeAll { $0 == t }
                s.unreachable.insert(t)
            }
            if s.wood < 60 { return work(a, s, "woodcutter") }
            if s.stone < 30 { return work(a, s, "miner") }
        default: break
        }
        return false
    }

    func abort(_ a: Agent, _ s: Settlement) {
        if let t = a.task {
            s.claims[t.target] = nil
            if t.act == "build", let b = s.building(t.bid) {
                b.retry.append(t.cell)
                s.wood += b.cells[t.cell].wood; s.stone += b.cells[t.cell].stone
            }
        }
        a.task = nil; a.path = []; a.sleeping = false
    }

    func run(_ a: Agent, _ s: Settlement, _ dt: Double) {
        guard var task = a.task else { return }
        if task.stage == 0 {
            var budget = Society.speed * dt * (a.stage(world.time) != "adult" ? 0.75 : 1.0) * (0.6 + 0.4 * a.health)
            while budget > 0 && a.pathI < a.path.count {
                let wp = a.path[a.pathI]
                let to = wp - a.pos
                let d = to.length
                if d <= budget { a.pos = wp; budget -= d; a.pathI += 1 }
                else { a.facing = to * (1 / d); a.pos = a.pos + a.facing * budget; budget = 0 }
                a.moving = true
            }
            if a.pathI < a.path.count { return }
            task.stage = 1
            let look = task.target.center - a.pos
            if look.length > 1 { a.facing = look.normalized }
            if task.act == "sleep" {
                a.sleeping = true
                // onto the bed itself (from beside it); getting up, back to where they stood
                if world.tile(2, task.target.x, task.target.y) == content.tid("bed") { a.bedSide = a.pos; a.pos = task.target.center }
            }
        }
        task.t += dt * (0.7 + 0.6 * a.dil)
        a.task = task
        if task.act == "sleep" {
            if (a.energy >= 0.98 && !world.isNight) || a.hunger > 0.9 { a.sleeping = false; a.task = nil; getUp(a) }
            return
        }
        if task.t < task.dur { return }
        finish(a, s, task)
    }

    func finish(_ a: Agent, _ s: Settlement, _ task: AgentTask) {
        let t = task.target
        let now = world.time
        s.claims[t] = nil
        a.task = nil
        if Society.workActs.contains(task.act) { gainXP(a, 1) }
        switch task.act {
        case "worship": worshipped(a)
        case "eat":
            if s.food >= 1 { s.food -= 1; a.hunger = max(0, a.hunger - 0.6); if rng.unit() < 0.2 { a.think(now, "t_ate") } }
        case "deliver":
            if !a.carryKind.isEmpty {
                // good tools mean a fuller basket; they wear out with use
                var n = a.carryN
                if s.good("tools") >= 1 { n *= 1 + realm.cfg.toolBonus; s.addGood("tools", -realm.cfg.toolWear) }
                s.addStock(a.carryKind, n)
            }
            a.carryKind = ""; a.carryN = 0
        case "chop":
            let o = world.tile(2, t.x, t.y)
            if o != 0, let td = content.tile(o), td.big || o == T["cactus"] {
                world.setTile(2, t.x, t.y, content.tid(td.after))
                a.carryKind = "wood"; a.carryN = (has("metalwork") ? 5 : 3) - (td.big ? 0 : 1)
                s.trees.removeAll { $0 == t }
                if rng.unit() < 0.15 { a.think(now, "t_work_woodcutter") }
            }
        case "mine":
            if world.tile(2, t.x, t.y) == T["rock"] {
                world.setTile(2, t.x, t.y, 0)
                world.schedule(t.x, t.y, layer: 2, to: T["rock"]!, delay: 700, expect: 0)
                a.carryKind = "stone"; a.carryN = has("metalwork") ? 5 : 3
                if rng.unit() < 0.15 { a.think(now, "t_work_miner") }
                mineOre(a, s)
            }
        case "forage":
            if world.tile(2, t.x, t.y) == T["berry_bush"] {
                world.setTile(2, t.x, t.y, T["berry_bush_empty"]!)
                a.carryKind = "food"; a.carryN = 3
                if rng.unit() < 0.15 { a.think(now, "t_work_forager") }
            }
        case "reap":
            if world.tile(2, t.x, t.y) == T["wheat_2"] {
                world.setTile(2, t.x, t.y, T["wheat_0"]!)
                a.carryKind = "food"; a.carryN = has("farming") ? 6 : 4
                if rng.unit() < 0.15 { a.think(now, "t_work_farmer") }
            }
        case "plant":
            if canPlant(t) {
                world.setTile(2, t.x, t.y, content.tid("sapling"))
                world.setTile(3, t.x, t.y, 0)
            }
        case "sow":
            if world.tile(2, t.x, t.y) == 0 && world.tile(0, t.x, t.y) == T["farmland"] { world.setTile(2, t.x, t.y, T["wheat_0"]!) }
        case "build": buildCell(a, s, task)
        default: socialize(a, s)
        }
    }

    func occupied(_ t: TilePos, except: Agent) -> Bool {
        for o in agents.values where o !== except && o.pos.tile == t { return true }
        return false
    }

    func buildCell(_ a: Agent, _ s: Settlement, _ task: AgentTask) {
        guard let b = s.building(task.bid) else { return }
        let cell = b.cells[task.cell]
        let t = TilePos(b.x + cell.dx, b.y + cell.dy)
        let id = cell.key.isEmpty ? UInt8(0) : content.tid(cell.key)
        if id != 0 && content.solid[Int(id)] && (occupied(t, except: a) || a.pos.tile == t) {
            b.retry.insert(task.cell, at: 0)
            s.wood += cell.wood; s.stone += cell.stone
            return
        }
        // a way was laid across the site after it was planned: the wall leaves a gap for it (the way stays open)
        if id != 0 && content.solid[Int(id)] && realm.transportBox != nil && wayKind(at: t) != nil {
            s.wood += cell.wood; s.stone += cell.stone
            b.placed += 1
            if b.placed >= b.cells.count { b.done = true; stats.buildings += 1 }
            return
        }
        if id == 0 && cell.layer == 2 {
            let old = world.tile(2, t.x, t.y)
            if old != 0 { if content.tile(old)?.big == true { s.wood += 2 } else if old == T["rock"] { s.stone += 2 } }
        }
        world.setTile(cell.layer, t.x, t.y, id)
        stats.tilesPlaced += 1
        b.placed += 1
        if rng.unit() < 0.05 { a.think(world.time, "t_work_builder") }
        if b.placed >= b.cells.count {
            b.done = true
            stats.buildings += 1
            if b.type != "well" && b.type != "lights" { layPath(s, b.door) }
            for id2 in s.members { if let m = agents[id2], m.job == "builder" { m.think(world.time, "t_built", [tx(b.type)]) } }
            emit("built", [s.name(zh: zh), tx(b.type)], TilePos(b.x, b.y).center)
            s.planT = 0
        }
    }

    func layPath(_ s: Settlement, _ from: TilePos) {
        var p = from
        var guardN = 0
        while p != s.center && guardN < 200 {
            guardN += 1
            if world.isLand(p.x, p.y) && world.tile(2, p.x, p.y) == 0 && world.tile(1, p.x, p.y) == 0 {
                let g = world.tile(0, p.x, p.y)
                if content.tile(g)?.built != true && g != T["farmland"] {
                    world.setTile(1, p.x, p.y, T["path"]!)
                    world.setTile(3, p.x, p.y, 0)
                }
            }
            if abs(s.center.x - p.x) > abs(s.center.y - p.y) { p.x += (s.center.x - p.x).signum() } else { p.y += (s.center.y - p.y).signum() }
        }
    }

    // MARK: social life
    func related(_ a: Agent, _ b: Agent) -> Bool {
        if a.mother == b.id || a.father == b.id || b.mother == a.id || b.father == a.id { return true }
        if a.mother != 0 && a.mother == b.mother { return true }
        return a.father != 0 && a.father == b.father
    }

    func socialize(_ a: Agent, _ s: Settlement) {
        var best: Agent?
        var bestD = 56.0
        for id in s.members where id != a.id {
            guard let o = agents[id], !o.travelling, !o.sleeping else { continue }
            let d = o.pos.distance(to: a.pos)
            if d < bestD { bestD = d; best = o }
        }
        guard let b = best else { return }
        let now = world.time
        var chem = 0.06 + 0.1 * a.soc * b.soc + rng.range(-0.05, 0.08)
        // family get on better (and are glad to see each other)
        let family = related(a, b) || a.partner == b.id || a.mother == b.id || a.father == b.id || b.mother == a.id || b.father == a.id
        // (no dice drawn for it: the town's other chances stay as they were)
        if family { chem += 0.1; if MP.h2(Int(now / 600), a.id, b.id) % 7 == 0 { a.think(now, "t_family", [zh ? b.nameZh : b.nameEn]) } }
        if rng.unit() < 0.07 { chem = -0.2; a.think(now, "t_quarrel", [zh ? b.nameZh : b.nameEn]) }
        else if rng.unit() < 0.3 { a.think(now, "t_chat", [zh ? b.nameZh : b.nameEn]) }
        a.rel[b.id] = min(1, max(-1, (a.rel[b.id] ?? 0) + chem))
        b.rel[a.id] = min(1, max(-1, (b.rel[a.id] ?? 0) + chem))
        a.social = max(0, a.social - 0.5); b.social = max(0, b.social - 0.3)
        if a.partner == 0 && b.partner == 0 && a.female != b.female && !related(a, b) {
            let aa = a.age(now), ab = b.age(now)
            if aa >= 18 && ab >= 18 && abs(aa - ab) < 16 && (a.rel[b.id] ?? 0) > 0.45 && (b.rel[a.id] ?? 0) > 0.45 && realm.player.partner != a.id && realm.player.partner != b.id {
                // love takes a season: first they court, then they marry - unless one heart is already elsewhere
                if a.crush == b.id && b.crush == a.id {
                    // a season of courting: they are engaged, and married at their wedding the next day
                    if now - (a.crushSince ?? now) >= 0.12 * MP.year { a.crush = nil; b.crush = nil; engage(a, b) }
                } else if let other = b.crush, other != a.id, agents[other] != nil, (b.rel[other] ?? 0) >= (b.rel[a.id] ?? 0) {
                    a.grief = min(1, a.grief + 0.15)
                    a.think(now, "t_rejected", [zh ? b.nameZh : b.nameEn])
                    a.rel[b.id] = (a.rel[b.id] ?? 0) - 0.2
                } else {
                    a.crush = b.id; b.crush = a.id; a.crushSince = now; b.crushSince = now
                    a.think(now, "t_court", [zh ? b.nameZh : b.nameEn]); b.think(now, "t_court", [zh ? a.nameZh : a.nameEn])
                    emit("courting", [a.name(zh: zh), b.name(zh: zh)], a.pos)
                }
            }
        }
    }

    func pair(_ a: Agent, _ b: Agent, announce: Bool) {
        a.partner = b.id; b.partner = a.id
        a.rel[b.id] = max(0.8, a.rel[b.id] ?? 0); b.rel[a.id] = max(0.8, b.rel[a.id] ?? 0)
        stats.pairs += 1
        guard announce, let s = settlements[a.sid] else { return }
        a.think(world.time, "t_love", [zh ? b.nameZh : b.nameEn])
        b.think(world.time, "t_love", [zh ? a.nameZh : a.nameEn])
        for (has, joins) in [(a, b), (b, a)] where has.home >= 0 && joins.sid == has.sid {
            if let hb = s.building(has.home), hb.residents.count < hb.cap {
                leaveHome(joins, s)
                joins.home = has.home
                hb.residents.append(joins.id)
                break
            }
        }
        emit("paired", [a.name(zh: zh), b.name(zh: zh)], a.pos)
    }

    func hourly() {
        legendsHourly()
        travellerHourly()
        weddingsHourly()
        let now = world.time
        let dty = Society.hour / MP.year
        let crowd = min(1, max(0, 1 - Double(agents.count) / Double(world.budget.maxAgents)))
        for id in agents.keys.sorted() {
            guard let a = agents[id] else { continue }
            let age = a.age(now)
            var hazard = 0.004
            if age > 55 { hazard += 0.02 * exp((age - 55) / 8) }
            if age < 3 { hazard += 0.01 }
            // near the traveller nobody dies of age or illness
            if !favored(town: a.sid) && rng.unit() < hazard * dty { die(a, age > 55 ? "old" : "ill"); continue }
            if !a.female { continue }
            if a.pregnantDue > 0 { if now >= a.pregnantDue { birth(a) }; continue }
            // couples who have grown cold part ways
            if a.partner != 0, let p = agents[a.partner], (a.rel[p.id] ?? 1) < 0.05, (p.rel[a.id] ?? 1) < 0.05 {
                a.partner = 0; p.partner = 0
                a.grief = min(1, a.grief + 0.3); p.grief = min(1, p.grief + 0.3)
                emit("split_up", [a.name(zh: zh), p.name(zh: zh)], a.pos)
                continue
            }
            guard a.partner != 0, let p = agents[a.partner], age >= 18, age <= 43, !a.travelling, let s = settlements[a.sid] else { continue }
            let blessed = favored(town: s.id)
            if p.sid != a.sid || now - a.lastBirth < (blessed ? 0.6 : 1.2) * MP.year || a.children.count >= (blessed ? 8 : 6) { continue }
            let fed = s.food >= Double(s.members.count) * (blessed ? 1.5 : 2.5) && a.hunger < 0.7
            // near the traveller families grow three times as fast
            let boost = (agents.count < minPopulation ? 2.5 : 1.0) * (blessed ? 3 : 1)
            if fed && rng.unit() < 0.75 * dty * crowd * boost * (a.home != -1 ? 1.0 : 0.35) {
                a.pregnantDue = now + 0.7 * MP.year
                a.birthFather = p.id
            }
        }
    }

    func birth(_ m: Agent) {
        guard let s = settlements[m.sid] else { return }
        m.pregnantDue = -1
        m.lastBirth = world.time
        let c = newAgent(s, age: 0, female: rng.unit() < 0.5)
        let f = agents[m.birthFather]
        c.mother = m.id
        c.nation = m.nation ?? s.nation
        if let nid = c.nation, let ki = realm.ni(nid) { realm.nations[ki].born = (realm.nations[ki].born ?? 0) + 1 }
        c.father = f?.id ?? 0
        c.clanEn = f?.clanEn ?? m.clanEn; c.clanZh = f?.clanZh ?? m.clanZh
        c.pos = m.pos; c.prevPos = m.pos
        c.hunger = 0.1
        m.children.append(c.id)
        m.think(world.time, "t_child", [zh ? c.nameZh : c.nameEn])
        if let f = f {
            f.children.append(c.id)
            f.think(world.time, "t_child", [zh ? c.nameZh : c.nameEn])
            c.dil = min(1, max(0.05, (m.dil + f.dil) / 2 + rng.range(-0.15, 0.15)))
            c.soc = min(1, max(0.05, (m.soc + f.soc) / 2 + rng.range(-0.15, 0.15)))
            c.look.skin = (rng.unit() < 0.5 ? m : f).look.skin
            c.look.hair = (rng.unit() < 0.5 ? m : f).look.hair
        }
        if m.home >= 0, let hb = s.building(m.home) { c.home = m.home; hb.residents.append(c.id) }
        stats.births += 1
        emit("born", [c.name(zh: zh), s.name(zh: zh)], c.pos)
    }

    func die(_ a: Agent, _ cause: String) {
        if let nid = a.nation, let k = realm.ni(nid) { realm.nations[k].died = (realm.nations[k].died ?? 0) + 1 }
        guard a.alive, let s = settlements[a.sid] else { return }
        a.alive = false
        abort(a, s)
        leaveHome(a, s)
        s.members.removeAll { $0 == a.id }
        agents[a.id] = nil
        stats.deaths += 1
        if cause == "old" { stats.old += 1 } else if cause == "hunger" { stats.hunger += 1 } else if cause == "battle" { stats.battle = (stats.battle ?? 0) + 1 } else { stats.ill += 1 }
        realmDeath(a, s, cause)
        let siblings = [a.mother, a.father].compactMap { agents[$0] }.flatMap { $0.children }.filter { $0 != a.id }
        let grand = [a.mother, a.father].compactMap { agents[$0] }.flatMap { [$0.mother, $0.father] }
        for rid in Set([a.partner, a.mother, a.father] + a.children + siblings + grand) where rid != 0 {
            if let r = agents[rid] {
                r.grief = 1
                r.think(world.time, "t_grief", [zh ? a.nameZh : a.nameEn])
                if r.partner == a.id { r.partner = 0 }
                r.children.removeAll { $0 == a.id }
            }
        }
        if s.nav != nil && s.graves < realm.cfg.maxGraves {
            let g = s.center + TilePos(-8 - s.graves % 6, 6 + s.graves / 6)
            if s.inArea(g) && world.isLand(g.x, g.y) && world.tile(2, g.x, g.y) == 0 && !occupied(g, except: a) { world.setTile(2, g.x, g.y, T["grave"]!) }
            s.graves += 1
        }
        if cause == "battle" { return }      // battles are reported as a whole, not soldier by soldier
        emit(cause == "old" ? "died_old" : (cause == "hunger" ? "died_hunger" : "died_ill"), [a.name(zh: zh), "\(Int(a.age(world.time)))"], a.pos)
    }

    // MARK: player interaction
    public func agent(near pos: Vec2, radius: Double = 20) -> Agent? {
        var best: Agent?
        var bestD = radius
        for a in agents.values { let d = a.pos.distance(to: pos); if d < bestD { bestD = d; best = a } }
        return best
    }

    /// Which villagers to draw and which to summarise. At most `limit` villagers
    /// (nearest to `center` first, never the ones asleep indoors) are shown as
    /// characters; everybody else in view is counted on the building they belong
    /// to (their home, else the village square), so nobody silently disappears.
    public func crowdSplit(center: Vec2, halfW: Double, halfH: Double, limit: Int = 50, useGrid: Bool = true, soldiersApart: Bool = false) -> (shown: [Agent], badges: [TilePos: Int]) {
        var candidates: [(Double, Agent)] = []
        var badges: [TilePos: Int] = [:]
        func anchor(_ a: Agent) -> TilePos {
            guard let s = settlements[a.sid] else { return a.pos.tile }
            if a.home >= 0, let b = s.building(a.home) { return TilePos(b.x + b.w / 2, b.y) }
            return s.center
        }
        // only the cells under the view (plus a margin for sleepers shown at their door) are looked at
        if agentGrid.builtSteps != tickCount || agentGrid.builtCount != agents.count { agentGrid.rebuild(agents, time: world.time, steps: tickCount) }
        let pad = 48.0 + 64
        let near = useGrid ? agentGrid.ids(minX: center.x - halfW - pad, minY: center.y - halfH - pad, maxX: center.x + halfW + pad, maxY: center.y + halfH + pad).compactMap { agents[$0] } : Array(agents.values)
        for a in near {
            // soldiers of an army in the field are drawn by battleView, with their own budget
            if soldiersApart, let l = a.legion, let lg = realm.legion(l), lg.state != 0 { continue }
            let inside = a.sleeping && a.home >= 0
            let dx = abs(a.pos.x - center.x), dy = abs(a.pos.y - center.y)
            if inside {
                let t = anchor(a)
                if abs(Double(t.x * 16) - center.x) <= halfW + 48 && abs(Double(t.y * 16) - center.y) <= halfH + 48 { badges[t, default: 0] += 1 }
                continue
            }
            if dx > halfW || dy > halfH { continue }
            candidates.append((dx * dx + dy * dy, a))
        }
        candidates.sort { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1.id < $1.1.id }
        var shown: [Agent] = []
        for (i, c) in candidates.enumerated() {
            if i < limit { shown.append(c.1) } else { badges[anchor(c.1), default: 0] += 1 }
        }
        return (shown, badges)
    }

    public func jobLabel(_ a: Agent) -> String {
        let st = a.stage(world.time)
        return st != "adult" ? tx("job_" + st) : tx("job_" + a.job)
    }

    public struct TalkInfo {
        public var name = "", age = 0, female = false, job = "", mood = 0.0, hunger = 0.0, energy = 0.0, settlement = "", line = ""
        public var thoughts: [String] = [], family: [String] = [], pregnant = false, stock = ""
    }

    /// Talk to a villager: the answer comes from their own current situation.
    public func talk(_ id: Int, speak: Bool = true) -> TalkInfo? {
        guard let a = agents[id], let s = settlements[a.sid] else { return nil }
        let now = world.time
        var info = TalkInfo()
        if speak {
            a.rel[0] = min(1, (a.rel[0] ?? 0) + 0.05)
            a.social = max(0, a.social - 0.3)
            if !a.sleeping && !a.travelling { abort(a, s); a.thinkT = 3 }
        }
        let age = Int(a.age(now))
        var line = (a.rel[0] ?? 0) > 0.4 ? tx("s_friend") : tx("s_hello")
        if a.stage(now) == "child" { line = tx("s_child", ["\(age)"]) }
        else if a.hunger > 0.75 { line = tx("s_hungry") }
        else if a.grief > 0.5 { line = tx("s_grief") }
        else if a.pregnantDue > 0 || (agents[a.partner]?.pregnantDue ?? -1) > 0 { line = tx("s_preg") }
        else if a.energy < 0.2 { line = tx("s_tired") }
        else if a.home == -1 { line = tx("s_nohome") }
        else if a.stage(now) == "elder" { line = tx("s_elder", ["\(age)"]) }
        else if a.id % 2 == 0 { line = tx("s_town", [s.name(zh: zh), "\(s.members.count)", "\(s.count("house", done: true))"]) }
        info.name = a.name(zh: zh); info.age = age; info.female = a.female; info.job = jobLabel(a)
        info.mood = a.mood; info.hunger = a.hunger; info.energy = a.energy; info.settlement = s.name(zh: zh); info.line = line
        info.thoughts = a.thoughts.suffix(3).map { tx($0.k, $0.a) }
        // family and relatives: what each is to them, their age and their town (♥ the spouse, and since when)
        for k in kin(of: a).prefix(16) {
            let wed = k.agent.id == a.partner ? (a.spouseSince.map { _ in zh ? "（已婚）" : " (married)" } ?? "") : ""
            let town = k.agent.sid != a.sid ? " · " + (settlements[k.agent.sid]?.name(zh: zh) ?? "") : ""
            info.family.append((k.agent.id == a.partner ? "♥ " : "· ") + k.relation + " " + k.agent.name(zh: zh) + " (\(Int(k.agent.age(now))))" + wed + town)
        }
        if let w = (realm.weddings ?? []).first(where: { $0.a == a.id || $0.b == a.id }), let o = agents[w.a == a.id ? w.b : w.a] {
            info.family.insert((zh ? "💍 已与 " : "💍 engaged to ") + o.name(zh: zh) + (zh ? "订婚，明天上午十点举行婚礼" : ": the wedding is tomorrow at ten"), at: 0)
        }
        info.pregnant = a.pregnantDue > 0
        info.stock = zh ? "粮 \(Int(s.food)) · 木 \(Int(s.wood)) · 石 \(Int(s.stone))" : "food \(Int(s.food)) · wood \(Int(s.wood)) · stone \(Int(s.stone))"
        return info
    }

    @discardableResult public func giftFood(_ id: Int) -> Bool {
        guard let a = agents[id] else { return false }
        a.hunger = max(0, a.hunger - 0.6)
        a.rel[0] = min(1, (a.rel[0] ?? 0) + 0.2)
        a.think(world.time, "t_gift")
        return true
    }

    // MARK: persistence
    public struct Snapshot: Codable {
        var agents: [Agent], settlements: [Settlement], nextID: Int, nextSID: Int, nextBID: Int, stats: SocietyStats, rng: RNG
        var techCount: Int?, research: Double?
        var realm: Realm?, log: [LogLine]?
    }

    public func snapshot() -> Snapshot {
        Snapshot(agents: agents.values.sorted { $0.id < $1.id }, settlements: settlements.values.sorted { $0.id < $1.id },
                 nextID: nextID, nextSID: nextSID, nextBID: nextBID, stats: stats, rng: rng, techCount: techCount, research: research,
                 realm: realm, log: log.map { LogLine(t: $0.t, text: $0.text) })
    }

    public func restore(_ s: Snapshot) {
        agents.removeAll(); settlements.removeAll()
        for st in s.settlements { settlements[st.id] = st; if !st.abandoned { attach(st) } }
        for a in s.agents where settlements[a.sid] != nil { a.prevPos = a.pos; agents[a.id] = a }
        nextID = s.nextID; nextSID = s.nextSID; nextBID = s.nextBID; stats = s.stats; rng = s.rng
        legacyTech = min(Society.techs.count, s.techCount ?? 0)
        realm = s.realm ?? Realm()
        syncFlats()
        log = (s.log ?? []).map { ($0.t, $0.text) }
        // saves from before the three nations: divide the existing villages between them
        if realm.nations.isEmpty { foundNations() }
        for a in agents.values where a.nation == nil { a.nation = settlements[a.sid]?.nation }
        repairReferences()
    }
}
