import Foundation

/// Three nations that rise, fight, tire, unite and break apart again.
/// Everything tunable lives in `RealmConfig`; all randomness comes from the
/// realm's own seeded generator, so a snapshot replays identically.

public struct LogLine: Codable { public var t: Double; public var text: String }

public struct EventRule: Codable, Equatable {
    public var chance: Double      // per year, while the condition holds
    public var duration: Double    // years the effect lasts
    public var cooldown: Double    // years before it can happen to the same nation again
}

public struct RealmConfig: Codable, Equatable {
    // --- population pressure (weights sum to 1)
    public var wFood = 0.35, wHousing = 0.25, wJobs = 0.20, wLand = 0.20
    public var foodPerHead = 6.0           // stock per resident that counts as "enough"
    public var landPerTown = 36.0          // residents one town's land carries comfortably
    public var expansionPressure = 0.45    // above this, towns send settlers out earlier
    public var softPerTown = 24.0, hardPerTown = 32.0   // residents per town: crowding starts / hard cap
    public var hardPopHold = 0.5           // years above the hard cap before a war cycle is forced
    // --- war and peace (years)
    public var warPressure = 0.15          // pressure needed before a nation considers war
    public var warPressureFull = 0.6       // pressure at which the yearly chance below applies in full
    public var warChance = 0.8             // per year at full pressure
    public var minWar = 0.5, minTruce = 1.0, peaceCooldown = 0.5
    public var fatigueDeclareMax = 0.35    // too tired to start a war above this
    public var fatigueSoft = 0.7           // truce once the minimum war time has passed
    public var fatigueHard = 1.0           // truce immediately
    public var intensityHard = 0.12        // recent battle deaths / world population: truce everywhere
    public var intensityHalfLife = 0.4
    public var fatigueDeath = 2.0          // per battle death, divided by the nation's population
    public var fatigueWarYear = 0.25, fatigueHunger = 0.5, fatigueDamage = 0.04, fatigueLostTown = 0.2
    public var fatigueRecovery = 0.5       // per year while not at war
    // --- armies
    public var conscriptBase = 0.12, conscriptPressure = 0.15, conscriptWar = 0.22, conscriptUnified = 0.05
    public var soldierHP = 140.0, civilianHP = 100.0
    public var step = 2.0                  // seconds between army updates (same near and far)
    public var marchSpeed = 34.0           // pixels per second at full supply
    public var lethality = 0.012           // losses per second per point of enemy power
    public var fortify = 1.25              // defenders' advantage
    public var techPower = 0.08            // per technology
    public var minAttack = 3
    public var attackShare = 0.65          // share of a garrison that marches
    public var retreatShare = 0.25         // attackers fall back below this share of their starting strength
    public var fieldUpkeep = 0.012         // food per soldier per second in the field
    public var starveLoss = 0.004          // soldiers lost per soldier-second without food
    public var supplyInterval = 30.0
    public var supplyDistance = 400.0      // tiles at which distance alone halves supply
    public var supplyRoad = 0.25, supplyWater = 0.06, supplyDepot = 0.15, supplyMin = 0.15, supplyMax = 1.2
    public var depotRange = 12
    // --- campaigns
    public var rationStart = 8.0, ration = 0.02, convoyEvery = 80.0, convoyCarry = 14.0
    public var moraleStart = 0.8, moraleLoss = 1.4, moraleHunger = 0.2, moraleRally = 0.1, moraleLeader = 0.2
    public var waver = 0.4, rout = 0.2, routLoss = 0.1
    public var wallHP = 60.0, wallMin = 12, engineHit = 1.2, ladderHit = 0.04, occupyTime = 30.0
    public var meetRange = 140.0
    public var routeRetry = 30.0, routeMaxFails = 4      // seconds before a blocked army looks again (doubling), tries before it gives up
    public var captureDamage = 2, refugeeShare = 0.2, refugeeIntegrate = 1.0
    // --- balance of power
    public var dominance = 0.5, dominanceRelease = 0.42
    public var pactWar = 2.0               // allies declare on the strong nation this much more readily
    public var allyPower = 1.35            // armies fight this much harder alongside an ally against a common enemy
    /// A nation starts a war only against one this many times weaker (by people and soldiers): otherwise it
    /// keeps the peace, whatever its pressure or grudges. Nations at peace warm to each other (`coopRate` a
    /// year); from `coopTrust` on they cooperate: open trade, and food for each other's hungry towns.
    public var warGap = 3.0
    public var coopRate = 0.2, coopTrust = 0.5
    public var ambition = 0.5              // yearly chance that a dominant nation presses on, whatever its pressure
    public var governFood = 0.6            // food per occupied resident per year
    public var strongUnrest = 1.5, strongSupply = 0.85
    public var submitFatigue = 0.6, submitShare = 0.15
    // --- unrest, exile, unification
    public var unrestRate = 0.35            // per year at full identity mismatch
    public var unrestGarrison = 2.0        // soldiers per resident that cancel unrest
    public var exileMax = 2.0
    public var restartDelay = 0.25         // years an empty world stays empty before settlers return
    public var unityMin = 1.5, unityMax = 5.0
    public var fractureBase = 0.15, fractureIdentity = 0.6, fractureSuccession = 0.3, fractureIndependence = 0.25
    public var unityResearch = 1.3, unityTrade = 0.05
    public var splitIdentity = 1.0, splitGeography = 0.6, splitMilitary = 0.4
    // --- research
    public var arsenalScale = 3.0, arsenalWar = 1.5      // weapons research: speed, and the spur of war
    public var arsenalPower = 0.03, arsenalPowerCap = 1.5   // army strength per tier learned, and its ceiling
    public var researchScale = 1.5, catchUp = 1.5, breakthroughBoost = 3.0
    // --- events
    public var events: [String: EventRule] = [
        "harvest_good": EventRule(chance: 0.5, duration: 0.5, cooldown: 1.5),
        "harvest_bad": EventRule(chance: 0.35, duration: 0.5, cooldown: 2.0),
        "general": EventRule(chance: 0.4, duration: 1.0, cooldown: 3.0),
        "leader_died": EventRule(chance: 0.25, duration: 0.5, cooldown: 1.0),
        "breakthrough": EventRule(chance: 0.3, duration: 0.3, cooldown: 2.0),
        "town_defect": EventRule(chance: 1.0, duration: 0, cooldown: 1.0),
        "alliance_broken": EventRule(chance: 0.6, duration: 0, cooldown: 1.5),
    ]
    // --- weather, leisure
    public var rainFood = 0.6, heatSpoil = 0.01, lightningChance = 0.5, lightningDamage = 0.15
    public var festivalFood = 8.0, festivalEvery = 1.0
    public var harvestBonus = 1.5, harvestLoss = 0.02, generalPower = 1.25
    // --- player
    public var playerHP = 100.0, playerRegen = 2.0, soldierHit = 9.0, hostileRep = -0.5
    public var roadCost = 1.0, bridgeCost = 3.0, depotWood = 8.0, depotStone = 4.0
    // --- technical limits (never left to the war system)
    // --- cities and capitals
    public var cityBeds = 4, cityMinGap = 40, capitalPop = 12
    public var cityFood = 20.0, capitalFoodPerHead = 4.0
    public var settleEvery = 0.25, settleBatch = 8
    public var capitalMoveYears = 0.3, capitalMoveCooldown = 5.0, capitalMoveRatio = 1.6
    public var capitalMoveWood = 30.0, capitalMoveFood = 40.0, capitalLostFatigue = 0.25
    public var govNoCapital = 0.6, govMoving = 0.7, govSiege = 0.8, govNoPalace = 0.95
    public var millFood = 0.4, marketFlow = 0.03, granaryFood = 150.0
    public var fortFortress = 0.25, fortTower = 0.05, fortBallista = 0.08, fortWall = 0.3
    public var maxNews = 120, maxHistory = 300
    // --- production
    public var cityRadius = 30             // tiles around the square that count as the town
    public var storeBase = 80.0, storePerChest = 60.0
    public var artisansPer = 5             // adults per station crew
    public var mineIron = 0.6, mineMoon = 0.05
    public var toolBonus = 0.25, toolWear = 0.01
    public var gearWeapons = 0.25, gearArmor = 0.2
    public var playerCraftSpeed = 0.25
    public var maxNetwork = 256            // tiles one switch network may span
    public var maxGraves = 24, maxLog = 60, maxRuinsPerTown = 40, maxEffects = 120
    public init() {}
}

public struct Nation: Codable {
    public var id = 0
    public var nameEn = "", nameZh = "", color = "#ffffff"
    public var leader = 0
    public var techCount = 0, research = 0.0
    public var fatigue = 0.0
    public var overT = 0.0
    public var exileSince: Double?
    public var rep = 0.0                   // the player's standing with this nation, -1...1
    public var capital: Int?               // id of the capital city; nil while in exile or between capitals
    /// A nation founded by a PrimeGod legend (Gacha.swift): the legend's key. Two such nations never make war
    /// on each other, so neither ever rules the other.
    public var founder: String?
    public var moving: CapitalMove?
    public var everCapital: Bool?
    public var powers: [String]?           // weapons, spells and arts this nation has learned
    public var arsenalPts: Double?
    public var studying: String?
    /// 2: passed into history (no land, no people who still hold to it); its name and records remain.
    public var status: Int?
    /// A nation of the regional layer that has a town in view: the detailed world does not revive it or
    /// change its standing; the regional layer does.
    public var regional: Bool?
    // refreshed every game hour
    public var pressure = 0.0, pFood = 0.0, pHousing = 0.0, pJobs = 0.0, pLand = 0.0
    public var pop = 0, identity = 0, towns = 0, soldiers = 0, food = 0.0
    /// Its life's records (for its grave when it passes away): when first seen, highs, births, deaths, wars,
    /// and where its seat last stood.
    public var founded: Double?, peakPop: Int?, peakTowns: Int?, peakSoldiers: Int?
    public var born: Int?, died: Int?, wars: Int?, lastSeat: TilePos?
    public func name(zh: Bool) -> String { zh ? nameZh : nameEn }
}

public struct Relation: Codable {
    public var a = 0, b = 0
    public var value = 0.0                 // -1 hostile ... 1 friendly
    public var state = 0                   // 0 peace, 1 war, 2 truce
    public var since = 0.0
    public var pact = false
    /// When a truce between them last turned into peace (the rest after it is kept before any new war).
    public var truceEnded: Double?
}

public final class Legion: Codable {
    public var id = 0, nation = 0, home = 0, target = 0
    public var state = 0                   // 0 garrison, 1 marching, 2 besieging, 3 returning
    public var members: [Int] = []
    public var pos = Vec2.zero
    public var supply = 1.0, supplyT = 0.0, lossAcc = 0.0, defLossAcc = 0.0
    public var startN = 0
    // campaign state (optional so that earlier saves load)
    public var morale: Double?
    public var food: Double?
    public var engines: Int?
    public var wallHP: Double?
    public var phase: Int?                 // siege: 0 investing the walls, 1 assault, 2 holding the square
    public var hold: Double?
    public var foe: Int?                   // legion met in the field
    public var leader: Int?
    public var routeI: Int?
    public var forded: Bool?
    public var convoyT: Double?
    public var convoyAt: Double?           // 0...1 along the road from home, while a convoy is out
    public var convoyLoad: Double?
    public var wallsAtStart: Int?
    public var routeStatus: Int?
    public var routeDeps: [String: Int]?
    public var routeGoal: [Int]?
    public var routeT: Double?
    public var routeFails: Int?
    /// planning time of the route whose dead end was last counted, so one failed route counts once
    public var routeFailT: Double?
    // the current convoy: when it set out, how long the player escorted it, whether it was in danger, when the player hit it
    public var convoyStart: Double?, convoyTrip: Double?, escortT: Double?, escortThreat: Bool?, raidT: Double?
    /// Shared march route of the whole legion (waypoints), recomputed when roads or bridges change.
    public var route: [Vec2]?
    public init() {}
}

public struct MetroLink: Codable, Equatable { public var nation: Int; public var population: Int; public var name: String }
public struct Depot: Codable, Equatable { public var x: Int, y: Int, nation: Int }
public struct RealmMod: Codable { public var kind: String, nation: Int, until: Double }
public struct RealmCounts: Codable, Equatable { public var wars = 0, truces = 0, unifications = 0, splits = 0, captures = 0, defections = 0, events = 0 }

public struct PlayerState: Codable {
    public var nation = 0                  // 0 = free traveller
    /// The flying saucer the traveller rides (its id), if any.
    public var ufo: Int?
    /// How big the pack has been made (Inventory.swift: PackTune); nil is the first size.
    public var packLevel: Int?
    public var hp = 100.0
    public var food = 0.0, wood = 0.0, stone = 0.0
    public var nextAttack = 0.0
    public var kills = 0, deaths = 0
    // optional so that earlier saves load
    public var focus: Double?
    public var cooldowns: [String: Double]?
    public var artifacts: [String]?
    public var wardUntil: Double?
    public var god: Bool?
    public var cheated: Bool?
    public var partner: Int?
    public var flowers: Double?
    /// Everything carried besides food, wood and stone: ores, ingots, tools, weapons...
    public var goods: [String: Double]?
    /// Build plans already carried out (so a plan sent twice is paid for once).
    public var plans: [Int]?
    public var craft: CraftJob?
    /// 0 on the surface, 1 underground, 100 + n on the n-th storey above the surface.
    public var depth: Int?
    /// Where the traveller's body is and how it moves (height, speed, in the air, in a car). Nil before v2.6:
    /// the body is then put on the floor at the saved position and depth.
    public var body: Body?
    /// Equipment, hotbar, things dropped in the world, hunger (v2.6; nil before: nothing equipped, fed).
    public var invBox: InventoryState?
}

