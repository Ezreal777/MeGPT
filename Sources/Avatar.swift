import AppKit

struct Pose {
    var pet: Pet = .robot
    var gear: Accessory = .plain
    var mood: Mood = .idle
    var hits: [Held] = []
    var physical = true
    var gaze = 0
    var time = 0.0
    var delighted = false
    var skin: PetSkin?
    var phase: Double {
        switch pet {
        case .robot: return 0.35
        case .cat: return 1.6
        case .coder: return 2.1
        case .slime: return 0.85
        }
    }
    var frame: Int { Int((time + phase) * 12) }
    var quiet: Bool { [.sleep, .paused, .rest].contains(mood) }
    var breath: Int { Int((0.5 + sin((time + phase) * (quiet ? 2.2 : 3.8)) * 0.5).rounded()) }
    var edge: Ink {
        switch pet {
        case .cat: return 0x522b3a
        case .slime: return 0x17334c
        default: return 0x281e41
        }
    }
    var coat: (shade: Ink, base: Ink, light: Ink) {
        switch pet {
        case .robot: return (0x9885d1, 0xd7cdf7, 0xfff6f1)
        case .cat: return (0xde733e, 0xffae53, 0xffdf8b)
        case .coder: return (0x543594, 0x8862da, 0xc3a0fc)
        case .slime: return (0x15918f, 0x46e6be, 0xaaecce)
        }
    }

    func image() -> CGImage {
        let p = Pixels(64, 56)
        // Crouch before a hop so even the star and crown stay inside the canvas.
        let y = mood == .win ? Int(((1 - abs(sin(time * 5))) * 4).rounded()) : breath
        if mood == .burn { flames(p) }
        if skin == nil && pet == .cat { tail(p) }
        torso(p, y)
        p.cg.saveGState()
        let lean = mood == .think ? -1 : (mood == .track ? gaze / 2 : 0)
        p.cg.translateBy(x: CGFloat(lean), y: 0)
        head(p, offset: y)
        p.cg.restoreGState()
        board(p)
        hands(p, y)
        // Highlights are drawn last so another hand cannot erase a held key.
        for hit in hits {
            let k = hit.key
            p.rect(k.x, k.y, k.width - 1, 2, k.left ? mintInk : goldInk)
        }
        fx(p, y)
        return p.image
    }

