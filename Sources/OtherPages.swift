import AppKit
import SwiftUI

enum Emblem {
    static let symbols: [CGImage] = (0..<9).map(draw)
    static func draw(_ id: Int) -> CGImage {
        let p = Pixels(32, 32)
        let edge = 0xffedb0
        let c = [mintInk, goldInk, 0xff805c, 0x9a8dfc, pinkInk, goldInk, 0x73c4ff, mintInk, lilacInk][id]
        p.box(1, 1, 30, 30, darkInk, 6)
        p.box(2, 2, 28, 28, blend(c, darkInk, 0.43), 5)
        p.box(3, 3, 26, 26, 0x242039, 5)
        p.box(5, 5, 22, 22, blend(c, darkInk, 0.78), 5)
        switch id {
        case 0:
            p.box(9, 9, 14, 12, c, 3)
            p.rect(13, 22, 6, 2, c)
            p.rect(13, 18, 6, 3, darkInk)
            p.shine(15, 14, 3, 0xffffff)
            p.rect(14, 25, 4, 1, edge)
        case 1:
            for i in 0..<10 {
                p.rect(15 - i / 2, 7 + i, 7, 1, c)
                p.rect(14 - i / 2, 10 + i, 8, 1, c)
                p.rect(17 - i / 2, 16 + i, 5 - i / 2, 1, edge)
            }
        case 2:
            p.box(9, 14, 14, 11, c, 3)
            p.rect(11, 11, 3, 8, c)
            p.rect(14, 7, 4, 13, c)
            p.rect(17, 10, 3, 12, c)
            p.rect(21, 12, 2, 8, c)
            p.box(13, 18, 6, 6, edge)
            p.rect(15, 15, 2, 5, edge)
        case 3:
            p.box(6, 10, 20, 13, c, 2)
            for x in stride(from: 8, to: 24, by: 4) { for y in [12, 16] { p.rect(x, y, 3, 2, 0xffefff) } }
            p.rect(11, 20, 10, 2, darkInk)
        case 4:
            p.disk(16, 16, 9, c)
            p.disk(16, 16, 7, darkInk)
            p.disk(16, 16, 5, c)
            p.disk(16, 16, 3, edge)
            p.line(16, 15, 24, 7, 0xffffff, 2)
            p.rect(21, 7, 5, 2, 0xffffff)
        case 5:
            p.box(6, 10, 20, 8, c)
            p.rect(8, 11, 16, 5, darkInk)
            p.box(10, 8, 12, 12, c, 2)
            p.rect(14, 20, 4, 4, c)
            p.rect(10, 24, 12, 2, c)
            p.shine(15, 13, 3, edge)
        case 6:
            p.box(8, 9, 16, 15, c)
            p.rect(9, 13, 14, 10, 0xe6f4ff)
            for x in [11, 19] { p.rect(x, 7, 2, 4, c) }
            p.line(12, 17, 14, 19, 0x357995, 2)
            p.line(14, 19, 19, 14, 0x357995, 2)
        case 7:
            for i in 0...8 {
                p.rect(15 - i, 7 + i, 2 + 2 * i, 1, c)
                p.rect(15 - i, 23 - i, 2 + 2 * i, 1, 0x53b998)
            }
            p.shine(14, 13, 3, edge)
        default:
            p.box(9, 9, 14, 14, c)
            p.rect(11, 11, 10, 10, 0x271e46)
            for i in [11, 15, 19] {
                p.rect(i, 6, 2, 5, c)
                p.rect(i, 21, 2, 5, c)
                p.rect(6, i, 5, 2, c)
                p.rect(21, i, 5, 2, c)
            }
            p.star(16, 16, goldInk)
        }
        p.shine(6, 6, 1, edge)
        p.shine(25, 25, 1, edge)
        return p.image
    }
}
struct Achievements: View {
    @ObservedObject var model: Model
    var body: some View {
        let badges = model.badges
        let n = badges.filter(\.unlocked).count
        VStack(spacing: 13) {
            HStack(spacing: 14) {
                Heading("成就收藏", "trophy.fill", .sun)
                Text("已解锁 \(n) / 9").textStyle(13, .sun, .bold)
                Spacer()
                Meter(fraction: Double(n) / 9, color: .sun, count: 9).frame(width: 164)
                Text("\(n*100/9)%").mono(13).foregroundStyle(Color.sun)
            }.padding(.horizontal, 18).frame(height: 58).surface()
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 13) { ForEach(Array(badges[(row * 3)..<(row * 3 + 3)])) { b in badge(b) } }
            }
        }
    }
    func badge(_ b: Badge) -> some View {
        VStack(spacing: 13) {
            HStack(spacing: 11) {
                pixel(Emblem.symbols[b.id]).frame(width: 56, height: 56).saturation(b.unlocked ? 1 : 0.38).opacity(
                    b.unlocked ? 1 : 0.75)
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(b.name).textStyle(16, b.unlocked ? .paper : .sub, .bold)
                        Spacer()
                        Image(systemName: b.unlocked ? "checkmark.seal.fill" : "lock.fill").foregroundStyle(
                            b.unlocked ? Color.sea : .sub.opacity(0.65))
                    }
                    Text(b.detail).textStyle(12).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            HStack {
                Text(b.unlocked ? "已达成" : "进行中").textStyle(11, b.unlocked ? .sea : .iris)
                Spacer()
                Text("\(num(min(b.count,b.target))) / \(num(b.target))\(b.unit)").mono(11).foregroundStyle(Color.sub)
            }
            Meter(fraction: b.progress, color: b.unlocked ? .sea : .iris, count: 26)
        }.padding(17).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
    }
}
struct Preferences: View {
    @ObservedObject var model: Model
    @State private var confirm = false
    @State private var goal = ""
    @State private var price = ""
    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 18) {
                    Heading("产出与估值", "slider.horizontal.3")
                    field("每日目标", "H-Token", value: $goal)
                    field("每百万 H-Token", "元", value: $price)
                    HStack {
                        Button("恢复默认值") {
                            goal = "2000"
                            price = "10000"
                            commit()
                        }.buttonStyle(.plain).foregroundStyle(Color.sub)
                        Spacer()
                        Chip("保存设置", "checkmark", .iris, fill: true) { commit() }
                    }
                }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
                VStack(alignment: .leading, spacing: 16) {
                    Heading("启动与运行", "power")
                    Toggle("登录时自动打开 MeGPT", isOn: Binding(get: { model.login }, set: model.setLogin)).toggleStyle(
                        PixelSwitch())
                    Text("关闭主窗口后，桌宠和菜单栏会继续运行。停止统计将关闭监听，直到你再次主动开启。").textStyle(13).lineSpacing(4).fixedSize(
                        horizontal: false, vertical: true)
                    HStack {
                        Chip("停止统计", "stop.fill", .rose) { model.stop() }.disabled(!model.opt.intent)
                        Spacer()
                        Chip("完全退出", "power", .iris) { NSApp.terminate(nil) }
                    }
                }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("本地统计").textStyle(14, .paper, .bold)
                        Text("包含所有历史、等级和成就").textStyle()
                    }
                    Spacer()
                    Chip("清除数据", "trash", .rose) { confirm = true }
                }.padding(20).frame(height: 94).surface()
            }.frame(maxWidth: .infinity)
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Heading("输入监控", "hand.raised.fill", .sea)
                        Spacer()
                        Text(model.demo ? "模拟授权" : (model.allowed ? "已授权" : "未授权")).textStyle(
                            12, model.allowed ? .sea : .sun, .bold)
                    }
                    Text("需由你本人在系统设置中授权。可随时关闭权限，撤销后将停止统计。授权变更后系统可能要求重新打开应用。").textStyle(13).lineSpacing(4).fixedSize(
                        horizontal: false, vertical: true)
                    HStack {
                        Chip("管理输入监控", "arrow.up.right.square") { model.permissions() }
                        Spacer()
                        Text(model.status).textStyle(12, .sub)
                    }
                }.padding(20).frame(maxWidth: .infinity).surface()
                VStack(alignment: .leading, spacing: 22) {
                    Heading("隐私说明", "lock.shield.fill", .sea)
                    note("externaldrive.fill", "只在这台 Mac 上运行", "仅保存分钟汇总。无需网络、账号或 AI 服务。")
                    note("keyboard", "只计数量", "不读取输入文字、剪贴板、窗口标题或应用名称，不保存按键历史和鼠标轨迹。")
                    note("eye.slash.fill", "安全输入自动保护", "安全输入期间忽略键盘事件。实时键位仅供瞬时动画使用，共享屏幕前可在工坊关闭。")
                    let path = "~/Library/Application Support/MeGPT/stats.sqlite"
                    Text(path).mono(10, .regular).foregroundStyle(Color.sub).textSelection(.enabled)
                }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).surface()
            }.frame(maxWidth: .infinity)
        }.onAppear {
            goal = String(model.opt.goal)
            price = model.opt.rate.formatted(.number.grouping(.never).locale(Locale(identifier: "en_US")))
        }
        .alert("清除所有统计？", isPresented: $confirm) {
            Button("取消", role: .cancel) {}
            Button("永久清除", role: .destructive) { model.erase() }
        } message: {
            Text("历史统计、经验值和成就将被清除，无法撤销。其他偏好设置会保留。")
        }
    }
    func field(_ label: String, _ suffix: String, value: Binding<String>) -> some View {
        HStack {
            Text(label).textStyle(14, .paper)
            Spacer()
            TextField("", text: value).textFieldStyle(.plain).mono(14).multilineTextAlignment(.trailing)
                .padding(.horizontal, 10).frame(width: 111, height: 30).surface(8, .night).onSubmit { commit() }
            Text(suffix).textStyle().frame(width: 54, alignment: .trailing)
        }
    }
    func note(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: icon).foregroundStyle(Color.iris).frame(width: 24)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).textStyle(14, .paper, .semibold)
                Text(text).textStyle(12).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    func commit() {
        guard let g = Int(goal), g > 0, g <= 999_999_999, let p = Double(price), p.isFinite, p >= 0, p <= 1e12 else {
            model.issue = "每日目标须为 1 至 999999999 的整数，估值单价须为 0 至 1 万亿元的数字。"
            return
        }
        model.opt.goal = g
        model.opt.rate = p
    }
}
struct Root: View {
    @ObservedObject var model: Model
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                HStack(spacing: 7) {
                    pixel(Pose.portrait()).frame(width: 43, height: 35)
                    Text("MeGPT").font(.system(size: 23, weight: .heavy, design: .rounded)).tracking(-0.5)
                }
                Spacer()
                HStack(spacing: 3) {
                    ForEach(Page.allCases) { page in
                        Button {
                            model.page = page
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: page.symbol).font(.system(size: 13, weight: .semibold))
                                Text(page.rawValue).font(.system(size: 13, weight: .semibold))
                            }.padding(.horizontal, 13).frame(height: 35)
                        }.buttonStyle(PressStyle(active: model.page == page))
                    }
                }
                Spacer()
                Chip(
                    model.action, model.collecting ? "pause.fill" : "play.fill", model.collecting ? .iris : .sea,
                    fill: true
                ) { model.toggle() }
            }.frame(height: 68)
            Group {
                switch model.page {
                case .dashboard: Dashboard(model: model)
                case .history: History(model: model)
                case .pets: Workshop(model: model)
                case .badges: Achievements(model: model)
                case .settings: Preferences(model: model)
                }
            }.frame(width: 892, height: 568)
        }.padding(.horizontal, 22).padding(.bottom, 22)
            .frame(width: 936, height: 658).foregroundStyle(Color.paper).background(Color.night)
            .preferredColorScheme(.dark).environment(\.locale, Locale(identifier: "zh_CN"))
            .alert("MeGPT", isPresented: Binding(get: { !model.issue.isEmpty }, set: { if !$0 { model.issue = "" } }))
        {
            Button("知道了") { model.issue = "" }
        } message: {
            Text(model.issue)
        }
    }
}