/// A regional tower standing in a shown town. The tower itself (in the regional layer) is the one
/// authority for how tall it is; this only says where its ground floor was put.
public struct StandingTower: Codable, Equatable {
    public var tower = 0, city = 0, town = 0
    public var x = 0, y = 0, w = 12, d = 10
    /// Levels including the ground floor, as last read from the tower.
    public var levels = 1
}

public struct CraftJob: Codable, Equatable {
    public var recipe: String; public var done: Double
    /// How many at once (a batch: the inputs and the products times this; nil is one).
    public var times: Int?
    public init(recipe: String, done: Double, times: Int? = nil) { self.recipe = recipe; self.done = done; self.times = times }
}

public struct Realm: Codable {
    public var cfg = RealmConfig()
    public var nations: [Nation] = []
    public var relations: [Relation] = []
    public var legions: [Legion] = []
    public var nextLegion = 1
    public var era = 0                     // 0 three nations, 1 unified, 2 civilisation restarting
    public var eraSince = 0.0
    public var unifier = 0
    public var fracture = 0.0
    public var intensity = 0.0
    public var mods: [RealmMod] = []
    public var cool: [String: Double] = [:]
    public var depots: [Depot] = []
    public var counts = RealmCounts()
    public var immigrationHold = 0.0
    public var rng = RNG(seed: 1)
    public var acc = 0.0
    public var player = PlayerState()
    public var arsenal: ArsenalTree?
    public var chron: [Chron]?
    public var nextEvent: Int?
    var weatherBox: Weather?
    var faunaBox: Fauna?
    var ledgerBox: CasualtyLedger?              // optional so that earlier saves load
    var contribBox: ContributionLog?
    /// Nations, people, food, industry and arms beyond the detailed towns (Civ.swift); nil in older saves.
    public var civBox: Civ?
    /// The highest storey anyone has built up to (storeys are found again from it after loading).
    public var storeyTop: Int?
    /// The storeys something was really built or changed on (sorted). Nothing ever walks 1...top:
    /// a world with one thing on storey 900 has one entry here. Nil in saves before v2.6.
    public var storeySet: [Int]?
    /// Towers of regional cities standing in the detailed world: where, how wide, how many levels.
    public var standing: [StandingTower]?
    /// Outside elevators (Elevator.swift); nil before v2.6.
    public var liftBox: [Elevator]?
    /// Streets, railways, airports, ports, bridges, vehicles, lines, freight and districts (Transport.swift); nil before v2.7.
    public var transportBox: TransportState?
    /// The last day the towns grew on their own (lifts fitted, new districts founded): once a day, in saves.
    public var growDay: Int?
    /// The last game hour the new towns took a building step (they build hour by hour, not day by day).
    public var growHour: Int?
    /// Summoned legends, crystals and guarantees (Gacha.swift); nil until the first summon.
    public var gachaBox: GachaState?
    /// A famous battle being fought again (FamousBattles.swift), and those already fought.
    public var battleBox: BattleRun?
    public var battleLog: [BattleResult]?
    /// Places the traveller's presence favours, and until when ("t<town>", "d<district>", "c<city>": game time).
    public var favorUntil: [String: Double]?
    /// The capitals' monuments (palace cities, statues, towers...: Monuments.swift).
    public var monuments: [Monument]?
    /// Places the traveller saved for teleporting back to, and the last places teleported to (Teleport.swift).
    public var waypoints: [Waypoint]?
    /// Weddings to come (Family.swift).
    public var weddings: [Wedding]?
    public var teleportLog: [Waypoint]?
    /// The battle of the twin ports played in this world, step by step (WorldDemo.swift).
    public var worldDemo: WorldDemoState?
    /// Wars of annexation under way (Annexation.swift).
    public var annexations: [Annexation]?
    /// The metro-mode city of this world: whose it is and how many live in it (counted once, in that nation).
    public var metroLink: MetroLink?
    public var weather: Weather { get { weatherBox ?? Weather() } set { weatherBox = newValue } }
    public var fauna: Fauna { get { faunaBox ?? Fauna() } set { faunaBox = newValue } }
    public init() {}

    public func nation(_ id: Int) -> Nation? { nations.first { $0.id == id } }
    func ni(_ id: Int) -> Int? { nations.firstIndex { $0.id == id } }
    public func legion(_ id: Int) -> Legion? { legions.first { $0.id == id } }
    func ri(_ a: Int, _ b: Int) -> Int? { relations.firstIndex { ($0.a == a && $0.b == b) || ($0.a == b && $0.b == a) } }
    public func relation(_ a: Int, _ b: Int) -> Relation? { ri(a, b).map { relations[$0] } }
    /// Relations exist only between nations that have met; this makes one when they do.
    @discardableResult mutating func meet(_ a: Int, _ b: Int, at t: Double) -> Int {
        if let r = ri(a, b) { return r }
        var r = Relation(); r.a = min(a, b); r.b = max(a, b); r.since = t
        relations.append(r)
        return relations.count - 1
    }
    public func atWar(_ a: Int, _ b: Int) -> Bool { relation(a, b)?.state == 1 }
    public func atWar(_ a: Int) -> Bool { relations.contains { $0.state == 1 && ($0.a == a || $0.b == a) } }
    public func active(_ kind: String, _ nation: Int, _ now: Double) -> Bool { mods.contains { $0.kind == kind && $0.nation == nation && $0.until > now } }
}

extension Society {
    static let realmText: [String: (String, String)] = [
        "war": ("%@ declared war on %@", "%@ 向 %@ 宣战"), "truce": ("%@ and %@ agreed a truce", "%@ 与 %@ 休战"),
        "peace": ("%@ and %@ are at peace again", "%@ 与 %@ 恢复和平"), "siege": ("%@'s army reached %@", "%@ 的军队兵临 %@"),
        "captured": ("%@ took %@ from %@", "%@ 从 %@ 手中夺取了 %@"), "repelled": ("%@ held against %@", "%@ 击退了 %@ 的进攻"),
        "fell": ("%@ has lost all its land; its people remember", "%@ 失去了全部领土，但国人未忘故国"),
        "unified": ("%@ united the land. An age of unity begins", "%@ 统一了天下，统一时代开始"),
        "split": ("The united realm broke apart: %@ stand again", "统一王朝分裂：%@ 各自独立"),
        "revived": ("%@ rose again at %@", "%@ 在 %@ 复国"), "submitted": ("%@ submitted to %@", "%@ 归附于 %@"),
        "cooperation": ("%@ and %@ signed a cooperation agreement: open trade and mutual aid", "%@ 与 %@ 签署合作协定：开放贸易、互相援助"), "aid": ("%@ sent food to hungry %@", "%@ 向缺粮的 %@ 运送粮食援助"),
        "pact": ("%@ and %@ joined against %@", "%@ 与 %@ 结盟对抗 %@"), "monument": ("%@ finished a great monument by %@: the %@", "%@ 在%@旁建成了%@"), "annex": ("%@ tore up its alliance and marched to annex %@", "%@ 撕毁盟约，出兵吞并 %@"), "annex_off": ("%@ called off the annexation of %@ and made the alliance again", "%@ 吞并 %@ 失利，罢兵并重新结盟"), "ally_rebuild": ("%@ helped its fallen ally %@ rise again at %@", "%@ 帮助盟友 %@ 在%@重新建国"), "extinct": ("%@ has passed into history: at most %@ people, %@ dead; its national cemetery is laid out", "%@ 已经灭亡：最多时有 %@ 人，共有 %@ 人逝去，国家公墓已经建成"), "monument_taken": ("%@ took the %@ landmark %@: its armies fight twice as hard", "%@ 夺取了 %@ 的地标%@，战力翻倍"), "ally_aid": ("%@ came to the aid of its ally %@ against %@", "%@ 出兵支援盟友 %@，对抗 %@"), "alliance_broken": ("The alliance of %@ and %@ fell apart", "%@ 与 %@ 的联盟破裂"),
        "harvest_good": ("Bumper harvest in %@", "%@ 喜获丰收"), "harvest_bad": ("Poor harvest in %@", "%@ 遭遇歉收"),
        "general": ("%@ rose as a general of %@", "%@ 成为 %@ 的名将"), "leader_died": ("%@, leader of %@, has died; %@ succeeds", "%@ 的领袖 %@ 去世，%@ 继位"),
        "breakthrough": ("A breakthrough quickens research in %@", "%@ 出现技术突破"), "town_defect": ("%@ went over to %@", "%@ 倒戈归于 %@"),
        "succession": ("A succession dispute shakes the united realm", "继承争议动摇了统一王朝"), "independence": ("%@ demands independence", "%@ 要求独立"),
        "refugees": ("%@ people fled %@", "%@ 人逃离了 %@"), "invaders": ("An army of %@ makes camp before %@", "%@ 的军队在 %@ 城外扎营"), "player_stateless": ("%@ is no more: you travel without a nation", "%@ 已不复存在：你成为无国籍旅人"), "tower_seen": ("%@ stands %@ storeys high", "%@ 高 %@ 层"), "district_founded": ("The people of %@ founded %@", "%@ 的居民建立了 %@"), "lift_built": ("An elevator was installed (%@ stops)", "安装了一部电梯（%@ 个停靠层）"), "storey_added": ("%@ built a house up to %@ storeys", "%@ 把一座房子加盖到 %@ 层"), "civ_town_seen": ("%@ of %@ comes into view", "%@（%@）出现在眼前"), "restart": ("No one is left. Civilisation must begin again", "世间已无人烟，文明将重新开始"),
        "resettled": ("New settlers begin again: %@", "新的移民重新开始：%@"), "arsenal": ("%@ mastered %@", "%@ 掌握了 %@"),
        "capital_named": ("%@ made %@ its capital", "%@ 定都 %@"), "capital_lost": ("%@ lost its capital %@", "%@ 的首都 %@ 失守"),
        "capital_moved": ("%@ moved its capital to %@", "%@ 迁都至 %@"), "capital_restored": ("%@ raised a new capital at %@", "%@ 在 %@ 重建首都"),
        "palace_ruined": ("The palace of %@ lies in ruins", "%@ 的王宫损毁"), "city_founded": ("%@ was founded for %@", "%@ 建城，归属 %@"),
        "palace": ("palace", "王宫"), "fortress": ("fortress", "要塞"), "barracks": ("barracks", "军营"), "watchtower": ("watchtower", "瞭望塔"),
        "granary": ("granary", "粮仓"), "windmill": ("windmill", "风车"), "market": ("market", "市场"),
        "breach": ("%@ breached the walls of %@", "%@ 攻破了 %@ 的城墙"), "no_road": ("The army of %@ found no way to %@ and turned back", "%@ 的军队找不到通往 %@ 的路，撤军"), "battle": ("%@ and %@ fought in the field near %@", "%@ 与 %@ 在 %@ 附近野战"),
        "festival": ("%@ holds a festival", "%@ 举办了庆典"), "wedding_player": ("You and %@ are married", "你与 %@ 结为伴侣"), "tavern": ("tavern", "酒馆"), "warehouse": ("warehouse", "仓库"), "mine": ("mine", "矿井"),
        "courting": ("%@ and %@ are courting", "%@ 和 %@ 开始相恋"), "split_up": ("%@ and %@ parted ways", "%@ 和 %@ 分手了"),
        "t_festival": ("What a feast that was!", "那场庆典真热闹！"), "t_date": ("A lovely walk.", "一起散步真好。"), "t_breakup": ("My heart is heavy.", "心里很难受。"),
        "t_court": ("I keep thinking of %@.", "我总是想起 %@。"), "t_rejected": ("%@ loves another.", "%@ 心有所属。"), "t_revel": ("A fine evening at the tavern.", "酒馆的夜晚真快活。"), "soldier": ("soldier", "士兵"), "refugee": ("refugee", "难民"),
    ]
    static let nationSeeds: [(String, String, String)] = [("Azure", "青曜", "#4a8af0"), ("Crimson", "赤焰", "#e8504a"), ("Golden", "金穗", "#e8b83a")]

