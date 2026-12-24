import AppKit
import SQLite3
import SwiftUI

enum Check {
    static var count = 0
    static func that(_ value: Bool, _ message: String) {
        guard value else {
            fputs("失败 · \(message)\n", stderr)
            exit(1)
        }
        count += 1
    }
    static func core() throws {
        let yes = that
        func play(_ events: [Activity]) -> Totals {
            var e = Engine()
            var sum = Totals()
            for (i, event) in events.enumerated() {
                let t = Double(i) * 0.1
                _ = e.advance(t)
                sum.add(e.record(event, at: t))
            }
            return sum
        }
        let k = Activity.key(.character)
        let b = Activity.key(.boundary)
        let del = Activity.key(.delete)
        let word = [k, k, k, k, k]
        yes(play(word + [b] + word + [b]).tokens == 2, "两个单词")
        yes(play(word + Array(repeating: b, count: 5)).tokens == 1, "连续五空格去重")
        yes(play(Array(repeating: b, count: 10)).tokens == 0, "空白不计")
        yes(play([k, del, b]).tokens == 0, "退空")
        yes(play([k, k, del, b]).tokens == 1, "剩余输入")
        yes(play([k, .click, b]).tokens == 0, "点击清空")
        yes(play([k, .mouse(.right), b]).tokens == 0, "右键清空")
        yes(play([k, .move(7.5), b]).distance == 7.5, "移动")
        yes(Listener.stroke(.get(9), .maskCommand) == .other, "粘贴")
        yes(Listener.stroke(.get(123), []) == .other, "方向键")
        yes(Listener.stroke(.get(40), .maskShift) == .character, "大写")
        yes(
            !Listener.acceptsKey(isRepeat: true, secure: false) && !Listener.acceptsKey(isRepeat: false, secure: true),
            "忽略重复和安全输入")
        yes(
            Listener.mouseKey(for: .leftMouseDown) == .mouseLeft
                && Listener.mouseKey(for: .rightMouseDown) == .mouseRight
                && Listener.mouseKey(for: .otherMouseDown) == .mouseOther,
            "区分鼠标左右键")
        yes(
            PhysicalKey.mouseLeft.label == "左键" && PhysicalKey.mouseRight.label == "右键"
                && PhysicalKey.mouseLeft.x != PhysicalKey.mouseRight.x,
            "左右键独立气泡和位置")
        yes(Listener.stroke(.get(49), []) == .boundary && PhysicalKey.get(36).kind == .boundary, "选词与回车")
        var e = Engine()
        _ = e.record(k, at: 0)
        yes(e.advance(5) == 0.0..<5.0 && e.advance(90) == 5.0..<30.0, "活跃区间上限与不重叠")
        yes(e.pending == 0 && e.mood(at: 90) == .sleep, "超时休眠")
        for i in 0..<100 {
            let t = Double(i) * 0.3
            _ = e.advance(t)
            _ = e.record(k, at: t)
            _ = e.record(b, at: t)
            if i == 59 { yes(e.mood(at: t) == .fast, "高速") }
        }
        yes(e.tpm == 100 && e.mood(at: 29.8) == .burn && e.combo == 100, "满载与连击")
        yes(e.popup == 100, "合并飘字")
        _ = e.advance(60)
        yes(e.tpm == 99 && e.combo == 0, "滑窗左开")
        _ = e.advance(90)
        yes(e.tpm == 0, "滑窗过期")
        for i in 0..<4 { _ = e.record(del, at: 91 + Double(i) / 10) }
        yes(e.mood(at: 91.4) == .fix, "纠错")
        _ = e.record(.scroll, at: 92)
        yes(e.mood(at: 92) == .read, "阅读")
        e.goal(at: 93)
        yes(e.mood(at: 93) == .win, "目标")
        e.suspend()
        yes(e.pending == 0 && e.combo == 0, "暂停")
        for t in stride(from: 0.0, through: 3600, by: 20) {
            _ = e.advance(t)
            _ = e.record(k, at: t)
        }
        yes(e.mood(at: 3600) == .rest, "休息提醒")
        for (l, xp, title) in Growth.anchors {
            yes(Growth(xp).level == l && Growth(xp).title == title, "等级 \(l)")
        }
        for l in 2...99 {
            let xp = Growth.required(l)
            yes(Growth(xp - 1).level == l - 1 && Growth(xp).level == l, "等级边界 \(l)")
        }
        yes(Growth(250).level == 2 && Growth(1_200_000).level == 99, "插值及满级")
        let full = Totals(tokens: 1_000_000, keys: 10000, clicks: 1000, peak: 60, combo: 20)
        yes(Badge.list(full, days: 7, bestDay: 2000, level: 99).allSatisfy(\.unlocked), "九个成就")
        yes(full.value(rate: 10000) == 10000, "估值")
        var hands = Hands()
        hands.press(.get(0), 0)
        hands.release(0, 0.04)
        hands.expire(0.159)
        yes(hands.presses.count == 1 && hands.presses[0].key.left, "A 最短按压")
        hands.expire(0.161)
        yes(hands.presses.isEmpty, "A 松开")
        hands.press(.get(56), 1)
        hands.press(.get(40), 1)
        yes(hands.presses.map(\.key.left) == [true, false], "Shift + K 双手")
        yes(PhysicalKey.get(49).width == 14 && !PhysicalKey.mouse.left, "长空格与鼠标")
        for code in [0, 1, 2, 3] { hands.press(.get(code), 1) }
        yes(hands.bubbles.count == 4, "气泡上限")
        hands.expire(30.9)
        yes(hands.presses.count == 6, "长按")
        hands.expire(31)
        yes(hands.presses.isEmpty, "丢失抬起")
        for code in [0, 40, 49, 56, -1, 53, 122, 76, 82, 86] {
            let key = code < 0 ? PhysicalKey.mouse : PhysicalKey.get(code)
            let cg = Pose(hits: [Held(key: key, down: 0)], time: 1).image()
            let bytes = CFDataGetBytePtr(cg.dataProvider!.data!)!
            let i = key.y * cg.bytesPerRow + key.x * 4
            yes(Int(bytes[i]) == ((key.left ? mintInk : goldInk) >> 16), "高亮 \(code)")
        }
        for p in Pet.allCases {
            for a in Accessory.allCases {
                for m in Mood.allCases {
                    let cg = Pose(pet: p, gear: a, mood: m, physical: false, time: 4.5).image()
                    yes(cg.width == 64 && cg.height == 56, "像素画布")
                }
            }
        }
        try bubbles()
        try persistence()
        try petPacks()
        print("通过 \(count) 项逻辑、动画与存储检查")
    }
    static func persistence() throws {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("MeGPT-Test-\(UUID()).sqlite")
        defer { try? FileManager.default.removeItem(at: temp) }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 86401)
        do {
            let db = try Ledger(path: temp.path, now: Date(timeIntervalSince1970: 86399), calendar: cal)
            db.active(86390..<86420)
            db.append(Totals(tokens: 1, keys: 3, peak: 1, combo: 1), at: 86399)
            try db.roll(now, calendar: cal)
            that(db.current.active == 20 && db.current.tokens == 0 && db.all.active == 30, "跨日活跃拆分")
            db.append(Totals(tokens: 1, clicks: 1, peak: 2), at: 86401)
            try db.save()
            db.append(Totals(tokens: 1, keys: 2, peak: 1), at: 86402)
            try db.save()
            try db.save()
        }
        let db = try Ledger(path: temp.path, now: now, calendar: cal)
        that(
            db.all.tokens == 3 && db.all.keys == 5 && db.current.peak == 2 && db.productiveDays == 2
                && db.hours[0] == 2, "重启与事务幂等")
        try db.erase()
        let empty = try Ledger(path: temp.path)
        that(empty.all == Totals(), "清除后重启")
        let model = Model(ledger: empty, defaults: nil)
        that(!model.collecting && !model.opt.intent && !model.opt.physical, "默认关闭")
        model.accept(.key(.character), at: 0)
        that(model.ledger.all.keys == 0, "未开启不处理")
        model.collecting = true
        let t = Date().timeIntervalSince1970
        model.accept(.key(.character), at: t, press: .get(0))
        model.switchApp()
        model.accept(.key(.boundary), at: t)
        that(model.hands.presses.isEmpty && model.ledger.all.tokens == 0, "切应用清除并隔离键位")
        model.secureMode(true)
        model.accept(.key(.character), at: t)
        that(model.ledger.all.keys == 2 && model.engine.pending == 0, "安全输入")
        model.secureMode(false)
        model.opt.physical = true
        model.accept(.key(.character), at: t, press: .get(0))
        model.opt.physical = false
        that(model.hands.presses.isEmpty, "关闭键位后清空")
        model.sleep()
        that(!model.collecting && model.engine.pending == 0, "休眠清空")
        let key = "MeGPT.Verify." + UUID().uuidString
        let preferences = UserDefaults(suiteName: key)!
        defer { preferences.removePersistentDomain(forName: key) }
        let first = Model(ledger: empty, defaults: preferences)
        first.opt.pet = Pet.cat.rawValue
        first.opt.gear = Accessory.bud.rawValue
        first.opt.position = "{300, 400}"
        first.opt.size = SizeChoice.huge.rawValue
        first.opt.paused = true
        first.opt.intent = true
        let second = Model(ledger: empty, defaults: preferences)
        that(
            second.pet == .cat && second.opt.paused && second.opt.intent && second.opt.position == "{300, 400}"
                && second.opt.size == SizeChoice.huge.rawValue && second.opt.gear == Accessory.bud.rawValue,
            "重启后保留角色、装饰和授权意愿")
        for previousHover in [false, true] {
            var legacy = try JSONSerialization.jsonObject(with: JSONEncoder().encode(first.opt)) as! [String: Any]
            legacy.removeValue(forKey: "experienceDisplay")
            legacy.removeValue(forKey: "statusDisplay")
            legacy["hover"] = previousHover
            preferences.set(try JSONSerialization.data(withJSONObject: legacy), forKey: "options.v1")
            let updated = Model(ledger: empty, defaults: preferences)
            let expected: BarDisplay = previousHover ? .hover : .always
            that(
                updated.opt.statusMode == expected && updated.opt.xpMode == expected && updated.pet == .cat,
                "继承旧版数据条显示习惯和角色")
            updated.opt.statusMode = .hidden
            that(updated.opt.xpMode == expected, "变更状态栏不影响经验条")
            legacy["experienceDisplay"] = BarDisplay.hidden.rawValue
            preferences.set(try JSONSerialization.data(withJSONObject: legacy), forKey: "options.v1")
            let from12 = Model(ledger: empty, defaults: preferences)
            that(from12.opt.statusMode == expected && from12.opt.xpMode == .hidden, "保留 1.2 版单独隐藏的经验条")
        }
        for status in BarDisplay.allCases {
            that(
                status.visible(hovered: false) == (status == .always)
                    && status.visible(hovered: true) == (status != .hidden), "常驻、悬停和隐藏")
            for xp in BarDisplay.allCases {
                first.opt.statusMode = status
                first.opt.xpMode = xp
                let reloaded = Model(ledger: empty, defaults: preferences)
                that(reloaded.opt.xpMode == xp && reloaded.opt.statusMode == status, "重启后独立保留经验条与状态栏选择")
                let layout = DesktopLayout(reloaded.opt)
                let space: CGFloat = (status == .hidden ? 0 : 30) + (xp == .hidden ? 0 : 20)
                that(
                    layout.panelSize.height == layout.stage.size.height + space + 2
                        && layout.anchorShift == 50 - space,
                    "只为常驻和悬停的行保留空间")
            }
        }
    }
}
func previewModel() throws -> Model {
    let store = try Ledger(path: ":memory:")
    var dice = Dice()
    for offset in -364 ... -1 where dice.next(7) > 1 {
        let tokens = dice.next(12) == 0 ? 0 : 20 + dice.next(30) * dice.next(115)
        if tokens > 0 {
            store.append(
                Totals(
                    tokens: tokens, keys: tokens * 6, clicks: tokens / 2, deletes: tokens / 5,
                    distance: Double(tokens) * 513.6, active: Double(tokens) * 7.3, peak: 46 + dice.next(43),
                    combo: 4 + dice.next(14)), at: store.day(offset).timeIntervalSince1970 + 40000)
        }
    }
    for (i, n) in [12, 0, 0, 0, 0, 0, 0, 19, 56, 107, 183, 122, 53, 90, 154, 210, 108, 72, 40, 96, 51, 30, 23, 0]
        .enumerated()
    {
        store.append(
            Totals(
                tokens: n, keys: n * 6, clicks: n / 2, deletes: n / 5, distance: Double(n) * 398.4,
                active: Double(n) * 8.8, peak: 86, combo: 17), at: store.today.timeIntervalSince1970 + Double(i * 3600)
        )
    }
    let m = Model(ledger: store, demo: true)
    for i in 0..<42 {
        let t = Date().timeIntervalSince1970 - Double(42 - i)
        _ = m.engine.advance(t)
        _ = m.engine.record(.key(.character), at: t)
        _ = m.engine.record(.key(.boundary), at: t)
    }
    _ = m.engine.advance(Date().timeIntervalSince1970 + 3)
    return m
}

