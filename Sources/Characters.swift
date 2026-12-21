import AppKit

// A contour is the inset at each scanline, read inwards from the top and bottom.
extension Pixels {
    func contour(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ color: Ink, _ top: [Int], _ bottom: [Int]? = nil) {
        let foot = bottom ?? top
        for (i, n) in top.enumerated() { rect(x + n, y + i, width - 2 * n, 1, color) }
        rect(x, y + top.count, width, height - top.count - foot.count, color)
        for (i, n) in foot.enumerated() { rect(x + n, y + height - 1 - i, width - 2 * n, 1, color) }
    }
}

// Small details use hand-pixelled stamps. Runs are decoded just once.
struct Stamp {
    private var runs: [(x: Int, y: Int, n: Int, color: Ink)] = []
    private var width = 0
    init(_ palette: [Character: Ink], _ rows: [String]) {
        for (y, row) in rows.enumerated() {
            width = max(width, row.count)
            var x = 0
            for ch in row {
                if let color = palette[ch] {
                    if let last = runs.last, last.y == y, last.x + last.n == x, last.color == color {
                        runs[runs.count - 1].n += 1
                    } else {
                        runs.append((x, y, 1, color))
                    }
                }
                x += 1
            }
        }
    }
    func draw(_ p: Pixels, _ x: Int, _ y: Int, mirror: Bool = false) {
        for r in runs {
            p.rect(x + (mirror ? width - r.x - r.n : r.x), y + r.y, r.n, 1, r.color)
        }
    }
}

