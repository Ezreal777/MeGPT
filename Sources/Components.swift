import AppKit
import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255)
    }
    static let night = Color(hex: 0x12121f), panel = Color(hex: 0x1e1e32), tile = Color(hex: 0x292941)
    static let paper = Color(hex: 0xf4f1ff), sub = Color(hex: 0xaaa8c6), iris = Color(hex: lilacInk)
    static let sea = Color(hex: mintInk), rose = Color(hex: pinkInk), sun = Color(hex: goldInk)
    static let strokeLine = Color.white.opacity(0.077)
}
extension View {
    func surface(_ radius: CGFloat = 16, _ color: Color = .panel) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(color))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.strokeLine, lineWidth: 1)
            )
    }
    func mono(_ size: CGFloat, _ weight: Font.Weight = .bold) -> some View {
        font(.system(size: size, weight: weight, design: .monospaced))
    }
    func textStyle(_ size: CGFloat = 12, _ color: Color = .sub, _ weight: Font.Weight = .medium) -> some View {
        font(.system(size: size, weight: weight)).foregroundStyle(color)
    }
}
func num(_ n: Int) -> String { n.formatted(.number.locale(Locale(identifier: "en_US"))) }
func duration(_ t: Double) -> String {
    let n = max(Int(t), 0)
    return String(format: "%02d:%02d:%02d", n / 3600, n / 60 % 60, n % 60)
}
func shortDate(_ date: Date) -> String {
    let c = Calendar.current
    return "\(c.component(.month,from:date))/\(c.component(.day,from:date))"
}
func pixel(_ cg: CGImage) -> some View {
    Canvas(opaque: false, rendersAsynchronously: false) { context, size in
        context.withCGContext { c in
            c.interpolationQuality = .none
            c.setShouldAntialias(false)
            c.translateBy(x: 0, y: size.height)
            c.scaleBy(x: 1, y: -1)
            c.draw(cg, in: CGRect(origin: .zero, size: size))
        }
    }
}
struct PixelSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            Button {
                configuration.isOn.toggle()
            } label: {
                Capsule().fill(configuration.isOn ? Color.iris : Color(hex: 0x464661))
                    .frame(width: 36, height: 21)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(Color.paper).frame(width: 15, height: 15).padding(3)
                    }
                    .animation(.easeOut(duration: 0.12), value: configuration.isOn)
            }.buttonStyle(.plain).accessibilityValue(configuration.isOn ? "打开" : "关闭")
        }
    }
}