    // MARK: founding
    /// Create the first nations (once) and divide the living towns between them by geography: one nation
    /// for each town there is, up to the founding peoples the game names. One village makes one nation;
    /// no town makes none. Nobody is invented to make up a number.
    func foundNations() {
        let living = settlements.values.filter { !$0.abandoned }.count
        if realm.nations.isEmpty && living > 0 {
            realm.rng = RNG(seed: Int(truncatingIfNeeded: rng.state) ^ 0x5eed)
            for (i, n) in Society.nationSeeds.prefix(min(Society.nationSeeds.count, living)).enumerated() {
                var nat = Nation()
                nat.id = i + 1; nat.nameEn = n.0; nat.nameZh = n.1; nat.color = n.2; nat.techCount = legacyTech
                realm.nations.append(nat)
            }
            // they start out knowing each other: their villages lie close together
            for a in realm.nations { for b in realm.nations where b.id > a.id { realm.meet(a.id, b.id, at: world.time) } }
            realm.eraSince = world.time
        }
        let towns = settlements.values.filter { !$0.abandoned }.sorted { $0.id < $1.id }
        let open = towns.filter { ($0.nation ?? 0) == 0 }
        if !open.isEmpty {
            // farthest-point seeds, then nearest seed
            var seeds: [Settlement] = []
            for n in realm.nations { if let t = towns.first(where: { $0.nation == n.id }) { seeds.append(t) } }
            var free = realm.nations.filter { ($0.status ?? 0) != 2 }.map { $0.id }.filter { id in !towns.contains { $0.nation == id } }
            var pool = open
            while !free.isEmpty && !pool.isEmpty {
                let pick: Settlement
                if seeds.isEmpty { pick = pool[0] }
                else { pick = pool.max { a, b in
                    let da = seeds.map { ($0.center - a.center).lengthSquared }.min()!, db = seeds.map { ($0.center - b.center).lengthSquared }.min()!
                    return da != db ? da < db : a.id > b.id }! }
                pick.nation = free.removeFirst()
                seeds.append(pick)
                pool.removeAll { $0 === pick }
            }
            for t in pool {
                let near = seeds.min { a, b in
                    let da = (a.center - t.center).lengthSquared, db = (b.center - t.center).lengthSquared
                    return da != db ? da < db : a.id < b.id }
                t.nation = near?.nation ?? realm.nations.first?.id
            }
        }
        for a in agents.values where a.nation == nil { a.nation = settlements[a.sid]?.nation }
        for k in realm.nations.indices {
            let id = realm.nations[k].id
            if !towns.contains(where: { $0.nation == id }) { if realm.nations[k].exileSince == nil { realm.nations[k].exileSince = world.time } }
            else { realm.nations[k].exileSince = nil }
            if realm.nations[k].leader == 0 || agents[realm.nations[k].leader] == nil { realm.nations[k].leader = pickLeader(id) }
        }
        refreshNations()
    }

    func expeditionNation(_ group: [Agent], _ from: Settlement) -> Int {
        // settlers who mostly belong to a landless nation raise its banner again
        for n in realm.nations where n.exileSince != nil {
            let own = group.filter { $0.nation == n.id }.count
            if own * 2 > group.count {
                if let k = realm.ni(n.id) { realm.nations[k].exileSince = nil }
                emit("revived", [n.name(zh: zh), from.name(zh: zh)], from.center.center)
                return n.id
            }
        }
        return from.nation ?? 0
    }

    func pickLeader(_ nation: Int) -> Int {
        let now = world.time
        let adults = agents.values.filter { $0.stage(now) != "child" }
        var cands = adults.filter { $0.nation == nation && settlements[$0.sid]?.nation == nation }
        if cands.isEmpty { cands = adults.filter { $0.nation == nation } }
        if cands.isEmpty { cands = adults.filter { settlements[$0.sid]?.nation == nation } }   // lawful succession by the residents
        // a legend living in the nation takes the throne first (the rarest, then the most experienced)
        if let l = cands.filter({ $0.legend != nil }).max(by: { a, b in
            let ra = legend(of: a)?.rarity.rawValue ?? 0, rb = legend(of: b)?.rarity.rawValue ?? 0
            return ra != rb ? ra < rb : (level(of: a), -a.id) < (level(of: b), -b.id) }) { return l.id }
        let prime = cands.filter { $0.age(now) < 58 }
        let pool = prime.isEmpty ? cands : prime
        return pool.min { $0.birth != $1.birth ? $0.birth < $1.birth : $0.id < $1.id }?.id ?? 0
    }

    // MARK: queries
    public func towns(of nation: Int) -> [Settlement] { settlements.values.filter { !$0.abandoned && $0.nation == nation }.sorted { $0.id < $1.id } }
    func garrison(_ s: Settlement, create: Bool) -> Legion? {
        if let g = realm.legions.first(where: { $0.home == s.id && $0.state == 0 }) { return g }
        guard create else { return nil }
        let g = Legion()
        g.id = realm.nextLegion; realm.nextLegion += 1
        g.nation = s.nation ?? 0; g.home = s.id; g.pos = s.center.center
        realm.legions.append(g)
        return g
    }
    func identityShare(_ s: Settlement, _ nation: Int) -> Double {
        if s.members.isEmpty { return 0 }
        // prisoners of war held there are not its people: they neither stir it up nor carry it over
        let own = s.members.filter { agents[$0]?.captiveOf == nil }
        if own.isEmpty { return 0 }
        return Double(own.filter { agents[$0]?.nation == nation }.count) / Double(own.count)
    }
    func majorityIdentity(_ s: Settlement) -> Int {
        var c: [Int: Int] = [:]
        for id in s.members { if let a = agents[id], a.captiveOf == nil, let n = a.nation { c[n, default: 0] += 1 } }
        return c.max { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }?.key ?? (s.nation ?? 0)
    }
    func power(_ n: Nation) -> Double { (Double(n.pop) + 2 * Double(n.soldiers)) * legendBoost(n.id, .war) }
    func powerShare(_ id: Int) -> Double {
        let total = realm.nations.reduce(0) { $0 + power($1) }
        guard total > 0, let n = realm.nation(id) else { return 0 }
        return power(n) / total
    }

    /// Population pressure is about food, housing, work and land together, not head count.
    func refreshNations() {
        let cfg = realm.cfg
        let now = world.time
        for k in realm.nations.indices {
            let id = realm.nations[k].id
            let ts = towns(of: id)
            var pop = 0, homeless = 0, workers = 0, soldiers = 0
            var food = 0.0, slots = 0.0
            for s in ts {
                food += s.food
                slots += Double(s.count("farm", done: true)) * 2 + min(20, Double(s.trees.count + s.rocks.count + s.berries.count) / 2) + 3
                for mid in s.members {
                    guard let a = agents[mid] else { continue }
                    pop += 1
                    if a.home == -1 { homeless += 1 }
                    if a.legion != nil { soldiers += 1 } else if a.stage(now) == "adult" { workers += 1 }
                }
            }
            for lg in realm.legions where lg.nation == id && lg.state != 0 { soldiers += lg.members.filter { agents[$0] != nil && !(settlements[agents[$0]!.sid]?.nation == id) }.count }
            let p = max(1, Double(pop))
            var n = realm.nations[k]
            n.pop = pop; n.towns = ts.count; n.soldiers = soldiers; n.food = food
            n.identity = agents.values.filter { $0.nation == id }.count
            if n.founded == nil { n.founded = now }
            n.peakPop = max(n.peakPop ?? 0, pop); n.peakTowns = max(n.peakTowns ?? 0, ts.count); n.peakSoldiers = max(n.peakSoldiers ?? 0, soldiers)
            if let seat = (n.capital.flatMap { settlements[$0] } ?? ts.first) { n.lastSeat = seat.center }
            n.pFood = pop == 0 ? 0 : min(1, max(0, 1 - food / (p * cfg.foodPerHead)))
            n.pHousing = pop == 0 ? 0 : Double(homeless) / p
            n.pJobs = workers == 0 ? 0 : min(1, max(0, (Double(workers) - slots) / Double(workers)))
            n.pLand = ts.isEmpty ? 0 : min(1, max(0, p / (Double(ts.count) * cfg.landPerTown) - 0.4) / 0.8)
            n.pressure = cfg.wFood * n.pFood + cfg.wHousing * n.pHousing + cfg.wJobs * n.pJobs + cfg.wLand * n.pLand
            let soft = cfg.softPerTown * Double(max(1, ts.count)), hard = cfg.hardPerTown * Double(max(1, ts.count))
            if p > soft { n.pressure += 0.3 * min(1, (p - soft) / max(1, hard - soft)) }
            realm.nations[k] = n
        }
    }

    // MARK: armies (one model for near and far: the camera never changes an outcome)
    func follow(_ a: Agent, _ lg: Legion, _ dt: Double) {
        // soldiers keep their place in the formation: foot in front, bows behind, horse on the wings,
        // engines and the supply train to the rear (or out on the road with a convoy)
        let unit = a.unit ?? Unit.infantry
        var fwd = Vec2(0, 1)
        if let r = lg.route, !r.isEmpty { let to = r[min(lg.routeI ?? 0, r.count - 1)] - lg.pos; if to.length > 1 { fwd = to.normalized } }
        if lg.state == 2, let t = settlements[lg.target] { let to = t.center.center - lg.pos; if to.length > 1 { fwd = to.normalized } }
        if lg.state == 4, let f = lg.foe.flatMap({ realm.legion($0) }) { let to = f.pos - lg.pos; if to.length > 1 { fwd = to.normalized } }
        let side = Vec2(-fwd.y, fwd.x)
        // the formation grows with the army: wider and deeper ranks, so a big army is not piled on 36 places
        let n = lg.members.count
        let cols = n > 96 ? 24 : 12, rows = max(3, Int((Double(n) / Double(cols * 2)).rounded(.up)))
        let k = Double(a.id % cols) * 12 / Double(cols), row = Double((a.id / cols) % rows)
        let span = Double(cols) / 12
        var slot = lg.pos
        switch unit {
        case Unit.archer: slot = lg.pos + fwd * (-16 - row * 9) + side * ((k - 5.5) * 8 * span)
        case Unit.cavalry: slot = lg.pos + fwd * (4 - row * 8) + side * ((a.id % 2 == 0 ? 1.0 : -1.0) * (58 + k * 5))
        case Unit.siege: slot = lg.pos + fwd * -38 + side * ((k - 5.5) * 10)
        case Unit.supply:
            if let at = lg.convoyAt, let h = settlements[lg.home] { slot = point(on: [h.center.center, lg.pos], at: at) + side * ((k - 5.5) * 3) }
            else { slot = lg.pos + fwd * -56 + side * ((k - 5.5) * 6) }
        default: slot = lg.pos + fwd * (14 - row * 9) + side * ((k - 5.5) * 8 * span)
        }
        if lg.state == 2 || lg.state == 4 { slot = slot + Vec2(sin(world.time * 2 + Double(a.id)) * 3, cos(world.time * 1.7 + Double(a.id)) * 3) }
        // local avoidance: a place in the formation that is inside a wall, water or rock is given up for a
        // place in line behind the standard, along the road just walked (narrow ways are passed in single file)
        if world.blocked(slot.tile.x, slot.tile.y) {
            let k = Double(lg.members.firstIndex(of: a.id) ?? 0)
            slot = trail(lg, behind: 8 + k * 7)
        }
        let to = slot - a.pos
        let stepLen = Society.speed * 1.8 * dt
        a.sleeping = false
        if to.length > 600 { a.pos = slot; return }          // far behind (e.g. just loaded): catch up at once
        if to.length <= stepLen { a.pos = slot; a.facing = fwd } else { a.pos = a.pos + to.normalized * stepLen; a.moving = true; a.facing = to.normalized }
        a.hunger = min(a.hunger, 0.5)                         // fed from the supply line, not from the village pot
    }

    /// A point on the legion's route `d` pixels behind its standard.
    func trail(_ lg: Legion, behind d: Double) -> Vec2 {
        guard let r = lg.route, !r.isEmpty else { return lg.pos }
        var left = d
        var p = lg.pos
        var i = min(lg.routeI ?? 0, r.count - 1)
        while left > 0 {
            let q = i > 0 ? r[i - 1] : r[0]
            let seg = p.distance(to: q)
            if seg >= left { return p + (q - p).normalized * left }
            left -= seg; p = q
            if i == 0 { return p }
            i -= 1
        }
        return p
    }

    func move(_ a: Agent, to ns: Settlement) {
        guard let s = settlements[a.sid], s !== ns else { return }
        abort(a, s)
        leaveHome(a, s)
        s.members.removeAll { $0 == a.id }
        ns.members.append(a.id)
        a.sid = ns.id
    }

    func enlist(_ a: Agent, _ g: Legion) {
        if let s = settlements[a.sid] { abort(a, s) }
        a.legion = g.id; a.job = "soldier"; a.hp = realm.cfg.soldierHP
        g.members.append(a.id)
    }

    func discharge(_ a: Agent) {
        if let lid = a.legion, let g = realm.legion(lid) { g.members.removeAll { $0 == a.id } }
        a.legion = nil; a.job = ""; a.hp = nil; a.unit = nil
    }

    func conscription() {
        let cfg = realm.cfg
        let now = world.time
        for s in settlements.values.filter({ !$0.abandoned }).sorted(by: { $0.id < $1.id }) {
            guard let nid = s.nation, let n = realm.nation(nid) else { continue }
            let adults = s.members.compactMap { agents[$0] }.filter { let g = $0.age(now); return g >= 18 && g <= 50 && $0.refugee == nil }
            let serving = adults.filter { $0.legion != nil }
            var rate = cfg.conscriptBase + cfg.conscriptPressure * min(1, n.pressure) + (realm.atWar(nid) ? cfg.conscriptWar : 0)
            if realm.era == 1 { rate = cfg.conscriptUnified }
            var target = adults.count >= 8 ? max(2, Int(Double(adults.count) * rate)) + 2 * min(1, s.count("barracks", done: true)) + 3 * min(1, s.count("fortress", done: true)) : 0
            // a landmark's town keeps the largest garrison
            if target > 0 && landmarkTown(s) { target = target * 2 + 4 }
            if serving.count < target {
                let g = garrison(s, create: true)!
                g.nation = nid
                var need = min(2, target - serving.count)
                for a in adults.sorted(by: { $0.id < $1.id }) where need > 0 && a.legion == nil && a.pregnantDue < 0 && !a.travelling && a.age(now) <= 45 {
                    enlist(a, g); need -= 1
                }
            } else if serving.count > target + 1 && !realm.atWar(nid), let g = garrison(s, create: false), let last = g.members.last, let a = agents[last] {
                discharge(a)
            }
        }
    }

