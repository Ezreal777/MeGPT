import SwiftUI

struct Workshop: View {
    @ObservedObject var model: Model
    @State private var forced: Mood?
    @State private var sample = false
    var body: some View {
        VStack(spacing: 12) {
            SceneCard(model: model, forced: forced, workshop: true, sample: sample).frame(height: 230)
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: 9) {
                        Menu {
                            Button("跟随实时状态") {
                                forced = nil
                                sample = false
                            }
                            Divider()
                            ForEach(Mood.allCases) { m in
                                Button(m.rawValue) {
                                    forced = m
                                    sample = false
                                }
                            }
                        } label: {
                            Label("预览动作", systemImage: "play.fill")
                        }.menuStyle(.borderlessButton).fixedSize().padding(.horizontal, 11).frame(height: 28).surface(
                            9, .tile)
                        Button {
                            forced = nil
                            sample.toggle()
                        } label: {
                            Label(sample ? "结束预览" : "预览气泡", systemImage: sample ? "xmark" : "keyboard")
                                .textStyle(12, sample ? .sea : .paper, .semibold).padding(.horizontal, 11).frame(
                                    height: 28
                                )
                                .surface(9, .tile)
                        }.buttonStyle(.plain).help("在场景里同时展示四键、收益和连击，不会改变统计")
                        if forced != nil { Button("结束预览") { forced = nil }.buttonStyle(.plain).textStyle(12, .sea) }
                    }.padding(.leading, 25).padding(.bottom, 18)
                }
            HStack(spacing: 12) {
                ForEach(Pet.allCases) { pet in
                    let chosen = model.pet == pet
                    Button {
                        model.opt.pet = pet.rawValue
                    } label: {
                        HStack(spacing: 10) {
                            pixel(Pose.portrait(pet)).frame(width: 72, height: 54)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(pet.rawValue).textStyle(15, .paper, .bold)
                                Text(pet.bio).textStyle(11)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(chosen ? Color.iris : Color.sub.opacity(0.4))
                        }.padding(.horizontal, 15).frame(maxWidth: .infinity).frame(height: 76)
                            .surface(14, chosen ? Color(hex: 0x342b51) : .panel)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                                    Color.iris.opacity(chosen ? 0.94 : 0), lineWidth: 1.5))
                    }.buttonStyle(.plain)
                }
            }
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    Heading("装扮配件", "sparkles", .sun)
                    HStack(spacing: 8) {
                        ForEach(Accessory.allCases) { gear in
                            let locked = gear.level > model.growth.level
                            let chosen = gear == model.gear
                            Button {
                                model.opt.gear = gear.rawValue
                            } label: {
                                VStack(spacing: 3) {
                                    pixel(Pose.portrait(model.pet, gear: gear)).frame(width: 54, height: 40)
                                    Text(gear.rawValue).textStyle(12, .paper, .bold)
                                    if locked {
                                        Label("Lv.\(gear.level)", systemImage: "lock.fill").textStyle(10)
                                    } else {
                                        Text(chosen ? "使用中" : "已解锁").textStyle(10, chosen ? .sea : .sub)
                                    }
                                }.frame(maxWidth: .infinity).frame(height: 86)
                                    .surface(10, chosen ? Color.iris.opacity(0.18) : .tile)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(chosen ? Color.iris : .clear))
                            }.buttonStyle(.plain).disabled(locked)
                        }
                    }
                    HStack {
                        Text("桌宠尺寸").textStyle(13, .paper)
                        Spacer()
                        Picker("", selection: $model.opt.size) {
                            ForEach(SizeChoice.allCases) { size in Text(size.rawValue).tag(size.rawValue) }
                        }.labelsHidden().pickerStyle(.segmented).frame(width: 245)
                    }
                    displayPicker("状态栏", $model.opt.statusMode)
                        .help("控制桌宠下方的等级、当前状态和今日 H-Token")
                    displayPicker("经验条", $model.opt.xpMode)
                        .help("仅控制桌宠下方的经验进度，不影响升级或统计")
                }.padding(.horizontal, 18).padding(.vertical, 13).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .surface()
                VStack(spacing: 8) {
                    HStack {
                        Heading("桌宠设置", "slider.horizontal.3")
                        Spacer()
                        Button {
                            model.resetPosition?()
                        } label: {
                            Label("重置位置", systemImage: "arrow.counterclockwise").textStyle(12, .iris)
                        }.buttonStyle(.plain)
                    }
                    option("显示桌宠", "在桌面上陪你工作", $model.opt.show)
                    option("鼠标穿透", "将点击传递给下方窗口", $model.opt.passthrough)
                    option("飘字与连击", "显示 +1 TOKEN 和连续产出", $model.opt.floats)
                    option("全屏置顶", "在支持辅助窗口的全屏空间中显示", $model.opt.full)
                    option("实时键位", "显示当前按键，共享屏幕时建议关闭", $model.opt.physical)
                    HStack {
                        Text("气泡布局").textStyle(13, .paper, .semibold)
                        Spacer()
                        Picker(
                            "气泡布局",
                            selection: Binding(get: { model.opt.bubbles ?? .split }, set: { model.opt.bubbles = $0 })
                        ) {
                            ForEach(BubbleLayout.allCases) { mode in Text(mode.rawValue).tag(mode) }
                        }.labelsHidden().pickerStyle(.segmented).frame(width: 210)
                            .help("上下分区将收益放在键盘下方，头顶双行将收益放在按键上方")
                    }
                }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity).surface()
            }
        }
    }
    private func displayPicker(_ title: String, _ selection: Binding<BarDisplay>) -> some View {
        HStack {
            Text(title).textStyle(13, .paper)
            Spacer()
            Picker(title, selection: selection) {
                ForEach(BarDisplay.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }.labelsHidden().pickerStyle(.segmented).frame(width: 245)
        }
    }
    func option(_ title: String, _ note: String, _ binding: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Text(title).textStyle(13, .paper, .semibold)
            Text(note).textStyle(11).lineLimit(1).minimumScaleFactor(0.8)
            Spacer()
            Toggle("", isOn: binding).labelsHidden().toggleStyle(PixelSwitch()).fixedSize().accessibilityLabel(title)
        }.frame(maxHeight: .infinity)
    }
}
