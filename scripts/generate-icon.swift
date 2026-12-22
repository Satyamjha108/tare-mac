import AppKit
import Foundation

// Generates a crisp 1024x1024 macOS rounded-square iconset for Tare using pure CoreGraphics.
guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: swift generate-icon.swift <output-iconset-dir>\n", stderr)
    exit(1)
}

let outputDir = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.removeItem(at: outputDir)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Could not create CGContext")
    }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // macOS icon safe inset & squircle-like rounded rect
    let inset = s * 0.08
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let corner = s * 0.205
    let bgPath = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)

    // Deep obsidian gradient backdrop
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let bgColors = [
        CGColor(red: 0.085, green: 0.115, blue: 0.165, alpha: 1.0),
        CGColor(red: 0.032, green: 0.042, blue: 0.062, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: s * 0.5, y: s), end: CGPoint(x: s * 0.5, y: 0), options: [])
    }

    // Subtle radial emerald glow at top-right
    let glowColors = [
        CGColor(red: 0.14, green: 0.85, blue: 0.62, alpha: 0.22),
        CGColor(red: 0.14, green: 0.85, blue: 0.62, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0, 1]) {
        ctx.drawRadialGradient(
            glow,
            startCenter: CGPoint(x: s * 0.72, y: s * 0.76),
            startRadius: 0,
            endCenter: CGPoint(x: s * 0.72, y: s * 0.76),
            endRadius: s * 0.55,
            options: []
        )
    }
    ctx.restoreGState()

    // Subtle outer hairline border
    ctx.addPath(bgPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
    ctx.setLineWidth(max(1, s * 0.012))
    ctx.strokePath()

    // Track ring
    let center = CGPoint(x: s * 0.5, y: s * 0.5)
    let radius = s * 0.255
    let strokeW = s * 0.072
    ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.10))
    ctx.setLineWidth(strokeW)
    ctx.strokePath()

    // Reclaim emerald-cyan gradient arc (subtracting dead weight!)
    ctx.saveGState()
    ctx.addArc(center: center, radius: radius, startAngle: .pi * 0.5, endAngle: -.pi * 1.12, clockwise: true)
    ctx.setLineWidth(strokeW)
    ctx.setLineCap(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    let arcColors = [
        CGColor(red: 0.15, green: 0.86, blue: 0.62, alpha: 1.0),
        CGColor(red: 0.20, green: 0.74, blue: 0.98, alpha: 1.0)
    ] as CFArray
    if let arcGrad = CGGradient(colorsSpace: colorSpace, colors: arcColors, locations: [0, 1]) {
        ctx.drawLinearGradient(
            arcGrad,
            start: CGPoint(x: center.x - radius, y: center.y + radius),
            end: CGPoint(x: center.x + radius, y: center.y - radius),
            options: []
        )
    }
    ctx.restoreGState()

    // Center precision zero-bar (symbolizing "tare = zero out dead weight")
    let barW = s * 0.165
    let barH = max(2, s * 0.048)
    let barRect = CGRect(x: center.x - barW / 2, y: center.y - barH / 2, width: barW, height: barH)
    let barPath = CGPath(roundedRect: barRect, cornerWidth: barH / 2, cornerHeight: barH / 2, transform: nil)
    ctx.addPath(barPath)
    ctx.setFillColor(CGColor(red: 0.94, green: 0.98, blue: 0.99, alpha: 0.95))
    ctx.fillPath()

    guard let cgImage = ctx.makeImage() else {
        fatalError("Could not build CGImage")
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("Could not encode PNG")
    }
    return png
}

let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (filename, px) in sizes {
    let data = renderIcon(size: px)
    try data.write(to: outputDir.appendingPathComponent(filename))
}
print("Generated iconset at \(outputDir.path)")
