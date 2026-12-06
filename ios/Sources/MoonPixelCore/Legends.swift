import Foundation

// Historical figures who can be summoned into the world (Gacha.swift): each is a card of one rarity, a
// resident with their own name and look, and a hero who strengthens the nation they live in.

/// Card rarity, lowest first. PrimeGod > God > UR > LR > SP.
public enum LegendRarity: Int, Codable, CaseIterable, Comparable {
    case sp = 0, lr, ur, god, primeGod

    public static func < (a: LegendRarity, b: LegendRarity) -> Bool { a.rawValue < b.rawValue }
    public var label: String { ["SP", "LR", "UR", "God", "PrimeGod"][rawValue] }
    public var zh: String { ["SP", "LR", "UR", "神", "至神"][rawValue] }
    /// The colour cards and summons of this rarity are shown in.
    public var color: String { ["#5ab0ff", "#b06cff", "#ffb02e", "#ff4a5e", "#fff3c4"][rawValue] }
    /// How much one card strengthens its nation in its field (a fraction: 0.02 is +2%).
    public var boost: Double { [0.02, 0.04, 0.07, 0.12, 0.20][rawValue] }
}

/// What a legend strengthens in the nation they live in.
public enum LegendRole: String, Codable, CaseIterable {
    /// Research speed.
    case research
    /// Military strength (counted in the balance of power and in battle).
    case war
    /// Food and growth: towns of the nation gather more every hour.
    case prosperity

    public var zh: String { switch self { case .research: return "研究"; case .war: return "军事"; case .prosperity: return "繁荣" } }
    public var en: String { switch self { case .research: return "Research"; case .war: return "Military"; case .prosperity: return "Prosperity" } }
}

public struct Legend: Codable, Equatable {
    public let key: String
    public let zh: String, en: String
    /// Life dates as usually given (BCE years negative).
    public let born: Int, died: Int
    public let regionZh: String, regionEn: String
    public let titleZh: String, titleEn: String
    public let rarity: LegendRarity
    public let role: LegendRole
    public let female: Bool
    public let skin: String, hair: String, shirt: String, pants: String
    /// What they carry: sword, bow, staff, cane, hammer, basket, or nothing.
    public let held: String
    public let blurbZh: String, blurbEn: String

    public var years: String {
        func y(_ v: Int) -> String { v < 0 ? "前\(-v)" : "\(v)" }
        return "\(y(born))–\(y(died))"
    }
    public var yearsEn: String {
        func y(_ v: Int) -> String { v < 0 ? "\(-v) BCE" : "\(v)" }
        return "\(y(born))–\(y(died))"
    }

    /// The look of the resident they become.
    public var look: Look {
        var l = Look()
        l.skin = skin; l.hair = hair; l.shirt = shirt; l.pants = pants
        l.shoes = "#3a2a20"
        l.style = Int(MP.h2(7171, key.count, key.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }) % 4)
        return l
    }
}

public enum Legends {
    static func L(_ key: String, _ zh: String, _ en: String, _ born: Int, _ died: Int, _ rz: String, _ re: String,
                  _ tz: String, _ te: String, _ r: LegendRarity, _ role: LegendRole, female: Bool = false,
                  skin: String = "#f0c8a0", hair: String, shirt: String, pants: String = "#4a4a5a", held: String = "",
                  _ bz: String, _ be: String) -> Legend {
        Legend(key: key, zh: zh, en: en, born: born, died: died, regionZh: rz, regionEn: re, titleZh: tz, titleEn: te,
               rarity: r, role: role, female: female, skin: skin, hair: hair, shirt: shirt, pants: pants, held: held,
               blurbZh: bz, blurbEn: be)
    }