    /// Supply along the straight line home: distance hurts, roads and depots help,
    /// water without a bridge hurts. Players change this by building or breaking them.
    public func supply(from: TilePos, to: TilePos, nation: Int) -> Double {
        let cfg = realm.cfg
        let dx = Double(to.x - from.x), dy = Double(to.y - from.y)
        let dist = max(1, (dx * dx + dy * dy).squareRoot())
        let n = Int(dist)
        var road = 0, wetRuns = 0
        var inWater = false
        let px = -dy / dist, py = dx / dist
        let roadIDs: Set<UInt8> = [T["cobble_road"]!, T["path"]!, content.tid("bridge_wood"), content.tid("bridge_stone")]
        for i in 0...n {
            let x = Double(from.x) + dx * Double(i) / dist, y = Double(from.y) + dy * Double(i) / dist
            var onRoad = false, wet = false
            let cx = Int(x.rounded()), cy = Int(y.rounded())
            wet = content.water[Int(world.tile(0, cx, cy))]
            for o in [0.0, 1, -1, 2, -2] {
                let tx = Int((x + px * o).rounded()), ty = Int((y + py * o).rounded())
                if roadIDs.contains(world.tile(1, tx, ty)) { onRoad = true; break }
            }
            if onRoad { road += 1; inWater = false }
            else if wet { if !inWater { wetRuns += 1 }; inWater = true }
            else { inWater = false }
        }
        var v = 1 - min(0.5, dist / cfg.supplyDistance * 0.5)
        v += cfg.supplyRoad * Double(road) / Double(n + 1)
        v -= min(0.5, cfg.supplyWater * Double(wetRuns))
        var depots = 0
        for d in realm.depots where d.nation == nation {
            // distance from the depot to the segment
            let t = max(0, min(1, (Double(d.x - from.x) * dx + Double(d.y - from.y) * dy) / (dist * dist)))
            let ex = Double(from.x) + dx * t - Double(d.x), ey = Double(from.y) + dy * t - Double(d.y)
            if ex * ex + ey * ey <= Double(cfg.depotRange * cfg.depotRange) { depots += 1 }
        }
        v += cfg.supplyDepot * Double(min(2, depots))
        if powerShare(nation) > cfg.dominance { v *= cfg.strongSupply }
        return min(cfg.supplyMax, max(cfg.supplyMin, v))
    }

    /// Knock holes into finished buildings; builders have to pay and work to repair them.
    @discardableResult func damage(_ s: Settlement, buildings n: Int) -> Int {
        var done = s.buildings.filter { $0.done && $0.type != "farm" }.sorted { $0.id < $1.id }
        var hit = 0
        let rubble = content.tid("rubble")
        var ruins = s.buildings.reduce(0) { $0 + $1.retry.count }
        for _ in 0..<n where !done.isEmpty {
            let b = done.remove(at: realm.rng.index(done.count))
            var solid = b.cells.indices.filter { b.cells[$0].layer == 2 && !b.cells[$0].key.isEmpty && !b.retry.contains($0) }
            var broke = 0
            while broke < 5 && !solid.isEmpty && ruins < realm.cfg.maxRuinsPerTown {
                let ci = solid.remove(at: realm.rng.index(solid.count))
                let t = TilePos(b.x + b.cells[ci].dx, b.y + b.cells[ci].dy)
                world.setTile(2, t.x, t.y, 0)
                if world.tile(3, t.x, t.y) == 0 { world.setTile(3, t.x, t.y, rubble) }
                b.retry.append(ci); b.placed -= 1
                broke += 1; ruins += 1
            }
            if broke > 0 { b.done = false; hit += 1 }
        }
        if hit > 0, let nid = s.nation { addFatigue(nid, realm.cfg.fatigueDamage * Double(hit)); s.planT = 0 }
        return hit
    }

    func flee(_ s: Settlement, share: Double, from old: Int, captor: Int) -> Int {
        let now = world.time
        var dests = towns(of: old).filter { $0 !== s }
        if dests.isEmpty { dests = settlements.values.filter { !$0.abandoned && $0 !== s && $0.nation != captor }.sorted { $0.id < $1.id } }
        guard let dest = dests.min(by: { ($0.center - s.center).lengthSquared < ($1.center - s.center).lengthSquared }) else { return 0 }
        var houses: [Int: [Agent]] = [:]
        for a in s.members.compactMap({ agents[$0] }) where a.legion == nil && a.nation != captor { houses[household(a, now), default: []].append(a) }
        var fled = 0
        let quota = Int(Double(s.members.count) * share)
        for hid in houses.keys.sorted() where fled < quota {
            if realm.rng.unit() > 0.6 { continue }
            for a in houses[hid]! {
                move(a, to: dest)
                a.refugee = now + realm.cfg.refugeeIntegrate * MP.year
                a.job = ""
                a.travelling = true
                a.travelTo = world.findFree(near: dest.center + TilePos(realm.rng.int(-12, 12), realm.rng.int(9, 13)), maxR: 8).center
                fled += 1
            }
        }
        if fled > 0 { emit("refugees", ["\(fled)", s.name(zh: zh)], s.center.center) }
        return fled
    }

    func capture(_ s: Settlement, by lg: Legion) {
        let cfg = realm.cfg
        let old = s.nation ?? 0
        if let g = garrison(s, create: false) { realm.legions.removeAll { $0 === g } }
        s.nation = lg.nation
        reflag(s)                       // the first thing that changes is the flags; the town itself stays as built
        s.unrest = 0.3
        damage(s, buildings: cfg.captureDamage)
        _ = flee(s, share: cfg.refugeeShare, from: old, captor: lg.nation)
        // the army stays as the garrison: occupation costs soldiers
        lg.home = s.id; lg.target = 0; lg.state = 0; lg.pos = s.center.center
        for id in lg.members { if let a = agents[id] { move(a, to: s) } }
        addFatigue(old, cfg.fatigueLostTown)
        if let r = realm.ri(old, lg.nation) { realm.relations[r].value = max(-1, realm.relations[r].value - 0.2) }
        realm.counts.captures += 1
        // the player's nation takes back its own former capital, with the player there
        if lg.nation == realm.player.nation, lg.nation != 0, s.formerCapital == lg.nation, old != lg.nation,
           let v = viewer, v.distance(to: s.center.center) < 900 {
            credit("capital_retaken", key: "\(s.id):\(gameYear)", nation: lg.nation, before: "owner \(old)", after: "owner \(lg.nation)",
                   at: s.center.center, rep: 0.15, args: [realm.nation(lg.nation)?.name(zh: zh) ?? "", cityName(s)])
        }
        reflag(s)                       // again: banners raised by the damage repairs carry the new colours too
        endSiege(s)
        emit("captured", [realm.nation(lg.nation)?.name(zh: zh) ?? "", realm.nation(old)?.name(zh: zh) ?? "", cityName(s)], s.center.center,
             nations: [lg.nation, old], city: s.id, cause: "siege", result: "owner=\(lg.nation)")
        s.planT = 0
        landCheck()
    }

    /// After any change of ownership: who is landless, is anyone alone on the map?
    func landCheck() {
        let now = world.time
        for k in realm.nations.indices {
            let id = realm.nations[k].id
            let has = !towns(of: id).isEmpty
            if !has && realm.nations[k].exileSince == nil {
                realm.nations[k].exileSince = now
                emit("fell", [realm.nations[k].name(zh: zh)], .zero)
                for r in realm.relations.indices where realm.relations[r].a == id || realm.relations[r].b == id {
                    if realm.relations[r].state == 1 { realm.relations[r].state = 2; realm.relations[r].since = now }
                    // (an alliance outlasts the fall: its ally may help it rise again)
                }
                for lg in realm.legions where lg.state != 0 && settlements[lg.target]?.nation == nil { sendHome(lg) }
            } else if has { realm.nations[k].exileSince = nil }
        }
        let landed = realm.nations.filter { $0.exileSince == nil }
        if realm.era == 0 && landed.count == 1 && livingSettlements >= 1 && agents.count > 0 { startUnity(landed[0].id) }
    }

    // MARK: diplomacy
    func setState(_ r: Int, _ state: Int) {
        let rel = realm.relations[r]
        if rel.state == state { return }
        realm.relations[r].state = state
        realm.relations[r].since = world.time
        if rel.state == 2 && state == 0 { realm.relations[r].truceEnded = world.time }
        let a = realm.nation(rel.a)?.name(zh: zh) ?? "", b = realm.nation(rel.b)?.name(zh: zh) ?? ""
        if state == 1 {
            realm.counts.wars += 1
            for id in [rel.a, rel.b] { if let k = realm.ni(id) { realm.nations[k].wars = (realm.nations[k].wars ?? 0) + 1 } }
            realm.relations[r].value = max(-1, rel.value - 0.3)
            realm.relations[r].pact = false
        } else if state == 2 {
            realm.counts.truces += 1
            for lg in realm.legions where lg.state == 1 || lg.state == 2 || lg.state == 4 {
                if let tn = settlements[lg.target]?.nation, (lg.nation == rel.a && tn == rel.b) || (lg.nation == rel.b && tn == rel.a) { sendHome(lg) }
            }
            emit("truce", [a, b], .zero, nations: [rel.a, rel.b], cause: String(format: "fatigue %.2f/%.2f", realm.nation(rel.a)?.fatigue ?? 0, realm.nation(rel.b)?.fatigue ?? 0), result: "truce")
        } else { emit("peace", [a, b], .zero, nations: [rel.a, rel.b], cause: "truce ended", result: "peace") }
    }

    func declare(_ a: Int, on b: Int) {
        guard let r = realm.ri(a, b), realm.relations[r].state == 0 else { return }
        if realm.nation(a)?.founder != nil && realm.nation(b)?.founder != nil { return }      // PrimeGod realms: never
        setState(r, 1)
        emit("war", [realm.nation(a)?.name(zh: zh) ?? "", realm.nation(b)?.name(zh: zh) ?? ""], towns(of: b).first?.center.center ?? .zero,
             nations: [a, b], cause: String(format: "pressure %.2f", realm.nation(a)?.pressure ?? 0), result: "war")
        muster(a, against: b)
        // the attacked nation's allies come to its defence: they go to war with the attacker at once (an ally's
        // duty is not weighed against how strong the attacker is) and send their armies
        for c in allies(of: b) where c != a {
            if realm.nation(c)?.founder != nil && realm.nation(a)?.founder != nil { continue }
            // (an ally just out of a truce with the attacker keeps its rest: it sends no war until the peace is old enough)
            guard let rc = realm.ri(c, a), realm.relations[rc].state == 0 else { continue }
            if let ended = realm.relations[rc].truceEnded, world.time - ended < realm.cfg.peaceCooldown * MP.year { continue }
            setState(rc, 1)
            emit("ally_aid", [realm.nation(c)?.name(zh: zh) ?? "", realm.nation(b)?.name(zh: zh) ?? "", realm.nation(a)?.name(zh: zh) ?? ""],
                 towns(of: b).first?.center.center ?? .zero, nations: [c, b, a], cause: "alliance", result: "war")
            muster(c, against: a)
        }
    }

    /// A nation's allies: those it has a pact with, or a cooperation agreement of full trust, at peace with it.
    public func allies(of n: Int) -> [Int] {
        realm.relations.filter { ($0.a == n || $0.b == n) && $0.state == 0 && ($0.pact || $0.value >= realm.cfg.coopTrust) }
            .map { $0.a == n ? $0.b : $0.a }.filter { realm.nation($0)?.exileSince == nil }.sorted()
    }

    /// How much harder a nation's armies fight: fighting a war side by side with an ally (both at war with a
    /// common enemy), by `allyPower`; otherwise 1.
    public func allianceBonus(_ n: Int) -> Double {
        let foes = Set(realm.relations.filter { ($0.a == n || $0.b == n) && $0.state == 1 }.map { $0.a == n ? $0.b : $0.a })
        guard !foes.isEmpty else { return 1 }
        for c in allies(of: n) where foes.contains(where: { realm.atWar(c, $0) }) { return realm.cfg.allyPower }
        return 1
    }