    private func tail(_ p: Pixels) {
        // A curling tip follows the middle of the tail with a small phase delay.
        let sway = Int((sin(time * 2.9) * 2).rounded())
        let rise = Int((cos(time * 2.9) * 2).rounded())
        let path = [
            (44, 39), (50, 38), (54, 36), (56 + sway, 33), (57 + sway, 29), (57 + sway, 26 + rise),
            (57 + sway, 23 + rise), (56 + sway, 21 + rise),
        ]
        for radius in [5, 4] {
            for (i, a) in path.enumerated() {
                let color =
                    radius == 5
                    ? edge : [0xe37643, 0xffb056, 0xd96946, 0xffb559, 0xe87741, 0xffbd65, 0xffdfa2, 0xfff1be][i]
                p.disk(a.0, a.1, radius, color)
            }
        }
        p.rect(55 + sway, 18 + rise, 2, 1, 0xfffdf3)
    }
    private func torso(_ p: Pixels, _ y: Int) {
        p.contour(14, 27 + y, 36, 17, edge, [8, 5, 3, 2, 1], [7, 4, 2, 1])
        p.contour(15, 28 + y, 34, 15, coat.shade, [7, 4, 2, 1], [5, 2])
        p.contour(18, 30 + y, 28, 11, coat.base, [3, 2, 1])
        if skin != nil { return }
        switch pet {
        case .robot:
            p.contour(23, 33 + y, 18, 8, 0xfff3ff, [3, 1])
            p.rect(29, 35 + y, 6, 4, 0x544284)
            p.rect(30, 36 + y, 4, 2, 0x41f3bd)
        case .cat:
            p.contour(20, 33 + y, 24, 7, 0xfff7cd, [2])
            p.rect(20, 34 + y, 24, 3, 0xb62e4c)
            p.rect(22, 34 + y, 20, 2, 0xff6683)
            p.disk(32, 37 + y, 3, 0x683033)
            p.disk(32, 37 + y, 2, 0xffcf44)
            p.rect(31, 36 + y, 2, 1, 0xffffb3)
        case .coder:
            p.line(18, 31 + y, 28, 37 + y, 0xb88cfd, 2)
            p.line(44, 31 + y, 34, 37 + y, 0xb88cfd, 2)
            p.rect(26, 35 + y, 1, 6, 0xffe4dc)
            p.rect(37, 35 + y, 1, 6, 0xffe4dc)
        case .slime: break
        }
    }
    private func hands(_ p: Pixels, _ y: Int) {
        for left in [true, false] {
            let hit = hits.last { $0.key.left == left }
            let home = left ? 18 : 44
            var x = left ? 19 : 42
            var bottom = 42 + y
            if let hit {
                let key = hit.key
                let strike = key.code == 49 ? key.x + key.width - 4 : key.x + (key.width - 1) / 2
                x = min(58, max(5, strike))
                let t = max(0, min(1, (time - hit.down) / 0.16))
                bottom = key.y + 1 - Int((1.7 * sin(t * .pi)).rounded())
            } else if !physical && mood.typing {
                let speed = Double(mood == .burn ? 14 : (mood == .fast ? 10 : 6))
                let phase = time * speed * Double.pi + (left ? 0 : Double.pi)
                bottom = 42 + Int((3.7 * sin(phase)).rounded())
                x += Int((3 * sin(time * 7 + (left ? 1 : 4))).rounded())
            } else if mood == .think && left {
                x = 24
                bottom = 36 + y
            } else if mood == .win {
                x = left ? 10 : 53
                bottom = 31 + y
            } else if mood == .track && !left {
                x = 57
                bottom = 46
            } else if quiet {
                x += left ? 3 : -3
                bottom = 43 + y
            }
            // Tuck the far end of the sleeve behind the board on long reaches.
            let shoulder = hit == nil && mood != .track ? home : min(x + 7, max(x - 7, home))
            let sy = 37 + y
            let elbow = shoulder + (left ? -1 : 1)
            let midY = sy + max(0, (bottom - sy - 3) / 4)
            // Chunky sleeves end in separate paws. Short travel keeps the keyboard legible.
            let wrist = x + min(3, max(-3, elbow - x))
            let n = max(1, abs(wrist - elbow), abs(bottom - 4 - midY))
            for (r, c) in [(4, edge), (3, coat.shade), (2, coat.base)] {
                let offset = r == 2 ? 1 : 0
                let steps = max(1, abs(midY - sy))
                for j in 0...steps {
                    p.disk(shoulder + (elbow - shoulder) * j / steps, sy + (midY - sy) * j / steps - offset, r, c)
                }
                for i in 0...n {
                    let px = elbow + (wrist - elbow) * i / n
                    let py = midY + (bottom - 4 - midY) * i / n - offset
                    p.disk(px, py, r, c)
                }
            }
            if midY > sy {
                p.rect(elbow - 2, midY - 2, 4, 1, pet == .cat ? 0xe57538 : coat.light)
            }
            let shade: Ink
            let fill: Ink
            let lit: Ink
            let crease: Ink
            switch pet {
            case .cat: (shade, fill, lit, crease) = (0xf5af72, 0xffedc2, 0xfffeec, 0xce8357)
            case .robot: (shade, fill, lit, crease) = (0xa397d7, 0xefe9ff, 0xfffff1, 0xb4a7e2)
            case .coder: (shade, fill, lit, crease) = (0xe3887c, 0xffd5ac, 0xffecd1, 0xe49b86)
            case .slime: (shade, fill, lit, crease) = (0x2aad9d, 0x6cf3ce, 0xf2fff2, 0x54cfb1)
            }
            p.contour(x - 5, bottom - 8, 11, 9, edge, [4, 2, 1, 1], [3, 1])
            p.contour(x - 4, bottom - 7, 9, 7, shade, [3, 1, 1], [2, 1])
            p.contour(x - 4, bottom - 7, 9, 6, fill, [4, 2, 1], [2])
            p.rect(x - 2, bottom - 5, 3, 1, lit)
            if pet == .cat && mood == .win {
                p.rect(x - 1, bottom - 4, 3, 2, pinkInk)
                p.dot(x - 2, bottom - 5, pinkInk)
                p.dot(x, bottom - 6, pinkInk)
                p.dot(x + 2, bottom - 5, pinkInk)
            } else if pet != .slime {
                p.rect(x - 2, bottom - 3, 1, 2, crease)
                p.rect(x + 2, bottom - 3, 1, 2, crease)
            } else {
                p.dot(x - 3, bottom - 4, 0xf0fff9)
            }
            if let k = hit?.key { p.rect(x - 2, bottom - 1, 5, 1, k.left ? mintInk : goldInk) }
        }
    }