private enum Bits {
    static let pink = Stamp(
        ["#": 0x492338, "r": 0xff7597, "p": 0xffb2ba, ".": 0xfff5da],
        [
            " ## ## ", "#.p#pp#", "#pprrr#", " #rrr# ", "  #r#  ", "   #   ",
        ])
    static let star = Stamp(
        ["#": 0x653349, "s": 0xff9752, "m": 0xffce53, "y": 0xffef85, "w": 0xfffed5],
        [
            "     ##     ",
            "    #yy#    ",
            "    #wy#    ",
            " ###wyym### ",
            "#ywwyyyymmm#",
            "#myyyyymmms#",
            " #myyymmss# ",
            "  #mmmms##  ",
            "  #mmmsms#  ",
            " #mms##sms# ",
            " #ss#  #ss# ",
            "  ##    ##  ",
        ])
    static let ear = Stamp(
        ["#": 0x522b3a, "o": 0xffa354, "a": 0xffc372, "l": 0xffe7a5, "p": 0xff9c9d, "b": 0xe77679, "s": 0xbc5744],
        [
            "   ####         ",
            "  #llla##       ",
            " #laaaaaa##     ",
            " #laoooooaa#    ",
            " #loobboooaa#   ",
            "#laobppbbooaa#  ",
            "#laobppppbooaa# ",
            "#laobpppppbooaa#",
            "#aoobppppppbooo#",
            "#aoobpppppppboo#",
            "#aoobpppppppboo#",
            "#ooosbbppppbsoo#",
            "#oossssssssoooo#",
            "#ossooooooooooo#",
            " #sooooooooooo# ",
        ])
    static let hair = Stamp(
        ["#": 0x231934, "d": 0x322550, "p": 0x503779, "m": 0x65448e, "h": 0x8560bc, "l": 0xbf8be4, "v": 0x433164],
        [
            "                  ####                  ",
            "             ######mh#  ####            ",
            "          ###hmmmmmmp###phh#            ",
            "        ##lhhhhhhhmpppppmmp###          ",
            "      ##lhhmmmmmppppppppppppph##        ",
            "     #lhmmppppppppppppppppppppmh#       ",
            "    #hhmpppppppppppppmmmpppppppmm#      ",
            "   #hmpppppmmmmmmpppmmhhmpppppppph#     ",
            "  #hmppppmmhhhhhmpvpmhllhmppmmpppph#    ",
            "  #mpppmmhlllhhmppvppphhhmpphhmpppp#    ",
            " #hmppphhhhmhhmpvvvpvpppmpppmhhmppph#   ",
            " #mpppmmmpvppppvvvppvvppppvppphhpppm#   ",
            " #pppppppvppppvvvpppvvppppvpppmmpppph#  ",
            "#mpppvvvpppppvvvppvpdvvppppvppppvpppm#  ",
            "#pppvvvppppvvvpppvvddvvvppppvvppvvppp#  ",
            "#ppvvvvppvvvvvppvvd##dvvvpppvvdppvvpp#  ",
            "#ppvvvpvvddvvvpvvdd# #dvvvppvvdvppvvp#  ",
            "#pvvvpvdd#dvvvvdd##   #ddvvvvvddppvvp#  ",
            "#pvvvpvd# dvvdd##       ##dvvvd#vpvvv#  ",
            "#pvvvvdd# ddd#            ##dvd#vvvvvd# ",
            "#vvvvvd#  ##                #dd#dvvvvv# ",
            "#vvvvdd#                     ###dvvvvd# ",
            "#dvvvd#                          dvvvd# ",
            " #dvv#                           #dvd#  ",
            " #dvv#                           #dd#   ",
            "  #dd#                            ##    ",
            "   ##                                   ",
        ])
    static let sprout = Stamp(
        ["#": 0x19394a, "s": 0x228677, "m": 0x79d666, "l": 0xd7fa76, "w": 0xfaffc2],
        [
            "             ##### ",
            "  #####    ##lwwwl#",
            " #wllml## #llmmmlm#",
            "#llmmmmm##lmmsmmm# ",
            " #mmssmm#lmsmmmss# ",
            "  #mmmss#sssss##   ",
            "   #####ls####     ",
            "        #s#        ",
            "        #s#        ",
            "        #s#        ",
        ])
    static let crown = Stamp(
        ["#": 0x60283e, "m": 0xffb637, "y": 0xffe371, "w": 0xfffec0, "s": 0xe7753f, "p": 0xfd5c86, "r": 0xaf284d],
        [
            "       ###       ",
            "##    #wyw#    ##",
            "#w#   #yyy#   #w#",
            "#yy# #wyymy# #yy#",
            "#yym#wyymmyy#ymy#",
            " #ymmmympmyymmm# ",
            " #wwmympwpmymym# ",
            " #yyymmmrmmymms# ",
            " #sssssssssssss# ",
            " #wyyyyyyyyymms# ",
            "  #############  ",
        ])
}
extension Pose {
    func head(_ p: Pixels, offset y: Int) {
        p.cg.saveGState()
        p.cg.translateBy(x: 0, y: CGFloat(y))
        if let skin {
            skin.draw(p, mood: mood, time: time, gaze: gaze, delighted: delighted)
        } else {
            switch pet {
            case .robot: botHead(p)
            case .cat: kitten(p)
            case .coder: programmer(p)
            case .slime: jelly(p)
            }
            face(p)
        }
        accessory(p)
        p.cg.restoreGState()
    }

