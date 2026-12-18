// Draws the LilBuddy app icon (the cat's head on a cream background) as a 1024 px PNG.
//   swift scripts/make-icon.swift Resources/AppIcon-1024.png && scripts/make-icon.sh
import AppKit

func c(_ h: UInt32) -> CGColor { CGColor(srgbRed: CGFloat((h>>16)&255)/255, green: CGFloat((h>>8)&255)/255, blue: CGFloat(h&255)/255, alpha: 1) }
let ink = c(0x1A1721)
// Same drawing as `Mascot.cat` in Sources/LilBuddy/Mascots.swift.
let palette: [Character: CGColor] = ["O": ink, "K": ink, "B": c(0xFF9E6B)]
let head = [".OO.....OO.", ".OBO...OBO.", ".OBBOOOBBO.", "OBBBBBBBBBO", "OBBBBKBBKBO",
            "OBBBBKBBKBO", "OBBBBBBBBBO", "OBBBBBBBBBO", ".OBBBBBBBO.", "..OOOOOOO.."]

let S: CGFloat = 1024
let box = CGRect(x: 100, y: 100, width: 824, height: 824)
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// Rounded square with a soft shadow, filled with a cream gradient.
let shape = CGPath(roundedRect: box, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: CGColor(gray: 0, alpha: 0.3))
ctx.addPath(shape); ctx.setFillColor(ink); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(shape); ctx.clip()
let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [c(0xFFF4E4), c(0xFFD9B8)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])

// The cat's head, 54 px per pixel, centered.
let px: CGFloat = 54, left = S/2 - 5.5*px, top = S/2 + 5*px
ctx.setShouldAntialias(false)
for (r, row) in head.enumerated() {
    for (col, ch) in row.enumerated() {
        guard let color = palette[ch] else { continue }
        ctx.setFillColor(color)
        ctx.fill(CGRect(x: left + CGFloat(col)*px, y: top - CGFloat(r+1)*px, width: px, height: px))
    }
}
ctx.restoreGState()

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon-1024.png"
try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("✓ \(out)")
