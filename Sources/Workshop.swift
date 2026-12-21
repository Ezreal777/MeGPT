import SwiftUI
import UniformTypeIdentifiers

struct Workshop: View {
    @ObservedObject var model: Model
    @State private var forced: Mood?
    @State private var sample = false
    var body: some View {
        let hasPacks = !model.library.pets.isEmpty
        VStack(spacing: hasPacks ? 8 : 12) {
            SceneCard(model: model, forced: forced, workshop: true, sample: sample).frame(height: hasPacks ? 202 : 230)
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
                    }.padding(.leading, 25).padding(.bottom, hasPacks ? 13 : 18)
                }
            HStack(spacing: 10) {
                ForEach(Pet.allCases) { pet in
                    let chosen = model.skin == nil && model.pet == pet
                    Button {
                        model.opt.pet = pet.rawValue
                    } label: {
                        HStack(spacing: 6) {
                            pixel(Pose.portrait(pet)).frame(width: 58, height: 43)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(pet.rawValue).textStyle(15, .paper, .bold)
                                Text(pet.bio).textStyle(11).lineLimit(1).minimumScaleFactor(0.9)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(chosen ? Color.iris : Color.sub.opacity(0.4))
                        }.padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: hasPacks ? 56 : 76)
                            .surface(14, chosen ? Color(hex: 0x342b51) : .panel)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                                    Color.iris.opacity(chosen ? 0.94 : 0), lineWidth: 1.5))
                    }.buttonStyle(.plain)
                }
                if !hasPacks { PackImporter(model: model) }
            }
            if hasPacks { PackShelf(model: model) }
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
                                    pixel(Pose.portrait(model.pet, gear: gear, skin: model.skin)).frame(
                                        width: 54, height: 40)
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

private struct PackShelf: View {
    @ObservedObject var model: Model
    private let visibleCount = 5
    @State private var leadingID: UUID?

    private var pets: [PetSkin] { model.library.pets }
    private var scrollable: Bool { pets.count > visibleCount }

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 2) {
                Text("自定义").textStyle(12, .paper, .semibold)
                Text("\(pets.count) / \(PetLibrary.limit)").mono(11).foregroundStyle(Color.iris)
            }.frame(width: 56)
            Divider().frame(height: 26)
            if scrollable { arrow(forward: false) }
            GeometryReader { g in
                let width = min(160, (g.size.width + 8) / CGFloat(visibleCount) - 8)
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(pets) { pet in
                            PackButton(model: model, pet: pet)
                                .frame(width: width)
                                .id(pet.id)
                        }
                    }.scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $leadingID, anchor: .leading)
                .onChange(of: model.skin?.id, initial: true) { _, selection in
                    reveal(selection)
                }
                .onChange(of: pets.map(\.id)) { _, _ in
                    reveal(model.skin?.id)
                }
            }.frame(height: 38)
            if scrollable { arrow(forward: true) }
            PackImporter(model: model)
        }
        .padding(.horizontal, 10).frame(height: 48).surface(14)
    }

    private var first: Int { pets.firstIndex { $0.id == leadingID } ?? 0 }

    private func reveal(_ selection: UUID?) {
        let lastStart = max(0, pets.count - visibleCount)
        var start = min(first, lastStart)
        if let index = pets.firstIndex(where: { $0.id == selection }) {
            start = min(index, max(start, index - visibleCount + 1))
        }
        leadingID = pets.dropFirst(start).first?.id
    }

    private func arrow(forward: Bool) -> some View {
        let target = forward ? max(0, pets.count - visibleCount) : 0
        let disabled = forward ? first >= target : first == 0
        let title = forward ? "查看后面的桌宠" : "查看前面的桌宠"
        return Button {
            leadingID = pets.dropFirst(target).first?.id
        } label: {
            Image(systemName: forward ? "chevron.right" : "chevron.left")
                .textStyle(12, .iris, .bold).frame(width: 22, height: 32)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(disabled).opacity(disabled ? 0.32 : 1)
            .help(title).accessibilityLabel(title)
    }
}

