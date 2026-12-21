import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

enum Page: String, CaseIterable, Identifiable {
    case dashboard = "算力面板"
    case history = "历史记录"
    case pets = "桌宠工坊"
    case badges = "成就"
    case settings = "设置"
    var id: Self { self }
    var symbol: String {
        ["square.grid.2x2.fill", "clock.arrow.circlepath", "pawprint.fill", "trophy.fill", "gearshape.fill"][
            Self.allCases.firstIndex(of: self)!]
    }
}
enum SizeChoice: String, CaseIterable, Identifiable {
    case small = "小"
    case medium = "中"
    case large = "大"
    case huge = "特大"
    var id: Self { self }
    var scale: Int { Self.allCases.firstIndex(of: self)! + 2 }
}
enum BarDisplay: String, Codable, CaseIterable {
    case always = "常驻"
    case hover = "悬停显示"
    case hidden = "隐藏"

    func visible(hovered: Bool) -> Bool {
        self == .always || (self == .hover && hovered)
    }
}
struct Options: Codable {
    var intent = false, paused = false, show = true, passthrough = false, floats = true, full = true, physical = false
    var goal = 2000, rate = 10000.0
    var pet = Pet.robot.rawValue, gear = Accessory.plain.rawValue, size = SizeChoice.medium.rawValue
    var position: String?
    // Optional to keep 1.0 preferences readable.
    var bubbles: BubbleLayout?
    // Read the shared pre-1.2 preference only for rows without their own setting.
    private var hover: Bool?
    private var legacyMode: BarDisplay { hover == true ? .hover : .always }
    private var statusDisplay: BarDisplay?
    private var experienceDisplay: BarDisplay?
    var statusMode: BarDisplay {
        get { statusDisplay ?? legacyMode }
        set { statusDisplay = newValue }
    }
    var xpMode: BarDisplay {
        get { experienceDisplay ?? legacyMode }
        set { experienceDisplay = newValue }
    }
}
final class Model: ObservableObject {
    let ledger: Ledger
    let listener = Listener()
    let demo: Bool
    let defaults: UserDefaults?
    @Published private(set) var library: PetLibrary
    @Published var page = Page.dashboard
    @Published var opt: Options {
        didSet {
            if !opt.physical { hands = Hands() }
            if let d = defaults { d.set(try? JSONEncoder().encode(opt), forKey: "options.v1") }
            changed?()
        }
    }
    @Published var issue = ""
    @Published var allowed = false
    @Published var collecting = false
    @Published var secure = false
    @Published var revision = 0
    var engine = Engine(), hands = Hands(), gaze = 0
    var changed: (() -> Void)?, resetPosition: (() -> Void)?
    var timer: Timer?
    private var lastTick = 0.0, lastFlush = 0.0, lastCheck = 0.0
    private var sleeping = false, began = 0.0
    private var waitingForGrant = false
    var growth: Growth { Growth(ledger.all.tokens) }
    var badges: [Badge] {
        Badge.list(ledger.all, days: ledger.productiveDays, bestDay: ledger.bestDay, level: growth.level)
    }
    var skin: PetSkin? { library.pets.first { $0.key == opt.pet } }
    var pet: Pet { Pet(rawValue: opt.pet) ?? skin?.theme.base ?? .robot }
    var petName: String { skin?.name ?? pet.rawValue }
    func installPet(_ pet: PetSkin) throws {
        try importPets([pet]) { _ in true }
    }
    func importPets(_ incoming: [PetSkin], confirmReplacement: (PetSkin) -> Bool) throws {
        try library.validateImport(incoming)
        // Ask about every replacement before writing any part of a selection.
        let changes = incoming.filter { pet in
            !library.pets.contains { $0.id == pet.id && $0.data == pet.data }
        }
        for pet in changes {
            if let old = library.pets.first(where: { $0.id == pet.id }), !confirmReplacement(old) { return }
        }
        for pet in changes { try library.install(pet) }
        if let selected = incoming.last { opt.pet = selected.key }
    }
    func removePet(_ pet: PetSkin) throws {
        try library.remove(pet.id)
        if opt.pet == pet.key { opt.pet = Pet.robot.rawValue }
    }
    var gear: Accessory {
        let g = Accessory(rawValue: opt.gear) ?? .plain
        return g.level <= growth.level ? g : .plain
    }
    var live: Bool { collecting && !secure }
    var mood: Mood {
        if !collecting || secure { return .paused }
        if demo { return .work }
        let t = Date().timeIntervalSince1970
        if engine.lastActivity == nil && t - began >= 90 { return .sleep }
        return engine.mood(at: t)
    }
    var status: String {
        secure
            ? "安全输入" : (collecting ? mood.rawValue : (opt.intent && opt.paused ? "已暂停" : (opt.intent ? "待授权" : "未开启")))
    }
    var action: String {
        collecting ? "暂停统计" : (opt.paused && opt.intent ? "恢复统计" : (opt.intent && !allowed ? "前往授权" : "开启统计"))
    }
    var login: Bool { !demo && SMAppService.mainApp.status == .enabled }
    init(ledger: Ledger, demo: Bool = false, defaults: UserDefaults? = .standard, petFolder: URL? = nil) {
        self.ledger = ledger
        self.demo = demo
        self.defaults = demo ? nil : defaults
        let saved =
            self.defaults?.data(forKey: "options.v1").flatMap { try? JSONDecoder().decode(Options.self, from: $0) }
            ?? Options()
        opt = saved
        library = PetLibrary(folder: demo ? nil : petFolder, selectedKey: saved.pet)
        if demo {
            allowed = true
            collecting = true
            opt.intent = true
            opt.physical = true
        }
    }
    func start() {
        if !demo {
            allowed = CGPreflightListenEventAccess()
            if opt.intent && !opt.paused && allowed { resume() }
            let center = NSWorkspace.shared.notificationCenter
            center.addObserver(
                self, selector: #selector(switchApp), name: NSWorkspace.didActivateApplicationNotification, object: nil
            )
            center.addObserver(self, selector: #selector(sleep), name: NSWorkspace.willSleepNotification, object: nil)
            center.addObserver(self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
            center.addObserver(
                self, selector: #selector(sleep), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
            center.addObserver(
                self, selector: #selector(wake), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        }
        let clock = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() }
        timer = clock
        RunLoop.main.add(clock, forMode: .common)
    }
    func tick() {
        let now = Date()
        let t = now.timeIntervalSince1970
        hands.expire(t)
        if !demo {
            if collecting { secureMode(IsSecureEventInputEnabled()) }
            ledger.active(engine.advance(t))
            if abs(t - lastCheck) >= 1 {
                lastCheck = t
                let grant = CGPreflightListenEventAccess()
                if allowed != grant { allowed = grant }
                if collecting && (!grant || !listener.running) { interrupted() }
                if !collecting && opt.intent && !opt.paused && grant && !sleeping { resume() }
                do { try ledger.roll(now) } catch { report(error) }
            }
            if abs(t - lastFlush) >= 5 {
                save()
                lastFlush = t
            }
        }
        if abs(t - lastTick) >= 0.5 {
            lastTick = t
            revision &+= 1
        }
    }
    func accept(_ event: Activity, at t: Double, press: PhysicalKey? = nil) {
        guard collecting && !sleeping else { return }
        if case .key = event, secure { return }
        if !ledger.calendar.isDate(Date(timeIntervalSince1970: t), inSameDayAs: ledger.today) {
            do { try ledger.roll(Date(timeIntervalSince1970: t)) } catch { report(error) }
        }
        ledger.active(engine.advance(t))
        let delta = engine.record(event, at: t)
        ledger.append(delta, at: t)
        if delta.tokens > 0 && ledger.current.tokens == opt.goal { engine.goal(at: t) }
        if opt.physical, let key = press { hands.press(key, t) }
    }
    func lift(_ code: Int, at t: Double) { if opt.physical { hands.release(code, t) } }
    func secureMode(_ on: Bool) {
        guard on != secure else { return }
        secure = on
        switchApp()
    }
    @objc func switchApp() {
        engine.clearPending()
        hands = Hands()
        gaze = 0
    }
    @objc func sleep() {
        sleeping = true
        suspended()
    }
    @objc func wake() {
        sleeping = false
        lastCheck = 0
        tick()
    }
    func report(_ e: Error) { issue = "统计存储失败，\(e.localizedDescription)" }
    func save() { do { try ledger.save() } catch { report(error) } }
    func suspended() {
        listener.stop()
        ledger.active(engine.advance(Date().timeIntervalSince1970))
        engine.suspend()
        hands = Hands()
        secure = false
        collecting = false
        save()
    }
    func interrupted() {
        suspended()
        allowed = CGPreflightListenEventAccess()
        if !allowed { issue = "输入监控权限已撤销，统计已停止。请重新授权。" }
    }
    func shutdown() {
        timer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        suspended()
    }
    func resume() {
        guard !demo, !sleeping, !collecting, allowed, opt.intent, !opt.paused else { return }
        listener.stop()
        if listener.start(self) {
            collecting = true
            began = Date().timeIntervalSince1970
            waitingForGrant = false
            issue = ""
            secureMode(IsSecureEventInputEnabled())
        } else {
            opt.paused = true
            issue = "无法启动只读监听。请检查输入监控授权，并完全退出后重新打开 MeGPT。"
        }
    }
    func toggle() {
        if demo {
            collecting.toggle()
            opt.paused = !collecting
            return
        }
        if collecting {
            opt.paused = true
            suspended()
            return
        }
        opt.intent = true
        opt.paused = false
        allowed = CGPreflightListenEventAccess()
        if allowed {
            resume()
        } else if waitingForGrant {
            permissions()
        } else {
            waitingForGrant = true
            allowed = CGRequestListenEventAccess()
            if allowed { resume() } else { permissions() }
        }
    }
    func permissions() {
        guard !demo else { return }
        NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }
    func stop() {
        opt.intent = false
        opt.paused = false
        waitingForGrant = false
        suspended()
    }
    func erase() {
        do {
            try ledger.erase()
            engine = Engine()
            hands = Hands()
            opt.gear = Accessory.plain.rawValue
            revision &+= 1
        } catch { report(error) }
    }
    func setLogin(_ value: Bool) {
        guard !demo else { return }
        do {
            if value { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { issue = "无法更新登录项，\(error.localizedDescription)" }
        revision &+= 1
    }
}
