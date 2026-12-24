import Foundation

enum Pet: String, CaseIterable, Identifiable {
    case robot = "小M"
    case cat = "橘子"
    case coder = "阿栈"
    case slime = "啵啵"
    var id: Self { self }
    var bio: String {
        switch self {
        case .robot: return "像素机器人"
        case .cat: return "奶油橘猫"
        case .coder: return "深夜程序员"
        case .slime: return "果冻史莱姆"
        }
    }
}
enum Accessory: String, CaseIterable, Identifiable {
    case plain = "原装"
    case bud = "小芽"
    case headset = "耳机"
    case crown = "皇冠"
    var id: Self { self }
    var level: Int { [1, 2, 5, 10][Self.allCases.firstIndex(of: self)!] }
}
enum Mood: String, CaseIterable, Identifiable {
    case idle = "待机"
    case paused = "已暂停"
    case sleep = "休眠中"
    case think = "思考中"
    case read = "阅读中"
    case work = "生成中"
    case fast = "高速输出"
    case burn = "满载输出"
    case fix = "纠错中"
    case track = "追踪中"
    case win = "达成目标"
    case rest = "需要冷却"
    var id: Self { self }
    var typing: Bool { [.work, .fast, .burn, .fix].contains(self) }
}
struct Growth {
    static let anchors = [
        (1, 0, "未训练模型"), (5, 1000, "初级语言模型"), (10, 10000, "预训练完成"), (20, 50000, "指令微调模型"), (30, 100000, "高级推理模型"),
        (50, 500000, "通用人工智能"), (99, 1_000_000, "硅基生命"),
    ]
    static func required(_ level: Int) -> Int {
        if level <= 1 { return 0 }
        for (a, b) in zip(anchors, anchors.dropFirst()) where level <= b.0 {
            return a.1 + Int(ceil(Double(level - a.0) * Double(b.1 - a.1) / Double(b.0 - a.0)))
        }
        return anchors.last!.1
    }
    let xp: Int, level: Int, title: String
    var floor: Int { Self.required(level) }
    var next: Int { Self.required(level + 1) }
    var progress: Double { level == 99 ? 1 : Double(xp - floor) / Double(next - floor) }
    init(_ xp: Int) {
        let n = (1...99).last(where: { Self.required($0) <= xp }) ?? 1
        self.xp = xp
        level = n
        title = Self.anchors.last(where: { $0.0 <= n })!.2
    }
}
struct Totals: Equatable {
    var tokens = 0, keys = 0, clicks = 0, deletes = 0
    var distance = 0.0, active = 0.0
    var peak = 0, combo = 0
    mutating func add(_ b: Totals) {
        tokens += b.tokens
        keys += b.keys
        clicks += b.clicks
        deletes += b.deletes
        distance += b.distance
        active += b.active
        peak = max(peak, b.peak)
        combo = max(combo, b.combo)
    }
    func value(rate: Double) -> Double { Double(tokens) * rate / 1_000_000 }
}
struct Badge: Identifiable {
    let id: Int, name: String, detail: String, count: Int, target: Int, unit: String
    var unlocked: Bool { count >= target }
    var progress: Double { min(1, Double(count) / Double(target)) }
    static func list(_ sum: Totals, days: Int, bestDay: Int, level: Int) -> [Badge] {
        let info = [
            ("首次推理", "获得第一个 H-Token", sum.tokens, 1, ""),
            ("手速超频", "输出速度达到 60 TPM", sum.peak, 60, " TPM"),
            ("连击大师", "连续结算 20 次", sum.combo, 20, " 连击"),
            ("磨亮键帽", "累计击键 10,000 次", sum.keys, 10_000, " 次"),
            ("神枪手", "累计点击 1,000 次", sum.clicks, 1000, " 次"),
            ("全力以赴", "单日产出 2,000 H-Token", bestDay, 2000, ""),
            ("常驻进程", "累计有 7 天产出", days, 7, " 天"),
            ("进化之路", "累计产出 100,000 H-Token", sum.tokens, 100_000, ""),
            ("硅基生命", "模型等级达到 Lv.99", level, 99, " 级"),
        ]
        return info.enumerated().map { i, b in
            Badge(id: i, name: b.0, detail: b.1, count: b.2, target: b.3, unit: b.4)
        }
    }
}

