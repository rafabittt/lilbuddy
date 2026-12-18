import Foundation

/// Quando o bichinho some por causa da CPU alta. Só números, sem interface, para os
/// testes poderem conferir as regras.
///
/// - Usa a média das últimas 3 leituras (uma por segundo), para um pico curto não pausar à toa.
/// - Pausa quando a média chega a `pauseAt` (precisa de 3 leituras).
/// - Só volta quando a média cai abaixo de `resumeBelow` (histerese: entre os dois, fica como está).
public struct CPUPauseRule: Equatable {
    public let pauseAt: Double
    public let resumeBelow: Double
    public let window: Int
    public private(set) var recent: [Double] = []
    public private(set) var isHigh = false

    public init(pauseAt: Double = 85, resumeBelow: Double = 80, window: Int = 3) {
        self.pauseAt = pauseAt
        self.resumeBelow = resumeBelow
        self.window = window
    }

    /// Média recente (0–100).
    public var usage: Double { recent.isEmpty ? 0 : recent.reduce(0, +) / Double(recent.count) }

    /// Junta uma leitura. Devolve true ao pausar, false ao voltar, nil se nada mudou.
    public mutating func add(_ value: Double) -> Bool? {
        recent.append(value)
        if recent.count > window { recent.removeFirst(recent.count - window) }
        if !isHigh, recent.count == window, usage >= pauseAt {
            isHigh = true
            return true
        }
        if isHigh, usage < resumeBelow {
            isHigh = false
            return false
        }
        return nil
    }

    /// Esquece as leituras (depois que o Mac dorme) e solta a pausa. Devolve false se estava em pausa.
    public mutating func reset() -> Bool? {
        recent.removeAll()
        return release()
    }

    /// Solta a pausa sem esquecer as leituras (pausa automática desligada).
    public mutating func release() -> Bool? {
        guard isHigh else { return nil }
        isHigh = false
        return false
    }
}
