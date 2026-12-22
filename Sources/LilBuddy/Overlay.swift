import AppKit
import QuartzCore

/// Janela sem borda, transparente e que deixa o mouse passar direto.
final class OverlayWindow: NSWindow {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true            // clique atravessa: nunca atrapalha a barra de menus
        isReleasedWhenClosed = false
        // Um degrau acima da barra de menus e dos ícones dela.
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // O macOS empurra janelas para fora da barra de menus; aqui queremos ficar colados no topo.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Desenha o bichinho andando pelo contorno do notch.
final class MascotView: NSView {
    var path: EdgePath?
    var notchInView: CGRect = .zero
    var showDebug = false
    var mascot: Mascot = .cat {
        didSet { needsDisplay = true }
    }

    // Tamanho de cada "pixel" da arte, em pontos.
    static let pixel: CGFloat = 1.5
    // Folga em volta do notch dentro da janela (cabe o bichinho de pé na lateral e embaixo).
    static var margin: CGFloat { ceil(CGFloat(Mascot.height) * pixel) + 4 }

    private let speed: CGFloat = 26          // pontos por segundo
    private let stride: CGFloat = 3.2        // pontos andados por quadro de caminhada
    private let pauseAtEnds: Double = 0.9    // segundos parado em cada ponta

    private var position: CGFloat = 0
    private var direction: CGFloat = 1
    private var traveled: CGFloat = 0
    private var pauseLeft: Double = 0
    private var lastTick: CFTimeInterval = 0
    private var timer: Timer?
    private var isRunning = false

    /// "Reduzir movimento" ligado nos Ajustes do Sistema: o bichinho fica parado, sem timer.
    var isStill = false {
        didSet {
            guard oldValue != isStill else { return }
            updateTimer()
            needsDisplay = true
        }
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    func setPath(_ newPath: EdgePath, notch: CGRect) {
        let ratio = path.map { $0.length > 0 ? position / $0.length : 0 } ?? 0.15
        path = newPath
        notchInView = notch
        position = newPath.length * ratio
        lastDirty = nil
        needsDisplay = true
    }

    func start() {
        isRunning = true
        updateTimer()
    }

    private func updateTimer() {
        guard isRunning, !isStill else {
            timer?.invalidate()
            timer = nil
            return
        }
        guard timer == nil else { return }
        lastTick = CACurrentMediaTime()
        let t = Timer(timeInterval: 1.0 / 20.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        isRunning = false
        updateTimer()
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = min(now - lastTick, 0.1)
        lastTick = now
        guard let path = path, path.length > 0 else { return }

        if pauseLeft > 0 {
            pauseLeft -= dt
        } else {
            let step = speed * CGFloat(dt)
            position += direction * step
            traveled += step
            if position >= path.length {
                position = path.length; direction = -1; pauseLeft = pauseAtEnds
            } else if position <= 0 {
                position = 0; direction = 1; pauseLeft = pauseAtEnds
            }
        }
        invalidateSprite()
    }

    /// Redesenha só a área do bichinho (antes e depois de andar), não a janela toda.
    private func invalidateSprite() {
        guard let path = path, !showDebug else { needsDisplay = true; return }
        let p = path.sample(at: position).point
        let r = ceil(CGFloat(Mascot.height) * Self.pixel) + 3
        let now = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
        setNeedsDisplay(now.union(lastDirty ?? now))
        lastDirty = now
    }
    private var lastDirty: CGRect?

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let path = path else { return }

        if showDebug {
            ctx.setStrokeColor(NSColor.systemRed.cgColor)
            ctx.setLineWidth(1)
            ctx.stroke(bounds.insetBy(dx: 0.5, dy: 0.5))
            ctx.setStrokeColor(NSColor.systemGreen.cgColor)
            ctx.stroke(notchInView)
        }

        let s = path.sample(at: position)

        // Gira o desenho em passos de 45°: nos cantos o bichinho "vira" em saltos, como pixel art.
        let angle = atan2(s.normal.y, s.normal.x)
        let snapped = (angle / (.pi / 4)).rounded() * (.pi / 4)
        let n = CGPoint(x: cos(snapped), y: sin(snapped))
        let down = CGPoint(x: -n.x, y: -n.y)                 // dos pés para o corpo, ao contrário
        let t = CGPoint(x: n.y, y: -n.x)                     // direção "para frente" nesse giro
        let forward = CGPoint(x: t.x * direction, y: t.y * direction)

        // Caminhada: quadro troca a cada `stride` pontos andados; parado = pose neutra.
        let rows: [String]
        if isStill || pauseLeft > 0 {
            rows = mascot.idle
        } else {
            let cycle = mascot.walkCycle
            rows = cycle[Int(traveled / stride) % cycle.count]
        }

        ctx.saveGState()
        // Arredonda para o pixel da tela: a arte fica nítida e sem tremer.
        let scale = window?.backingScaleFactor ?? 2
        let px = (s.point.x * scale).rounded() / scale
        let py = (s.point.y * scale).rounded() / scale
        ctx.concatenate(CGAffineTransform(a: forward.x, b: forward.y, c: down.x, d: down.y, tx: px, ty: py))
        mascot.draw(frame: rows, pixel: Self.pixel, in: ctx)
        ctx.restoreGState()
    }
}

/// Motivos para esconder o bichinho. Basta um para ele sumir; ele volta quando não sobra nenhum.
enum SuspendReason { case screenAsleep, highCPU }

/// Cuida da janela: acha o notch, posiciona a janela em volta dele e reage a mudanças de tela.
final class OverlayController {
    private let window = OverlayWindow()
    private let view = MascotView()
    private(set) var current: NotchInfo?
    private var suspended: Set<SuspendReason> = []
    private var isShown = false