    private func botHead(_ p: Pixels) {
        let edge = 0x292044
        // Split ear cups and a tiny heart-shaped indicator on a spring.
        if gear == .plain || gear == .headset {
            let dx = Int((sin(time * 3) * 1.4).rounded())
            p.line(30, 10, 30 + dx, 5, edge, 3)
            p.line(31, 9, 31 + dx, 5, 0xb5a7e5)
            Bits.pink.draw(p, 28 + dx, 1)
        }
        for x in [6, 48] {
            p.contour(x, 17, 10, 14, edge, [3, 2, 1, 1])
            p.contour(x + 1, 18, 8, 12, 0x816cba, [3, 1, 1])
            p.contour(x + 1, 18, 7, 10, 0xe2d8ff, [3, 1])
            p.rect(x + 2, 20, 6, 7, 0xa894e0)
            p.rect(x + 3, 22, 4, 4, 0x4d4084)
            p.rect(x + 3, 22, 4, 2, 0x75f5db)
        }
        p.contour(10, 7, 44, 29, edge, [14, 9, 6, 4, 3, 2, 2, 1, 1, 1], [12, 7, 4, 3, 2, 1, 1])
        p.contour(11, 8, 42, 27, 0x9082c1, [13, 8, 5, 4, 2, 2, 1, 1], [12, 6, 4, 2, 1, 1])
        p.contour(11, 8, 41, 25, 0xd7cdf7, [13, 8, 6, 4, 3, 2, 1, 1], [9, 5, 3, 1])
        p.contour(12, 8, 38, 21, 0xfff6ee, [13, 7, 4, 3, 2, 1, 1], [6, 3, 1])
        p.rect(21, 10, 9, 1, 0xffffff)
        p.rect(18, 11, 6, 1, 0xffffff)
        p.rect(15, 13, 2, 2, 0xffffff)
        p.rect(39, 11, 4, 1, 0xe9dcf4)
        p.rect(43, 12, 2, 1, 0xe9dcf4)
        p.rect(29, 10, 6, 2, 0xcab8e2)
        p.rect(30, 10, 4, 1, 0x988ac1)
        for x in [30, 32, 34] { p.dot(x, 11, 0xfffdf5) }
        p.contour(13, 13, 38, 20, 0xf9edff, [8, 4, 2, 1, 1], [7, 4, 2, 1])
        p.contour(13, 13, 38, 19, 0x8c83c3, [8, 4, 2, 1, 1], [7, 4, 2, 1])
        p.contour(14, 14, 36, 18, 0x231c40, [7, 4, 2, 1], [7, 3, 2, 1])
        p.contour(15, 15, 34, 16, 0x353865, [7, 3, 2, 1], [6, 3, 1])
        p.contour(15, 17, 34, 14, 0x191c39, [6, 3, 1], [7, 3, 1])
        p.rect(19, 17, 3, 1, 0x70689f)
        p.rect(17, 18, 2, 1, 0x70689f)
        p.rect(23, 16, 5, 1, 0x555681)
        p.rect(43, 28, 3, 1, 0x565584)
        p.rect(26, 32, 12, 1, 0xfffbfc)
        for x in [14, 47] { p.rect(x, 30, 3, 1, 0xa897d7) }
    }

    private func kitten(_ p: Pixels) {
        let edge = 0x522b3a
        let twitch = frame % 67
        Bits.ear.draw(p, 12, twitch == 1 ? 5 : 3)
        Bits.ear.draw(p, 36, twitch == 3 ? 5 : 3, mirror: true)
        p.contour(10, 9, 44, 27, edge, [15, 12, 8, 6, 5, 4, 3, 2, 2, 1, 1, 1], [14, 9, 6, 4, 3, 2, 1, 1, 1])
        p.contour(11, 10, 42, 25, 0xe27847, [14, 11, 7, 5, 4, 3, 2, 1, 1], [12, 8, 5, 3, 2, 1])
        p.contour(12, 10, 40, 22, 0xffab57, [13, 10, 6, 4, 3, 2, 1], [7, 4, 2, 1])
        p.contour(13, 10, 38, 20, 0xffc069, [12, 8, 5, 3, 2, 1], [6])
        p.rect(19, 13, 6, 2, 0xffc069)
        p.rect(39, 13, 6, 2, 0xffc069)
        for i in 0...1 {
            let side = i == 0 ? 1 : -1
            func r(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Ink) { p.rect(i == 0 ? x : 64 - x - w, y, w, h, c) }
            r(15, 16, 6, 1, 0xffdb8c)
            r(17, 15, 3, 1, 0xffde8c)
            r(13, 18, 5, 2, 0xe57940)
            r(15, 20, 4, 1, 0xe57940)
            r(12, 22, 5, 2, 0xea793f)
            r(12, 26, 4, 2, 0xdf703e)
            r(24, 11, 3, 3, 0xe17239)
            r(25, 14, 2, 2, 0xe17239)
            r(19, 17, 3, 1, 0xffeca9)
            let x = 32 - side * 22
            p.line(x, 22, x - side * 2, 24, edge)
            p.line(x - side * 2, 24, x, 26, edge)
            r(10, 24, 3, 1, 0xffb960)
        }
        p.rect(30, 10, 4, 4, 0xe57840)
        p.rect(31, 14, 2, 2, 0xe57840)
        // Cream blaze and the two cheek tufts.
        p.contour(14, 19, 36, 16, 0xffdeaf, [10, 7, 5, 4, 2, 1], [10, 6, 3, 2, 1])
        p.contour(14, 19, 36, 15, 0xfff3d5, [15, 14, 13, 11, 9, 5, 2, 1], [9, 5, 3, 1])
        p.contour(17, 22, 13, 11, 0xfff3d5, [4, 2, 1], [2])
        p.contour(34, 22, 13, 11, 0xfff3d5, [4, 2, 1], [2])
        p.rect(30, 18, 4, 3, 0xfff3d5)
        for i in 0...1 {
            let s = i == 0 ? 1 : -1
            let x = i == 0 ? 15 : 48
            p.line(x, 26, x - s * 8, 25, edge)
            p.line(x, 28, x - s * 6, 30, edge)
        }
    }

