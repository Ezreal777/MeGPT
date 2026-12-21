import SwiftUI

enum BubbleLayout: String, CaseIterable, Codable, Identifiable {
    case split = "上下分区"
    case stacked = "头顶双行"
    var id: Self { self }
}

// Each region has a fixed rectangle, including the entire rise of the score.
// Key presses, combo length and fade-out never change the position of the sprite.
struct StageLayout {
    let keys, sprite, rewards: CGRect
    let size: CGSize
    init(scale: CGFloat, mode: BubbleLayout, showRewards: Bool = true) {
        let w = max(182, 64 * scale)
        let h = 56 * scale
        let score: CGFloat = showRewards ? 28 : 0
        let start: CGFloat = mode == .stacked ? score : 0
        keys = CGRect(x: 0, y: start, width: w, height: 24)
        sprite = CGRect(x: (w - 64 * scale) / 2, y: keys.maxY, width: 64 * scale, height: h)
        rewards = CGRect(x: 0, y: mode == .stacked ? 0 : sprite.maxY, width: w, height: score)
        size = CGSize(width: w, height: 24 + h + score)
    }
    static func desktop(_ o: Options) -> StageLayout {
        StageLayout(
            scale: CGFloat((SizeChoice(rawValue: o.size) ?? .medium).scale), mode: o.bubbles ?? .split,
            showRewards: o.floats)
    }
    static func scene(_ mode: BubbleLayout, compact: Bool = false) -> StageLayout {
        // Keep the keyboard on the pier in both bubble layouts.
        StageLayout(scale: (mode == .split ? 3 : 2.5) - (compact ? 0.5 : 0), mode: mode)
    }
}

struct DesktopLayout {
    static let statusHeight: CGFloat = 26
    static let xpHeight: CGFloat = 16
    static let gap: CGFloat = 4
    let stage: StageLayout
    let statusMode, xpMode: BarDisplay
    init(_ options: Options) {
        stage = .desktop(options)
        xpMode = options.xpMode
        statusMode = options.statusMode
    }
    // Reserve hover rows so the panel does not move when the pointer enters.
    private var footerSpace: CGFloat {
        (statusMode == .hidden ? 0 : Self.statusHeight + Self.gap)
            + (xpMode == .hidden ? 0 : Self.xpHeight + Self.gap)
    }
    // Keep the previous bottom-left coordinate as the on-disk anchor. Shrink
    // upwards from the bottom so the keyboard stays under the same screen point.
    var anchorShift: CGFloat { Self.statusHeight + Self.xpHeight + 2 * Self.gap - footerSpace }
    var footerHeight: CGFloat { max(0, footerSpace - Self.gap) }
    var footerWidth: CGFloat { min(stage.size.width, 252) }
    var panelSize: CGSize {
        CGSize(width: stage.size.width + 12, height: stage.size.height + footerSpace + 2)
    }
}

struct PetFeedback {
    let hits: [Held]
    let tokens: Int
    let combo: Int
    let age: Double
    var shownKeys: [Held] { Array(hits.suffix(4)) }
    var hasScore: Bool { tokens > 0 || combo >= 3 }
    var rise: CGFloat {
        tokens > 0 ? 2 - 4 * min(1, max(0, age) / 0.65) : 0
    }
    // An explicit, visual-only fit check in the workshop. Never enters the counter.
    static func sample(at t: Double) -> Self {
        let example = [56, 0, 40, 49].map { Held(key: .get($0), down: t - 0.12) }
        return Self(hits: example, tokens: 1, combo: 12, age: 0.31)
    }
    static func current(_ m: Model, at t: Double) -> Self {
        let hits = m.live && m.opt.physical ? m.hands.presses.filter { $0.visible(t) } : []
        let visible = m.live && m.opt.floats
        let age = m.engine.popupAge(t)
        return Self(
            hits: hits, tokens: visible && age >= 0 && age < 0.85 ? m.engine.popup : 0,
            combo: visible ? m.engine.combo : 0, age: age)
    }
    static let empty = Self(hits: [], tokens: 0, combo: 0, age: 0)
}