    /// Nations at peace grow closer; once they trust each other they sign a cooperation agreement (trade and
    /// mutual aid), and a hungry town is sent food by its friend's best-fed town (moved, not made: the giver
    /// has as much less). War, grudges and claims still pull relations down as before.
    func cooperate(_ dty: Double) {
        let cfg = realm.cfg, now = world.time
        for r in realm.relations.indices where realm.relations[r].state == 0 {
            let was = realm.relations[r].value
            realm.relations[r].value = min(1, was + cfg.coopRate * dty)
            if was < cfg.coopTrust && realm.relations[r].value >= cfg.coopTrust, let a = realm.nation(realm.relations[r].a), let b = realm.nation(realm.relations[r].b) {
                emit("cooperation", [a.name(zh: zh), b.name(zh: zh)], towns(of: a.id).first?.center.center ?? .zero, nations: [a.id, b.id], cause: "peace", result: "cooperation")
            }
        }
        for r in realm.relations where r.state == 0 && r.value >= cfg.coopTrust {
            for (x, y) in [(r.a, r.b), (r.b, r.a)] {
                func perHead(_ s: Settlement) -> Double { s.food / Double(max(1, s.members.count)) }
                guard let hungry = towns(of: x).filter({ perHead($0) < 2 }).min(by: { perHead($0) != perHead($1) ? perHead($0) < perHead($1) : $0.id < $1.id }),
                      let giver = towns(of: y).max(by: { perHead($0) != perHead($1) ? perHead($0) < perHead($1) : $0.id > $1.id }),
                      perHead(giver) > 10 else { continue }
                let need = Double(hungry.members.count) * 4 - hungry.food
                let n = min(need, (giver.food - Double(giver.members.count) * 10) * 0.2) * min(1, dty * 24)
                guard n >= 1 else { continue }
                giver.food -= n; hungry.food += n
                if now >= (realm.cool["aid-\(x)"] ?? 0) {
                    realm.cool["aid-\(x)"] = now + MP.year / 4
                    emit("aid", [giver.name(zh: zh), hungry.name(zh: zh)], hungry.center.center)
                }
            }
        }
    }

    func canDeclare(_ a: Int, on b: Int) -> Bool {
        let cfg = realm.cfg
        guard let r = realm.relation(a, b), r.state == 0, world.time - r.since >= cfg.peaceCooldown * MP.year,
              let na = realm.nation(a), let nb = realm.nation(b), na.exileSince == nil, nb.exileSince == nil else { return false }
        // only on a nation far weaker: between nations of like strength there is no war, only cooperation
        guard power(na) >= cfg.warGap * max(1, power(nb)) else { return false }
        return na.fatigue < cfg.fatigueDeclareMax && na.soldiers >= cfg.minAttack + 1
    }

    func diplomacy(_ dty: Double) {
        let cfg = realm.cfg
        let now = world.time
        let totalPop = max(1, agents.count)
        let hardEverywhere = realm.intensity / Double(totalPop) >= cfg.intensityHard
        // wars end in a truce: tired nations, or a world that has bled too much
        for r in realm.relations.indices where realm.relations[r].state == 1 {
            let rel = realm.relations[r]
            let fa = realm.nation(rel.a)?.fatigue ?? 0, fb = realm.nation(rel.b)?.fatigue ?? 0
            let long = now - rel.since >= cfg.minWar * MP.year
            if hardEverywhere || max(fa, fb) >= cfg.fatigueHard || (long && max(fa, fb) >= cfg.fatigueSoft) { setState(r, 2) }
        }
        // truces become peace after the minimum rest
        for r in realm.relations.indices where realm.relations[r].state == 2 && now - realm.relations[r].since >= cfg.minTruce * MP.year { setState(r, 0) }
        // balance of power: the two weaker nations lean on each other
        let landed = realm.nations.filter { $0.exileSince == nil && ($0.status ?? 0) != 2 }
        // nations with towns side by side have met
        for a in landed { for b in landed where b.id > a.id { realm.meet(a.id, b.id, at: now) } }
        cooperate(dty)
        if landed.count >= 3, let strong = landed.max(by: { power($0) < power($1) }) {
            let share = powerShare(strong.id)
            // the two strongest of the rest lean on each other (however many nations there are)
            let others = landed.filter { $0.id != strong.id }.sorted { power($0) != power($1) ? power($0) > power($1) : $0.id < $1.id }
            if let r = realm.ri(others[0].id, others[1].id) {
                if share > cfg.dominance && !realm.relations[r].pact && now >= (realm.cool["pact"] ?? 0) {
                    realm.relations[r].pact = true
                    realm.relations[r].value = min(1, realm.relations[r].value + 0.4)
                    if realm.relations[r].state == 1 { setState(r, 2) }
                    emit("pact", [others[0].name(zh: zh), others[1].name(zh: zh), strong.name(zh: zh)], .zero)
                }
            }
            // an overstretched giant pays to govern what it holds
            if share > cfg.dominance {
                for s in towns(of: strong.id) where majorityIdentity(s) != strong.id { s.food = max(0, s.food - cfg.governFood * Double(s.members.count) * dty) }
            }
        }
        // a nation with one exhausted town may submit to a giant instead of being stormed
        for w in landed where w.towns == 1 && w.fatigue >= cfg.submitFatigue && powerShare(w.id) < cfg.submitShare {
            guard let d = landed.first(where: { $0.id != w.id && realm.atWar($0.id, w.id) && powerShare($0.id) > cfg.dominance }), let s = towns(of: w.id).first else { continue }
            if let g = garrison(s, create: false) { g.nation = d.id }
            s.nation = d.id; s.unrest = 0.2
            emit("submitted", [w.name(zh: zh), d.name(zh: zh)], s.center.center)
            landCheck()
            return
        }
        if realm.era != 0 { return }
        // declarations
        for n in realm.nations where n.exileSince == nil {
            var targets = realm.nations.filter { $0.id != n.id && canDeclare(n.id, on: $0.id) }
            if targets.isEmpty { continue }
            targets.sort { a, b in
                let ra = realm.relation(n.id, a.id)?.value ?? 0, rb = realm.relation(n.id, b.id)?.value ?? 0
                return ra != rb ? ra < rb : power(a) < power(b) }
            // allies do not attack each other
            targets.removeAll { realm.relation(n.id, $0.id)?.pact == true }
            guard let t = targets.first else { continue }
            let forced = n.overT >= cfg.hardPopHold * MP.year
            var chance = cfg.warChance * min(1, max(0, n.pressure - cfg.warPressure) / max(0.05, cfg.warPressureFull - cfg.warPressure))
            chance *= 1 - 0.5 * (realm.relation(n.id, t.id)?.value ?? 0)
            let allied = realm.relations.contains { $0.pact && ($0.a == n.id || $0.b == n.id) }
            if allied && powerShare(t.id) > cfg.dominanceRelease { chance = max(chance, 0.3) * cfg.pactWar }
            if powerShare(n.id) > cfg.dominance { chance = max(chance, cfg.ambition) }
            chance *= warZeal(n.id)                                   // a legend of war on the throne
            if forced || realm.rng.unit() < chance * dty {
                declare(n.id, on: t.id)
                if let k = realm.ni(n.id) { realm.nations[k].overT = 0 }
                // an ally joins against the strong nation
                if let pr = realm.relations.first(where: { $0.pact && ($0.a == n.id || $0.b == n.id) }) {
                    let ally = pr.a == n.id ? pr.b : pr.a
                    if ally != t.id && canDeclare(ally, on: t.id) { declare(ally, on: t.id) }
                }
            }
        }
        // keep armies in the field while a war lasts
        for rel in realm.relations where rel.state == 1 {
            muster(rel.a, against: rel.b)
            muster(rel.b, against: rel.a)
        }
        // exiles come home: a town that still feels theirs rises, or their people settle anew
        for n in realm.nations {
            guard let since = n.exileSince else { continue }
            // an ally lifts it up long before it could rise alone
            if now - since >= cfg.exileMax * 0.25 * MP.year && allyRebuild(n.id) { break }
            guard now - since >= cfg.exileMax * MP.year else { continue }
            if restoreNation(n.id) { break }
        }
    }

    /// Give a landless nation land again without inventing people: a town where
    /// its identity is strong changes flag, otherwise existing residents secede and settle.
    @discardableResult func restoreNation(_ id: Int) -> Bool {
        guard let n = realm.nation(id), n.regional != true else { return false }
        let all = settlements.values.filter { !$0.abandoned }.sorted { $0.id < $1.id }
        let cand = all.filter { s in towns(of: s.nation ?? 0).count > 1 }.max { identityShare($0, id) < identityShare($1, id) }
        if let s = cand, identityShare(s, id) >= 0.34 {
            flip(s, to: id)
            emit("revived", [n.name(zh: zh), s.name(zh: zh)], s.center.center)
            grantLandmark(id, at: s)
            return true
        }
        return secede(id)
    }

    func flip(_ s: Settlement, to id: Int) {
        let old = s.nation ?? 0
        if let g = garrison(s, create: false) {
            // loyal soldiers withdraw to the nearest town their nation still holds; the rest change sides
            if let back = towns(of: old).filter({ $0 !== s }).min(by: { ($0.center - s.center).lengthSquared < ($1.center - s.center).lengthSquared }) {
                let loyal = g.members.filter { agents[$0]?.nation == old }
                let bg = garrison(back, create: true)!
                for mid in loyal { if let a = agents[mid] { move(a, to: back); a.legion = bg.id; bg.members.append(mid); a.travelling = true; a.travelTo = back.center.center } }
                g.members.removeAll { loyal.contains($0) }
            }
            g.nation = id
        }
        s.nation = id
        s.unrest = 0
        reflag(s)
        if let r = realm.ri(old, id) { realm.relations[r].value = max(-1, realm.relations[r].value - 0.3) }
        landCheck()
    }

    @discardableResult func secede(_ id: Int) -> Bool {
        guard let n = realm.nation(id) else { return false }
        let now = world.time
        guard let src = settlements.values.filter({ !$0.abandoned && $0.members.count >= 9 })
                .max(by: { $0.members.count != $1.members.count ? $0.members.count < $1.members.count : $0.id > $1.id }) else { return false }
        let site = world.findSite(from: src.center, minR: 80 * townSpread, maxR: 170 * townSpread, salt: 5000 + nextSID * 17, avoid: settlements.values.map { $0.center }, avoidDist: 70 * townSpread)
        if site.isNone { return false }
        var houses: [Int: [Agent]] = [:]
        for a in src.members.compactMap({ agents[$0] }) where a.legion == nil { houses[household(a, now), default: []].append(a) }
        let order = houses.keys.sorted { a, b in
            let ia = houses[a]!.filter { $0.nation == id }.count, ib = houses[b]!.filter { $0.nation == id }.count
            return ia != ib ? ia > ib : a < b }
        let want = min(12, max(3, src.members.count / 3))
        var group: [Agent] = []
        for h in order where group.count < want { group += houses[h]! }
        if group.count < 3 { return false }
        let ns = foundSettlement(site)
        ns.nation = id
        let food = min(src.food * 0.3, Double(group.count) * 8), wood = min(src.wood * 0.3, 30)
        src.food -= food; src.wood -= wood
        ns.food = food; ns.wood = wood
        for a in group {
            move(a, to: ns)
            a.nation = id                                   // they take up the old banner
            a.travelling = true
            a.travelTo = world.findFree(near: site + TilePos(realm.rng.int(-4, 4), realm.rng.int(2, 5)), maxR: 6).center
        }
        if let k = realm.ni(id) { realm.nations[k].exileSince = nil; realm.nations[k].leader = pickLeader(id) }
        stats.founded += 1
        emit("revived", [n.name(zh: zh), ns.name(zh: zh)], site.center)
        grantLandmark(id, at: ns)
        return true
    }

    // MARK: unity and division
    func startUnity(_ id: Int) {
        realm.era = 1; realm.eraSince = world.time; realm.unifier = id; realm.fracture = 0
        realm.counts.unifications += 1
        for r in realm.relations.indices { realm.relations[r].state = 0; realm.relations[r].since = world.time; realm.relations[r].pact = false }
        for lg in realm.legions where lg.state != 0 { sendHome(lg) }
        // what was learned anywhere is now known everywhere
        let best = realm.nations.map { $0.techCount }.max() ?? 0
        for k in realm.nations.indices { realm.nations[k].techCount = best; realm.nations[k].fatigue *= 0.5 }
        emit("unified", [realm.nation(id)?.name(zh: zh) ?? ""], capital(of: id)?.center.center ?? .zero, nations: [id], city: realm.nation(id)?.capital, cause: "last rival fell", result: "unity")
    }

    func unity(_ dty: Double) {
        let cfg = realm.cfg
        let towns = settlements.values.filter { !$0.abandoned }.sorted { $0.id < $1.id }
        // trade: stocks flow towards towns that have less per head
        let heads = max(1, towns.reduce(0) { $0 + $1.members.count })
        for key in ["food", "wood", "stone"] {
            let total = towns.reduce(0.0) { $0 + $1.stock(key) }
            for s in towns {
                let fair = total * Double(s.members.count) / Double(heads)
                s.addStock(key, (fair - s.stock(key)) * cfg.unityTrade)
            }
        }
        let minority = 1 - Double(agents.values.filter { $0.nation == realm.unifier }.count) / Double(max(1, agents.count))
        realm.fracture += dty * (cfg.fractureBase + cfg.fractureIdentity * minority)
        for s in towns where (s.unrest ?? 0) >= 1 && world.time >= (realm.cool["independence"] ?? 0) {
            realm.fracture += cfg.fractureIndependence
            s.unrest = 0.5
            realm.cool["independence"] = world.time + 0.5 * MP.year
            realm.counts.events += 1
            emit("independence", [s.name(zh: zh)], s.center.center)
        }
        let age = (world.time - realm.eraSince) / MP.year
        // a united realm breaks only when it has really come apart; it is never split on a timer
        if realm.fracture >= 1 && age >= cfg.unityMin { split() }
    }

