import AppKit
import SwiftUI

struct FooterPreview: View {
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            example("两栏常驻", status: .always, xp: .always)
            example("仅状态栏", status: .always, xp: .hidden)
            example("仅经验条", status: .hidden, xp: .always)
            example("两栏隐藏", status: .hidden, xp: .hidden)
        }.padding(16).background(Color.night)
    }
    private func example(_ title: String, status: BarDisplay, xp: BarDisplay) -> some View {
        var o = Options()
        o.statusMode = status
        o.xpMode = xp
        let layout = DesktopLayout(o)
        return VStack(spacing: 12) {
            Text(title).textStyle(14, .paper, .bold)
            pixel(Pose(mood: .track, gaze: 1, time: 1).image()).frame(width: 192, height: 168)
            if layout.footerHeight > 0 {
                PetFooter(layout: layout, hovered: false, growth: Growth(215), status: "追踪中", tokens: 215)
            }
        }.padding(.vertical, 16).frame(width: 224, height: 292, alignment: .top).surface(16, .tile)
    }
}

struct LayoutPreview: View {
    var body: some View {
        HStack(spacing: 16) {
            ForEach(BubbleLayout.allCases) { mode in
                VStack(spacing: 10) {
                    Text(mode.rawValue).textStyle(15, .paper, .bold)
                    Text(mode == .split ? "按键在头顶，收益在键盘下方" : "收益在上排，按键在下排").textStyle()
                    let info = PetFeedback.sample(at: 2)
                    PetStage(
                        pose: Pose(pet: .cat, mood: .work, hits: info.hits, time: 2),
                        feedback: info, layout: StageLayout(scale: 3, mode: mode))
                }.padding(16).frame(width: 258).surface(16)
            }
        }.padding(16).background(Color.night).environment(\.locale, Locale(identifier: "zh_CN"))
    }
}

extension Check {
    static func bubbles() throws {
        for size in SizeChoice.allCases {
            for mode in BubbleLayout.allCases {
                for enabled in [true, false] {
                    var opt = Options()
                    opt.size = size.rawValue
                    opt.bubbles = mode
                    opt.floats = enabled
                    let layout = StageLayout.desktop(opt)
                    let rects = [layout.keys, layout.sprite, layout.rewards].filter { $0.height > 0 }
                    let bounds = CGRect(origin: .zero, size: layout.size)
                    that(rects.allSatisfy(bounds.contains), "桌面气泡在面板内")
                    for (i, r) in rects.enumerated() {
                        for q in rects.dropFirst(i + 1) {
                            that(r.intersection(q).isEmpty, "键位、角色与收益各占独立空间")
                        }
                    }
                    that(layout.keys.width >= 40 * 4 + 12, "容纳四个最长键名")
                    that(layout.rewards.height == (enabled ? 28 : 0), "收益行开关")
                }
            }
        }
        for mode in BubbleLayout.allCases {
            let layout = StageLayout.scene(mode)
            that(layout.size.height <= 220 && layout.sprite.maxY == 192, "场景与栈桥对齐")
            that(layout.keys.intersection(layout.rewards).isEmpty, "主面板气泡独立")
            let compact = StageLayout.scene(mode, compact: true)
            that(compact.size.height <= 192 && compact.sprite.maxY == 164, "自定义横排上方的场景仍与栈桥对齐")
            that(compact.keys.intersection(compact.rewards).isEmpty, "工坊紧凑场景中按键和收益分离")
            for age in stride(from: 0.0, to: 0.86, by: 0.01) {
                let sample = PetFeedback(hits: [], tokens: 9, combo: 99999, age: age)
                let r = layout.rewards
                let h = CGRect(x: r.minX, y: r.midY - 10.5 + sample.rise, width: r.width, height: 21)
                that(r.contains(h), "所有上浮帧均在收益行")
            }
        }
        let model = Model(ledger: try Ledger(path: ":memory:"), defaults: nil)
        model.collecting = true
        model.opt.physical = true
        let now = Date().timeIntervalSince1970
        for i in 0..<4 {
            let t = now + Double(i) * 0.25
            model.accept(.key(.character), at: t, press: .get(0))
            model.accept(.key(.boundary), at: t + 0.02, press: .get(49))
        }
        for code in [56, 40, 76, 12] { model.hands.press(.get(code), now + 0.8) }
        let live = PetFeedback.current(model, at: now + 0.82)
        that(live.shownKeys.count == 4 && live.tokens == 4 && live.combo == 4, "同时显示四键、合并收益和连击")
        model.opt.floats = false
        let noScore = PetFeedback.current(model, at: now + 0.82)
        that(!noScore.hasScore && noScore.shownKeys.count == 4, "只显示按键")
        model.opt.physical = false
        model.opt.floats = true
        let noKeys = PetFeedback.current(model, at: now + 0.82)
        that(noKeys.shownKeys.isEmpty && noKeys.hasScore, "只显示收益")
        model.secureMode(true)
        let blocked = PetFeedback.current(model, at: now + 0.82)
        that(blocked.shownKeys.isEmpty && !blocked.hasScore, "安全输入隐藏所有气泡")
        model.secureMode(false)
        let pending = model.ledger.all
        _ = PetFeedback.sample(at: now + 1)
        that(model.ledger.all == pending && model.hands.presses.isEmpty, "工坊预览不更改实际数据")
        let legacy = try JSONEncoder().encode(Options())
        let readBack = try JSONDecoder().decode(Options.self, from: legacy)
        that(readBack.bubbles == nil && readBack.goal == 2000, "旧版设置缺少布局字段时仍可读取")
    }
}
