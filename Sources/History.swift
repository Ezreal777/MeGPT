import SwiftUI

struct History: View {
    @ObservedObject var model: Model
    @State var selected: Date?
    var body: some View {
        let store = model.ledger
        let day = selected ?? store.today
        let d = store.days[day] ?? Totals()
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                Trend(model: model, range: 2, history: true)
                let sum = store.all
                VStack(alignment: .leading, spacing: 14) {
                    Heading("累计数据", "sum", .sea)
                    HStack(alignment: .lastTextBaseline) {
                        Text(num(sum.tokens)).mono(30, .heavy).foregroundStyle(Color.sea)
                        Text("H-TOKENS").mono(11).foregroundStyle(Color.sub)
                    }
                    HStack {
                        item("活跃时长", duration(sum.active))
                        item("产出天数", "\(store.productiveDays) 天")
                    }
                    HStack {
                        item("键盘敲击", num(sum.keys))
                        item("鼠标点击", num(sum.clicks))
                    }
                    HStack {
                        item("退格次数", num(sum.deletes))
                        item("移动距离", num(Int(sum.distance)) + " 点")
                    }
                }.padding(18).frame(width: 305).frame(maxHeight: .infinity).surface()
            }
            HeatMap(store: store, selection: $selected).frame(height: 195)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Heading("\(store.calendar.component(.year,from:day)) 年 \(shortDate(day)) · 当日详情", "calendar")
                    Spacer()
                    if day != store.today {
                        Button("回到今天") { selected = nil }.buttonStyle(.plain).foregroundStyle(Color.iris)
                    }
                    Text("¥ " + String(format: "%.2f", d.value(rate: model.opt.rate))).mono(15).foregroundStyle(
                        Color.sun)
                }
                HStack {
                    item("H-Token", num(d.tokens))
                    item("峰值 TPM", num(d.peak))
                    item("最佳连击", "×\(d.combo)")
                    item("击键 / 退格", "\(num(d.keys)) / \(num(d.deletes))")
                    item("点击", num(d.clicks))
                    item("移动距离", num(Int(d.distance)) + " 点")
                    item("活跃时长", duration(d.active))
                }
            }.padding(18).frame(height: 107).surface()
        }
    }
    func item(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).textStyle(11)
            Text(value).mono(14).lineLimit(1).minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct HeatMap: View {
    let store: Ledger
    @Binding var selection: Date?
    private var end: Int { (store.calendar.component(.weekday, from: store.today) + 5) % 7 }
    func date(_ i: Int) -> Date { store.day(i - 364 - end) }
    private let colors: [Color] = [.tile, Color(hex: 0x25514f), Color(hex: 0x30846e), Color(hex: 0x46b995), .sea]
    func shade(_ n: Int) -> Color { colors[n == 0 ? 0 : (n < 200 ? 1 : (n < 750 ? 2 : (n < 1500 ? 3 : 4)))] }
    @State private var over: Int?
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Heading("产出日历", "square.grid.3x3.fill", .sea)
                if let over {
                    Text("\(shortDate(date(over)))  ·  \(num(store.days[date(over)]?.tokens ?? 0)) H-Token").textStyle(
                        12, .sea)
                } else {
                    Text("最近 53 周").textStyle()
                }
                Spacer()
                Text("少").textStyle(11)
                ForEach(0..<5, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2).fill(colors[i]).frame(width: 11, height: 11)
                }
                Text("多").textStyle(11)
            }
            GeometryReader { geo in
                let cell = (geo.size.width - 28) / 53
                Canvas { ctx, _ in
                    for i in 0..<371 {
                        let d = date(i)
                        let y = CGFloat(i % 7) * 16 + 16
                        let x = 28 + CGFloat(i / 7) * cell
                        if i % 7 == 0 && store.calendar.component(.day, from: d) <= 7 && i < 364 {
                            let month = store.calendar.component(.month, from: d)
                            ctx.draw(
                                Text("\(month) 月").font(.system(size: 10)).foregroundColor(.sub),
                                at: CGPoint(x: x, y: 5), anchor: .leading)
                        }
                        if d > store.today { continue }
                        let path = Path(
                            roundedRect: CGRect(x: x, y: y, width: cell - 3, height: 13), cornerRadius: 2.5)
                        ctx.fill(path, with: .color(shade(store.days[d]?.tokens ?? 0)))
                        if d == (selection ?? store.today) || over == i {
                            ctx.stroke(path, with: .color(.paper), lineWidth: 1.5)
                        }
                    }
                    for i in [0, 2, 4, 6] {
                        ctx.draw(
                            Text(["一", "二", "三", "四", "五", "六", "日"][i]).font(.system(size: 10)).foregroundColor(.sub),
                            at: CGPoint(x: 9, y: CGFloat(i) * 16 + 22))
                    }
                }.contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p): over = index(p, cell)
                        case .ended: over = nil
                        }
                    }
                    .onTapGesture { p in if let i = index(p, cell) { selection = date(i) } }
            }
        }.padding(18).surface()
    }
    func index(_ p: CGPoint, _ cell: CGFloat) -> Int? {
        guard p.x >= 28, p.y >= 16, p.y < 128 else { return nil }
        let i = Int((p.x - 28) / cell) * 7 + Int((p.y - 16) / 16)
        return i < 371 && date(i) <= store.today ? i : nil
    }
}