    private func programmer(_ p: Pixels) {
        // The hood is visible around the back of the hair.
        p.contour(11, 9, 42, 29, 0x201835, [14, 10, 7, 5, 4, 3, 2, 1, 1], [9, 5, 3, 1])
        p.contour(12, 12, 40, 25, 0x6852bf, [7, 4, 3, 1], [7, 4, 2, 1])
        p.contour(14, 11, 36, 23, 0x2d2148, [8, 5, 3, 2, 1], [6, 4, 2, 1])
        for x in [13, 44] {
            p.contour(x, 22, 7, 8, 0x37203d, [2, 1])
            p.contour(x + 1, 23, 5, 6, 0xffaa8b, [1])
        }
        p.contour(16, 12, 32, 24, 0x402140, [6, 4, 1], [10, 6, 4, 3, 2, 1])
        p.contour(17, 13, 30, 22, 0xf39d8c, [5, 2, 1], [9, 5, 3, 2, 1])
        p.contour(18, 15, 28, 19, 0xffd6ab, [4, 2], [7, 4, 2, 1])
        p.rect(21, 23, 22, 8, 0xffe0ba)
        p.rect(24, 30, 16, 3, 0xffe0ba)
        Bits.hair.draw(p, 13, 1 + (frame % 47 == 2 ? 1 : 0))
        p.line(43, 13, 47, 16, 0x2b2044, 2)
        p.line(43, 12, 47, 15, 0xffd96a)
        p.line(47, 12, 43, 16, 0xffec9f)
        p.rect(12, 25, 2, 3, 0x534486)
        p.rect(49, 28, 2, 3, 0x514292)
        p.rect(15, 30, 3, 1, 0x8354c1)
        p.rect(46, 30, 3, 1, 0x8354c1)
    }