struct PressStyle: ButtonStyle {
    var active = false
    var tint = Color.iris
    var solid = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(solid ? Color.night : (active ? tint : Color.sub))
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous).fill(
                    solid ? tint : tint.opacity(active ? 0.15 : 0))
            )
            .opacity(configuration.isPressed ? 0.64 : 1).contentShape(Rectangle())
    }
}
struct Chip: View {
    var title: String, symbol: String
    var tint: Color
    var fill: Bool
    let action: () -> Void
    init(
        _ title: String, _ symbol: String = "", _ tint: Color = .iris, fill: Bool = false, action: @escaping () -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.fill = fill
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if !symbol.isEmpty { Image(systemName: symbol).font(.system(size: 11, weight: .bold)) }
                Text(title).font(.system(size: 13, weight: .semibold))
            }.padding(.horizontal, 13).frame(height: 33)
        }.buttonStyle(PressStyle(active: true, tint: tint, solid: fill))
    }
}
struct Heading: View {
    var text: String, symbol: String
    var tint: Color = .iris
    init(_ text: String, _ symbol: String, _ tint: Color = .iris) {
        self.text = text
        self.symbol = symbol
        self.tint = tint
    }
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint).font(.system(size: 15, weight: .bold))
            Text(text).font(.system(size: 16, weight: .bold))
        }
    }
}
struct Meter: View {
    var fraction: Double
    var color: Color = .sea
    var count = 32
    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 3
            let w = (geo.size.width - CGFloat(count - 1) * gap) / CGFloat(count)
            HStack(spacing: gap) {
                ForEach(0..<count, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.2).fill(Color.white.opacity(0.12))
                        .overlay(alignment: .leading) {
                            let part = max(0, min(1, Double(count) * fraction - Double(i)))
                            RoundedRectangle(cornerRadius: 1.2).fill(color).frame(width: max(0, w * part))
                        }
                }
            }
        }.frame(height: 8)
    }
}
struct SceneCard: View {
    @ObservedObject var model: Model
    var forced: Mood? = nil
    var workshop = false
    var sample = false
    private var compact: Bool { workshop && !model.library.pets.isEmpty }
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            ZStack(alignment: .topLeading) {
                pixel(Landscape.night).frame(width: w, height: h)
                let stage = StageLayout.scene(model.opt.bubbles ?? .split, compact: compact)
                LivePet(model: model, forced: forced, sample: sample, layout: stage).position(
                    x: round(w * 0.774), y: stage.size.height / 2 + 5)
                HStack(spacing: 6) {
                    Circle().fill(model.live || forced != nil || sample ? Color.sea : Color.sun).frame(
                        width: 6, height: 6)
                    Text(sample ? "气泡预览" : (forced?.rawValue ?? model.status)).textStyle(11, .paper, .bold)
                }.padding(.horizontal, 11).frame(height: 23).background(Color.night.opacity(0.86), in: Capsule())
                    .position(x: w - 57, y: 22)
                if workshop {
                    workshopInfo.padding(.leading, 26).frame(height: h).offset(y: compact ? -17 : -13)
                } else {
                    heroInfo.padding(.leading, 26).frame(height: h)
                }
            }
        }.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).surface(18)
    }
    private var heroInfo: some View {
        let d = model.ledger.current
        let ratio = Double(d.tokens) / Double(max(1, model.opt.goal))
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text("今日产出").textStyle(15, .paper, .bold)
                Text("H-TOKENS").mono(12).tracking(1.1).foregroundStyle(Color.iris)
            }
            Text(num(d.tokens)).mono(58, .heavy).foregroundStyle(Color.sea).minimumScaleFactor(0.65).lineLimit(1)
                .shadow(color: Color.sea.opacity(0.16), radius: 12).frame(height: 70)
            HStack(spacing: 9) {
                Image(systemName: "waveform.path.ecg").foregroundStyle(Color.sea)
                Text("实时").textStyle()
                Text("\(model.engine.tpm) TPM").mono(14)
                Rectangle().fill(Color.white.opacity(0.17)).frame(width: 1, height: 13).padding(.horizontal, 4)
                Image(systemName: "bolt.fill").foregroundStyle(Color.sun)
                Text("今日峰值").textStyle()
                Text("\(d.peak) TPM").mono(14)
            }
            HStack {
                Text("每日目标").textStyle(12, .sub)
                Text("\(num(d.tokens)) / \(num(model.opt.goal))").mono(12, .medium)
                Spacer()
                Text("\(Int(ratio*100))%").mono(13).foregroundStyle(Color.sea)
            }.padding(.top, 20).padding(.bottom, 8)
            Meter(fraction: ratio)
        }.frame(width: 320, alignment: .leading)
    }
    private var workshopInfo: some View {
        VStack(alignment: .leading, spacing: compact ? 7 : 11) {
            Text("桌宠工坊").textStyle(14, .iris, .bold)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(model.petName).textStyle(34, .paper, .heavy)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("Lv.\(model.growth.level)").mono(16).foregroundStyle(Color.sun).fixedSize()
                Spacer(minLength: 0)
            }.frame(width: 390)
            Text((model.skin == nil ? model.pet.bio : "自定义桌宠") + "  ·  " + model.gear.rawValue).textStyle(13, .sub)
            if sample {
                Text("气泡预览 · " + (model.opt.bubbles ?? .split).rawValue).textStyle(13, .sea, .bold)
            } else if let forced {
                Text("动作预览 · " + forced.rawValue).textStyle(13, .sea, .bold)
            } else {
                Text("当前状态 · " + model.status).textStyle(13, .sea, .bold)
            }
        }
    }
}
