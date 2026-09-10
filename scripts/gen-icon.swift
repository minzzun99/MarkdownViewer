import AppKit

// Generates Markpad's app icon PNGs into the given output directory.
// Usage: swift scripts/gen-icon.swift <outDir>

func drawIcon(size s: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: s, height: s))
    image.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus(); return image
    }

    // Background — flat indigo rounded square
    let inset = s * 0.06
    let bg = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let r = s * 0.225
    ctx.addPath(CGPath(roundedRect: bg, cornerWidth: r, cornerHeight: r, transform: nil))
    ctx.setFillColor(CGColor(red: 0.29, green: 0.31, blue: 0.85, alpha: 1))
    ctx.fillPath()

    // Markdown mark: "M" + down arrow, single white stroke
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.setLineWidth(s * 0.07)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    let cx = s * 0.5, cy = s * 0.5
    let mW = s * 0.28, mH = s * 0.20
    let mLeft = cx - s * 0.235
    let mTop = cy + mH * 0.55
    let mBot = cy - mH * 0.45

    ctx.move(to: CGPoint(x: mLeft, y: mBot))
    ctx.addLine(to: CGPoint(x: mLeft, y: mTop))
    ctx.addLine(to: CGPoint(x: mLeft + mW * 0.5, y: cy - mH * 0.05))
    ctx.addLine(to: CGPoint(x: mLeft + mW, y: mTop))
    ctx.addLine(to: CGPoint(x: mLeft + mW, y: mBot))
    ctx.strokePath()

    let aX = cx + s * 0.22
    let aTop = cy + mH * 0.55
    let aBot = cy - mH * 0.60
    ctx.move(to: CGPoint(x: aX, y: aTop))
    ctx.addLine(to: CGPoint(x: aX, y: aBot))
    ctx.move(to: CGPoint(x: aX - s * 0.06, y: aBot + s * 0.075))
    ctx.addLine(to: CGPoint(x: aX, y: aBot))
    ctx.addLine(to: CGPoint(x: aX + s * 0.06, y: aBot + s * 0.075))
    ctx.strokePath()

    image.unlockFocus()
    return image
}

func savePNG(_ image: NSImage, to path: String) {
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: path))
}

let outDir = CommandLine.arguments[1]
for sz in [16, 32, 64, 128, 256, 512, 1024] {
    savePNG(drawIcon(size: CGFloat(sz)), to: "\(outDir)/icon_\(sz).png")
    print("icon_\(sz).png")
}
