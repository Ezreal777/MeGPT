import AppKit
import SwiftUI

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    var openDashboard: (() -> Void)?
    var savePosition: ((NSPoint) -> Void)?
    var shortcut: NSMenu?
    private var anchorShift: CGFloat = 0
    var savedOrigin: NSPoint { NSPoint(x: frame.minX, y: frame.minY - anchorShift) }
    init() {
        super.init(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isReleasedWhenClosed = false
        animationBehavior = .none
        isExcludedFromWindowsMenu = true
    }
    func configure(_ model: Model, reset: Bool = false) {
        let o = model.opt
        collectionBehavior = [
            .canJoinAllSpaces, .stationary, .ignoresCycle, o.full ? .fullScreenAuxiliary : .fullScreenNone,
        ]
        ignoresMouseEvents = o.passthrough
        let layout = DesktopLayout(o)
        let size = layout.panelSize
        anchorShift = layout.anchorShift
        let primary = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1024, height: 720)
        let pos =
            reset
            ? nil
            : o.position.map { value in
                let anchor = NSPointFromString(value)
                return NSPoint(x: anchor.x, y: anchor.y + anchorShift)
            }
        let screen =
            pos.flatMap { pt in NSScreen.screens.first(where: { $0.frame.contains(pt) }) }?.visibleFrame ?? primary
        var origin = pos ?? NSPoint(x: screen.maxX - size.width - 32, y: screen.minY + 26 + anchorShift)
        origin.x = max(screen.minX, min(origin.x, screen.maxX - size.width))
        origin.y = max(screen.minY, min(origin.y, screen.maxY - size.height))
        setFrame(NSRect(origin: origin, size: size), display: true)
        if o.show { orderFrontRegardless() } else { orderOut(nil) }
    }
    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            if event.clickCount >= 2 {
                openDashboard?()
                return
            }
            performDrag(with: event)
            savePosition?(savedOrigin)
        case .rightMouseDown:
            if let menu = shortcut, let view = contentView { NSMenu.popUpContextMenu(menu, with: event, for: view) }
        default: super.sendEvent(event)
        }
    }
}
struct PetFooter: View {
    let layout: DesktopLayout
    let hovered: Bool
    let growth: Growth
    let status: String
    let tokens: Int