    /// End of a united age. The nations that stand again are the ones people still hold to and that
    /// really hold a town: as many as there are (two, five...), never a fixed number. The unifier keeps
    /// what is loyal to it. Fewer than two such peoples: the realm stays one, and the strain eases.
    @discardableResult func split() -> Bool {
        let cfg = realm.cfg
        let towns = settlements.values.filter { !$0.abandoned }.sorted { $0.id < $1.id }
        func military(_ s: Settlement, _ n: Int) -> Double {
            guard let g = garrison(s, create: false), !g.members.isEmpty else { return 0 }
            return Double(g.members.filter { agents[$0]?.nation == n }.count) / Double(g.members.count)
        }
        // each town goes to whoever its people and its garrison hold to most
        var owner: [Int: Int] = [:]
        for s in towns {
            var best = realm.unifier, bestScore = -1.0
            for n in realm.nations where (n.status ?? 0) != 2 {
                let score = cfg.splitIdentity * identityShare(s, n.id) + cfg.splitMilitary * military(s, n.id) + (n.id == realm.unifier ? 0.05 : 0)
                if score > bestScore || (score == bestScore && n.id < best) { bestScore = score; best = n.id }
            }
            owner[s.id] = best
        }
        let factions = Set(owner.values)
        if factions.count < 2 { realm.fracture = 0.4; return false }
        for lg in realm.legions where lg.state != 0 { if let h = settlements[lg.home] { disband(lg, into: h) } }
        for s in towns {
            s.nation = owner[s.id]
            s.unrest = 0
            if let g = garrison(s, create: false) { g.nation = s.nation ?? 0 }
        }
        realm.era = 0; realm.eraSince = world.time; realm.unifier = 0; realm.fracture = 0
        realm.counts.splits += 1
        let ids = factions.sorted()
        for a in ids { for b in ids where b > a {
            let r = realm.meet(a, b, at: world.time)
            realm.relations[r].state = 2; realm.relations[r].since = world.time; realm.relations[r].value = 0; realm.relations[r].pact = false
        } }
        for k in realm.nations.indices where factions.contains(realm.nations[k].id) {
            realm.nations[k].exileSince = nil; realm.nations[k].leader = pickLeader(realm.nations[k].id); realm.nations[k].overT = 0
            realm.nations[k].moving = nil
            if let seat = bestSeat(realm.nations[k].id) { setCapital(realm.nations[k].id, seat, kind: "capital_restored", cause: "division"); realm.nations[k].everCapital = true }
        }
        let names = ids.compactMap { realm.nation($0)?.name(zh: zh) }.joined(separator: zh ? "、" : ", ")
        emit("split", [names], .zero, nations: ids, cause: "fracture", result: "\(ids.count) nations")
        refreshNations()
        return true
    }

    // MARK: events
    func fire(_ kind: String, _ nation: Int) {
        guard let rule = realm.cfg.events[kind] else { return }
        realm.cool["\(kind):\(nation)"] = world.time + rule.cooldown * MP.year
        if rule.duration > 0 { realm.mods.append(RealmMod(kind: kind, nation: nation, until: world.time + rule.duration * MP.year)) }
        realm.counts.events += 1
    }
    func ready(_ kind: String, _ nation: Int) -> Bool { world.time >= (realm.cool["\(kind):\(nation)"] ?? 0) }

    func events(_ dty: Double) {
        let cfg = realm.cfg
        let now = world.time
        realm.mods.removeAll { $0.until <= now }
        for n in realm.nations where n.exileSince == nil {
            let ts = towns(of: n.id)
            let farms = ts.reduce(0) { $0 + $1.count("farm", done: true) }
            func roll(_ kind: String, _ cond: Bool) -> Bool {
                guard cond, ready(kind, n.id), let rule = cfg.events[kind] else { return false }
                return realm.rng.unit() < rule.chance * dty
            }
            let center = ts.first?.center.center ?? .zero
            if roll("harvest_good", farms >= 1 && !realm.active("harvest_bad", n.id, now)) { fire("harvest_good", n.id); emit("harvest_good", [n.name(zh: zh)], center) }
            if roll("harvest_bad", farms >= 1 && !realm.active("harvest_good", n.id, now)) { fire("harvest_bad", n.id); emit("harvest_bad", [n.name(zh: zh)], center) }
            if roll("general", n.soldiers >= 5), let g = realm.legions.filter({ $0.nation == n.id }).flatMap({ $0.members }).sorted().first, let a = agents[g] {
                fire("general", n.id); emit("general", [a.name(zh: zh), n.name(zh: zh)], a.pos)
            }
            let places = ts.reduce(0) { $0 + $1.count("school", done: true) + $1.count("lab", done: true) }
            if roll("breakthrough", n.techCount < Society.techs.count && (places >= 1 || n.techCount < 2)) { fire("breakthrough", n.id); emit("breakthrough", [n.name(zh: zh)], center) }
            if let l = agents[n.leader], roll("leader_died", l.age(now) >= 55) { die(l, "ill") }
            // effects that last
            if realm.active("harvest_good", n.id, now) { for s in ts { s.food += cfg.harvestBonus * Double(s.count("farm", done: true)) } }
            if realm.active("harvest_bad", n.id, now) { for s in ts { s.food *= 1 - cfg.harvestLoss } }
        }
        // (alliances now break only by annexation: Annexation.swift)
        for r in realm.relations.indices where realm.relations[r].pact && false {
            let rel = realm.relations[r]
            let third = realm.nations.first { $0.id != rel.a && $0.id != rel.b }!
            let weak = powerShare(third.id) < cfg.dominanceRelease
            guard weak, world.time >= (realm.cool["alliance_broken"] ?? 0), let rule = cfg.events["alliance_broken"] else { continue }
            if realm.rng.unit() < rule.chance * dty * 6 {
                realm.relations[r].pact = false
                realm.relations[r].value = max(-1, rel.value - 0.3)
                realm.cool["alliance_broken"] = world.time + rule.cooldown * MP.year
                realm.cool["pact"] = world.time + rule.cooldown * MP.year
                realm.counts.events += 1
                emit("alliance_broken", [realm.nation(rel.a)?.name(zh: zh) ?? "", realm.nation(rel.b)?.name(zh: zh) ?? ""], .zero)
            }
        }
    }

    func unrest(_ dty: Double) {
        let cfg = realm.cfg
        for s in settlements.values.filter({ !$0.abandoned }).sorted(by: { $0.id < $1.id }) {
            guard let nid = s.nation, !s.members.isEmpty else { continue }
            let mismatch = 1 - identityShare(s, nid)
            var u = s.unrest ?? 0
            if mismatch > 0.5 {
                let soldiers = Double(garrison(s, create: false)?.members.count ?? 0)
                var grow = cfg.unrestRate * mismatch * (1 - min(0.9, cfg.unrestGarrison * soldiers / Double(s.members.count)))
                if powerShare(nid) > cfg.dominance { grow *= cfg.strongUnrest }
                if s.food < Double(s.members.count) * 2 { grow *= 1.5 }
                u += grow * dty
            } else { u = max(0, u - 0.5 * dty) }
            s.unrest = u
            // a town that has had enough goes over to the nation most of its people belong to
            if realm.era == 0 && u >= 1 && ready("town_defect", s.id + 1000) {
                let to = majorityIdentity(s)
                if to != nid, let tn = realm.nation(to) {
                    fire("town_defect", s.id + 1000)
                    realm.counts.defections += 1
                    emit("town_defect", [s.name(zh: zh), tn.name(zh: zh)], s.center.center)
                    flip(s, to: to)
                }
            }
        }
    }

    // MARK: hourly
    public func realmHourly() {
        guard !realm.nations.isEmpty else { return }
        let cfg = realm.cfg
        let dty = Society.hour / MP.year
        let now = world.time
        if agents.isEmpty { restart(); return }
        if realm.era == 2 { realm.era = 0; realm.eraSince = now }
        refreshNations()
        realm.intensity *= pow(0.5, dty / cfg.intensityHalfLife)
        for k in realm.nations.indices {
            var n = realm.nations[k]
            if realm.atWar(n.id) { n.fatigue = min(1.5, n.fatigue + cfg.fatigueWarYear * dty) } else { n.fatigue = max(0, n.fatigue - cfg.fatigueRecovery * dty) }
            if n.pFood >= 0.95 && n.pop > 0 { n.fatigue = min(1.5, n.fatigue + cfg.fatigueHunger * dty) }
            n.overT = n.towns > 0 && Double(n.pop) > cfg.hardPerTown * Double(n.towns) ? n.overT + Society.hour : max(0, n.overT - Society.hour)
            if n.leader == 0 || agents[n.leader] == nil { n.leader = pickLeader(n.id) }
            realm.nations[k] = n
        }
        conscription()
        unrest(dty)
        landCheck()
        if realm.era == 1 { unity(dty) } else { diplomacy(dty) }
        events(dty)
        arsenalHourly()
        economyHourly()
        citiesHourly()
        weatherHourly()
        leisureHourly()
        petsHourly()
        spouseHourly()
        for a in agents.values { if let r = a.refugee, now >= r { a.refugee = nil } }
        realm.depots.removeAll { world.tile(2, $0.x, $0.y) != T["crate"] }
        civHourly()
    }

    /// Nobody is left. Say so, wait out any hold, then let new settlers begin as three peoples.
    func restart() {
        if realm.era != 2 {
            realm.era = 2; realm.eraSince = world.time
            realm.legions = []; realm.mods = []; realm.fracture = 0; realm.unifier = 0; realm.intensity = 0
            for r in realm.relations.indices { realm.relations[r].state = 0; realm.relations[r].pact = false; realm.relations[r].since = world.time }
            for k in realm.nations.indices { realm.nations[k].leader = 0; realm.nations[k].fatigue = 0; realm.nations[k].exileSince = world.time }
            realm.immigrationHold = max(realm.immigrationHold, world.time + realm.cfg.restartDelay * MP.year)
            emit("restart", [], .zero)
        }
        if world.time < realm.immigrationHold || minPopulation <= 0 { return }
        let origin = settlements.values.sorted { $0.id < $1.id }.last?.center ?? TilePos(0, 0)
        for s in settlements.values where !s.abandoned { s.abandoned = true; detach(s) }
        // the old nations have no one left: they pass into history. The newcomers are new peoples,
        // one for each village they found (as many as there are), with names and ids never used before.
        for k in realm.nations.indices where (realm.nations[k].status ?? 0) != 2 { realm.nations[k].status = 2 }
        let before = Set(settlements.keys)
        bootstrap(origin: origin, villages: 3, per: 4)
        let villages = settlements.values.filter { !before.contains($0.id) && !$0.abandoned }.sorted { $0.id < $1.id }
        var made: [Int] = []
        for v in villages {
            let id = newRealmNation(origin: "restart")
            v.nation = id; made.append(id)
            for m in v.members { agents[m]?.nation = id }
        }
        for a in made { for b in made where b > a { realm.meet(a, b, at: world.time) } }
        if !agents.isEmpty {
            realm.era = 0; realm.eraSince = world.time
            emit("resettled", [made.compactMap { realm.nation($0)?.name(zh: zh) }.joined(separator: zh ? "、" : ", ")], origin.center)
        }
    }

    /// Called for every death: armies shrink, nations tire, leaders are succeeded.
    func realmDeath(_ a: Agent, _ s: Settlement, _ cause: String) {
        var side = s.nation ?? 0
        let lg = a.legion.flatMap { realm.legion($0) }
        if let lg = lg { side = lg.nation }
        if cause == "battle" {
            // the one record of the fallen: written here, as each soldier dies, never by what is drawn
            let (key, sides) = battleKey(lg, side: side, near: a.pos)
            realm.ledger.record(nation: side, battle: key, sides: sides, at: lg?.pos ?? a.pos, time: world.time)
        }
        lg?.members.removeAll { $0 == a.id }
        if cause == "battle" {
            realm.intensity += 1
            let pop = Double(max(20, realm.nation(side)?.pop ?? 20))
            addFatigue(side, realm.cfg.fatigueDeath / pop)
        }
        for k in realm.nations.indices where realm.nations[k].leader == a.id {
            let heir = pickLeader(realm.nations[k].id)
            realm.nations[k].leader = heir
            fire("leader_died", realm.nations[k].id)
            emit("leader_died", [realm.nations[k].name(zh: zh), a.name(zh: zh), agents[heir]?.name(zh: zh) ?? "-"], a.pos)
            if realm.era == 1 && realm.nations[k].id == realm.unifier {
                realm.fracture += realm.cfg.fractureSuccession
                emit("succession", [], a.pos)
            }
        }
    }

