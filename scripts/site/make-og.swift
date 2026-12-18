// Share images for the website (1200 x 630): docs/assets/og.jpg (English) and og-pt.jpg.
//   swift scripts/site/make-og.swift
import AppKit

func make(_ title: String, _ sub: String, _ out: String) {
    let W = 1200, H = 630
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(srgbRed: 0.965, green: 0.945, blue: 0.914, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: W, height: H).fill()
    // Menu bar strip with the notch, like the top of a MacBook screen.
    NSColor(srgbRed: 0.914, green: 0.890, blue: 0.847, alpha: 1).setFill()
    NSRect(x: 0, y: H - 44, width: W, height: 44).fill()
    NSColor(srgbRed: 0.04, green: 0.04, blue: 0.05, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: W/2 - 150, y: H - 64, width: 300, height: 90), xRadius: 18, yRadius: 18).fill()
    if let icon = NSImage(contentsOfFile: "Resources/AppIcon-1024.png") {
        icon.draw(in: NSRect(x: 70, y: 135, width: 380, height: 380))
    }
    let ink = NSColor(srgbRed: 0.11, green: 0.10, blue: 0.13, alpha: 1)
    let para = NSMutableParagraphStyle(); para.lineSpacing = 2
    (title as NSString).draw(in: NSRect(x: 490, y: 370, width: 650, height: 90), withAttributes: [
        .font: NSFont.systemFont(ofSize: 64, weight: .bold), .foregroundColor: ink, .paragraphStyle: para])
    (sub as NSString).draw(in: NSRect(x: 492, y: 250, width: 640, height: 110), withAttributes: [
        .font: NSFont.systemFont(ofSize: 30, weight: .regular), .foregroundColor: NSColor(white: 0.36, alpha: 1), .paragraphStyle: para])
    ("by rafabittt" as NSString).draw(at: NSPoint(x: 492, y: 190), withAttributes: [
        .font: NSFont.systemFont(ofSize: 24, weight: .semibold), .foregroundColor: NSColor(srgbRed: 0.64, green: 0.26, blue: 0.06, alpha: 1)])
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.88])!.write(to: URL(fileURLWithPath: out))
    print("✓ \(out)")
}

make("LilBuddy", "A tiny pixel-art pet that lives in your MacBook's notch. Free and open source.", "docs/assets/og.jpg")
make("LilBuddy", "Um bichinho em pixel art que mora no notch do MacBook. Grátis e open source.", "docs/assets/og-pt.jpg")
