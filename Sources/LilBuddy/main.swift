import AppKit
import LilBuddyCore

/// App de barra de menus (sem ícone no Dock): um bichinho em pixel art que anda pelo notch.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var overlay: OverlayController!
    private var statusItem: NSStatusItem!
    private let loadGuard = LoadGuard()
    private let debug = CommandLine.arguments.contains("--debug")

    private var statusLine: NSMenuItem!
    private var mascotItems: [NSMenuItem] = []
    private var autoPauseItem: NSMenuItem!
    private var loginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Só uma cópia por vez: se já está rodando, esta sai.
        if let id = Bundle.main.bundleIdentifier {
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
                .filter { $0 != NSRunningApplication.current }
            if !others.isEmpty { NSApp.terminate(nil); return }
        }

        NSApp.setActivationPolicy(.accessory)   // sem Dock
        Settings.registerDefaults()
        StarPrompt.noteLaunch()
        Updates.shared.start()
        LoginItem.setUpOnFirstLaunch()

        let mascot = Mascot.find(Settings.mascotID)
        overlay = OverlayController(debug: debug, mascot: mascot)
        overlay.setStill(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        setUpStatusItem(mascot: mascot)
        overlay.rebuild()

        // CPU alta: o bichinho some sozinho e volta quando o Mac se acalma.
        loadGuard.enabled = Settings.pauseOnHighCPU
        loadGuard.onChange = { [weak self] high in self?.overlay.setSuspended(.highCPU, high) }
        loadGuard.start()

        let nc = NotificationCenter.default
        nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.overlay.rebuild()
        }
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.overlay.setStill(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        }
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.overlay.setSuspended(.screenAsleep, true)
            }
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.loadGuard.reset()
                self?.overlay.setSuspended(.screenAsleep, false)
                self?.overlay.rebuild()
            }
        }
    }

    // MARK: - Menu

    private func setUpStatusItem(mascot: Mascot) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = mascot.menuBarIcon()
        statusItem.button?.toolTip = "LilBuddy"

        let menu = NSMenu()
        menu.delegate = self

        statusLine = NSMenuItem(title: "LilBuddy", action: nil, keyEquivalent: "")
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())

        let header = NSMenuItem(title: "Mascote", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for (i, m) in Mascot.all.enumerated() {
            let item = NSMenuItem(title: m.name, action: #selector(pickMascot(_:)), keyEquivalent: "\(i + 1)")
            item.keyEquivalentModifierMask = []
            item.target = self
            item.tag = i
            item.image = m.previewImage(pixel: 1.5)
            mascotItems.append(item)
            menu.addItem(item)
        }
        menu.addItem(.separator())

        autoPauseItem = NSMenuItem(title: "Pausar quando o Mac estiver sobrecarregado", action: #selector(toggleAutoPause), keyEquivalent: "")
        autoPauseItem.target = self
        menu.addItem(autoPauseItem)

        loginItem = NSMenuItem(title: "Abrir ao ligar o Mac", action: #selector(toggleLogin), keyEquivalent: "")
        loginItem.target = self
        menu.addItem(loginItem)

        menu.addItem(.separator())
        let update = NSMenuItem(title: "Procurar atualizações…", action: #selector(checkForUpdates), keyEquivalent: "")
        update.target = self
        update.isHidden = !Updates.shared.isAvailable
        menu.addItem(update)
        let signature = NSMenuItem(title: "LilBuddy · by rafabittt", action: #selector(openDeveloperPage), keyEquivalent: "")
        signature.target = self
        signature.toolTip = "github.com/rafabittt"
        menu.addItem(signature)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Sair do LilBuddy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        statusItem.menu = menu
    }

    /// Atualiza textos e marcas toda vez que o menu abre.
    func menuNeedsUpdate(_ menu: NSMenu) {
        let cpu = Int(loadGuard.usage.rounded())
        if !loadGuard.enabled {
            statusLine.title = "Pausa automática desligada"
        } else if loadGuard.isHigh {
            statusLine.title = "Em pausa: CPU em \(cpu)% (volta abaixo de \(Int(loadGuard.resumeBelow))%)"
        } else {
            statusLine.title = "\(overlay.isStill ? "Parado" : "Andando") · CPU em \(cpu)%"
        }
        let current = Settings.mascotID
        for (i, item) in mascotItems.enumerated() {
            item.state = Mascot.all[i].id == current ? .on : .off
        }
        autoPauseItem.state = loadGuard.enabled ? .on : .off
        autoPauseItem.title = "Pausar com a CPU acima de \(Int(loadGuard.pauseAt))%"

        loginItem.state = LoginItem.isEnabled ? .on : .off
        loginItem.title = LoginItem.needsApproval ? "Abrir ao ligar o Mac (aprovar em Ajustes do Sistema…)" : "Abrir ao ligar o Mac"
    }

    func menuDidClose(_ menu: NSMenu) {
        StarPrompt.showIfDue { true }
    }

    @objc private func checkForUpdates() { Updates.shared.checkForUpdates() }

    @objc private func openDeveloperPage() { NSWorkspace.shared.open(Developer.profile) }

    /// "Procurar atualizações…" fica apagado enquanto o Sparkle está ocupado.
    @objc func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        menuItem.action == #selector(checkForUpdates) ? Updates.shared.canCheck : true
    }

    @objc private func pickMascot(_ sender: NSMenuItem) {
        let m = Mascot.all[sender.tag]
        Settings.mascotID = m.id
        overlay.setMascot(m)
        statusItem.button?.image = m.menuBarIcon()
    }

    @objc private func toggleAutoPause() {
        Settings.pauseOnHighCPU.toggle()
        loadGuard.enabled = Settings.pauseOnHighCPU
    }

    @objc private func toggleLogin() {
        if LoginItem.needsApproval {
            SMAppServiceHelper.openLoginItemsSettings()
        } else {
            LoginItem.set(!LoginItem.isEnabled)
        }
    }
}

// MARK: - Diagnóstico pela linha de comando

let args = CommandLine.arguments
if args.contains("--print-notch") {
    _ = NSApplication.shared
    for (i, s) in NSScreen.screens.enumerated() {
        print("tela \(i): frame=\(s.frame) safeAreaTop=\(s.safeAreaInsets.top) esquerda=\(String(describing: s.auxiliaryTopLeftArea)) direita=\(String(describing: s.auxiliaryTopRightArea))")
    }
    if let n = NotchDetector.detect() {
        print("notch (\(n.isReal ? "real" : "virtual")): \(n.rect)")
    } else {
        print("nenhuma tela encontrada")
    }
    exit(0)
}
if args.contains("--print-status") {
    print("abrir ao ligar: \(LoginItem.statusText)")
    if args.contains("--login-on") { print("registrar: \(LoginItem.set(true))  -> \(LoginItem.statusText)") }
    if args.contains("--login-off") { print("desligar: \(LoginItem.set(false))  -> \(LoginItem.statusText)") }
    let m = CPUMonitor()
    _ = m.sample()
    for _ in 0..<3 {
        Thread.sleep(forTimeInterval: 1)
        if let v = m.sample() { print("CPU: \(String(format: "%.1f", v))%") }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count {
    _ = NSApplication.shared
    Snapshot.writeSheet(to: args[i + 1])
    exit(0)
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.run()
