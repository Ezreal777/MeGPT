import AppKit

extension Check {
    static let example = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        .appendingPathComponent("Examples/Mochi.megpet")

    // Exercise only the preview window. No global clicks or accessibility permission.
    static func exerciseShelf(in window: NSWindow, model: Model) throws {
        func horizontalScroll(in view: NSView) -> NSScrollView? {
            if let scroll = view as? NSScrollView,
                let document = scroll.documentView, document.bounds.width > scroll.contentSize.width
            {
                return scroll
            }
            return view.subviews.lazy.compactMap { horizontalScroll(in: $0) }.first
        }
        guard let root = window.contentView, let scroll = horizontalScroll(in: root),
            let document = scroll.documentView
        else { throw PetFileError("工坊缺少可横向滑动的桌宠列表") }
        let width = scroll.bounds.width
        func click(_ x: CGFloat) throws {
            let point = scroll.convert(NSPoint(x: x, y: scroll.bounds.midY), to: nil)
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                guard
                    let event = NSEvent.mouseEvent(
                        with: type, location: point, modifierFlags: [],
                        timestamp: ProcessInfo.processInfo.systemUptime,
                        windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)
                else { throw PetFileError("无法创建工坊点击测试事件") }
                window.sendEvent(event)
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        }
        let first = model.library.pets.first?.id
        let last = model.library.pets.last?.id
        try click(width + 19)
        that(abs(scroll.contentView.bounds.maxX - document.bounds.maxX) < 1 && model.skin?.id == first, "向右翻页不切换桌宠")
        try click(width * 0.88)
        that(model.skin?.id == last, "点击最右侧卡片切换到第十款")
        try click(-19)
        that(abs(scroll.contentView.bounds.minX) < 1 && model.skin?.id == last, "向左翻页不切换桌宠")
        try click(width * 0.08)
        that(model.skin?.id == first, "点击首张卡片切换回第一款")
    }