private struct PackButton: View {
    @ObservedObject var model: Model
    let pet: PetSkin

    var body: some View {
        let chosen = model.skin?.id == pet.id
        HStack(spacing: 0) {
            Button {
                model.opt.pet = pet.key
            } label: {
                HStack(spacing: 5) {
                    pixel(Pose.portrait(pet.theme.base, skin: pet)).frame(width: 44, height: 33)
                    Text(pet.name).textStyle(13, chosen ? .paper : .sub, .semibold)
                        .lineLimit(1).truncationMode(.tail)
                    Spacer(minLength: 0)
                }.padding(.leading, 5).frame(height: 38).contentShape(Rectangle())
            }.buttonStyle(.plain).help("切换到「\(pet.name)」")
                .accessibilityLabel(pet.name).accessibilityAddTraits(chosen ? .isSelected : [])
            Menu {
                removeButton
            } label: {
                Image(systemName: "ellipsis").textStyle(12, chosen ? .iris : .sub, .bold)
                    .frame(width: 23, height: 32).contentShape(Rectangle())
            }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                .help("管理「\(pet.name)」").accessibilityLabel("管理「\(pet.name)」")
        }.surface(10, chosen ? Color(hex: 0x3a305c) : Color.tile)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(chosen ? Color.iris : Color.clear, lineWidth: 1.5)
            )
            .contextMenu { removeButton }
    }

    private var removeButton: some View {
        Button("移除桌宠…", role: .destructive) {
            guard confirm(pet, "仅移除 MeGPT 中的副本，原始桌宠包会保留。", "移除") else { return }
            do { try model.removePet(pet) } catch { showError("无法移除桌宠", error) }
        }
    }
}

private struct PackImporter: View {
    @ObservedObject var model: Model
    @State private var choosing = false

    var body: some View {
        let empty = model.library.pets.isEmpty
        let full = model.library.isFull
        let radius: CGFloat = empty ? 14 : 10
        Button {
            choosing = true
        } label: {
            Label(full ? "更新桌宠包" : "导入桌宠包", systemImage: full ? "arrow.triangle.2.circlepath" : "plus")
                .textStyle(13, .iris, .semibold)
                .frame(width: empty ? 164 : 110, height: empty ? 76 : 36)
                .background(Color.iris.opacity(0.055), in: RoundedRectangle(cornerRadius: radius))
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(Color.iris.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                )
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .help(full ? "名额已满，可更新已有造型，或先移除一个桌宠再添加" : "选择一个或多个本地 .megpet 文件")
            .fileImporter(
                isPresented: $choosing,
                allowedContentTypes: [
                    UTType(filenameExtension: "megpet")
                        ?? UTType(exportedAs: "local.megpt.pixel.pet", conformingTo: .json)
                ], allowsMultipleSelection: true
            ) { result in
                do {
                    let urls = try result.get()
                    guard urls.count <= PetLibrary.limit else {
                        throw PetFileError("一次最多选择 \(PetLibrary.limit) 个桌宠包。")
                    }
                    let incoming = try urls.map { url in
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        do { return try PetPack.read(url) } catch {
                            throw PetFileError("「\(url.lastPathComponent)」\(error.localizedDescription)")
                        }
                    }
                    try model.importPets(incoming) { old in
                        confirm(old, "新包和已有桌宠的标识相同。替换后将使用新版本。", "替换")
                    }
                } catch {
                    if (error as? CocoaError)?.code != .userCancelled { showError("无法导入桌宠包", error) }
                }
            }
    }
}

private func confirm(_ pet: PetSkin, _ message: String, _ action: String) -> Bool {
    let alert = NSAlert()
    alert.icon = pet.menuIcon
    alert.messageText = "\(action)「\(pet.name)」？"
    alert.informativeText = message
    alert.addButton(withTitle: "取消")
    alert.addButton(withTitle: action).hasDestructiveAction = true
    return alert.runModal() == .alertSecondButtonReturn
}
private func showError(_ title: String, _ error: Error) {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = error.localizedDescription
    alert.addButton(withTitle: "好")
    alert.runModal()
}
