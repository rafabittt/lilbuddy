import AppKit

/// Gera uma folha PNG com os 3 mascotes (quadros da caminhada) em fundo escuro (como o notch)
/// e em fundo claro (como um papel de parede claro). Uso: `LilBuddy --snapshot arquivo.png`.
enum Snapshot {
    static func writeSheet(to path: String) {
        let mascots = Mascot.all
        let pixel: CGFloat = 9
        let frameW = CGFloat(Mascot.width) * pixel
        let frameH = CGFloat(Mascot.height) * pixel
        let gap: CGFloat = 14, pad: CGFloat = 28
        let cols = 4                                   // os 4 quadros do ciclo de passos
        let cardW = CGFloat(cols) * frameW + CGFloat(cols - 1) * gap + 2 * pad
        let cardH = frameH + 2 * pad
        let titleH: CGFloat = 54
        let margin: CGFloat = 30
        let rowH = titleH + cardH * 2 + 12 + 26
        let width = Int(cardW + 2 * margin)
        let height = Int(CGFloat(mascots.count) * rowH + 2 * margin - 0)

        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0),
              let nsctx = NSGraphicsContext(bitmapImageRep: rep) else { return }
        let cg = nsctx.cgContext
        cg.translateBy(x: 0, y: CGFloat(height))
        cg.scaleBy(x: 1, y: -1)                          // y para baixo
        let flipped = NSGraphicsContext(cgContext: cg, flipped: true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = flipped

        NSColor(srgbRed: 0.96, green: 0.96, blue: 0.97, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 26, weight: .semibold), .foregroundColor: NSColor(white: 0.1, alpha: 1)]

        for (i, m) in mascots.enumerated() {
            let top = margin + CGFloat(i) * rowH
            NSAttributedString(string: "\(i + 1). \(m.name)", attributes: titleAttrs)
                .draw(at: CGPoint(x: margin, y: top + 4))

            let backgrounds: [(NSColor, CGFloat)] = [
                (NSColor(srgbRed: 0.04, green: 0.04, blue: 0.05, alpha: 1), top + titleH),
                (NSColor(srgbRed: 0.90, green: 0.89, blue: 0.84, alpha: 1), top + titleH + cardH + 12),
            ]
            for (bg, y) in backgrounds {
                let card = NSBezierPath(roundedRect: NSRect(x: margin, y: y, width: cardW, height: cardH), xRadius: 16, yRadius: 16)
                bg.setFill()
                card.fill()
                for (f, rows) in m.walkCycle.enumerated() {
                    let x = margin + pad + CGFloat(f) * (frameW + gap)
                    m.drawGrid(rows, at: CGPoint(x: x, y: y + pad), pixel: pixel, in: cg)
                }
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
            print("Imagem salva: \(path)")
        }
    }
}