private struct KeyRow: View {
    let hits: [Held]
    var body: some View {
        HStack(spacing: 4) {
            ForEach(hits, id: \.key.code) { hit in
                let tone = hit.key.left ? Color.sea : Color.sun
                Text(hit.key.label).mono(12, .heavy).foregroundStyle(Color.night)
                    .lineLimit(1).minimumScaleFactor(0.72)
                    .padding(.horizontal, 5).frame(minWidth: 23, maxWidth: 40, minHeight: 18, maxHeight: 18)
                    .fixedSize(horizontal: true, vertical: false)
                    .background(tone, in: RoundedRectangle(cornerRadius: 5))
                    .padding(.bottom, 2)
                    .background(
                        hit.key.left ? Color(hex: 0x319581) : Color(hex: 0xb5683c),
                        in: RoundedRectangle(cornerRadius: 5)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.night.opacity(0.6), lineWidth: 0.8))
            }
        }
    }
}

private struct RewardLine: View {
    let feedback: PetFeedback
    var body: some View {
        HStack(spacing: 6) {
            if feedback.tokens > 0 {
                Image(systemName: "sparkle").font(.system(size: 11, weight: .heavy)).foregroundStyle(Color.sea)
                Text("+\(feedback.tokens) TOKEN").foregroundStyle(Color.sea)
            }
            if feedback.combo >= 3 {
                if feedback.tokens > 0 { Rectangle().fill(Color.sub.opacity(0.5)).frame(width: 1, height: 10) }
                Text("COMBO ×\(feedback.combo)").foregroundStyle(Color.sun)
            }
        }
        .mono(11, .heavy).lineLimit(1).minimumScaleFactor(0.55)
        .padding(.horizontal, 9).frame(height: 21)
        .background(Color(hex: 0x18152d).opacity(0.96), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.iris.opacity(0.5), lineWidth: 0.8))
        .offset(y: feedback.rise)
    }
}

struct PetStage: View {
    let pose: Pose
    let feedback: PetFeedback
    let layout: StageLayout

    var body: some View {
        ZStack(alignment: .topLeading) {
            pixel(pose.image())
                .frame(width: layout.sprite.width, height: layout.sprite.height)
                .position(x: layout.sprite.midX, y: layout.sprite.midY)
            if !feedback.hits.isEmpty {
                KeyRow(hits: feedback.shownKeys)
                    .frame(width: layout.keys.width, height: layout.keys.height)
                    .clipped().position(x: layout.keys.midX, y: layout.keys.midY)
            }
            if feedback.hasScore && layout.rewards.height > 0 {
                RewardLine(feedback: feedback)
                    .frame(width: layout.rewards.width, height: layout.rewards.height)
                    .clipped().position(x: layout.rewards.midX, y: layout.rewards.midY)
            }
        }.frame(width: layout.size.width, height: layout.size.height)
    }
}

struct LivePet: View {
    @ObservedObject var model: Model
    var forced: Mood? = nil
    var sample = false
    let layout: StageLayout

    var body: some View {
        let interval = model.live || forced != nil || sample ? 1 / 24.0 : 1 / Double(max(4, model.skin?.fps ?? 4))
        TimelineView(.periodic(from: .now, by: interval)) { context in
            let t = context.date.timeIntervalSince1970
            let info = feedback(t)
            let pose = Pose(
                pet: model.pet, gear: model.gear, mood: sample ? .work : (forced ?? model.mood), hits: info.hits,
                physical: sample || (forced == nil && model.opt.physical),
                gaze: forced != nil ? Int(sin(t * 3) * 2) : model.gaze, time: t,
                delighted: info.tokens > 0 && info.age < 0.26 && (forced ?? model.mood) == .work,
                skin: model.skin)
            PetStage(pose: pose, feedback: info, layout: layout)
        }.frame(width: layout.size.width, height: layout.size.height)
    }

    func feedback(_ t: Double) -> PetFeedback {
        if sample { return .sample(at: t) }
        guard forced == nil else { return .empty }
        if model.demo && model.collecting {
            let info = PetFeedback.sample(at: t)
            return PetFeedback(
                hits: model.opt.physical ? info.hits : [], tokens: model.opt.floats ? info.tokens : 0,
                combo: model.opt.floats ? info.combo : 0, age: info.age)
        }
        return .current(model, at: t)
    }
}
