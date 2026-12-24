import AppKit
import Carbon.HIToolbox

// Only a listen-only tap. Never call the text, pasteboard, window or application identity APIs.
final class Listener {
    weak var model: Model?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    var running: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }
    func start(_ model: Model) -> Bool {
        guard CGPreflightListenEventAccess() else { return false }
        self.model = model
        let types: [CGEventType] = [
            .keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .leftMouseUp, .rightMouseUp, .otherMouseUp, .mouseMoved, .leftMouseDragged, .rightMouseDragged,
            .otherMouseDragged, .scrollWheel,
        ]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard
            let port = CGEvent.tapCreate(
                tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                eventsOfInterest: mask,
                callback: { _, type, event, context in
                    if let context {
                        Unmanaged<Listener>.fromOpaque(context).takeUnretainedValue().receive(type, event)
                    }
                    return Unmanaged.passUnretained(event)
                }, userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }
        tap = port
        source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        return running
    }
    func stop() {
        if let port = tap {
            CGEvent.tapEnable(tap: port, enable: false)
            CFMachPortInvalidate(port)
        }
        if let s = source { CFRunLoopRemoveSource(CFRunLoopGetMain(), s, .commonModes) }
        tap = nil
        source = nil
    }
    deinit { stop() }
    static func stroke(_ key: PhysicalKey, _ flags: CGEventFlags) -> Stroke {
        let modifiers: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate]
        return flags.intersection(modifiers).isEmpty ? key.kind : .other
    }
    static func acceptsKey(isRepeat: Bool, secure: Bool) -> Bool { !isRepeat && !secure }
    static func mouseKey(for type: CGEventType) -> PhysicalKey? {
        switch type {
        case .leftMouseDown, .leftMouseUp: return .mouseLeft
        case .rightMouseDown, .rightMouseUp: return .mouseRight
        case .otherMouseDown, .otherMouseUp: return .mouseOther
        default: return nil
        }
    }
    private func receive(_ type: CGEventType, _ event: CGEvent) {
        guard let m = model, m.collecting else { return }
        let t = Date().timeIntervalSince1970
        func field(_ f: CGEventField) -> Int { Int(event.getIntegerValueField(f)) }
        switch type {
        case .keyDown, .keyUp, .flagsChanged:
            guard !IsSecureEventInputEnabled() else {
                m.secureMode(true)
                return
            }
            if m.secure { m.secureMode(false) }
            guard Self.acceptsKey(isRepeat: field(.keyboardEventAutorepeat) != 0, secure: m.secure) else { return }
            let code = field(.keyboardEventKeycode)
            if type == .keyUp {
                m.lift(code, at: t)
                return
            }
            let key = PhysicalKey.get(code)
            if type == .flagsChanged {
                // Side-specific bits from IOLLEvent.h keep left/right modifiers independent.
                let bits: [Int: UInt64] = [
                    56: 2, 60: 4, 59: 1, 62: 0x2000, 58: 0x20, 61: 0x40, 55: 8, 54: 0x10,
                    57: CGEventFlags.maskAlphaShift.rawValue, 63: CGEventFlags.maskSecondaryFn.rawValue,
                ]
                guard let bit = bits[code] else { return }
                if event.flags.rawValue & bit == 0 {
                    m.lift(code, at: t)
                    return
                }
            }
            m.accept(.key(Self.stroke(key, event.flags)), at: t, press: key)
            if code == 57 { m.lift(code, at: t) }
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            if let key = Self.mouseKey(for: type), let button = key.mouseButton {
                m.accept(.mouse(button), at: t, press: key)
            }
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            if let key = Self.mouseKey(for: type) { m.lift(key.code, at: t) }
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            let dx = Double(field(.mouseEventDeltaX))
            let dy = Double(field(.mouseEventDeltaY))
            if dx != 0 || dy != 0 {
                m.gaze = dx < 0 ? -2 : (dx > 0 ? 2 : 0)
                m.accept(.move(hypot(dx, dy)), at: t)
            }
        case .scrollWheel: m.accept(.scroll, at: t)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            m.interrupted()
        default: break
        }
    }
}