    private func jelly(_ p: Pixels) {
        let squash = Int((sin(time * 4) + 1).rounded())
        let n = squash
        let rim = 0x17334c
        // Inhale and squash on the ground. The reflection moves with the dome.
        p.contour(
            9 - n, 9 + n, 46 + 2 * n, 31 - n, rim, [18, 13, 10, 8, 7, 6, 5, 4, 4, 3, 3, 2, 2, 2, 1, 1, 1],
            [8, 4, 2, 1, 1])
        p.contour(
            10 - n, 10 + n, 44 + 2 * n, 29 - n, 0x158588, [17, 12, 9, 7, 6, 5, 4, 3, 3, 2, 2, 1, 1, 1], [7, 3, 2, 1])
        p.contour(11 - n, 10 + n, 42 + 2 * n, 26 - n, 0x34d0b3, [16, 11, 8, 6, 5, 4, 3, 2, 2, 1, 1], [6, 4, 2, 1])
        p.contour(12 - n, 10 + n, 39 + 2 * n, 23 - n, 0x73f5c9, [15, 10, 7, 5, 4, 3, 2, 2, 1, 1], [7, 4, 3, 2, 1])
        p.contour(15, 11 + n, 33, 18, 0xa1ffdf, [11, 7, 5, 3, 2, 1, 1], [10, 7, 3, 1])
        p.contour(16, 28, 31, 10, 0x59e8ba, [12, 8, 5, 2], [6, 3, 1])
        p.contour(21, 32, 21, 6, 0x9afdd6, [6, 3, 1], [3])
        p.rect(23 - n, 14 + n, 5, 2, 0xefffff)
        p.rect(20 - n, 16 + n, 5, 2, 0xefffff)
        p.rect(19 - n, 18 + n, 3, 1, 0xf7fffd)
        p.rect(16 - n, 20 + n, 2, 2, 0xf7fffd)
        p.rect(29, 12 + n, 6, 1, 0xe6fff6)
        p.rect(46 + n, 19 + n, 2, 3, 0xd9fff3)
        p.rect(45, 31, 3, 1, 0x97ffdc)
        p.rect(16, 30, 2, 2, 0x98ffe7)
        p.dot(43, 16 + n, 0xffffff)
        p.dot(18, 28, 0xffffff)
        if gear == .plain {
            Bits.star.draw(p, 27, Int((sin(time * 3) + 1).rounded()))
            p.shine(43, 7 + n, 1, 0xffeb8a)
        }
    }
    private func face(_ p: Pixels) {
        let led = pet == .robot
        let cat = pet == .cat
        let coder = pet == .coder
        let jelly = pet == .slime
        let glasses = coder || mood == .read
        let ink = led ? 0x7affd7 : (jelly ? 0x133743 : 0x402337)
        let surprised = mood == .fix
        let shut = mood == .sleep || mood == .rest || frame % 52 < 2 || frame % 113 == 64
        let smile = mood == .win
        let dy = coder || jelly ? 1 : 0
        let look = mood == .track ? min(2, max(-2, gaze)) : (mood == .think ? -1 : 0)
        let cy = 23 + dy
        let tilt = mood == .think ? -1 : 0
        let light = led ? 0xbcb3ff : 0x2a1c37
        let space = glasses ? 7 : (led ? 8 : 9)
        if glasses {
            p.rect(17, cy - 2, 30, 2, light)
            for x in [19, 33] {
                p.contour(x, cy - 5, 12, 10, light, [3, 1], [3, 1])
                p.contour(x + 1, cy - 4, 10, 8, led ? 0x2c2957 : (jelly ? 0xb2f6e9 : 0xffd9c6), [2, 1], [2, 1])
                p.rect(x + 2, cy - 4, 7, 1, led ? 0x43446e : 0xd3b3ca)
                p.rect(x + 1, cy - 3, 2, 2, 0xffffff)
                p.dot(x + 3, cy - 4, 0xffffff)
                p.rect(x + 9, cy + 1, 1, 2, 0xfff9ed)
            }
        }
        for left in [true, false] {
            let center = left ? 31 - space : 32 + space
            let x = center + (glasses ? min(1, max(-1, look)) : look)
            let y = cy + tilt
            let cheek = led ? (left ? 17 : 43) : (left ? 16 : 42)
            if led {
                p.rect(cheek, 26, 4, 2, 0xfa81a8)
                p.rect(cheek, 26, 2, 1, 0xffbed0)
            } else {
                let blushY = glasses ? cy + 4 : cy + 3
                let tint = jelly ? 0xff8faa : 0xff9890
                let bx = coder ? (left ? 20 : 38) : cheek
                p.contour(bx, blushY, 6, 3, tint, [1])
                p.rect(bx + 1, blushY + 1, 1, 1, 0xffd9ba)
                p.dot(bx + 3, blushY + 1, 0xffd9ba)
            }
            if smile || (delighted && (left || led)) {
                p.rect(x - 1, y - 2, 3, 2, ink)
                p.rect(x - 3, y, 2, 2, ink)
                p.rect(x + 2, y, 2, 2, ink)
            } else if surprised {
                let sign = left ? 1 : -1
                p.line(x - sign * 2, y - 2, x + sign * 1, y, ink, 2)
                p.line(x + sign * 1, y, x - sign * 2, y + 2, ink, 2)
            } else if shut {
                p.rect(x - 2, y + 1, 5, 1, ink)
                p.rect(x - 3, y, 1, 1, ink)
                p.rect(x + 3, y, 1, 1, ink)
            } else if led {
                p.contour(x - 3, y - 4, 7, 9, 0x1e545f, [2, 1])
                p.contour(x - 2, y - 4, 5, 8, 0x32dfb6, [1])
                p.contour(x - 2, y - 4, 5, 6, 0x77ffde, [1])
                p.rect(x - 1, y - 3, 2, 2, 0xf1fff7)
                p.rect(x - 1, y + 3, 3, 1, 0x6bffd8)
            } else if glasses {
                p.contour(x - 1, y - 2, 4, 5, ink, [1])
                p.dot(x, y - 1, 0xfffefa)
                p.rect(x, y + 1, 2, 1, 0x815373)
            } else {
                p.contour(x - 2, y - 3, 5, 7, ink, [1])
                p.rect(x - 1, y + 1, 3, 2, jelly ? 0x347380 : 0x935040)
                p.rect(x - 1, y - 2, 2, 2, 0xfffdf2)
                p.dot(x + 1, y + 1, 0xffffd9)
                if cat { p.rect(x + (left ? -3 : 1), y - 2, 3, 1, ink) }
            }
        }
        let my = cy + (coder ? (smile ? 4 : 6) : (glasses ? 5 : 3))
        if mood == .sleep || surprised {
            p.contour(30, my, 4, 4, ink, [1])
            if !led { p.rect(31, my + 2, 2, 1, 0xff9294) }
        } else if cat {
            p.rect(30, my - 2, 4, 1, 0xc34f56)
            p.rect(31, my - 1, 2, 1, 0xdc6760)
            p.rect(31, my, 2, 1, ink)
            p.rect(29, my + 1, 2, 1, ink)
            p.rect(33, my + 1, 2, 1, ink)
            p.dot(28, my, ink)
            p.dot(35, my, ink)
            if smile || delighted || mood == .work {
                p.rect(30, my + 2, 4, 1, 0x853848)
                p.rect(31, my + 3, 2, 1, 0xff7186)
            }
        } else if jelly || smile {
            p.contour(28, my - 1, 8, 6, ink, [0], [3, 1, 1])
            p.rect(29, my, 6, 2, 0x9e4367)
            p.rect(30, my + 1, 4, 2, 0xff718b)
            p.rect(30, my + 1, 3, 1, 0xffb0a6)
        } else if coder {
            p.rect(30, my, 4, 1, 0x772f46)
            p.dot(34, my - 1, 0x772f46)
            p.rect(31, my + 1, 2, 1, 0xf29287)
        } else if mood == .think {
            p.rect(30, my + 1, 3, 1, ink)
        } else {
            p.rect(30, my + 1, 4, 1, ink)
            p.rect(29, my - 1, 1, 2, ink)
            p.rect(34, my - 1, 1, 2, ink)
        }
    }

