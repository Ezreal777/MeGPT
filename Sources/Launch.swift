import AppKit

#if !VERIFY
    @main
    struct Launch {
        static func main() {
            let app = NSApplication.shared
            app.setActivationPolicy(.regular)
            do {
                let path = try Ledger.path()
                let pets = URL(fileURLWithPath: path).deletingLastPathComponent().appendingPathComponent(
                    "Pets", isDirectory: true)
                let model = Model(ledger: try Ledger(path: path), petFolder: pets)
                let controller = Controller(model)
                app.delegate = controller
                withExtendedLifetime(controller) { app.run() }
            } catch {
                let alert = NSAlert(error: error)
                alert.messageText = "无法打开 MeGPT 统计库"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }
#endif
