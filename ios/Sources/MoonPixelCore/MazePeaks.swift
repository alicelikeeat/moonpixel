import Foundation

// The old mazes become mountains. New worlds have had no mazes for a while, but a maze that was changed
// (a chest opened, a wall broken) was saved with the world, so older worlds still have them standing.
// When such a chunk is read, its walls come down and a mountain rises in its place: a cone with a flat
// summit, rock up high and grass below, and a path winding round it from the foot (on the south side) to
// the top, with lanterns along the way and a statue at the summit. The mountain is kept with the chunk,
// so it is found again on every load.

extension Generator {
    /// Where an old maze became a mountain: the chunks, as (cx, cy).
    public var peaks: [TilePos] {
        get { peakLock.lock(); defer { peakLock.unlock() }; return _peaks }
        set { peakLock.lock(); _peaks = newValue; peakLock.unlock() }
    }

    public static let peakRadius = 14.0       // the path's foot, from the chunk's centre
    static let peakFoot = 16.0                // where the slope meets the land
    static let peakTop = 2.5                  // the flat summit
    static let peakLiftMax = 0.42

    /// How much a maze's mountain raises the ground at (wx, wy).
    func peakLift(_ wx: Int, _ wy: Int) -> Double {
        let list = peaks
        guard !list.isEmpty else { return 0 }
        let cx = wx >> 5, cy = wy >> 5
        for p in list where abs(p.x - cx) <= 1 && abs(p.y - cy) <= 1 {
            let dx = Double(wx) + 0.5 - Double(p.x * 32 + 16), dy = Double(wy) + 0.5 - Double(p.y * 32 + 16)
            let d = (dx * dx + dy * dy).squareRoot()
            guard d < Generator.peakFoot else { continue }
            let t = Swift.min(1, (Generator.peakFoot - d) / (Generator.peakFoot - Generator.peakTop))
            return Generator.peakLiftMax * (t * t * (3 - 2 * t) * 0.35 + t * 0.65)
        }
        return 0
    }

    /// The path up: points from the foot (south) to the summit, two and a quarter turns round.
    public static func peakPath(step: Double = 0.25) -> [(Double, Double)] {
        var out: [(Double, Double)] = []
        let turns = 2.25, n = Int(1 / step * 120)
        for i in 0...n {
            let s = Double(i) / Double(n)
            let r = peakRadius - (peakRadius - peakTop) * s
            let a = Double.pi / 2 + turns * 2 * .pi * s
            out.append((16 + cos(a) * r, 16 + sin(a) * r))
        }
        return out
    }
}

extension OpenWorld {
    /// Read a chunk just loaded from a save: an old maze is turned into a mountain; a mountain made earlier is
    /// remembered (its height comes from the generator). True when the chunk was changed.
    @discardableResult func mazeToPeak(_ c: Chunk) -> Bool {
        guard depth == 0 else { return false }
        let ct = content
        let rw = ct.tid("ruin_wall"), rp = ct.tid("ruin_pillar")
        let statue = ct.tid("statue"), path = ct.tid("path")
        let centre = 16 * 32 + 16
        // a mountain already: the statue at the summit and the path round it
        if c.layers[2][centre] == statue && c.layers[1].reduce(0, { $0 + ($1 == path ? 1 : 0) }) >= 40 {
            notePeak(c.cx, c.cy)
            return false
        }
        var walls = 0
        let cw = ct.tid("cave_wall")
        for v in c.layers[2] where v == rw || v == rp || v == cw { walls += 1 }
        guard walls >= 40 else { return false }
        buildPeak(c)
        notePeak(c.cx, c.cy)
        return true
    }

    func notePeak(_ cx: Int, _ cy: Int) {
        var l = gen.peaks
        if !l.contains(TilePos(cx, cy)) { l.append(TilePos(cx, cy)); gen.peaks = l }
    }