    static func petPacks() throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent("MeGPT-Pets-" + UUID().uuidString)
        let folder = base.appendingPathComponent("Pets", isDirectory: true)
        try fm.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: base) }
        let sample = try PetPack.read(example)
        that(sample.frames.count == 16 && sample.name == "糯米", "示例桌宠包")
        that([-2, 0, 2].map { sample.frameIndex(.track, time: 1, gaze: $0) } == [10, 0, 11], "追踪表情跟随鼠标方向")
        var wrongTrack = sample.states
        wrongTrack["track"] = [0]
        that(sample.frameIndex(.idle, time: 0) == 0 && sample.frameIndex(.idle, time: 1.5) == 1, "按帧率眨眼")
        that(
            sample.frameIndex(.read, time: 0) == 5 && sample.frameIndex(.work, time: 0, delighted: true) == 14,
            "状态与结算帧")
        for mood in Mood.allCases {
            for gear in Accessory.allCases {
                let output = Pose(
                    pet: sample.theme.base, gear: gear, mood: mood, physical: false,
                    time: 4.3, skin: sample
                ).image()
                that(output.width == 64 && output.height == 56, "自定义桌宠画布和配件")
            }
        }
        let portrait = Pose.portrait(sample.theme.base, skin: sample)
        let rendered = portrait.dataProvider!.data! as Data
        let first = sample.frames[0].dataProvider!.data! as Data
        that(rendered.prefix(first.count) == first, "头像方向和颜色正确，无内置五官叠加")
        that(
            rendered != Pose.portrait(sample.theme.base, gear: .crown, skin: sample).dataProvider!.data! as Data,
            "配件在图集上方")
        let keys = [PhysicalKey.get(56), .get(40), .get(0), .get(49), .mouseLeft, .mouseRight]
        let cg = Pose(
            pet: sample.theme.base, mood: .work, hits: keys.map { Held(key: $0, down: 0) },
            time: 1, skin: sample
        ).image()
        let pixels = cg.dataProvider!.data! as Data
        for key in keys {
            let offset = key.y * cg.bytesPerRow + key.x * 4
            that(Int(pixels[offset]) == ((key.left ? mintInk : goldInk) >> 16), "桌宠包保留实体键鼠高亮")
        }
        var mouseHands = Hands()
        mouseHands.press(.mouseLeft, 0)
        mouseHands.press(.mouseRight, 0.02)
        that(mouseHands.presses.map(\.key.label) == ["左键", "右键"], "左右键同时保留独立按压")
        mouseHands.release(PhysicalKey.mouseLeft.code, 0.05)
        that(
            mouseHands.presses.first(where: { $0.key == .mouseLeft })?.up == 0.05
                && mouseHands.presses.first(where: { $0.key == .mouseRight })?.up == nil,
            "左键抬起不影响右键")
        let rightFrame = Pose(
            pet: sample.theme.base, mood: .work, hits: [Held(key: .mouseRight, down: 0)], time: 1, skin: sample
        ).image()
        let rightPixels = rightFrame.dataProvider!.data! as Data
        that(rightPixels[50 * rightFrame.bytesPerRow + 52 * 4 + 3] == 0, "右键不会误绘制数字键盘")

        let fields = try JSONSerialization.jsonObject(with: sample.data) as! [String: Any]
        func changed(_ patch: [String: Any]) throws -> PetSkin {
            try PetPack.decode(JSONSerialization.data(withJSONObject: fields.merging(patch) { _, b in b }))
        }
        func rejects(_ message: String, _ work: () throws -> Void) {
            do {
                try work()
                that(false, message)
            } catch { that(true, message) }
        }

        for patch: [String: Any] in [
            ["format": "wrong"], ["version": 2], ["id": "../Pets"], ["name": "  "],
            ["name": Pet.robot.rawValue], ["theme": "unknown"], ["fps": 0], ["fps": 13],
            ["png": "https://example.invalid"], ["png": Data([1, 2]).base64EncodedString()],
            ["states": ["idle": [0, 1]]], ["states": wrongTrack],
        ] {
            rejects("拒绝错误的包清单") { _ = try changed(patch) }
        }
        for (key, frames) in [
            ("work", [-1]), ("tired", [0]), ("sleep", [16]), ("win", []),
            ("idle", [1, 1]), ("read", Array(repeating: 1, count: 121)),
        ] {
            var states = sample.states
            states[key] = frames
            rejects("拒绝错误动作或越界帧") { _ = try changed(["states": states]) }
        }
        for (w, h, fill) in [(108, 36, 0), (108, 36, 1), (108, 36, 2), (109, 36, 2), (54 * 49, 36, 2)] {
            let p = Pixels(w, h)
            if fill == 1 { p.rect(0, 0, w, h, 0xffffff) }
            if fill == 2 { for i in 0..<(w / 54) { p.rect(54 * i + 2, 5, 22, 22, mintInk) } }
            let png = NSBitmapImageRep(cgImage: p.image).representation(using: .png, properties: [:])!
            var states = sample.states.mapValues { _ in [0] }
            states["track"] = [0, 0, 0]
            states["idle"] = [0, 1]
            rejects("拒绝空白、不透明、无变化或尺寸错误的图集") {
                _ = try changed(["png": png.base64EncodedString(), "states": states])
            }
        }

        for ext in ["png", "jpg", "json", "zip"] {
            let url = base.appendingPathComponent("test." + ext)
            try sample.data.write(to: url)
            rejects("仅接受桌宠包") { _ = try PetPack.read(url) }
        }
        let invalid = base.appendingPathComponent("wrong.megpet")
        try fm.copyItem(
            at: example.deletingLastPathComponent().appendingPathComponent("Mochi/sprites.png"), to: invalid)
        rejects("直接修改图片后缀不能导入") { _ = try PetPack.read(invalid) }
        try Data(repeating: 0, count: PetPack.maxBytes + 1).write(to: invalid)
        rejects("拒绝过大的包") { _ = try PetPack.read(invalid) }
        let link = base.appendingPathComponent("link.megpet")
        try fm.createSymbolicLink(at: link, withDestinationURL: example)
        rejects("拒绝符号链接") { _ = try PetPack.read(link) }
        let dir = base.appendingPathComponent("dir.megpet")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        rejects("拒绝目录") { _ = try PetPack.read(dir) }

        let suite = "MeGPT.PetCheck." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        func start() throws -> Model {
            Model(ledger: try Ledger(path: ":memory:"), defaults: defaults, petFolder: folder)
        }
        let original = base.appendingPathComponent("source.megpet")
        try fm.copyItem(at: example, to: original)
        let model = try start()
        model.opt.xpMode = .hidden
        try model.installPet(PetPack.read(original))
        try fm.removeItem(at: original)
        let restored = try start()
        that(restored.skin?.id == sample.id && restored.opt.xpMode == .hidden, "重启从独立副本恢复并保留偏好")
        try restored.installPet(sample)
        that(restored.library.pets.count == 1, "重复导入不创建副本")
        let twin = try changed(["id": UUID().uuidString, "theme": "mint"])
        try restored.installPet(twin)
        let twins = try start()
        that(twins.library.pets.map(\.key) == [sample.key, twin.key].sorted(), "同名桌宠重启后按 ID 稳定排列")
        that(twins.skin?.id == twin.id && twins.pet == .slime, "同名桌宠按 ID 恢复选中项")
        try restored.removePet(twin)
        let remaining = try start()
        that(remaining.library.pets.map(\.id) == [sample.id], "移除同名桌宠不影响另一个造型")
        let updated = try changed(["name": "新糯米", "theme": "mint"])
        try restored.installPet(updated)
        let reloaded = try start()
        that(reloaded.petName == "新糯米" && reloaded.pet == .slime && reloaded.library.pets.count == 1, "同 ID 更新")
        let second = try changed(["id": UUID().uuidString])
        try reloaded.installPet(second)
        try reloaded.removePet(updated)
        that(reloaded.skin?.id == second.id, "删除其他包不切换当前桌宠")
        let copy = folder.appendingPathComponent(second.id.uuidString + ".megpet")
        try Data("broken".utf8).write(to: copy)
        let recovered = try start()
        that(recovered.skin == nil && recovered.pet == .robot, "本地副本损坏使用小M")
        try reloaded.removePet(second)
        that(reloaded.opt.pet == Pet.robot.rawValue && !fm.fileExists(atPath: copy.path), "移除当前包并恢复内置角色")
        let demo = Model(ledger: try Ledger(path: ":memory:"), demo: true, petFolder: folder)
        try demo.installPet(sample)
        that(!fm.fileExists(atPath: folder.appendingPathComponent(sample.id.uuidString + ".megpet").path), "预览与正式目录隔离")
        let bad = Model(ledger: try Ledger(path: ":memory:"), defaults: nil, petFolder: invalid)
        rejects("写入失败不切换角色") { try bad.installPet(sample) }
        that(bad.library.pets.isEmpty && bad.skin == nil, "导入失败状态一致")

        let shelf = try start()
        let collection = try (0..<10).map { _ in try changed(["id": UUID().uuidString]) }
        let extra = try changed(["id": UUID().uuidString])
        let revised = try changed(["id": collection[0].id.uuidString, "name": "豆沙"])
        that(Pet.allCases.count == 4 && PetLibrary.limit == 10, "四个内置角色不占十个自定义名额")
        try shelf.importPets(Array(collection.prefix(9))) { _ in false }
        that(shelf.library.pets.count == 9 && shelf.skin?.id == collection[8].id, "批量导入后选中最后一款")
        rejects("同一批次拒绝重复 ID") {
            try shelf.importPets([collection[0], revised]) { _ in true }
        }
        rejects("批量超额在写入前拒绝") {
            try shelf.importPets([collection[9], extra]) { _ in true }
        }
        try shelf.importPets([collection[9], revised]) { _ in false }
        let cancelled = try start()
        that(cancelled.library.pets.count == 9 && cancelled.skin?.id == collection[8].id, "取消替换保留原有选择和名额")
        try shelf.importPets([collection[9]]) { _ in false }
        that(shelf.library.isFull && shelf.library.pets.count == 10, "允许第十个同名桌宠")
        rejects("存储层拒绝第十一个不同 ID") { try shelf.installPet(extra) }
        that(
            shelf.skin?.id == collection[9].id
                && !fm.fileExists(atPath: folder.appendingPathComponent(extra.id.uuidString + ".megpet").path),
            "超额不写盘也不切换")
        try shelf.importPets([collection[2]]) { _ in false }
        that(shelf.skin?.id == collection[2].id, "满额同包只切换")
        try shelf.importPets([revised]) { $0.id == collection[0].id }
        let full = try start()
        that(full.skin?.name == "豆沙" && full.library.pets.count == 10, "满额可更新并恢复选中项")
        try full.removePet(collection[3])
        that(full.library.pets.count == 9 && full.skin?.id == revised.id, "移除其他造型释放一个名额")
        try full.importPets([extra]) { _ in false }
        let refilled = try start()
        that(refilled.library.pets.count == 10 && refilled.skin?.id == extra.id, "释放后重新导入并重启")
        let surplus = folder.appendingPathComponent(collection[3].id.uuidString + ".megpet")
        try collection[3].data.write(to: surplus)
        let selected = (collection + [extra]).map(\.key).max()!
        refilled.opt.pet = selected
        let legacy = try start()
        that(legacy.skin?.key == selected, "旧版超额时保留选中的造型")
        let files = try fm.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".megpet") }
        that(legacy.library.pets.count == 10 && files.count == 11, "旧版超额文件保留在磁盘")
        try legacy.removePet(legacy.library.pets[0])
        that(legacy.library.pets.count == 10, "移除后恢复旧版未显示造型")
    }
}