    var isSuspended: Bool { !suspended.isEmpty }

    init(debug: Bool, mascot: Mascot) {
        view.showDebug = debug
        view.mascot = mascot
        window.contentView = view
    }

    var isStill: Bool { view.isStill }
    func setStill(_ on: Bool) { view.isStill = on }

    func setMascot(_ mascot: Mascot) { view.mascot = mascot }

    func setSuspended(_ reason: SuspendReason, _ on: Bool) {
        let before = suspended
        if on { suspended.insert(reason) } else { suspended.remove(reason) }
        guard before != suspended else { return }
        // Tela dormindo: some na hora. CPU alta: some e volta com um fade suave.
        updateVisibility(animated: reason == .highCPU)
    }

    func rebuild() {
        guard let info = NotchDetector.detect() else {
            current = nil
            hide(animated: false)
            return
        }
        current = info

        let m = MascotView.margin
        let frame = CGRect(
            x: info.rect.minX - m,
            y: info.rect.maxY - (info.rect.height + m),   // topo da janela = topo da tela
            width: info.rect.width + 2 * m,
            height: info.rect.height + m
        )
        window.setFrame(frame, display: false)
        view.frame = CGRect(origin: .zero, size: frame.size)

        // O notch dentro da janela (view com y para baixo; topo da janela = topo da tela).
        let notchInView = CGRect(x: m, y: 0, width: info.rect.width, height: info.rect.height)
        view.setPath(EdgePath(notch: notchInView, cornerRadius: 9, endInset: ceil(CGFloat(Mascot.width) * MascotView.pixel / 2) + 1), notch: notchInView)

        updateVisibility(animated: false)
    }

    private func updateVisibility(animated: Bool) {
        if suspended.isEmpty && current != nil { show(animated: animated) } else { hide(animated: animated) }
    }

    private func show(animated: Bool) {
        if isShown && window.isVisible { return }
        isShown = true
        window.alphaValue = animated ? 0 : 1
        window.orderFrontRegardless()
        view.start()
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.5
                window.animator().alphaValue = 1
            }
        }
    }

    private func hide(animated: Bool) {
        guard isShown || window.isVisible else { return }
        isShown = false
        let finish = { [weak self] in
            guard let self = self, !self.isShown else { return }   // pode ter voltado no meio do fade
            self.view.stop()
            self.window.orderOut(nil)
        }
        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.5
                window.animator().alphaValue = 0
            }, completionHandler: finish)
        } else {
            finish()
        }
    }
}