    /// Bring a maze's walls down and raise the mountain on its tiles.
    func buildPeak(_ c: Chunk) {
        let ct = content
        let rw = ct.tid("ruin_wall"), rp = ct.tid("ruin_pillar"), rf = ct.tid("ruin_floor")
        let grass = ct.tid("grass"), stone = ct.tid("stone"), floor = ct.tid("stone_floor")
        let path = ct.tid("path"), lantern = ct.tid("lantern_post"), statue = ct.tid("statue"), rock = ct.tid("rock")
        let fresh = gen.generate(c.cx, c.cy)
        var h = UInt64(bitPattern: Int64(MP.chunkKey(c.cx, c.cy))) &* 0x9E3779B97F4A7C15
        func roll() -> Double { h ^= h << 13; h ^= h >> 7; h ^= h << 17; return Double(h % 10_000) / 10_000 }
        for ly in 0..<32 { for lx in 0..<32 {
            let i = ly * 32 + lx
            let dx = Double(lx) + 0.5 - 16, dy = Double(ly) + 0.5 - 16
            let d = (dx * dx + dy * dy).squareRoot()
            // the maze's own tiles go; the land as the generator makes it comes back, round the mountain
            let mazeTile = c.layers[2][i] == rw || c.layers[2][i] == rp || c.layers[2][i] == ct.tid("cave_wall") || c.layers[0][i] == rf
            if d >= Generator.peakFoot {
                if mazeTile { for l in 0..<4 { c.layers[l][i] = fresh.layers[l][i] } }
                continue
            }
            for l in 1..<4 { c.layers[l][i] = 0 }
            if d < Generator.peakTop + 0.6 { c.layers[0][i] = floor }
            else if d < 9 { c.layers[0][i] = stone; if roll() < 0.06 { c.layers[2][i] = rock } }
            else {
                c.layers[0][i] = d < 11.5 && roll() < 0.5 ? stone : (ct.water[Int(fresh.layers[0][i])] ? grass : (fresh.layers[0][i] == 0 ? grass : fresh.layers[0][i]))
                if roll() < 0.05 { c.layers[2][i] = rock }
            }
        } }
        // the path, two tiles wide, with a lantern every few steps on its outer side
        var last = -1, walked = 0.0, prev: (Double, Double)?
        for (x, y) in Generator.peakPath() {
            for oy in -1...0 { for ox in -1...0 {
                let tx = Int((x + Double(ox) * 0.9 + 0.45).rounded(.down)), ty = Int((y + Double(oy) * 0.9 + 0.45).rounded(.down))
                guard tx >= 0, tx < 32, ty >= 0, ty < 32 else { continue }
                let i = ty * 32 + tx
                c.layers[1][i] = path; c.layers[2][i] = 0; c.layers[3][i] = 0
                if c.layers[0][i] == 0 || ct.water[Int(c.layers[0][i])] { c.layers[0][i] = grass }
            } }
            if let p = prev { walked += ((x - p.0) * (x - p.0) + (y - p.1) * (y - p.1)).squareRoot() }
            prev = (x, y)
            let k = Int(walked / 7)
            if k != last {
                last = k
                let dx = x - 16, dy = y - 16, r = (dx * dx + dy * dy).squareRoot()
                guard r > Generator.peakTop + 1 else { continue }
                let ox = x + dx / r * 1.6, oy = y + dy / r * 1.6
                let tx = Int(ox.rounded(.down)), ty = Int(oy.rounded(.down))
                if tx >= 0, tx < 32, ty >= 0, ty < 32, c.layers[1][ty * 32 + tx] != path { c.layers[2][ty * 32 + tx] = lantern }
            }
        }
        // the summit: a stone floor and a statue in the middle
        c.layers[1][16 * 32 + 16] = 0
        c.layers[2][16 * 32 + 16] = statue
        c.timers.removeAll()
        c.props.removeAll()
        c.modified = true
        c.dirty = true
        c.revision += 1
    }
}