@main
struct Verification {
    static func main() throws {
        if !CommandLine.arguments.contains("--render") && !CommandLine.arguments.contains("--demo") {
            try Check.core()
            return
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let model = try previewModel()
        let c = Controller(model)
        if CommandLine.arguments.contains("--demo") {
            app.delegate = c
            withExtendedLifetime(c) { app.run() }
            return
        }
        app.finishLaunching()
        let win = c.mainWindow
        let pet = c.pet
        Check.that(win.level == .normal && win.styleMask.contains([.closable, .miniaturizable, .titled]), "主窗口")
        c.updatePanel()
        Check.that(
            pet.level == .floating && pet.isVisible && !pet.isOpaque && !pet.canBecomeKey && !pet.canBecomeMain,
            "悬浮窗口不抢焦点")
        Check.that(pet.collectionBehavior.contains([.canJoinAllSpaces, .fullScreenAuxiliary]), "多桌面及辅助全屏")
        model.opt.passthrough = true
        model.opt.full = false
        c.updatePanel()
        Check.that(pet.ignoresMouseEvents && !pet.collectionBehavior.contains(.fullScreenAuxiliary), "穿透与全屏开关")
        model.opt.full = true
        model.opt.passthrough = false
        win.orderBack(nil)
        win.close()
        Check.that(!win.isVisible && pet.isVisible && !c.applicationShouldTerminateAfterLastWindowClosed(app), "独立关闭")
        win.orderBack(nil)
        Check.that(win.isVisible, "重新打开")
        model.opt.show = false
        c.updatePanel()
        Check.that(!pet.isVisible, "隐藏桌宠")
        model.opt.show = true
        c.updatePanel()
        for size in SizeChoice.allCases {
            model.opt.size = size.rawValue
            c.updatePanel()
            Check.that(pet.frame.height == CGFloat(56 * size.scale + 104), "面板尺寸")
            let original = pet.frame
            model.opt.xpMode = .hidden
            c.updatePanel()
            Check.that(
                pet.frame.height == original.height - 20 && pet.frame.maxY == original.maxY, "隐藏经验条收起底部空间，桌宠位置不动")
            model.opt.position = NSStringFromPoint(pet.savedOrigin)
            c.updatePanel()
            Check.that(pet.frame.maxY == original.maxY, "保存后不重复偏移")
            model.opt.statusMode = .hidden
            c.updatePanel()
            Check.that(
                pet.frame.height == original.height - 50 && pet.frame.maxY == original.maxY,
                "同时隐藏两栏时收起所有栏和间距")
            model.opt.position = NSStringFromPoint(pet.savedOrigin)
            model.opt.xpMode = .always
            c.updatePanel()
            Check.that(
                pet.frame.height == original.height - 30 && pet.frame.maxY == original.maxY,
                "单独显示经验条时桌宠位置不动")
            model.opt.statusMode = .hover
            c.updatePanel()
            Check.that(pet.frame == original, "悬停显示状态栏时预留位置")
            model.opt.statusMode = .always
            c.updatePanel()
            Check.that(pet.frame == original, "恢复两栏后面板位置一致")
            model.opt.position = nil
        }
        model.opt.size = SizeChoice.medium.rawValue
        c.updatePanel()
        let menu = c.makeMenu()
        c.menuNeedsUpdate(menu)
        Check.that(
            menu.item(withTitle: "切换角色")?.submenu?.items.count == 4 && menu.item(withTitle: "实时键位") != nil, "菜单功能")
        let statusMenu = menu.item(withTitle: "状态栏")!.submenu!
        let xpMenu = menu.item(withTitle: "经验条")!.submenu!
        for (index, mode) in BarDisplay.allCases.enumerated() {
            statusMenu.performActionForItem(at: index)
            Check.that(model.opt.statusMode == mode && model.opt.xpMode == .always, "菜单独立切换状态栏")
        }
        for (index, mode) in BarDisplay.allCases.enumerated() {
            xpMenu.performActionForItem(at: index)
            Check.that(model.opt.xpMode == mode && model.opt.statusMode == .hidden, "菜单独立切换经验条")
        }
        c.menuNeedsUpdate(menu)
        for name in ["状态栏", "经验条"] {
            let checked = menu.item(withTitle: name)?.submenu?.items.filter { $0.state == .on }
            Check.that(checked?.map(\.title) == ["隐藏"], "再次打开菜单时标记隐藏")
        }
        model.opt.statusMode = .always
        model.opt.xpMode = .always
        c.updatePanel()
        win.miniaturize(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        Check.that(win.isMiniaturized && pet.isVisible, "最小化仅影响主窗口")
        win.deminiaturize(nil)
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        Check.that(!win.isMiniaturized, "取消最小化")
        let dir = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["MEGPT_PREVIEW_DIR"] ?? "Previews", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        func waitForView() { RunLoop.current.run(until: Date().addingTimeInterval(0.34)) }
        func capture(_ view: NSView, _ name: String) throws {
            waitForView()
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            let bounds = view.bounds
            let rep = view.bitmapImageRepForCachingDisplay(in: bounds)!
            view.cacheDisplay(in: bounds, to: rep)
            try rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name + ".png"))
            print("已渲染 \(name) \(rep.pixelsWide) × \(rep.pixelsHigh)")
        }
        for (i, page) in Page.allCases.enumerated() {
            model.page = page
            try capture(win.contentView!, "0\(i+1)-" + page.rawValue)
        }
        try capture(pet.contentView!, "06-桌宠")
        model.opt.xpMode = .hidden
        try capture(pet.contentView!, "14-仅状态栏")
        model.opt.statusMode = .hidden
        try capture(pet.contentView!, "17-隐藏两栏")
        model.opt.xpMode = .always
        try capture(pet.contentView!, "16-仅经验条")
        model.opt.statusMode = .always
        model.opt.bubbles = .stacked
        try capture(pet.contentView!, "08-桌宠双行")
        model.page = .pets
        let pack = try PetPack.read(Check.example)
        try model.installPet(pack)
        c.menuNeedsUpdate(menu)
        let choices = menu.item(withTitle: "切换角色")!.submenu!
        let customIndex = choices.indexOfItem(withTitle: pack.name)
        Check.that(
            customIndex >= 0 && choices.items.filter { $0.state == .on }.map(\.title) == [pack.name], "自定义项唯一选中")
        choices.performActionForItem(at: 0)
        Check.that(model.skin == nil && model.pet == .robot, "菜单切回内置桌宠")
        choices.performActionForItem(at: customIndex)
        Check.that(model.skin?.id == pack.id, "菜单切回桌宠包")
        model.opt.bubbles = .split
        try capture(win.contentView!, "18-自定义桌宠")
        try capture(pet.contentView!, "19-糯米")
        var manifest = try JSONSerialization.jsonObject(with: pack.data) as! [String: Any]
        manifest["id"] = UUID().uuidString
        let twin = try PetPack.decode(JSONSerialization.data(withJSONObject: manifest))
        try model.installPet(twin)
        c.menuNeedsUpdate(menu)
        let variants = menu.item(withTitle: "切换角色")!.submenu!
        let matching = variants.items.filter { $0.title == pack.name }
        Check.that(matching.count == 2 && matching.allSatisfy { $0.image != nil }, "同名造型均显示头像")
        Check.that(
            matching.filter { $0.state == .on }.compactMap { $0.representedObject as? String } == [twin.key],
            "同名造型只选中当前 ID")
        if let index = variants.items.firstIndex(where: { $0.representedObject as? String == pack.key }) {
            variants.performActionForItem(at: index)
        }
        Check.that(model.skin?.id == pack.id, "菜单按 ID 切换同名造型")
        try model.removePet(twin)
        // Only the public demo sheet is used to populate the workshop preview.
        let names = ["麻薯", "团子", "布丁", "豆花", "奶糖", "汤圆", "芋圆", "年糕", "栗子"]
        let additions = try names.enumerated().map { index, name in
            var fields = manifest
            fields["id"] = UUID().uuidString
            fields["name"] = name
            var states = pack.states
            let face = [2, 3, 4, 5, 7, 9, 11, 12, 14][index]
            states["idle"] = [face, face, face, 1]
            fields["states"] = states
            return try PetPack.decode(JSONSerialization.data(withJSONObject: fields))
        }
        try model.importPets(additions) { _ in false }
        c.menuNeedsUpdate(menu)
        let characters = menu.item(withTitle: "切换角色")!.submenu!
        let all = characters.items.filter { !$0.isSeparatorItem }
        Check.that(all.count == 14 && all.prefix(4).map(\.title) == Pet.allCases.map(\.rawValue), "保留四个内置角色和十个自定义角色")
        model.opt.pet = model.library.pets.first!.key
        try capture(win.contentView!, "20-自定义横排")
        try Check.exerciseShelf(in: win, model: model)
        model.opt.bubbles = .stacked
        characters.performActionForItem(at: characters.numberOfItems - 1)
        try capture(win.contentView!, "21-自定义末页")
        Check.that(model.skin?.id == model.library.pets.last?.id && pet.isVisible, "从菜单切换到第十个造型")
        for custom in additions { try model.removePet(custom) }
        model.opt.pet = pack.key
        try model.removePet(pack)
        Check.that(model.skin == nil && model.pet == .robot && pet.isVisible, "移除桌宠包后悬浮窗正常")
        model.opt.bubbles = .stacked
        model.opt.pet = Pet.cat.rawValue
        try capture(win.contentView!, "12-工坊双行")
        model.opt.size = SizeChoice.small.rawValue
        c.updatePanel()
        try capture(pet.contentView!, "13-小号桌宠")
        let comparison = NSHostingView(rootView: LayoutPreview())
        let sheet = NSWindow(
            contentRect: NSRect(origin: .zero, size: comparison.fittingSize), styleMask: .borderless,
            backing: .buffered, defer: false)
        sheet.isReleasedWhenClosed = false
        sheet.contentView = comparison
        sheet.orderBack(nil)
        try capture(comparison, "09-气泡布局")
        let footer = NSHostingView(rootView: FooterPreview())
        sheet.contentView = footer
        sheet.setContentSize(footer.fittingSize)
        try capture(footer, "15-状态栏与经验条")
        sheet.orderOut(nil)
        try AnimationPreview.write(to: dir)
        print("通过 \(Check.count) 项窗口检查")
        withExtendedLifetime(c) {}
    }
}
