import AppKit

/// Onde fica o notch (ou um notch "virtual", se esta tela não tiver).
struct NotchInfo {
    /// Retângulo do notch em coordenadas globais do AppKit (origem embaixo à esquerda).
    var rect: CGRect
    var screen: NSScreen
    /// true = notch de verdade (lido da área segura da tela); false = estimado.
    var isReal: Bool
}

enum NotchDetector {
    static func detect() -> NotchInfo? {
        // 1) Notch de verdade: a tela tem área segura no topo (só telas com notch têm).
        let withNotch = NSScreen.screens.filter { $0.safeAreaInsets.top > 0 }
        if let screen = withNotch.first(where: isBuiltIn) ?? withNotch.first {
            let frame = screen.frame
            let height = screen.safeAreaInsets.top
            // As duas áreas livres ao lado do notch; o que sobra no meio é o notch.
            // Uso só as larguras (e não as posições) para não depender do sistema de coordenadas.
            let left = screen.auxiliaryTopLeftArea ?? .zero
            let right = screen.auxiliaryTopRightArea ?? .zero
            var width = frame.width - left.width - right.width
            var minX = frame.minX + left.width
            if left.width == 0 || right.width == 0 || width <= 0 {
                // Plano B: notch centralizado com largura típica.
                width = 185
                minX = frame.midX - width / 2
            }
            let rect = CGRect(x: minX, y: frame.maxY - height, width: width, height: height)
            return NotchInfo(rect: rect, screen: screen, isReal: true)
        }

        // 2) Sem notch (Mac de mesa, tela externa): notch "virtual" no meio da barra de menus,
        //    para o bichinho ter uma borda para andar.
        guard let screen = NSScreen.screens.first(where: isBuiltIn) ?? NSScreen.main ?? NSScreen.screens.first else {
            return nil
        }
        let frame = screen.frame
        let menuBar = max(24, frame.maxY - screen.visibleFrame.maxY)
        let width: CGFloat = 185
        let rect = CGRect(x: frame.midX - width / 2, y: frame.maxY - menuBar, width: width, height: menuBar)
        return NotchInfo(rect: rect, screen: screen, isReal: false)
    }

    private static func isBuiltIn(_ screen: NSScreen) -> Bool {
        guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else {
            return false
        }
        return CGDisplayIsBuiltin(id) != 0
    }
}