enum Stroke { case character, boundary, delete, other }
enum MouseButton: String {
    case left = "左键"
    case right = "右键"
    case other = "其他键"
}
enum Activity {
    case key(Stroke)
    case click
    case mouse(MouseButton)
    case move(Double)
    case scroll
}
struct Engine {
    // Only the count of unsettled key presses and a rolling window of settlement times.
    private(set) var pending = 0, combo = 0
    private var settlements = [Double]()
    private var lastKey: Double?, lastSettlement: Double?, lastDelete: Double?
    private var streak = 0
    private(set) var lastActivity: Double?, started: Double?, cursor: Double?
    private var effect: Mood = .idle, until = 0.0, wonUntil = 0.0
    private(set) var popup = 0
    private var popupAt = 0.0
    var tpm: Int { settlements.count }
    mutating func clearPending() {
        pending = 0
        lastKey = nil
        streak = 0
        lastDelete = nil
    }
    mutating func suspend() {
        clearPending()
        lastActivity = nil
        cursor = nil
        started = nil
        combo = 0
        lastSettlement = nil
        popup = 0
        until = 0
        wonUntil = 0
    }
    mutating func goal(at t: Double) { wonUntil = t + 3 }
    func popupAge(_ t: Double) -> Double { t - popupAt }
    func mood(at t: Double) -> Mood {
        guard let last = lastActivity else { return .idle }
        if t < wonUntil { return .win }
        if t - last >= 90 { return .sleep }
        if let start = started, t - start >= 3600, t - last < 30 { return .rest }
        if t < until { return effect }
        return t - last < 10 ? .think : .idle
    }
    // Return a disjoint time interval, capped at 30 seconds from the last input.
    mutating func advance(_ t: Double) -> Range<Double>? {
        if let last = lastActivity, t < last {
            self = Engine()
            return nil
        }
        if let key = lastKey, t - key >= 90 { clearPending() }
        if let stamp = lastSettlement, t - stamp >= 2 { combo = 0 }
        if t - popupAt >= 0.85 { popup = 0 }
        if let first = settlements.first, t - first >= 60 {
            settlements.removeFirst(settlements.prefix { t - $0 >= 60 }.count)
        }
        if let last = settlements.last, last > t { settlements.removeAll() }
        guard let last = lastActivity, let from = cursor else { return nil }
        let end = min(last + 30, t)
        cursor = end
        if t - last > 30 { started = nil }
        return end > from ? from..<end : nil
    }
    // Call advance before each event. No key codes or text enter the counter.
    mutating func record(_ event: Activity, at t: Double) -> Totals {
        if started == nil { started = t }
        cursor = t
        lastActivity = t
        var d = Totals()
        switch event {
        case .move(let points):
            d.distance = points
            if until <= t || effect == .track {
                effect = .track
                until = t + 0.75
            }
        case .scroll:
            effect = .read
            until = t + 2.8
        case .click, .mouse(_):
            d.clicks = 1
            clearPending()
            effect = .track
            until = t + 0.7
        case .key(let kind):
            d.keys = 1
            if kind != .delete { streak = 0 }
            switch kind {
            case .character:
                pending += 1
                lastKey = t
            case .delete:
                pending = max(pending - 1, 0)
                d.deletes = 1
                lastKey = t
                streak = t - (lastDelete ?? -10) < 0.5 ? streak + 1 : 1
                lastDelete = t
            case .boundary:
                if pending > 0 {
                    pending = 0
                    d.tokens = 1
                    settlements.append(t)
                    d.peak = tpm
                    combo = t - (lastSettlement ?? -10) < 2 ? combo + 1 : 1
                    lastSettlement = t
                    d.combo = combo
                    popup = t - popupAt < 0.50 ? popup + 1 : 1
                    popupAt = t
                }
            case .other: break
            }
            if streak >= 4 {
                effect = .fix
                until = t + 1.6
            } else if effect != .fix || until <= t {
                effect = tpm >= 100 ? .burn : (tpm >= 60 ? .fast : .work)
                until = t + 1.35
            }
        }
        return d
    }
}

