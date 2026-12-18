import Foundation
import Darwin
import LilBuddyCore

/// Mede o uso total da CPU do Mac (todos os núcleos juntos, como o Monitor de Atividade).
final class CPUMonitor {
    private var previous: (busy: UInt64, total: UInt64)?

    /// Uso de 0 a 100 desde a última chamada (nil na primeira, que só guarda a referência).
    func sample() -> Double? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let user = UInt64(info.cpu_ticks.0), system = UInt64(info.cpu_ticks.1)
        let idle = UInt64(info.cpu_ticks.2), nice = UInt64(info.cpu_ticks.3)
        let busy = user + system + nice
        let total = busy + idle
        defer { previous = (busy, total) }
        guard let p = previous, total > p.total else { return nil }
        return Double(busy - p.busy) / Double(total - p.total) * 100
    }
}

/// Vigia a CPU e avisa quando passa do limite (e quando volta ao normal).
/// As regras (média de 3 s, pausa em 85%, volta abaixo de 80%) estão em `CPUPauseRule`.
final class LoadGuard {
    private var rule = CPUPauseRule()
    var pauseAt: Double { rule.pauseAt }
    var resumeBelow: Double { rule.resumeBelow }

    /// Chamado com true ao pausar e false ao voltar.
    var onChange: ((Bool) -> Void)?
    var enabled = true {
        didSet { if !enabled { notify(rule.release()) } }
    }
    var isHigh: Bool { rule.isHigh }
    /// Média recente (0–100).
    var usage: Double { rule.usage }

    private let monitor = CPUMonitor()
    private var timer: Timer?

    func start() {
        guard timer == nil else { return }
        _ = monitor.sample()   // referência inicial
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// Depois que o Mac dorme, as leituras antigas não valem.
    func reset() {
        _ = monitor.sample()
        notify(rule.reset())
    }

    private func notify(_ change: Bool?) {
        if let change { onChange?(change) }
    }

    private func tick() {
        guard let value = monitor.sample() else { return }
        if enabled {
            notify(rule.add(value))
        } else {
            // Desligada: só mede, para o menu mostrar a CPU; nunca pausa.
            if rule.add(value) == true { _ = rule.release() }
        }
    }
}