    var body: some View {
        VStack(spacing: DesktopLayout.gap) {
            if layout.statusMode.visible(hovered: hovered) {
                HStack(spacing: 6) {
                    Text("Lv.\(growth.level)").mono(11).foregroundStyle(Color.sun)
                    Text(status).textStyle(11, .paper)
                    Spacer(minLength: 0)
                    Text(num(tokens)).mono(12).foregroundStyle(Color.sea).lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .padding(.horizontal, 10)
                .frame(width: layout.footerWidth, height: DesktopLayout.statusHeight)
                .surface(10, Color.night.opacity(0.94))
            }
            if layout.xpMode.visible(hovered: hovered) {
                HStack(spacing: 7) {
                    Text("XP").mono(9, .heavy).foregroundStyle(Color.iris)
                    Meter(fraction: growth.progress, color: .iris, count: 22).scaleEffect(y: 0.75)
                }
                .padding(.horizontal, 10)
                .frame(width: layout.footerWidth, height: DesktopLayout.xpHeight)
                .surface(8, Color.night.opacity(0.94))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("本级经验进度")
                .accessibilityValue("\(Int(growth.progress * 100))%")
            }
        }
        .frame(width: layout.footerWidth, height: layout.footerHeight, alignment: .top)
    }
}

struct DesktopPet: View {
    @ObservedObject var model: Model
    weak var panel: PetPanel?
    var body: some View {
        let layout = DesktopLayout(model.opt)
        let watchesHover = layout.statusMode == .hover || layout.xpMode == .hover
        VStack(spacing: DesktopLayout.gap) {
            LivePet(model: model, layout: layout.stage)
            if layout.footerHeight > 0 {
                TimelineView(.periodic(from: .now, by: watchesHover ? 0.12 : 0.5)) { _ in
                    let hovered = watchesHover && (panel?.frame.contains(NSEvent.mouseLocation) ?? false)
                    PetFooter(
                        layout: layout, hovered: hovered, growth: model.growth, status: model.status,
                        tokens: model.ledger.current.tokens)
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let model: Model
    let mainWindow: NSWindow
    let pet = PetPanel()
    private var status: NSStatusItem?
    private var statusTimer: Timer?
    private var lastTotal = -1
    init(_ model: Model) {
        self.model = model
        mainWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 936, height: 658),
            styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        super.init()
        let window = mainWindow
        window.title = model.demo ? "MeGPT · 模拟预览" : "MeGPT"
        window.titleVisibility = model.demo ? .visible : .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(Color.night)
        window.appearance = NSAppearance(named: .darkAqua)
        window.level = .normal
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Root(model: model))
        window.center()
        if !model.demo { _ = window.setFrameAutosaveName("MeGPT.Main") }
        let floatingContent = NSHostingView(rootView: DesktopPet(model: model, panel: pet))
        floatingContent.sizingOptions = []
        pet.contentView = floatingContent
        pet.shortcut = makeMenu()
        pet.openDashboard = { [weak self] in self?.showPanel() }
        pet.savePosition = { [weak model] pt in model?.opt.position = NSStringFromPoint(pt) }
        model.changed = { [weak self] in
            DispatchQueue.main.async { [weak self] in self?.updatePanel() }
        }
        model.resetPosition = { [weak self] in
            self?.model.opt.position = nil
            self?.updatePanel()
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(updatePanel), name: NSApplication.didChangeScreenParametersNotification,
            object: nil)
    }
    @objc func updatePanel() { pet.configure(model) }
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupBar()
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status?.menu = makeMenu()
        status?.button?.image = NSImage(cgImage: Pose.portrait(), size: NSSize(width: 24, height: 18))
        status?.button?.imagePosition = .imageLeading
        updateStatus()
        statusTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.updateStatus()
        }
        model.start()
        updatePanel()
        if !CommandLine.arguments.contains("--background") { bringForward() }
    }
    func updateStatus() {
        let n = model.ledger.current.tokens
        if n != lastTotal {
            status?.button?.title = " " + num(n)
            lastTotal = n
        }
        status?.button?.toolTip = "MeGPT · \(model.status) · 今日 \(num(n)) H-Token"
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        bringForward()
        return true
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        model.shutdown()
        statusTimer?.invalidate()
    }
    @objc func bringForward() {
        if mainWindow.isMiniaturized { mainWindow.deminiaturize(nil) }
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc func showPanel() {
        model.page = .dashboard
        bringForward()
    }
    @objc func toggle() { model.toggle() }
    @objc func togglePet() { model.opt.show.toggle() }
    @objc func toggleKeys() { model.opt.physical.toggle() }
    @objc func togglePass() { model.opt.passthrough.toggle() }
    @objc func setStatusDisplay(_ sender: NSMenuItem) {
        guard let mode = BarDisplay(rawValue: sender.title) else { return }
        model.opt.statusMode = mode
    }
    @objc func setExperienceDisplay(_ sender: NSMenuItem) {
        guard let mode = BarDisplay(rawValue: sender.title) else { return }
        model.opt.xpMode = mode
    }
    @objc func pick(_ sender: NSMenuItem) {
        if let key = sender.representedObject as? String { model.opt.pet = key }
    }
    @objc func settings() {
        model.page = .settings
        bringForward()
    }
    func makeMenu() -> NSMenu {
        let m = NSMenu()
        m.delegate = self
        return m
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            item.target = self
            return item
        }
        _ = add("打开算力面板", #selector(showPanel))
        _ = add(model.action, #selector(toggle))
        menu.addItem(.separator())
        let characters = NSMenu()
        func addCharacter(_ name: String, key: String, icon: NSImage? = nil) {
            let i = characters.addItem(withTitle: name, action: #selector(pick), keyEquivalent: "")
            i.target = self
            i.representedObject = key
            i.image = icon
            i.state = key == (model.skin?.key ?? model.pet.rawValue) ? .on : .off
        }
        for p in Pet.allCases { addCharacter(p.rawValue, key: p.rawValue) }
        if !model.library.pets.isEmpty {
            characters.addItem(.separator())
            for p in model.library.pets { addCharacter(p.name, key: p.key, icon: p.menuIcon) }
        }
        let item = NSMenuItem(title: "切换角色", action: nil, keyEquivalent: "")
        item.submenu = characters
        menu.addItem(item)
        _ = add(model.opt.show ? "隐藏桌宠" : "显示桌宠", #selector(togglePet))
        func addDisplayMenu(_ title: String, _ selection: BarDisplay, _ action: Selector) {
            let submenu = NSMenu(title: title)
            for mode in BarDisplay.allCases {
                let option = submenu.addItem(withTitle: mode.rawValue, action: action, keyEquivalent: "")
                option.target = self
                option.state = selection == mode ? .on : .off
            }
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
        }
        addDisplayMenu("状态栏", model.opt.statusMode, #selector(setStatusDisplay))
        addDisplayMenu("经验条", model.opt.xpMode, #selector(setExperienceDisplay))
        add("实时键位", #selector(toggleKeys)).state = model.opt.physical ? .on : .off
        add("鼠标穿透", #selector(togglePass)).state = model.opt.passthrough ? .on : .off
        menu.addItem(.separator())
        _ = add("设置…", #selector(settings), ",")
        menu.addItem(withTitle: "完全退出 MeGPT", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            .target = NSApp
    }
    func setupBar() {
        let bar = NSMenu()
        func sub(_ title: String) -> NSMenu {
            let item = NSMenuItem()
            let m = NSMenu(title: title)
            bar.addItem(item)
            item.submenu = m
            return m
        }
        let app = sub("MeGPT")
        app.addItem(withTitle: "设置…", action: #selector(settings), keyEquivalent: ",").target = self
        app.addItem(withTitle: "隐藏 MeGPT", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "完全退出 MeGPT", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = sub("编辑")
        for (title, s, k) in [
            ("剪切", "cut:", "x"), ("拷贝", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
        ] {
            edit.addItem(withTitle: title, action: NSSelectorFromString(s), keyEquivalent: k)
        }
        let win = sub("窗口")
        win.addItem(withTitle: "打开算力面板", action: #selector(showPanel), keyEquivalent: "1").target = self
        win.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        win.addItem(withTitle: "关闭", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = bar
        NSApp.windowsMenu = win
    }
}
