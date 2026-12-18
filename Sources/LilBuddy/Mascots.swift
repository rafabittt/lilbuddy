import AppKit

/// Um personagem em pixel art: 11 x 12 pixels (cabeça/corpo 10 linhas + 2 de pernas).
/// Todos usam o mesmo tamanho e o mesmo ciclo de caminhada; muda o desenho e as cores.
struct Mascot {
    let id: String
    let name: String
    /// Letra do desenho -> cor. "." é sempre vazio.
    let palette: [Character: NSColor]
    /// 10 linhas de 11 letras.
    let head: [String]
    /// Letras que viram "buraco" no ícone da barra de menus (os olhos).
    let eyeKeys: Set<Character>

    static let width = 11
    static let height = 12

    // MARK: - Quadros

    // Pernas (2 linhas): O contorno, B corpo. Iguais para todos.
    private static let legsStepLeft = ["..OBO.OBO..", "..OOO......"]
    private static let legsTogether = ["..OOO.OOO..", "..........."]
    private static let legsStepRight = ["..OBO.OBO..", "......OOO.."]

    /// Ciclo: passo esquerdo, juntas, passo direito, juntas.
    var walkCycle: [[String]] {
        [head + Self.legsStepLeft, head + Self.legsTogether, head + Self.legsStepRight, head + Self.legsTogether]
    }
    var idle: [String] { head + Self.legsTogether }

    // MARK: - Desenho

    /// Desenha `rows` com o canto de cima à esquerda em `origin` (y para baixo).
    func drawGrid(_ rows: [String], at origin: CGPoint, pixel: CGFloat, in ctx: CGContext) {
        ctx.saveGState()
        ctx.setShouldAntialias(false)
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                guard let col = palette[ch] else { continue }
                ctx.setFillColor(col.cgColor)
                ctx.fill(CGRect(x: origin.x + CGFloat(c) * pixel, y: origin.y + CGFloat(r) * pixel, width: pixel, height: pixel))
            }
        }
        ctx.restoreGState()
    }

    /// Desenha o quadro com os pés no ponto (0,0), o corpo para "cima" (y negativo) e
    /// o personagem olhando para +x. Quem chama gira/espelha o contexto antes.
    func draw(frame rows: [String], pixel: CGFloat, in ctx: CGContext) {
        drawGrid(rows, at: CGPoint(x: -CGFloat(Self.width) / 2 * pixel, y: -CGFloat(Self.height) * pixel), pixel: pixel, in: ctx)
    }

    /// Miniatura colorida (só a cabeça) para o menu.
    func previewImage(pixel: CGFloat = 1.5) -> NSImage {
        let size = NSSize(width: CGFloat(Self.width) * pixel, height: CGFloat(head.count) * pixel)
        return NSImage(size: size, flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            self.drawGrid(self.head, at: .zero, pixel: pixel, in: ctx)
            return true
        }
    }

    /// Ícone pequeno (silhueta da cabeça, olhos vazados) para a barra de menus.
    func menuBarIcon() -> NSImage {
        let pixel: CGFloat = 1.5
        let size = NSSize(width: CGFloat(Self.width) * pixel + 1, height: CGFloat(head.count) * pixel + 1)
        let image = NSImage(size: size, flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setShouldAntialias(false)
            let ox = (size.width - CGFloat(Self.width) * pixel) / 2
            let oy = (size.height - CGFloat(self.head.count) * pixel) / 2
            func cell(_ r: Int, _ c: Int) -> CGRect {
                CGRect(x: ox + CGFloat(c) * pixel, y: oy + CGFloat(r) * pixel, width: pixel, height: pixel)
            }
            ctx.setFillColor(NSColor.black.cgColor)
            for (r, row) in self.head.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." { ctx.fill(cell(r, c)) }
            }
            ctx.setBlendMode(.clear)
            for (r, row) in self.head.enumerated() {
                for (c, ch) in row.enumerated() where self.eyeKeys.contains(ch) { ctx.fill(cell(r, c)) }
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    // MARK: - Os três personagens

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> NSColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
    }
    private static let ink = rgb(0.10, 0.09, 0.13)

    /// O original: gatinho laranja.
    static let cat = Mascot(
        id: "gatinho", name: "Gatinho",
        palette: ["O": ink, "K": ink, "B": rgb(1.00, 0.62, 0.42)],
        head: [
            ".OO.....OO.",
            ".OBO...OBO.",
            ".OBBOOOBBO.",
            "OBBBBBBBBBO",
            "OBBBBKBBKBO",
            "OBBBBKBBKBO",
            "OBBBBBBBBBO",
            "OBBBBBBBBBO",
            ".OBBBBBBBO.",
            "..OOOOOOO..",
        ],
        eyeKeys: ["K"]
    )

    /// Robozinho azul, com antena e viseira de olhos ciano.
    static let robot = Mascot(
        id: "robozinho", name: "Robozinho",
        palette: [
            "O": ink,
            "B": rgb(0.52, 0.68, 0.94),
            "A": rgb(1.00, 0.36, 0.34),   // ponta da antena
            "C": rgb(0.45, 0.96, 1.00),   // olhos
        ],
        head: [
            ".....A.....",
            ".....O.....",
            ".OOOOOOOOO.",
            "OBBBBBBBBBO",
            "OBOOOOOOOBO",
            "OBOCCOOCCBO",
            "OBOOOOOOOBO",
            "OBBBBBBBBBO",
            ".OBBBBBBBO.",
            "..OOOOOOO..",
        ],
        eyeKeys: ["C"]
    )

    /// Sapinho verde, olhos grandes em cima da cabeça.
    static let frog = Mascot(
        id: "sapinho", name: "Sapinho",
        palette: [
            "O": ink,
            "K": ink,
            "B": rgb(0.42, 0.78, 0.38),
            "L": rgb(0.86, 0.95, 0.58),   // barriga
            "W": rgb(1.00, 1.00, 1.00),   // branco do olho
            "P": rgb(1.00, 0.55, 0.62),   // bochecha
        ],
        head: [
            ".OOO...OOO.",
            "OWKWO.OWKWO",
            "OBBBOOOBBBO",
            "OBBBBBBBBBO",
            "OBBBBBBBBBO",
            "OBBPBBBBPBO",
            "OBBOOOOOBBO",
            "OBLLLLLLLBO",
            ".OLLLLLLLO.",
            "..OOOOOOO..",
        ],
        eyeKeys: ["K"]
    )

    static let all: [Mascot] = [cat, robot, frog]
    static func find(_ id: String) -> Mascot { all.first { $0.id == id } ?? cat }
}
