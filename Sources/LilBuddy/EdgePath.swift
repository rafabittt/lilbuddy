import AppKit

/// O caminho que o bichinho percorre: o contorno do notch (desce pela esquerda,
/// cruza por baixo, sobe pela direita). Coordenadas da view (y cresce para baixo).
struct EdgePath {
    struct Sample {
        var point: CGPoint
        /// Direção da caminhada (vetor unitário).
        var tangent: CGPoint
        /// Aponta para fora do notch (onde fica a cabeça do bichinho).
        var normal: CGPoint
    }

    private(set) var points: [CGPoint] = []
    private var cumulative: [CGFloat] = []
    var length: CGFloat { cumulative.last ?? 0 }

    /// `notch`: retângulo do notch em coordenadas da view (topo = y 0).
    init(notch: CGRect, cornerRadius: CGFloat, endInset: CGFloat = 0) {
        let r = min(cornerRadius, notch.height - 1, notch.width / 2)
        let step: CGFloat = 0.5
        var pts: [CGPoint] = []

        func line(from a: CGPoint, to b: CGPoint) {
            let d = hypot(b.x - a.x, b.y - a.y)
            let n = max(1, Int(d / step))
            for i in 0..<n {
                let t = CGFloat(i) / CGFloat(n)
                pts.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
            }
        }
        func arc(center: CGPoint, from a0: CGFloat, to a1: CGFloat) {
            let n = max(2, Int(abs(a1 - a0) * r / step))
            for i in 0..<n {
                let a = a0 + (a1 - a0) * CGFloat(i) / CGFloat(n)
                pts.append(CGPoint(x: center.x + r * cos(a), y: center.y + r * sin(a)))
            }
        }

        // `endInset`: as pontas do caminho ficam um pouco abaixo do topo da tela,
        // para o bichinho (que tem largura) não ficar cortado quando para ali.
        let minX = notch.minX, maxX = notch.maxX, bottom = notch.maxY, top = notch.minY + endInset
        line(from: CGPoint(x: minX, y: top), to: CGPoint(x: minX, y: bottom - r))
        // Canto inferior esquerdo (y para baixo: ângulos crescem no sentido horário na tela).
        arc(center: CGPoint(x: minX + r, y: bottom - r), from: .pi, to: .pi / 2)
        line(from: CGPoint(x: minX + r, y: bottom), to: CGPoint(x: maxX - r, y: bottom))
        arc(center: CGPoint(x: maxX - r, y: bottom - r), from: .pi / 2, to: 0)
        line(from: CGPoint(x: maxX, y: bottom - r), to: CGPoint(x: maxX, y: top))
        pts.append(CGPoint(x: maxX, y: top))

        points = pts
        var acc: CGFloat = 0
        cumulative = [0]
        for i in 1..<pts.count {
            acc += hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
            cumulative.append(acc)
        }
    }

    /// Ponto, direção e "para fora" a `s` pontos do começo (preso entre 0 e o comprimento).
    func sample(at s: CGFloat) -> Sample {
        let s = min(max(s, 0), length)
        // Busca binária pelo segmento.
        var lo = 0, hi = cumulative.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if cumulative[mid] <= s { lo = mid } else { hi = mid }
        }
        let a = points[lo], b = points[hi]
        let seg = max(cumulative[hi] - cumulative[lo], 0.0001)
        let t = (s - cumulative[lo]) / seg
        let p = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)

        // Direção suavizada: olha um pouco à frente e atrás, para não tremer nos cantos.
        let ahead = point(at: s + 3), behind = point(at: s - 3)
        var tx = ahead.x - behind.x, ty = ahead.y - behind.y
        let len = max(hypot(tx, ty), 0.0001)
        tx /= len; ty /= len
        return Sample(point: p, tangent: CGPoint(x: tx, y: ty), normal: CGPoint(x: -ty, y: tx))
    }

    private func point(at s: CGFloat) -> CGPoint {
        let s = min(max(s, 0), length)
        var lo = 0, hi = cumulative.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if cumulative[mid] <= s { lo = mid } else { hi = mid }
        }
        let a = points[lo], b = points[hi]
        let seg = max(cumulative[hi] - cumulative[lo], 0.0001)
        let t = (s - cumulative[lo]) / seg
        return CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}
