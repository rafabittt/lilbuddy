import Foundation
import ServiceManagement

/// Preferências simples (UserDefaults) e o "abrir ao ligar o Mac".
enum Settings {
    private static let d = UserDefaults.standard

    static func registerDefaults() {
        d.register(defaults: ["mascot": Mascot.cat.id, "pauseOnHighCPU": true, "loginItemSetUp": false])
    }

    static var mascotID: String {
        get { d.string(forKey: "mascot") ?? Mascot.cat.id }
        set { d.set(newValue, forKey: "mascot") }
    }
    /// Pausar o bichinho quando o Mac estiver com a CPU muito alta.
    static var pauseOnHighCPU: Bool {
        get { d.bool(forKey: "pauseOnHighCPU") }
        set { d.set(newValue, forKey: "pauseOnHighCPU") }
    }
    /// Já tentamos ligar o "abrir ao ligar" na primeira abertura? (Depois disso, só o menu muda.)
    static var loginItemSetUp: Bool {
        get { d.bool(forKey: "loginItemSetUp") }
        set { d.set(newValue, forKey: "loginItemSetUp") }
    }
}

enum LoginItem {
    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static var isEnabled: Bool { status == .enabled }
    static var needsApproval: Bool { status == .requiresApproval }

    @discardableResult
    static func set(_ on: Bool) -> Bool {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return true
        } catch {
            NSLog("LilBuddy: login item (\(on ? "ligar" : "desligar")) falhou: \(error.localizedDescription)")
            return false
        }
    }

    /// Primeira abertura: liga o "abrir ao ligar o Mac". Depois disso a escolha é do menu.
    static func setUpOnFirstLaunch() {
        guard !Settings.loginItemSetUp else { return }
        Settings.loginItemSetUp = true
        if status != .enabled { set(true) }   // inclui .notFound: o macOS só conhece o app depois do primeiro registro
    }

    static var statusText: String {
        switch status {
        case .enabled: return "ligado"
        case .notRegistered: return "desligado"
        case .requiresApproval: return "precisa de aprovação em Ajustes do Sistema"
        case .notFound: return "app não encontrado"
        @unknown default: return "desconhecido"
        }
    }
}

enum SMAppServiceHelper {
    static func openLoginItemsSettings() { SMAppService.openSystemSettingsLoginItems() }
}