    private func board(_ p: Pixels) {
        let accent: Ink
        let sub: Ink
        let cap: Ink
        switch pet {
        case .robot: (accent, sub, cap) = (0xad91fe, 0x67578f, 0xc9c2ef)
        case .cat: (accent, sub, cap) = (0xff906c, 0x935a69, 0xffcd9e)
        case .coder: (accent, sub, cap) = (0xa48dff, 0x574880, 0x9c92cb)
        case .slime: (accent, sub, cap) = (0x6bdebd, 0x396b89, 0xaddbdc)
        }
        p.contour(2, 37, 50, 19, 0x19152c, [2, 1])
        p.contour(3, 38, 48, 17, sub, [1])
        p.rect(4, 38, 46, 15, 0x322945)
        p.rect(7, 54, 39, 1, 0x493962)
        p.rect(8, 54, 9, 1, accent)
        p.rect(41, 54, 4, 1, 0x8deacf)
        for k in PhysicalKey.layout.values {
            let special = k.width > 3 || k.y == 51 || k.code == 50
            let c = special ? accent : cap
            p.rect(k.x, k.y, k.width - 1, 2, blend(c, sub, 0.5))
            p.rect(k.x, k.y, k.width - 1, 1, c)
        }
        p.contour(53, 41, 10, 14, 0x221e3a, [3, 1, 1], [3, 1])
        p.contour(54, 42, 8, 11, sub, [2, 1])
        p.contour(54, 42, 8, 9, cap, [3, 1])
        p.rect(54, 43, 3, 2, cap)
        p.rect(59, 43, 3, 2, cap)
        p.rect(55, 44, 1, 3, 0xfff6ef)
        p.rect(57, 42, 2, 6, sub)
        p.rect(57, 44, 2, 2, 0x93ffde)
        p.rect(57, 50, 2, 1, accent)
        if hits.contains(where: { $0.key.y == 36 }) {
            p.rect(4, 35, 45, 4, darkInk)
            for code in PhysicalKey.functionCodes { p.rect(PhysicalKey.get(code).x, 36, 2, 2, cap) }
        }
        if hits.contains(where: { $0.key.x >= 52 && $0.key.code != -1 }) {
            p.box(51, 38, 13, 17, darkInk)
            for code in PhysicalKey.numberPad.joined() {
                let k = PhysicalKey.get(code)
                p.rect(k.x, k.y, 2, 2, cap)
            }
        }
    }

    private func flames(_ p: Pixels) {
        for i in 0...1 {
            let x = i == 0 ? 2 : 49
            for j in 0..<6 {
                let h = 10 + Int(abs(sin(time * 9 + Double(j + i))) * 17)
                let a = x + j * 2
                p.contour(a, 41 - h, 4, h, 0xd9456c, [1, 1])
                p.contour(a, 46 - h, 4, h - 5, 0xff8443, [1, 1])
                p.rect(a + 1, 50 - h, 2, h - 10, 0xffda62)
                p.dot(a + 2, 37 - h, 0xffc250)
            }
        }
    }

    private func fx(_ p: Pixels, _ y: Int) {
        switch mood {
        case .fix, .rest:
            let drop = 11 + frame % 6
            p.contour(52, drop, 7, 10, 0x2a395d, [3, 3, 2, 2, 1, 1], [2, 1])
            p.contour(53, drop + 2, 5, 7, 0x72deff, [2, 2, 1], [1])
            p.rect(54, drop + 6, 1, 2, 0xe1ffff)
            if mood == .fix {
                p.rect(6, 9, 3, 7, pinkInk)
                p.rect(6, 17, 3, 2, pinkInk)
            }
        case .think:
            for i in 0...2 where frame / 4 % 4 >= i { p.rect(48 + i * 5, 5, 3, 3, 0xfff8ff) }
        case .sleep:
            for i in 0..<2 {
                let x = 51 + i * 6
                let b = 11 - i * 6 - breath
                p.rect(x, b, 4, 1, 0xfffaff)
                p.line(x + 3, b, x, b + 4, 0xfffaff)
                p.rect(x, b + 4, 4, 1, 0xfffaff)
            }
        case .win:
            for i in 0..<6 { p.shine([4, 10, 49, 56, 59, 7][i], (i * 13 + frame) % 28 + 3, 2, goldInk) }
        case .fast:
            for i in 0..<3 { p.rect(1 + i % 2 * 54, 17 + i * 6, 6 + breath, 1, mintInk) }
        default: break
        }
    }
    static func portrait(_ pet: Pet = .robot, gear: Accessory = .plain, skin: PetSkin? = nil) -> CGImage {
        let p = Pixels(54, 40)
        p.cg.translateBy(x: -5, y: 0)
        Pose(pet: pet, gear: gear, time: skin == nil ? 1.25 : 0, skin: skin).head(p, offset: 0)
        return p.image
    }
    static func icon() -> CGImage {
        let p = Pixels(64, 64)
        let arc = [11, 8, 6, 5, 4, 3, 2, 2, 1, 1, 1]
        p.contour(1, 1, 62, 62, 0x7553c9, arc)
        p.contour(1, 1, 62, 60, 0xdda7ff, arc)
        p.contour(2, 2, 60, 58, 0xa582fd, arc)
        p.contour(4, 4, 56, 54, 0x423376, arc)
        p.contour(4, 6, 56, 52, 0x302252, arc)
        for (x, y) in [(12, 17), (49, 13), (14, 47), (50, 47)] { p.shine(x, y, 2, goldInk) }
        Pose(time: 1).head(p, offset: 10)
        p.contour(23, 48, 18, 5, 0x171429, [1])
        p.rect(26, 50, 4, 1, mintInk)
        p.rect(32, 50, 6, 1, lilacInk)
        return p.image
    }
}