    /// The first legends, by rarity then age. Only people long dead; no founders of religions.
    static let first: [Legend] = [
        // PrimeGod
        L("confucius", "孔子", "Confucius", -551, -479, "中国", "China", "万世师表", "Teacher of ten thousand ages", .primeGod, .research,
          hair: "#d8d8d0", shirt: "#7a5a3a", pants: "#5a4030", held: "cane",
          "周游列国、开门授徒，把学问带给平民，影响东亚两千多年。", "Taught anyone who came to him and shaped East Asian thought for two thousand years."),
        L("leonardo", "达·芬奇", "Leonardo da Vinci", 1452, 1519, "意大利", "Italy", "全能天才", "The universal genius", .primeGod, .research,
          hair: "#c8c0b8", shirt: "#8a3a3a", pants: "#3a2a2a", held: "staff",
          "画家、工程师、解剖学家，笔记里画满了飞行器和机械。", "Painter, engineer and anatomist whose notebooks overflow with flying machines."),
        L("newton", "牛顿", "Isaac Newton", 1643, 1727, "英国", "England", "力学之父", "Father of mechanics", .primeGod, .research,
          hair: "#e8e4dc", shirt: "#3a3a5a", pants: "#2a2a3a", held: "staff",
          "写出运动定律与万有引力，发明微积分，拆开了白光。", "Laid down the laws of motion and gravity, invented calculus and split white light."),
        L("einstein", "爱因斯坦", "Albert Einstein", 1879, 1955, "德国 / 美国", "Germany / USA", "相对论之父", "Father of relativity", .primeGod, .research,
          hair: "#ecece8", shirt: "#6a6a72", pants: "#3a3a42", held: "staff",
          "提出相对论，改写了人们对时间、空间与光的理解。", "His relativity rewrote how we think about time, space and light."),

        // God
        L("sunzi", "孙子", "Sun Tzu", -544, -496, "中国", "China", "兵圣", "Sage of war", .god, .war,
          hair: "#2a2a2a", shirt: "#3a5a4a", pants: "#2a3a32", held: "sword",
          "《孙子兵法》的作者：知己知彼，百战不殆。", "Author of The Art of War: know the enemy and know yourself."),
        L("aristotle", "亚里士多德", "Aristotle", -384, -322, "古希腊", "Ancient Greece", "百科之父", "The great classifier", .god, .research,
          hair: "#8a8a80", shirt: "#e8e0d0", pants: "#b8a888", held: "cane",
          "从逻辑到生物，几乎为每门学问分了类。", "Sorted nearly every field of knowledge, from logic to living things."),
        L("alexander", "亚历山大大帝", "Alexander the Great", -356, -323, "马其顿", "Macedon", "征服者", "The conqueror", .god, .war,
          hair: "#c89a4a", shirt: "#a83a2a", pants: "#6a4a2a", held: "sword",
          "三十岁前建立横跨三洲的帝国，从未输过一场大战。", "Built an empire across three continents before thirty and never lost a major battle."),
        L("caesar", "恺撒", "Julius Caesar", -100, -44, "古罗马", "Rome", "罗马独裁官", "Dictator of Rome", .god, .war,
          hair: "#4a3a2a", shirt: "#e8e0d0", pants: "#8a2a3a", held: "sword",
          "征服高卢的统帅，改革历法，罗马从共和走向帝国的转折人物。", "Conqueror of Gaul and reformer of the calendar, at the turn from republic to empire."),
        L("zhangheng", "张衡", "Zhang Heng", 78, 139, "中国", "China", "科圣", "Sage of science", .god, .research,
          hair: "#2a2a2a", shirt: "#4a6a8a", pants: "#2a3a4a", held: "staff",
          "造出浑天仪与地动仪，也是出色的诗人。", "Built an armillary sphere and a seismoscope, and wrote fine poetry."),
        L("zhugeliang", "诸葛亮", "Zhuge Liang", 181, 234, "中国", "China", "卧龙", "The Sleeping Dragon", .god, .war,
          hair: "#2a2a2a", shirt: "#e8e8f0", pants: "#5a6a7a", held: "staff",
          "蜀汉丞相，以谋略与发明著称，鞠躬尽瘁。", "Chancellor of Shu Han, famed for strategy, inventions and loyalty to the end."),
        L("shakespeare", "莎士比亚", "William Shakespeare", 1564, 1616, "英国", "England", "文坛巨匠", "The Bard", .god, .prosperity,
          hair: "#6a4a2a", shirt: "#2a2a2a", pants: "#4a3a2a",
          "写下《哈姆雷特》等三十多部戏剧，丰富了英语本身。", "Wrote Hamlet and some thirty other plays, and enriched the English language itself."),
        L("curie", "居里夫人", "Marie Curie", 1867, 1934, "波兰 / 法国", "Poland / France", "镭之母", "Mother of radium", .god, .research, female: true,
          hair: "#8a6a4a", shirt: "#2a2a32", pants: "#2a2a32", held: "staff",
          "发现钋和镭，唯一在两个科学领域获得诺贝尔奖的人。", "Discovered polonium and radium; the only person with Nobel Prizes in two sciences."),

        // UR
        L("socrates", "苏格拉底", "Socrates", -470, -399, "古希腊", "Ancient Greece", "追问者", "The questioner", .ur, .research,
          hair: "#d0d0c8", shirt: "#d8ccb0", pants: "#a89878", held: "cane",
          "在广场上不停追问，教人检视自己的信念。", "Questioned everyone in the marketplace and taught people to examine their beliefs."),
        L("plato", "柏拉图", "Plato", -428, -348, "古希腊", "Ancient Greece", "学院创立者", "Founder of the Academy", .ur, .research,
          hair: "#a8a8a0", shirt: "#e8e0c8", pants: "#b0a080",
          "创办雅典学园，以对话录写下老师的思想。", "Founded the Academy in Athens and wrote his teacher's ideas as dialogues."),
        L("hannibal", "汉尼拔", "Hannibal", -247, -183, "迦太基", "Carthage", "战略之父", "Father of strategy", .ur, .war,
          skin: "#c8946a", hair: "#2a2a2a", shirt: "#7a2a4a", pants: "#4a2a2a", held: "sword",
          "率象群翻越阿尔卑斯山，坎尼会战成为千古战例。", "Crossed the Alps with elephants; Cannae is still studied today."),
        L("zuchongzhi", "祖冲之", "Zu Chongzhi", 429, 500, "中国", "China", "圆周率大师", "Master of pi", .ur, .research,
          hair: "#2a2a2a", shirt: "#5a7a6a", pants: "#3a4a42",
          "把圆周率算到小数点后七位，领先世界近千年。", "Worked out pi to seven decimals, a lead the world kept for nearly a thousand years."),
        L("libai", "李白", "Li Bai", 701, 762, "中国", "China", "诗仙", "Immortal of poetry", .ur, .prosperity,
          hair: "#2a2a2a", shirt: "#f0f0f8", pants: "#6a7a9a",
          "浪漫奔放的诗人，留下近千首诗。", "A free-spirited poet who left nearly a thousand poems."),
        L("bisheng", "毕昇", "Bi Sheng", 990, 1051, "中国", "China", "活字印刷", "Movable type", .ur, .research,
          hair: "#2a2a2a", shirt: "#8a7a5a", pants: "#5a4a3a", held: "hammer",
          "发明泥活字印刷，让书籍得以大量流传。", "Invented movable clay type, letting books spread far and wide."),
        L("genghis", "成吉思汗", "Genghis Khan", 1162, 1227, "蒙古", "Mongolia", "草原之王", "Khan of the steppe", .ur, .war,
          skin: "#d8a87a", hair: "#3a2a1a", shirt: "#8a5a2a", pants: "#4a3a2a", held: "bow",
          "统一草原诸部，建立史上疆域最大的陆上帝国之一。", "United the steppe tribes and founded one of the largest land empires in history."),
        L("zhenghe", "郑和", "Zheng He", 1371, 1433, "中国", "China", "七下西洋", "Admiral of seven voyages", .ur, .prosperity,
          hair: "#2a2a2a", shirt: "#2a4a8a", pants: "#1a2a4a",
          "率庞大船队七次远航，到达东非海岸。", "Led a vast fleet on seven voyages, as far as the coast of East Africa."),
        L("galileo", "伽利略", "Galileo Galilei", 1564, 1642, "意大利", "Italy", "近代科学之父", "Father of modern science", .ur, .research,
          hair: "#8a6a4a", shirt: "#2a2a2a", pants: "#3a2a2a", held: "staff",
          "用望远镜看见木星的卫星，坚持用实验检验理论。", "Saw Jupiter's moons through his telescope and tested ideas by experiment."),
        L("napoleon", "拿破仑", "Napoleon Bonaparte", 1769, 1821, "法国", "France", "法兰西皇帝", "Emperor of the French", .ur, .war,
          hair: "#3a2a1a", shirt: "#2a3a7a", pants: "#e8e8e0", held: "sword",
          "军事天才，《拿破仑法典》影响了许多国家的法律。", "A military genius whose civil code shaped the laws of many countries."),
        L("wuzetian", "武则天", "Wu Zetian", 624, 705, "中国", "China", "女皇", "The empress", .ur, .prosperity, female: true,
          hair: "#1a1a1a", shirt: "#c8a02a", pants: "#8a2a2a",
          "中国历史上唯一的正统女皇帝，推行科举取士。", "China's only empress regnant, who widened the civil examinations."),
        L("beethoven", "贝多芬", "Ludwig van Beethoven", 1770, 1827, "德国", "Germany", "乐圣", "Titan of music", .ur, .prosperity,
          hair: "#5a5a5a", shirt: "#2a2a3a", pants: "#2a2a2a",
          "失聪后仍写出《第九交响曲》。", "Wrote the Ninth Symphony after losing his hearing."),

        // LR
        L("euclid", "欧几里得", "Euclid", -325, -265, "古希腊", "Ancient Greece", "几何之父", "Father of geometry", .lr, .research,
          hair: "#a8a8a0", shirt: "#e8e0d0", pants: "#a89878",
          "《几何原本》用几条公理推出整座几何大厦。", "His Elements built all of geometry from a handful of axioms."),
        L("pythagoras", "毕达哥拉斯", "Pythagoras", -570, -495, "古希腊", "Ancient Greece", "数之哲人", "Philosopher of number", .lr, .research,
          hair: "#c8c8c0", shirt: "#f0e8d8", pants: "#b8a888",
          "相信万物皆数，勾股定理以他命名。", "Believed all things are number; the right-triangle theorem bears his name."),
        L("cailun", "蔡伦", "Cai Lun", 50, 121, "中国", "China", "造纸", "Papermaker", .lr, .research,
          hair: "#2a2a2a", shirt: "#6a5a3a", pants: "#4a3a2a",
          "改进造纸术，让纸成为便宜的书写材料。", "Improved papermaking and made paper a cheap thing to write on."),
        L("huatuo", "华佗", "Hua Tuo", 145, 208, "中国", "China", "神医", "Divine physician", .lr, .prosperity,
          hair: "#d0d0c8", shirt: "#5a7a5a", pants: "#3a4a3a", held: "basket",
          "外科与麻醉的先驱，编创五禽戏强身。", "A pioneer of surgery and anaesthesia who devised the Five Animals exercises."),
        L("guanyu", "关羽", "Guan Yu", 160, 220, "中国", "China", "武圣", "Saint of war", .lr, .war,
          skin: "#c87a5a", hair: "#1a1a1a", shirt: "#2a6a3a", pants: "#1a3a22", held: "sword",
          "以忠义勇武闻名的蜀汉名将。", "A general of Shu Han remembered for loyalty and courage."),
        L("yuefei", "岳飞", "Yue Fei", 1103, 1142, "中国", "China", "精忠报国", "Loyal to the end", .lr, .war,
          hair: "#1a1a1a", shirt: "#8a6a2a", pants: "#4a3a1a", held: "sword",
          "南宋抗金名将，以“精忠报国”闻名。", "Southern Song general who held back the Jin."),
        L("marcopolo", "马可·波罗", "Marco Polo", 1254, 1324, "威尼斯", "Venice", "旅行家", "The traveller", .lr, .prosperity,
          hair: "#6a4a2a", shirt: "#7a3a2a", pants: "#4a3a2a", held: "basket",
          "游历东方多年，他的游记让欧洲认识了中国。", "Travelled the East for years; his book introduced China to Europe."),
        L("lishizhen", "李时珍", "Li Shizhen", 1518, 1593, "中国", "China", "药圣", "Sage of medicine", .lr, .prosperity,
          hair: "#c8c8c0", shirt: "#4a6a4a", pants: "#2a3a2a", held: "basket",
          "走遍山野三十年，写成《本草纲目》。", "Spent thirty years in the hills writing the Compendium of Materia Medica."),
        L("magellan", "麦哲伦", "Ferdinand Magellan", 1480, 1521, "葡萄牙", "Portugal", "环球航行", "Round the world", .lr, .prosperity,
          hair: "#3a2a1a", shirt: "#2a3a5a", pants: "#3a2a1a",
          "率领船队开启第一次环球航行。", "Led the fleet that made the first voyage round the world."),
        L("mozart", "莫扎特", "Wolfgang Amadeus Mozart", 1756, 1791, "奥地利", "Austria", "音乐神童", "The prodigy", .lr, .prosperity,
          hair: "#e8e8e0", shirt: "#c83a5a", pants: "#3a2a4a",
          "五岁作曲，短短一生写下六百多部作品。", "Composing at five, he wrote over six hundred works in a short life."),
        L("darwin", "达尔文", "Charles Darwin", 1809, 1882, "英国", "England", "进化论", "Evolution", .lr, .research,
          hair: "#d8d8d0", shirt: "#4a3a2a", pants: "#3a3a3a", held: "cane",
          "乘小猎犬号环游世界，提出自然选择。", "Sailed round the world on the Beagle and proposed natural selection."),
        L("edison", "爱迪生", "Thomas Edison", 1847, 1931, "美国", "USA", "发明大王", "The inventor", .lr, .research,
          hair: "#c8c8c0", shirt: "#3a3a4a", pants: "#2a2a32", held: "hammer",
          "一生拥有上千项专利，让电灯走进千家万户。", "Held over a thousand patents and brought electric light into homes."),
        L("tesla", "特斯拉", "Nikola Tesla", 1856, 1943, "塞尔维亚 / 美国", "Serbia / USA", "交流电之父", "Father of alternating current", .lr, .research,
          hair: "#1a1a1a", shirt: "#2a2a3a", pants: "#1a1a2a", held: "staff",
          "交流电系统的发明者，梦想无线传输能量。", "Invented the alternating-current system and dreamt of wireless power."),
        L("mulan", "花木兰", "Hua Mulan", 400, 480, "中国", "China", "巾帼英雄", "The heroine", .lr, .war, female: true,
          hair: "#1a1a1a", shirt: "#8a2a2a", pants: "#3a2a2a", held: "sword",
          "代父从军的传奇女英雄（年代为传说所载）。", "The legendary heroine who went to war in her father's place (dates as the legend tells)."),

        // SP
        L("luban", "鲁班", "Lu Ban", -507, -444, "中国", "China", "匠祖", "Master builder", .sp, .prosperity,
          hair: "#2a2a2a", shirt: "#8a6a3a", pants: "#5a4a2a", held: "hammer",
          "传说中的工匠之祖，发明了许多木工工具。", "The legendary father of craftsmen, credited with many carpentry tools."),
        L("mozi", "墨子", "Mozi", -470, -391, "中国", "China", "兼爱非攻", "Universal love", .sp, .research,
          hair: "#2a2a2a", shirt: "#3a3a3a", pants: "#2a2a2a",
          "主张兼爱非攻，也研究光学与守城器械。", "Preached universal love, and studied optics and siege defence."),
        L("zhangqian", "张骞", "Zhang Qian", -164, -114, "中国", "China", "凿空西域", "Opener of the west", .sp, .prosperity,
          hair: "#2a2a2a", shirt: "#7a5a3a", pants: "#4a3a2a", held: "staff",
          "出使西域，打通了后来的丝绸之路。", "His missions west opened what became the Silk Road."),
        L("banchao", "班超", "Ban Chao", 32, 102, "中国", "China", "投笔从戎", "Scholar turned soldier", .sp, .war,
          hair: "#2a2a2a", shirt: "#5a3a2a", pants: "#3a2a1a", held: "sword",
          "弃文从武，经营西域三十年。", "Put down his brush for the sword and kept the western regions for thirty years."),
        L("wangxizhi", "王羲之", "Wang Xizhi", 303, 361, "中国", "China", "书圣", "Sage of calligraphy", .sp, .prosperity,
          hair: "#2a2a2a", shirt: "#f0f0f0", pants: "#7a8a9a",
          "《兰亭集序》被誉为天下第一行书。", "His Preface to the Orchid Pavilion is the most celebrated running script."),
        L("dufu", "杜甫", "Du Fu", 712, 770, "中国", "China", "诗圣", "Sage of poetry", .sp, .prosperity,
          hair: "#5a5a5a", shirt: "#6a6a5a", pants: "#4a4a3a", held: "cane",
          "以诗写尽乱世民生，被称为“诗史”。", "His poems chronicle ordinary lives in troubled times."),
        L("sushi", "苏轼", "Su Shi", 1037, 1101, "中国", "China", "东坡居士", "Dongpo", .sp, .prosperity,
          hair: "#2a2a2a", shirt: "#8a8a7a", pants: "#5a5a4a",
          "诗词书画样样精通，豁达乐观。", "Master of poetry, prose, calligraphy and painting, and cheerful through it all."),
        L("shenkuo", "沈括", "Shen Kuo", 1031, 1095, "中国", "China", "梦溪笔谈", "Dream Pool Essays", .sp, .research,
          hair: "#2a2a2a", shirt: "#4a5a7a", pants: "#2a3a4a",
          "记下磁针指南与活字印刷等发明。", "Recorded the magnetic compass and movable type in his essays."),
        L("liqingzhao", "李清照", "Li Qingzhao", 1084, 1155, "中国", "China", "词宗", "Queen of ci poetry", .sp, .prosperity, female: true,
          hair: "#1a1a1a", shirt: "#e8c8d8", pants: "#8a6a7a",
          "婉约词派代表，也是金石收藏家。", "A great poet of the graceful style, and a collector of inscriptions."),
        L("qijiguang", "戚继光", "Qi Jiguang", 1528, 1588, "中国", "China", "抗倭名将", "Defender of the coast", .sp, .war,
          hair: "#1a1a1a", shirt: "#8a3a2a", pants: "#3a2a1a", held: "sword",
          "训练戚家军平定东南沿海倭患。", "Trained his own army and cleared pirates from the south-east coast."),
        L("xuxiake", "徐霞客", "Xu Xiake", 1587, 1641, "中国", "China", "游圣", "The great walker", .sp, .prosperity,
          hair: "#2a2a2a", shirt: "#6a7a5a", pants: "#3a4a32", held: "cane",
          "走遍大半个中国，写成《徐霞客游记》。", "Walked across most of China and wrote it all down in his travel diaries."),
        L("franklin", "富兰克林", "Benjamin Franklin", 1706, 1790, "美国", "USA", "风筝与闪电", "Kite and lightning", .sp, .research,
          hair: "#d8d8d0", shirt: "#6a4a2a", pants: "#4a3a2a",
          "放风筝研究雷电，发明了避雷针。", "Flew a kite into a storm and invented the lightning rod."),
        L("andersen", "安徒生", "Hans Christian Andersen", 1805, 1875, "丹麦", "Denmark", "童话大王", "Teller of fairy tales", .sp, .prosperity,
          hair: "#6a4a2a", shirt: "#2a3a4a", pants: "#2a2a2a",
          "写下《丑小鸭》《卖火柴的小女孩》等童话。", "Wrote The Ugly Duckling, The Little Match Girl and many more."),
        L("nightingale", "南丁格尔", "Florence Nightingale", 1820, 1910, "英国", "England", "提灯女神", "The lady with the lamp", .sp, .prosperity, female: true,
          hair: "#5a3a2a", shirt: "#2a2a3a", pants: "#e8e8e8", held: "basket",
          "现代护理的奠基人，用统计图说服政府改善医院。", "Founded modern nursing and used charts to make governments improve hospitals."),
        L("vangogh", "梵高", "Vincent van Gogh", 1853, 1890, "荷兰", "Netherlands", "向日葵", "Sunflowers", .sp, .prosperity,
          hair: "#c86a2a", shirt: "#3a5a9a", pants: "#3a3a2a",
          "用浓烈的色彩画出星空和向日葵。", "Painted starry nights and sunflowers in blazing colour."),
    ]

    /// Every legend: the first, hand-dressed ones, then the larger catalogue (Legends2.swift).
    public static let all: [Legend] = first + more
    public static let byKey: [String: Legend] = Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0) })
    public static func of(_ r: LegendRarity) -> [Legend] { all.filter { $0.rarity == r } }
}