    // MARK: integrity
    /// Canonical text of the whole simulation state (order-independent), for
    /// comparing two runs or a save with its reload.
    public func digest() -> String {
        func f(_ v: Double) -> String { String(format: "%.4f", v) }
        var out: [String] = ["t=\(f(world.time)) era=\(realm.era) unifier=\(realm.unifier) fr=\(f(realm.fracture)) next=\(nextID),\(nextSID),\(nextBID) rng=\(rng.state),\(realm.rng.state)"]
        for a in agents.values.sorted(by: { $0.id < $1.id }) {
            out.append("a\(a.id) s\(a.sid) n\(a.nation ?? 0) h\(a.home) p\(a.partner) l\(a.legion ?? 0) j\(a.job) \(f(a.pos.x)),\(f(a.pos.y)) \(f(a.hunger)) \(f(a.health)) hp\(f(a.hp ?? -1)) r\(f(a.refugee ?? -1)) c\(a.children.count)")
        }
        for s in settlements.values.sorted(by: { $0.id < $1.id }) {
            out.append("s\(s.id) n\(s.nation ?? 0) ab\(s.abandoned) m\(s.members.sorted()) \(f(s.food)) \(f(s.wood)) \(f(s.stone)) u\(f(s.unrest ?? 0)) b\(s.buildings.map { "\($0.id):\($0.type):\($0.placed):\($0.done)" })")
        }
        for n in realm.nations { out.append("n\(n.id) L\(n.leader) t\(n.techCount) \(f(n.research)) f\(f(n.fatigue)) rep\(f(n.rep)) ex\(f(n.exileSince ?? -1))") }
        for r in realm.relations { out.append("r\(r.a)\(r.b) \(r.state) \(f(r.value)) \(f(r.since)) \(r.pact)") }
        for l in realm.legions.sorted(by: { $0.id < $1.id }) { out.append("L\(l.id) n\(l.nation) h\(l.home) t\(l.target) st\(l.state) \(l.members.sorted()) \(f(l.pos.x)),\(f(l.pos.y)) \(f(l.supply))") }
        out.append("counts \(realm.counts) depots \(realm.depots.count) log \(log.count)")
        return out.joined(separator: "\n")
    }

    /// Every reference that points at something that no longer exists.
    public func audit() -> [String] {
        var out: [String] = []
        for a in agents.values.sorted(by: { $0.id < $1.id }) {
            guard let s = settlements[a.sid] else { out.append("agent \(a.id): settlement \(a.sid)"); continue }
            if !s.members.contains(a.id) { out.append("agent \(a.id): not a member of \(s.id)") }
            if a.partner != 0 && agents[a.partner] == nil { out.append("agent \(a.id): partner \(a.partner)") }
            if a.home >= 0 && s.building(a.home) == nil { out.append("agent \(a.id): home \(a.home)") }
            if let l = a.legion { if realm.legion(l)?.members.contains(a.id) != true { out.append("agent \(a.id): legion \(l)") } }
            if let t = a.task, t.bid != 0, s.building(t.bid) == nil { out.append("agent \(a.id): task building \(t.bid)") }
        }
        for s in settlements.values.sorted(by: { $0.id < $1.id }) where !s.abandoned {
            for m in s.members where agents[m]?.sid != s.id { out.append("settlement \(s.id): member \(m)") }
            for b in s.buildings { for r in b.residents where agents[r] == nil { out.append("building \(b.id): resident \(r)") } }
            if let n = s.nation, n != 0, realm.nation(n) == nil { out.append("settlement \(s.id): nation \(n)") }
        }
        for lg in realm.legions {
            for m in lg.members where agents[m]?.legion != lg.id { out.append("legion \(lg.id): member \(m)") }
            if settlements[lg.home] == nil { out.append("legion \(lg.id): home \(lg.home)") }
        }
        for n in realm.nations where n.leader != 0 && agents[n.leader] == nil { out.append("nation \(n.id): leader \(n.leader)") }
        for n in realm.nations {
            if let c = n.capital { if settlements[c] == nil || settlements[c]!.abandoned { out.append("nation \(n.id): capital \(c)") } }
            if let m = n.moving, settlements[m.to] == nil { out.append("nation \(n.id): moving to \(m.to)") }
        }
        let capitals = realm.nations.compactMap { $0.capital }
        if Set(capitals).count != capitals.count { out.append("two nations share a capital") }
        for s in settlements.values.sorted(by: { $0.id < $1.id }) where !s.abandoned {
            if let g = s.siege, realm.legion(g) == nil { out.append("settlement \(s.id): besieged by \(g)") }
        }
        for lg in realm.legions where lg.state != 0 && lg.target != 0 && settlements[lg.target] == nil { out.append("legion \(lg.id): target \(lg.target)") }
        if let p = realm.player.partner, agents[p] == nil { out.append("player: partner \(p)") }
        return out
    }

    /// Mend everything `audit` would report. Returns how many references were fixed.
    @discardableResult public func repairReferences() -> Int {
        var fixed = 0
        for a in agents.values.sorted(by: { $0.id < $1.id }) {
            guard let s = settlements[a.sid] else { agents[a.id] = nil; fixed += 1; continue }
            if !s.members.contains(a.id) { s.members.append(a.id); fixed += 1 }
            if a.partner != 0 && agents[a.partner] == nil { a.partner = 0; fixed += 1 }
            let kids = a.children.filter { agents[$0] != nil }
            if kids.count != a.children.count { a.children = kids }
            if a.home >= 0 && s.building(a.home) == nil { a.home = -1; fixed += 1 }
            if let l = a.legion {
                if let lg = realm.legion(l) { if !lg.members.contains(a.id) { lg.members.append(a.id); fixed += 1 } }
                else { a.legion = nil; a.job = ""; a.hp = nil; fixed += 1 }
            }
            if let t = a.task, t.bid != 0, s.building(t.bid) == nil { a.task = nil; a.path = []; fixed += 1 }
            a.rel = a.rel.filter { $0.key == 0 || agents[$0.key] != nil }
        }
        for s in settlements.values {
            let m = s.members.filter { agents[$0]?.sid == s.id }
            if m.count != s.members.count { fixed += s.members.count - m.count; s.members = m }
            for b in s.buildings {
                let r = b.residents.filter { agents[$0] != nil }
                if r.count != b.residents.count { fixed += b.residents.count - r.count; b.residents = r }
                if let o = b.owner, agents[o] == nil, r.isEmpty { b.owner = nil }
            }
            s.claims = s.claims.filter { agents[$0.value] != nil }
        }
        for lg in realm.legions {
            let m = lg.members.filter { agents[$0]?.legion == lg.id }
            if m.count != lg.members.count { fixed += lg.members.count - m.count; lg.members = m }
        }
        let before = realm.legions.count
        realm.legions.removeAll { settlements[$0.home] == nil || ($0.members.isEmpty && $0.state != 0) }
        fixed += before - realm.legions.count
        for k in realm.nations.indices {
            if let c = realm.nations[k].capital, settlements[c] == nil || settlements[c]!.abandoned { realm.nations[k].capital = nil; fixed += 1 }
            if let m = realm.nations[k].moving, settlements[m.to] == nil || settlements[m.to]!.abandoned { realm.nations[k].moving = nil; fixed += 1 }
        }
        var seenCap = Set<Int>()
        for k in realm.nations.indices { if let c = realm.nations[k].capital { if seenCap.contains(c) { realm.nations[k].capital = nil; fixed += 1 } else { seenCap.insert(c) } } }
        for s in settlements.values { if let g = s.siege, realm.legion(g) == nil || s.abandoned { endSiege(s); fixed += 1 } }
        for lg in realm.legions where lg.state != 0 && lg.target != 0 && settlements[lg.target] == nil { lg.target = 0; if lg.state == 1 || lg.state == 2 { lg.state = 3; lg.route = nil }; fixed += 1 }
        if let p = realm.player.partner, agents[p] == nil { realm.player.partner = nil; fixed += 1 }
        for k in realm.nations.indices where realm.nations[k].leader != 0 && agents[realm.nations[k].leader] == nil {
            realm.nations[k].leader = pickLeader(realm.nations[k].id); fixed += 1
        }
        return fixed
    }
}

