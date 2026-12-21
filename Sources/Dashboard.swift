import SwiftUI

struct Dashboard: View {
    @ObservedObject var model: Model
    var body: some View {
        VStack(spacing: 14) {
            SceneCard(model: model).frame(height: 230)
            let d = model.ledger.current
            HStack(spacing: 12) {
                stat("键盘敲击", "keyboard.fill", .iris, num(d.keys), "退格 \(num(d.deletes)) 次")
                stat("鼠标点击", "computermouse.fill", .rose, num(d.clicks), "移动 \(num(Int(d.distance))) 点")
                stat("活跃时长", "timer", .sea, duration(d.active), "最后一次活动后 30 秒内计为活跃")
                stat(
                    "算力估值", "yensign.circle.fill", .sun, String(format: "¥ %.2f", d.value(rate: model.opt.rate)),
                    "每百万 H-Token 估值 ¥\(model.opt.rate)")
            }.frame(height: 96)
            HStack(spacing: 14) {
                Trend(model: model)
                GrowthCard(model: model).frame(width: 326)
            }
        }
    }
    func stat(_ name: String, _ icon: String, _ color: Color, _ text: String, _ detail: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon).font(.system(size: 21, weight: .semibold)).foregroundStyle(color)
                .frame(width: 42, height: 42).background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 7) {
                Text(name).textStyle(13)
                Text(text).mono(22).lineLimit(1).minimumScaleFactor(0.55)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.padding(.horizontal, 17).frame(maxWidth: .infinity, maxHeight: .infinity).surface().help(detail)
    }
}
struct GrowthCard: View {
    @ObservedObject var model: Model
    var body: some View {
        let g = model.growth
        VStack(spacing: 12) {
            HStack {
                Heading("模型成长", "sparkles", .sun)
                Spacer()
                Button {
                    model.page = .badges
                } label: {
                    Image(systemName: "chevron.right").textStyle(12, .sub, .bold)
                }.buttonStyle(.plain)
            }
            HStack(spacing: 12) {
                pixel(Pose.portrait(model.pet, skin: model.skin)).frame(width: 60, height: 45)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Lv.\(g.level)").mono(23, .heavy).foregroundStyle(Color.sun)
                    Text(g.title).textStyle(13, .paper, .semibold)
                }
                Spacer()
            }
            VStack(spacing: 7) {
                HStack {
                    Text("经验值").textStyle()
                    Spacer()
                    Text(g.level == 99 ? "\(num(g.xp)) XP · 满级" : "\(num(g.xp)) / \(num(g.next)) XP").mono(12)
                        .foregroundStyle(Color.iris)
                }
                Meter(fraction: g.progress, color: .iris, count: 30)
            }
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                Image(systemName: "flame.fill").foregroundStyle(Color.rose)
                Text("最佳连击").textStyle()
                Text("×\(num(model.ledger.all.combo))").mono(13)
                Spacer()
                Image(systemName: "trophy.fill").foregroundStyle(Color.sun)
                Text("成就").textStyle()
                Text("\(model.badges.filter(\.unlocked).count)/9").mono(13)
            }.padding(.top, 12).overlay(alignment: .top) { Rectangle().fill(Color.strokeLine).frame(height: 1) }
        }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
    }
}
struct Trend: View {
    @ObservedObject var model: Model
    @State var range = 0
    var history = false
    @State private var hover: Int?
    var body: some View {
        let store = model.ledger
        let n = [24, 7, 30][range]
        let data = range == 0 ? store.hours : (1 - n...0).map { store.days[store.day($0)]?.tokens ?? 0 }
        let peak = data.max() ?? 0
        let top = max(4, Int(ceil(Double(peak) / 4)) * 4)
        VStack(spacing: 13) {
            HStack {
                Heading(history ? "历史趋势" : "输出趋势", "chart.bar.fill")
                if let i = hover, i < n { Text("\(label(i,n)) · \(num(data[i]))").mono(11).foregroundStyle(Color.sea) }
                Spacer()
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in
                        Button {
                            hover = nil
                            range = i
                        } label: {
                            Text(["今日", "7 天", "30 天"][i]).font(.system(size: 12, weight: .semibold)).frame(
                                width: 48, height: 24)
                        }.buttonStyle(PressStyle(active: range == i))
                    }
                }.padding(3).background(Color.night.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
            }
            GeometryReader { g in
                let height = g.size.height - 24
                let left: CGFloat = 39
                let width = g.size.width - left
                let step = width / CGFloat(n)
                ZStack(alignment: .topLeading) {
                    ForEach(0..<5, id: \.self) { i in
                        let y = height * CGFloat(i) / 4
                        Text(num(top * (4 - i) / 4)).mono(10, .medium).foregroundStyle(Color.sub).lineLimit(1)
                            .minimumScaleFactor(0.65).frame(width: left - 6, alignment: .trailing).position(
                                x: left / 2 - 4, y: y)
                        Path { p in
                            p.move(to: CGPoint(x: left, y: y))
                            p.addLine(to: CGPoint(x: g.size.width, y: y))
                        }
                        .stroke(Color.white.opacity(0.095), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                    }
                    ForEach(0..<n, id: \.self) { i in
                        let value = data[i]
                        let h = height * CGFloat(value) / CGFloat(top)
                        let tint = hover == i ? Color.sea : Color.iris
                        let x = left + step * (CGFloat(i) + 0.5)
                        RoundedRectangle(cornerRadius: 2).fill(
                            LinearGradient(colors: [tint, tint.opacity(0.46)], startPoint: .top, endPoint: .bottom)
                        )
                        .frame(width: min(30, step * 0.62), height: value > 0 ? max(h, 2) : 0).position(
                            x: x, y: height - h / 2)
                        if n == 7 || (n == 24 && (i % 4 == 0 || i == 23)) || (n == 30 && (i % 6 == 0 || i == 29)) {
                            Text(label(i, n)).mono(10, .medium).foregroundStyle(Color.sub).fixedSize().position(
                                x: x, y: height + 16)
                        }
                        Color.clear.frame(width: step, height: height).contentShape(Rectangle())
                            .onHover { over in if over { hover = i } else if hover == i { hover = nil } }.position(
                                x: x, y: height / 2)
                    }
                    if peak == 0 { Text("还没有产出").textStyle().position(x: g.size.width / 2, y: height / 2) }
                }
            }.padding(.top, 5)
        }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
    }
    func label(_ i: Int, _ n: Int) -> String {
        n == 24 ? String(format: "%02d时", i) : shortDate(model.ledger.day(i - n + 1))
    }
}