struct PhysicalKey: Equatable {
    let code: Int, label: String, x: Int, y: Int, width: Int, left: Bool, kind: Stroke
    static let mouseLeft = PhysicalKey(code: -1, label: "左键", x: 54, y: 44, width: 3, left: false, kind: .other)
    static let mouseRight = PhysicalKey(code: -2, label: "右键", x: 59, y: 44, width: 3, left: false, kind: .other)
    static let mouseOther = PhysicalKey(code: -3, label: "其他键", x: 57, y: 44, width: 2, left: false, kind: .other)
    // Kept as an alias for preview and third-party callers using the old single mouse key.
    static let mouse = mouseLeft
    var mouseButton: MouseButton? {
        switch code {
        case Self.mouseLeft.code: return .left
        case Self.mouseRight.code: return .right
        case Self.mouseOther.code: return .other
        default: return nil
        }
    }
    var isMouse: Bool { mouseButton != nil }
    static let functionCodes = [53, 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111]
    static let numberPad = [[71, 81, 75, 67], [89, 91, 92, 78], [86, 87, 88, 69], [83, 84, 85, 76], [82, 95, 65]]
    static let layout: [Int: PhysicalKey] = {
        var keys = [Int: PhysicalKey]()
        func row(_ y: Int, _ x: Int, _ codes: [Int], _ labels: String, _ widths: [Int], _ split: Int) {
            let names = labels.components(separatedBy: " ")
            var pos = x
            for (i, c) in codes.enumerated() {
                let w = widths.indices.contains(i) ? widths[i] : 3
                let kind: Stroke
                switch c {
                case 36, 49, 76: kind = .boundary
                case 51: kind = .delete
                case 48, 53...63, 123...126: kind = .other
                default: kind = .character
                }
                keys[c] = PhysicalKey(code: c, label: names[i], x: pos, y: y, width: w, left: i < split, kind: kind)
                pos += w
            }
        }
        row(
            39, 5, [50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24, 51], "` 1 2 3 4 5 6 7 8 9 0 - = ⌫",
            Array(repeating: 3, count: 13) + [6], 6)
        row(42, 5, [48, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42], "⇥ Q W E R T Y U I O P [ ] \\", [5], 6)
        row(
            45, 5, [57, 0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39, 36], "⇪ A S D F G H J K L ; ' ↵",
            [6, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 6], 6)
        row(
            48, 5, [56, 6, 7, 8, 9, 11, 45, 46, 43, 47, 44, 60], "⇧ Z X C V B N M , . / ⇧",
            [7, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 8], 6)
        row(
            51, 5, [63, 59, 58, 55, 49, 54, 61, 123, 126, 125, 124], "fn ⌃ ⌥ ⌘ 空格 ⌘ ⌥ ← ↑ ↓ →",
            [3, 3, 3, 4, 14, 3, 3, 3, 3, 3, 3], 4)
        return keys
    }()
    static func get(_ code: Int) -> PhysicalKey {
        if let key = layout[code] { return key }
        if let i = functionCodes.firstIndex(of: code) {
            return PhysicalKey(
                code: code, label: i == 0 ? "Esc" : "F\(i)", x: 5 + i * 3 + (i / 5) * 2, y: 36, width: 3, left: i < 7,
                kind: .other)
        }
        let pad: [Int: String] = [
            65: ".", 67: "×", 69: "+", 71: "清除", 75: "/", 76: "↵", 78: "-", 81: "=", 82: "0", 83: "1", 84: "2",
            85: "3", 86: "4", 87: "5", 88: "6", 89: "7", 91: "8", 92: "9", 95: ",",
        ]
        if let name = pad[code] {
            for (row, keys) in numberPad.enumerated() {
                if let col = keys.firstIndex(of: code) {
                    return PhysicalKey(
                        code: code, label: name, x: 52 + col * 3, y: 39 + row * 3, width: 3, left: false,
                        kind: code == 76 ? .boundary : (code == 71 ? .other : .character))
                }
            }
        }
        let label =
            [
                62: "⌃", 117: "⌦", 10: "§", 93: "¥", 94: "_", 115: "↖", 119: "↘", 116: "⇞", 121: "⇟", 102: "英数",
                104: "假名",
            ][code] ?? "◇"
        let base = layout[
            [117: 51, 10: 50, 93: 42, 94: 44, 115: 123, 119: 124, 116: 126, 121: 125, 62: 61][code] ?? 60]!
        let kind: Stroke = [10, 93, 94].contains(code) ? .character : .other
        return PhysicalKey(
            code: code, label: label, x: base.x, y: base.y, width: base.width, left: base.left, kind: kind)
    }
}
struct Held: Equatable {
    let key: PhysicalKey, down: Double
    var up: Double?
    func visible(_ t: Double) -> Bool { t - down < 30 && t >= down && (up == nil || t - down < 0.16) }
}
struct Hands {
    private(set) var presses = [Held]()
    mutating func press(_ k: PhysicalKey, _ t: Double) {
        presses.removeAll { $0.key.code == k.code || !$0.visible(t) }
        presses.append(Held(key: k, down: t))
    }
    mutating func release(_ code: Int, _ t: Double) {
        if let i = presses.firstIndex(where: { $0.key.code == code }) { presses[i].up = t }
        expire(t)
    }
    mutating func expire(_ t: Double) { presses.removeAll { !$0.visible(t) } }
    var bubbles: [Held] { Array(presses.suffix(4)) }
}