    private func accessory(_ p: Pixels) {
        switch gear {
        case .plain: break
        case .bud: Bits.sprout.draw(p, 22, pet == .coder ? 0 : 1)
        case .crown: Bits.crown.draw(p, 24, pet == .coder ? 0 : 1)
        case .headset:
            let edge = 0x231936
            let top = pet == .coder ? 2 : 5
            for i in 0...1 {
                let x = i == 0 ? 9 : 49
                p.rect(x, top + 8, 6, 11, edge)
                p.rect(x + 1, top + 7, 4, 10, 0x9864dc)
                p.rect(x + 2, top + 8, 2, 8, 0xd7b2ff)
                let side = i == 0 ? 6 : 48
                p.contour(side, 17, 10, 15, edge, [3, 1, 1])
                p.contour(side + 1, 18, 8, 13, 0x7444ac, [2, 1])
                p.contour(side + 1, 18, 8, 10, 0xc08eff, [3, 1])
                p.rect(side + 2, 20, 5, 1, 0xecd6ff)
                p.contour(side + 2, 21, 6, 7, 0x403362, [2, 1])
                p.shine(side + 5, 24, 2, mintInk)
            }
            let arc = [12, 8, 5, 4, 3, 2, 1, 1, 0]
            for (i, n) in arc.enumerated() {
                let x = 10 + n
                let len = i < 4 ? 64 - 2 * x : 5
                p.rect(x, top + i, len, 1, edge)
                p.rect(64 - x - len, top + i, len, 1, edge)
                if i > 0 && i < 4 { p.rect(x + 1, top + i, len - 2, 1, i == 2 ? 0xe6d5ff : 0xb58af0) }
                if i >= 4 {
                    p.rect(x + 1, top + i, 3, 1, 0xad80fe)
                    p.rect(60 - x, top + i, 3, 1, 0xad80fe)
                }
            }
        }
    }
}