/// Saves from older versions lack settings added since: every missing one keeps its default,
/// so a config written by any earlier version still loads. (Generated from the fields above.)
extension RealmConfig {
    public init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        wFood = try c.decodeIfPresent(Double.self, forKey: .wFood) ?? wFood
        wHousing = try c.decodeIfPresent(Double.self, forKey: .wHousing) ?? wHousing
        wJobs = try c.decodeIfPresent(Double.self, forKey: .wJobs) ?? wJobs
        wLand = try c.decodeIfPresent(Double.self, forKey: .wLand) ?? wLand
        foodPerHead = try c.decodeIfPresent(Double.self, forKey: .foodPerHead) ?? foodPerHead
        landPerTown = try c.decodeIfPresent(Double.self, forKey: .landPerTown) ?? landPerTown
        expansionPressure = try c.decodeIfPresent(Double.self, forKey: .expansionPressure) ?? expansionPressure
        softPerTown = try c.decodeIfPresent(Double.self, forKey: .softPerTown) ?? softPerTown
        hardPerTown = try c.decodeIfPresent(Double.self, forKey: .hardPerTown) ?? hardPerTown
        hardPopHold = try c.decodeIfPresent(Double.self, forKey: .hardPopHold) ?? hardPopHold
        warPressure = try c.decodeIfPresent(Double.self, forKey: .warPressure) ?? warPressure
        warPressureFull = try c.decodeIfPresent(Double.self, forKey: .warPressureFull) ?? warPressureFull
        warChance = try c.decodeIfPresent(Double.self, forKey: .warChance) ?? warChance
        warGap = try c.decodeIfPresent(Double.self, forKey: .warGap) ?? warGap
        coopRate = try c.decodeIfPresent(Double.self, forKey: .coopRate) ?? coopRate
        coopTrust = try c.decodeIfPresent(Double.self, forKey: .coopTrust) ?? coopTrust
        minWar = try c.decodeIfPresent(Double.self, forKey: .minWar) ?? minWar
        minTruce = try c.decodeIfPresent(Double.self, forKey: .minTruce) ?? minTruce
        peaceCooldown = try c.decodeIfPresent(Double.self, forKey: .peaceCooldown) ?? peaceCooldown
        fatigueDeclareMax = try c.decodeIfPresent(Double.self, forKey: .fatigueDeclareMax) ?? fatigueDeclareMax
        fatigueSoft = try c.decodeIfPresent(Double.self, forKey: .fatigueSoft) ?? fatigueSoft
        fatigueHard = try c.decodeIfPresent(Double.self, forKey: .fatigueHard) ?? fatigueHard
        intensityHard = try c.decodeIfPresent(Double.self, forKey: .intensityHard) ?? intensityHard
        intensityHalfLife = try c.decodeIfPresent(Double.self, forKey: .intensityHalfLife) ?? intensityHalfLife
        fatigueDeath = try c.decodeIfPresent(Double.self, forKey: .fatigueDeath) ?? fatigueDeath
        fatigueWarYear = try c.decodeIfPresent(Double.self, forKey: .fatigueWarYear) ?? fatigueWarYear
        fatigueHunger = try c.decodeIfPresent(Double.self, forKey: .fatigueHunger) ?? fatigueHunger
        fatigueDamage = try c.decodeIfPresent(Double.self, forKey: .fatigueDamage) ?? fatigueDamage
        fatigueLostTown = try c.decodeIfPresent(Double.self, forKey: .fatigueLostTown) ?? fatigueLostTown
        fatigueRecovery = try c.decodeIfPresent(Double.self, forKey: .fatigueRecovery) ?? fatigueRecovery
        conscriptBase = try c.decodeIfPresent(Double.self, forKey: .conscriptBase) ?? conscriptBase
        conscriptPressure = try c.decodeIfPresent(Double.self, forKey: .conscriptPressure) ?? conscriptPressure
        conscriptWar = try c.decodeIfPresent(Double.self, forKey: .conscriptWar) ?? conscriptWar
        conscriptUnified = try c.decodeIfPresent(Double.self, forKey: .conscriptUnified) ?? conscriptUnified
        soldierHP = try c.decodeIfPresent(Double.self, forKey: .soldierHP) ?? soldierHP
        civilianHP = try c.decodeIfPresent(Double.self, forKey: .civilianHP) ?? civilianHP
        step = try c.decodeIfPresent(Double.self, forKey: .step) ?? step
        marchSpeed = try c.decodeIfPresent(Double.self, forKey: .marchSpeed) ?? marchSpeed
        lethality = try c.decodeIfPresent(Double.self, forKey: .lethality) ?? lethality
        fortify = try c.decodeIfPresent(Double.self, forKey: .fortify) ?? fortify
        techPower = try c.decodeIfPresent(Double.self, forKey: .techPower) ?? techPower
        minAttack = try c.decodeIfPresent(Int.self, forKey: .minAttack) ?? minAttack
        attackShare = try c.decodeIfPresent(Double.self, forKey: .attackShare) ?? attackShare
        retreatShare = try c.decodeIfPresent(Double.self, forKey: .retreatShare) ?? retreatShare
        fieldUpkeep = try c.decodeIfPresent(Double.self, forKey: .fieldUpkeep) ?? fieldUpkeep
        starveLoss = try c.decodeIfPresent(Double.self, forKey: .starveLoss) ?? starveLoss
        supplyInterval = try c.decodeIfPresent(Double.self, forKey: .supplyInterval) ?? supplyInterval
        supplyDistance = try c.decodeIfPresent(Double.self, forKey: .supplyDistance) ?? supplyDistance
        supplyRoad = try c.decodeIfPresent(Double.self, forKey: .supplyRoad) ?? supplyRoad
        supplyWater = try c.decodeIfPresent(Double.self, forKey: .supplyWater) ?? supplyWater
        supplyDepot = try c.decodeIfPresent(Double.self, forKey: .supplyDepot) ?? supplyDepot
        supplyMin = try c.decodeIfPresent(Double.self, forKey: .supplyMin) ?? supplyMin
        supplyMax = try c.decodeIfPresent(Double.self, forKey: .supplyMax) ?? supplyMax
        depotRange = try c.decodeIfPresent(Int.self, forKey: .depotRange) ?? depotRange
        rationStart = try c.decodeIfPresent(Double.self, forKey: .rationStart) ?? rationStart
        ration = try c.decodeIfPresent(Double.self, forKey: .ration) ?? ration
        convoyEvery = try c.decodeIfPresent(Double.self, forKey: .convoyEvery) ?? convoyEvery
        convoyCarry = try c.decodeIfPresent(Double.self, forKey: .convoyCarry) ?? convoyCarry
        moraleStart = try c.decodeIfPresent(Double.self, forKey: .moraleStart) ?? moraleStart
        moraleLoss = try c.decodeIfPresent(Double.self, forKey: .moraleLoss) ?? moraleLoss
        moraleHunger = try c.decodeIfPresent(Double.self, forKey: .moraleHunger) ?? moraleHunger
        moraleRally = try c.decodeIfPresent(Double.self, forKey: .moraleRally) ?? moraleRally
        moraleLeader = try c.decodeIfPresent(Double.self, forKey: .moraleLeader) ?? moraleLeader
        waver = try c.decodeIfPresent(Double.self, forKey: .waver) ?? waver
        rout = try c.decodeIfPresent(Double.self, forKey: .rout) ?? rout
        routLoss = try c.decodeIfPresent(Double.self, forKey: .routLoss) ?? routLoss
        wallHP = try c.decodeIfPresent(Double.self, forKey: .wallHP) ?? wallHP
        wallMin = try c.decodeIfPresent(Int.self, forKey: .wallMin) ?? wallMin
        engineHit = try c.decodeIfPresent(Double.self, forKey: .engineHit) ?? engineHit
        ladderHit = try c.decodeIfPresent(Double.self, forKey: .ladderHit) ?? ladderHit
        occupyTime = try c.decodeIfPresent(Double.self, forKey: .occupyTime) ?? occupyTime
        meetRange = try c.decodeIfPresent(Double.self, forKey: .meetRange) ?? meetRange
        captureDamage = try c.decodeIfPresent(Int.self, forKey: .captureDamage) ?? captureDamage
        refugeeShare = try c.decodeIfPresent(Double.self, forKey: .refugeeShare) ?? refugeeShare
        refugeeIntegrate = try c.decodeIfPresent(Double.self, forKey: .refugeeIntegrate) ?? refugeeIntegrate
        dominance = try c.decodeIfPresent(Double.self, forKey: .dominance) ?? dominance
        dominanceRelease = try c.decodeIfPresent(Double.self, forKey: .dominanceRelease) ?? dominanceRelease
        pactWar = try c.decodeIfPresent(Double.self, forKey: .pactWar) ?? pactWar
        allyPower = try c.decodeIfPresent(Double.self, forKey: .allyPower) ?? allyPower
        ambition = try c.decodeIfPresent(Double.self, forKey: .ambition) ?? ambition
        governFood = try c.decodeIfPresent(Double.self, forKey: .governFood) ?? governFood
        strongUnrest = try c.decodeIfPresent(Double.self, forKey: .strongUnrest) ?? strongUnrest
        strongSupply = try c.decodeIfPresent(Double.self, forKey: .strongSupply) ?? strongSupply
        submitFatigue = try c.decodeIfPresent(Double.self, forKey: .submitFatigue) ?? submitFatigue
        submitShare = try c.decodeIfPresent(Double.self, forKey: .submitShare) ?? submitShare
        unrestRate = try c.decodeIfPresent(Double.self, forKey: .unrestRate) ?? unrestRate
        unrestGarrison = try c.decodeIfPresent(Double.self, forKey: .unrestGarrison) ?? unrestGarrison
        exileMax = try c.decodeIfPresent(Double.self, forKey: .exileMax) ?? exileMax
        restartDelay = try c.decodeIfPresent(Double.self, forKey: .restartDelay) ?? restartDelay
        unityMin = try c.decodeIfPresent(Double.self, forKey: .unityMin) ?? unityMin
        unityMax = try c.decodeIfPresent(Double.self, forKey: .unityMax) ?? unityMax
        fractureBase = try c.decodeIfPresent(Double.self, forKey: .fractureBase) ?? fractureBase
        fractureIdentity = try c.decodeIfPresent(Double.self, forKey: .fractureIdentity) ?? fractureIdentity
        fractureSuccession = try c.decodeIfPresent(Double.self, forKey: .fractureSuccession) ?? fractureSuccession
        fractureIndependence = try c.decodeIfPresent(Double.self, forKey: .fractureIndependence) ?? fractureIndependence
        unityResearch = try c.decodeIfPresent(Double.self, forKey: .unityResearch) ?? unityResearch
        unityTrade = try c.decodeIfPresent(Double.self, forKey: .unityTrade) ?? unityTrade
        splitIdentity = try c.decodeIfPresent(Double.self, forKey: .splitIdentity) ?? splitIdentity
        splitGeography = try c.decodeIfPresent(Double.self, forKey: .splitGeography) ?? splitGeography
        splitMilitary = try c.decodeIfPresent(Double.self, forKey: .splitMilitary) ?? splitMilitary
        arsenalScale = try c.decodeIfPresent(Double.self, forKey: .arsenalScale) ?? arsenalScale
        arsenalWar = try c.decodeIfPresent(Double.self, forKey: .arsenalWar) ?? arsenalWar
        arsenalPower = try c.decodeIfPresent(Double.self, forKey: .arsenalPower) ?? arsenalPower
        arsenalPowerCap = try c.decodeIfPresent(Double.self, forKey: .arsenalPowerCap) ?? arsenalPowerCap
        researchScale = try c.decodeIfPresent(Double.self, forKey: .researchScale) ?? researchScale
        catchUp = try c.decodeIfPresent(Double.self, forKey: .catchUp) ?? catchUp
        breakthroughBoost = try c.decodeIfPresent(Double.self, forKey: .breakthroughBoost) ?? breakthroughBoost
        if let e = try c.decodeIfPresent([String: EventRule].self, forKey: .events) { for (k, v) in e { events[k] = v } }
        rainFood = try c.decodeIfPresent(Double.self, forKey: .rainFood) ?? rainFood
        heatSpoil = try c.decodeIfPresent(Double.self, forKey: .heatSpoil) ?? heatSpoil
        lightningChance = try c.decodeIfPresent(Double.self, forKey: .lightningChance) ?? lightningChance
        lightningDamage = try c.decodeIfPresent(Double.self, forKey: .lightningDamage) ?? lightningDamage
        festivalFood = try c.decodeIfPresent(Double.self, forKey: .festivalFood) ?? festivalFood
        festivalEvery = try c.decodeIfPresent(Double.self, forKey: .festivalEvery) ?? festivalEvery
        harvestBonus = try c.decodeIfPresent(Double.self, forKey: .harvestBonus) ?? harvestBonus
        harvestLoss = try c.decodeIfPresent(Double.self, forKey: .harvestLoss) ?? harvestLoss
        generalPower = try c.decodeIfPresent(Double.self, forKey: .generalPower) ?? generalPower
        playerHP = try c.decodeIfPresent(Double.self, forKey: .playerHP) ?? playerHP
        playerRegen = try c.decodeIfPresent(Double.self, forKey: .playerRegen) ?? playerRegen
        soldierHit = try c.decodeIfPresent(Double.self, forKey: .soldierHit) ?? soldierHit
        hostileRep = try c.decodeIfPresent(Double.self, forKey: .hostileRep) ?? hostileRep
        roadCost = try c.decodeIfPresent(Double.self, forKey: .roadCost) ?? roadCost
        bridgeCost = try c.decodeIfPresent(Double.self, forKey: .bridgeCost) ?? bridgeCost
        depotWood = try c.decodeIfPresent(Double.self, forKey: .depotWood) ?? depotWood
        depotStone = try c.decodeIfPresent(Double.self, forKey: .depotStone) ?? depotStone
        cityBeds = try c.decodeIfPresent(Int.self, forKey: .cityBeds) ?? cityBeds
        cityMinGap = try c.decodeIfPresent(Int.self, forKey: .cityMinGap) ?? cityMinGap
        capitalPop = try c.decodeIfPresent(Int.self, forKey: .capitalPop) ?? capitalPop
        cityFood = try c.decodeIfPresent(Double.self, forKey: .cityFood) ?? cityFood
        capitalFoodPerHead = try c.decodeIfPresent(Double.self, forKey: .capitalFoodPerHead) ?? capitalFoodPerHead
        settleEvery = try c.decodeIfPresent(Double.self, forKey: .settleEvery) ?? settleEvery
        settleBatch = try c.decodeIfPresent(Int.self, forKey: .settleBatch) ?? settleBatch
        capitalMoveYears = try c.decodeIfPresent(Double.self, forKey: .capitalMoveYears) ?? capitalMoveYears
        capitalMoveCooldown = try c.decodeIfPresent(Double.self, forKey: .capitalMoveCooldown) ?? capitalMoveCooldown
        capitalMoveRatio = try c.decodeIfPresent(Double.self, forKey: .capitalMoveRatio) ?? capitalMoveRatio
        capitalMoveWood = try c.decodeIfPresent(Double.self, forKey: .capitalMoveWood) ?? capitalMoveWood
        capitalMoveFood = try c.decodeIfPresent(Double.self, forKey: .capitalMoveFood) ?? capitalMoveFood
        capitalLostFatigue = try c.decodeIfPresent(Double.self, forKey: .capitalLostFatigue) ?? capitalLostFatigue
        govNoCapital = try c.decodeIfPresent(Double.self, forKey: .govNoCapital) ?? govNoCapital
        govMoving = try c.decodeIfPresent(Double.self, forKey: .govMoving) ?? govMoving
        govSiege = try c.decodeIfPresent(Double.self, forKey: .govSiege) ?? govSiege
        govNoPalace = try c.decodeIfPresent(Double.self, forKey: .govNoPalace) ?? govNoPalace
        millFood = try c.decodeIfPresent(Double.self, forKey: .millFood) ?? millFood
        marketFlow = try c.decodeIfPresent(Double.self, forKey: .marketFlow) ?? marketFlow
        granaryFood = try c.decodeIfPresent(Double.self, forKey: .granaryFood) ?? granaryFood
        fortFortress = try c.decodeIfPresent(Double.self, forKey: .fortFortress) ?? fortFortress
        fortTower = try c.decodeIfPresent(Double.self, forKey: .fortTower) ?? fortTower
        fortBallista = try c.decodeIfPresent(Double.self, forKey: .fortBallista) ?? fortBallista
        fortWall = try c.decodeIfPresent(Double.self, forKey: .fortWall) ?? fortWall
        maxNews = try c.decodeIfPresent(Int.self, forKey: .maxNews) ?? maxNews
        maxHistory = try c.decodeIfPresent(Int.self, forKey: .maxHistory) ?? maxHistory
        cityRadius = try c.decodeIfPresent(Int.self, forKey: .cityRadius) ?? cityRadius
        storeBase = try c.decodeIfPresent(Double.self, forKey: .storeBase) ?? storeBase
        storePerChest = try c.decodeIfPresent(Double.self, forKey: .storePerChest) ?? storePerChest
        artisansPer = try c.decodeIfPresent(Int.self, forKey: .artisansPer) ?? artisansPer
        mineIron = try c.decodeIfPresent(Double.self, forKey: .mineIron) ?? mineIron
        mineMoon = try c.decodeIfPresent(Double.self, forKey: .mineMoon) ?? mineMoon
        toolBonus = try c.decodeIfPresent(Double.self, forKey: .toolBonus) ?? toolBonus
        toolWear = try c.decodeIfPresent(Double.self, forKey: .toolWear) ?? toolWear
        gearWeapons = try c.decodeIfPresent(Double.self, forKey: .gearWeapons) ?? gearWeapons
        gearArmor = try c.decodeIfPresent(Double.self, forKey: .gearArmor) ?? gearArmor
        playerCraftSpeed = try c.decodeIfPresent(Double.self, forKey: .playerCraftSpeed) ?? playerCraftSpeed
        maxNetwork = try c.decodeIfPresent(Int.self, forKey: .maxNetwork) ?? maxNetwork
        maxGraves = try c.decodeIfPresent(Int.self, forKey: .maxGraves) ?? maxGraves
        maxLog = try c.decodeIfPresent(Int.self, forKey: .maxLog) ?? maxLog
        maxRuinsPerTown = try c.decodeIfPresent(Int.self, forKey: .maxRuinsPerTown) ?? maxRuinsPerTown
        maxEffects = try c.decodeIfPresent(Int.self, forKey: .maxEffects) ?? maxEffects
    }
}
