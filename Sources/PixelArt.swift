import AppKit

typealias Ink = Int
let mintInk = 0x6becc0
let goldInk = 0xffca74
let darkInk = 0x171329
let lilacInk = 0xb39aff
let pinkInk = 0xff91ad
func blend(_ a: Ink, _ b: Ink, _ f: Double) -> Ink {
    var c = 0
    for s in [0, 8, 16] {
        let x = Double((a >> s) & 255)
        let y = Double((b >> s) & 255)
        c |= Int(x + (y - x) * min(1, max(0, f))) << s
    }
    return c
}
struct Dice {
    var seed: UInt64 = 437912
    mutating func next(_ n: Int) -> Int {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((seed >> 32) % UInt64(n))
    }
}
final class Pixels {
    let cg: CGContext
    let w: Int, h: Int
    private var last = -1
    init(_ w: Int, _ h: Int) {
        self.w = w
        self.h = h
        cg = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        cg.translateBy(x: 0, y: CGFloat(h))
        cg.scaleBy(x: 1, y: -1)
        cg.setShouldAntialias(false)
    }
    var image: CGImage { cg.makeImage()! }
    func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Ink) {
        guard w > 0, h > 0 else { return }
        if last != c {
            cg.setFillColor(
                red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255,
                alpha: 1)
            last = c
        }
        cg.fill(CGRect(x: x, y: y, width: w, height: h))
    }
    func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Ink, _ r: Int = 1) {
        rect(x + r, y, w - 2 * r, h, c)
        rect(x, y + r, w, h - 2 * r, c)
    }
    func dot(_ x: Int, _ y: Int, _ c: Ink) { rect(x, y, 1, 1, c) }
    func disk(_ x: Int, _ y: Int, _ r: Int, _ c: Ink) {
        for i in -r...r {
            let d = Int(sqrt(Double(r * r - i * i)))
            rect(x - d, y + i, 2 * d + 1, 1, c)
        }
    }
    func line(_ x: Int, _ y: Int, _ a: Int, _ b: Int, _ c: Ink, _ width: Int = 1) {
        let n = max(1, abs(a - x), abs(b - y))
        for i in 0...n { rect(x + (a - x) * i / n, y + (b - y) * i / n, width, width, c) }
    }
    func shine(_ x: Int, _ y: Int, _ r: Int, _ c: Ink) {
        rect(x - r, y, r * 2 + 1, 1, c)
        rect(x, y - r, 1, 2 * r + 1, c)
        if r > 2 { rect(x - 1, y - 1, 3, 3, c) }
        dot(x, y, 0xfff9df)
    }
    func star(_ x: Int, _ y: Int, _ c: Ink) {
        rect(x - 1, y - 3, 3, 6, c)
        rect(x - 3, y - 1, 7, 2, c)
        rect(x - 2, y, 5, 2, c)
        dot(x - 2, y + 2, c)
        dot(x + 2, y + 2, c)
        dot(x - 1, y - 1, 0xfff8bd)
    }
    func tree(_ x: Int, _ y: Int, _ size: Int, _ c: Ink) {
        rect(x, y - size, 1, size, c)
        for i in 1...5 {
            let r = max(1, size * (i + 2) / 29)
            let base = y - size + size * i / 6
            for j in 0...r { rect(x - j, base - (r - j) * 2, 2 * j + 1, 2, c) }
        }
    }
}
enum Landscape {
    static let night: CGImage = draw()
    static func draw() -> CGImage {
        let p = Pixels(448, 110)
        var d = Dice()
        let stops: [(Int, Int)] = [
            (0, 0x211c51), (23, 0x47337e), (43, 0x9556ac), (58, 0xf484ab), (68, 0xffba8f), (69, 0x9759a3),
            (85, 0x433c83), (109, 0x211e49),
        ]
        for (a, b) in zip(stops, stops.dropFirst()) {
            for y in a.0...b.0 { p.rect(0, y, 448, 1, blend(a.1, b.1, Double(y - a.0) / Double(b.0 - a.0))) }
        }
        // Gold moon and layers of luminous, terraced clouds.
        let mx = 260
        let my = 27
        for (r, c) in [(23, 0x67428b), (19, 0x824f93), (16, 0xa55e9a), (14, 0xffb683), (13, 0xffd88c), (12, 0xffedaf)]
        { p.disk(mx, my, r, c) }
        for (x, y, r) in [(6, 4, 3), (3, 8, 1), (-7, -3, 2), (-5, -6, 1), (6, -7, 1), (-2, 1, 1)] {
            p.disk(mx + x, my + y, r, 0xffdd96)
        }
        for _ in 0..<207 {
            let x = d.next(448)
            let y = d.next(45)
            if abs(x - mx) < 24 && abs(y - my) < 24 { continue }
            if d.next(16) == 0 {
                p.shine(x, y, 1 + d.next(2), 0xffd6c4)
            } else {
                p.dot(x, y, [0x9284d0, 0xd7bef7, 0xffebce, 0x8171b6][d.next(4)])
            }
        }
        for (x, y) in [(194, 18), (304, 8), (433, 23)] {
            for i in 0..<16 { p.dot(x + i, y - i / 3, blend(0xffefd7, 0x694e9b, Double(i) / 16)) }
            p.shine(x, y, 1, 0xffeff5)
        }
        for (x, y, n) in [
            (172, 34, 52), (280, 43, 45), (363, 29, 68), (206, 47, 52), (380, 49, 59), (125, 42, 42), (415, 35, 58),
            (227, 42, 22),
        ] {
            for _ in 0..<16 {
                let xx = x + d.next(n)
                let height = d.next(5) + 1
                let col = blend(0x824793, 0xf084b3, Double(y - 25) / 22)
                p.rect(xx, y - height, d.next(17) + 7, height, col)
                p.rect(xx - 4, y, d.next(27) + 3, 1, blend(col, 0xffc1a6, 0.5))
            }
        }
        func ridge(_ frames: [(Int, Int)], _ base: Int, _ color: Int, _ light: Int) {
            for (a, b) in zip(frames, frames.dropFirst()) {
                for x in a.0..<b.0 {
                    let y = a.1 + (b.1 - a.1) * (x - a.0) / (b.0 - a.0) + d.next(2)
                    p.rect(x, y, 1, base - y, color)
                    if (b.1 > a.1) == (x < mx) {
                        p.rect(x, y, 1, 1 + d.next(3), light)
                        if d.next(3) == 0 { p.line(x, y, x + 4, y + 4, light) }
                    }
                }
            }
        }
        ridge(
            [
                (0, 51), (154, 53), (183, 44), (211, 60), (235, 49), (254, 62), (267, 55), (278, 58), (308, 39),
                (328, 55), (367, 44), (393, 59), (434, 32), (448, 38),
            ], 69, 0x795093, 0xb96ca7)
        ridge(
            [
                (0, 50), (126, 57), (164, 48), (178, 54), (199, 43), (228, 64), (251, 60), (263, 67), (283, 59),
                (297, 61), (330, 48), (361, 64), (409, 43), (448, 56),
            ], 69, 0x513b7c, 0x75498d)
        for i in stride(from: 164, to: 424, by: 4) {
            let height = d.next(10) + 3
            let w = d.next(6) + 3
            let c = [0x2e2759, 0x382c65, 0x413270][d.next(3)]
            p.rect(i, 69 - height, w, height, c)
            if d.next(4) == 0 {
                p.rect(i + 2, 64 - height, 1, 6, c)
                p.dot(i + 2, 63 - height, pinkInk)
            }
            for j in stride(from: 70 - height, to: 69, by: 3) {
                for x in stride(from: i + 1, to: i + w, by: 3) where d.next(3) > 0 {
                    p.rect(x, j, 1 + d.next(2), 1, [0xffb78e, 0xffdc9d, 0xa286e8][d.next(3)])
                }
            }
        }
        for _ in 0..<510 {
            let x = d.next(448)
            let y = 69 + d.next(41)
            let gold = abs(x - mx) < d.next(20) + (y - 69) / 3
            let c =
                gold
                ? [0xffbd8d, 0xf088b2, 0xffde9c][d.next(3)] : [0x674a9c, 0x9662b4, 0x44357a, 0xc06ea8][d.next(4)]
            p.rect(x, y, d.next(9) + 1, 1, c)
        }
        for _ in 0..<105 {
            let y = 69 + d.next(23)
            let x = mx + d.next(y - 44) - (y - 44) / 2
            p.rect(x, y, 1 + d.next(6), 1, [0xffd197, 0xfe9fab, 0xffb38c][d.next(3)])
        }
        for x in stride(from: 0, to: 448, by: 2) {
            let dist = abs(x - 276)
            if dist < 79 { continue }
            let ht = (dist - 78) / 4 + 2
            p.tree(x, 71, d.next(ht) + 4, 0x27214f)
            if dist > 103 { p.tree(x, 74, d.next(ht) + ht / 2 + 1, 0x191936) }
        }
        for (x, y, size) in [
            (436, 87, 75), (410, 83, 41), (393, 80, 28), (445, 84, 50), (171, 82, 60), (194, 83, 31), (216, 80, 18),
            (187, 80, 50),
        ] { p.tree(x, y, size, 0x15152f) }
        // Timber pier, guard posts and lanterns.
        for y in 88..<110 {
            let x = 299 - (y - 88) * 3
            p.rect(x, y, 448 - x, 1, [0xffab88, 0xa96279, 0x754465, 0x663e61, 0x372749][(y - 88) % 5])
            if (y - 88) % 5 != 4 {
                for _ in 0..<15 { p.rect(x + d.next(185), y, 3 + d.next(11), 1, 0x573559) }
            }
        }
        for x in stride(from: 303, to: 448, by: 24) { p.line(x, 88, x + (x - 351) / 2, 109, 0x35243f) }
        for (x, y) in [(293, 77), (399, 77), (266, 94), (427, 96)] {
            p.rect(x, y, 7, 21, 0x241932)
            p.rect(x + 1, y + 1, 2, 17, 0x673c58)
            p.rect(x - 1, y, 9, 2, 0xbc6a66)
            p.rect(x - 1, y + 3, 9, 2, 0x402746)
            if y == 77 {
                p.box(x, y - 10, 7, 10, 0x331e41)
                p.rect(x + 1, y - 8, 5, 7, 0xffad64)
                p.rect(x + 2, y - 7, 3, 5, 0xfff2ad)
                p.rect(x + 2, y - 12, 3, 2, 0x332044)
                p.rect(x - 1, y - 10, 9, 1, 0x392443)
            }
        }
        for x in 0..<448 where x < 234 || x > 410 {
            let base = min(107, 85 + max(0, x - 152) / 4)
            let y = (x > 410 ? 106 - (x - 410) / 2 : base) - d.next(8)
            p.rect(x, y, 1, 110 - y, 0x17142e)
            if d.next(6) == 0 { p.rect(x, y - 2, 2, 2, d.next(2) == 0 ? 0x764890 : 0xc36b9b) }
        }
        // A stepped night shadow behind the dashboard typography.
        for x in 0..<250 {
            let f = 0.96 * min(1, Double(250 - x) / 105)
            p.cg.setFillColor(red: 0.085, green: 0.073, blue: 0.19, alpha: f)
            p.cg.fill(CGRect(x: x, y: 0, width: 1, height: 110))
        }
        return p.image
    }
}
