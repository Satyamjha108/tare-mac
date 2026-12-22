import AppKit
import Foundation

// Generates distinct icons for Tare Pocket (iOS) and Tare Droid (Android) using pure CoreGraphics.
let root = URL(fileURLWithPath: CommandLine.arguments.count >= 2 ? CommandLine.arguments[1] : ".")

enum Variant {
    case iosPocket
    case androidDroid

    var gradientStart: CGColor {
        switch self {
        case .iosPocket: return CGColor(red: 0.22, green: 0.76, blue: 0.99, alpha: 1.0) // Sky cyan
        case .androidDroid: return CGColor(red: 0.52, green: 0.95, blue: 0.42, alpha: 1.0) // Electric lime
        }
    }

    var gradientEnd: CGColor {
        switch self {
        case .iosPocket: return CGColor(red: 0.42, green: 0.36, blue: 0.98, alpha: 1.0) // Indigo
        case .androidDroid: return CGColor(red: 0.08, green: 0.78, blue: 0.65, alpha: 1.0) // Emerald teal
        }
    }

    var glowColor: CGColor {
        switch self {
        case .iosPocket: return CGColor(red: 0.34, green: 0.56, blue: 0.99, alpha: 0.26)
        case .androidDroid: return CGColor(red: 0.30, green: 0.90, blue: 0.52, alpha: 0.24)
        }
    }

    var bgTop: CGColor {
        switch self {
        case .iosPocket: return CGColor(red: 0.08, green: 0.09, blue: 0.17, alpha: 1.0)
        case .androidDroid: return CGColor(red: 0.06, green: 0.11, blue: 0.10, alpha: 1.0)
        }
    }

    var bgBottom: CGColor {
        switch self {
        case .iosPocket: return CGColor(red: 0.025, green: 0.03, blue: 0.065, alpha: 1.0)
        case .androidDroid: return CGColor(red: 0.02, green: 0.045, blue: 0.04, alpha: 1.0)
        }
    }
}

func render(variant: Variant, size: Int, fullBleed: Bool) -> Data {
    let s = CGFloat(size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: size, height: size,
        bitsPerComponent: 8, bytesPerRow: 0, space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("CGContext failed") }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let rect = fullBleed
        ? CGRect(x: 0, y: 0, width: s, height: s)
        : CGRect(x: s * 0.04, y: s * 0.04, width: s * 0.92, height: s * 0.92)
    let corner = fullBleed ? 0 : s * 0.22
    let bgPath = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    if let bg = CGGradient(colorsSpace: cs, colors: [variant.bgTop, variant.bgBottom] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(bg, start: CGPoint(x: s / 2, y: s), end: CGPoint(x: s / 2, y: 0), options: [])
    }
    if let glow = CGGradient(colorsSpace: cs, colors: [variant.glowColor, CGColor(red: 0, green: 0, blue: 0, alpha: 0)] as CFArray, locations: [0, 1]) {
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: s * 0.72, y: s * 0.76), startRadius: 0, endCenter: CGPoint(x: s * 0.72, y: s * 0.76), endRadius: s * 0.62, options: [])
    }
    ctx.restoreGState()

    let center = CGPoint(x: s * 0.5, y: s * 0.5)
    let radius = s * 0.275
    let strokeW = s * 0.078

    // Subtle track
    ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.11))
    ctx.setLineWidth(strokeW)
    ctx.strokePath()

    // Gradient reclaim arc
    ctx.saveGState()
    let endAngle: CGFloat = variant == .iosPocket ? -.pi * 0.95 : -.pi * 1.2
    ctx.addArc(center: center, radius: radius, startAngle: .pi * 0.5, endAngle: endAngle, clockwise: true)
    ctx.setLineWidth(strokeW)
    ctx.setLineCap(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    if let grad = CGGradient(colorsSpace: cs, colors: [variant.gradientStart, variant.gradientEnd] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: center.x - radius, y: center.y + radius), end: CGPoint(x: center.x + radius, y: center.y - radius), options: [])
    }
    ctx.restoreGState()

    // Center symbol: iOS = pocket pill zero-bar + subtle dot; Android = dual offset precision bars
    if variant == .iosPocket {
        let barW = s * 0.17
        let barH = max(2, s * 0.05)
        let barRect = CGRect(x: center.x - barW / 2, y: center.y - barH * 0.9, width: barW, height: barH)
        ctx.addPath(CGPath(roundedRect: barRect, cornerWidth: barH / 2, cornerHeight: barH / 2, transform: nil))
        ctx.setFillColor(CGColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 0.96))
        ctx.fillPath()

        let dotR = s * 0.032
        ctx.addEllipse(in: CGRect(x: center.x - dotR, y: center.y + barH * 0.55, width: dotR * 2, height: dotR * 2))
        ctx.setFillColor(variant.gradientStart)
        ctx.fillPath()
    } else {
        // Android Tare Droid: crisp zero-bar + subtle bottom notch antenna dots
        let barW = s * 0.18
        let barH = max(2, s * 0.048)
        let barRect = CGRect(x: center.x - barW / 2, y: center.y - barH / 2, width: barW, height: barH)
        ctx.addPath(CGPath(roundedRect: barRect, cornerWidth: barH / 2, cornerHeight: barH / 2, transform: nil))
        ctx.setFillColor(CGColor(red: 0.94, green: 1.0, blue: 0.96, alpha: 0.96))
        ctx.fillPath()

        let dotR = s * 0.028
        for dx in [-s * 0.06, s * 0.06] {
            ctx.addEllipse(in: CGRect(x: center.x + dx - dotR, y: center.y + s * 0.085 - dotR, width: dotR * 2, height: dotR * 2))
            ctx.setFillColor(variant.gradientStart)
            ctx.fillPath()
        }
    }

    guard let cg = ctx.makeImage() else { fatalError("makeImage failed") }
    guard let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { fatalError("png failed") }
    return png
}

let fm = FileManager.default

// 1. iOS Tare Pocket 1024px full-bleed (Apple requires no alpha/corner mask on AppIcon!)
let iosIconDir = root.appendingPathComponent("ios-app/Sources/Assets.xcassets/AppIcon.appiconset")
try fm.createDirectory(at: iosIconDir, withIntermediateDirectories: true)
try render(variant: .iosPocket, size: 1024, fullBleed: true)
    .write(to: iosIconDir.appendingPathComponent("AppIcon-1024.png"))

// 2. Android Tare Droid launcher icons (standard + round across densities)
let densities: [(String, Int)] = [
    ("mipmap-mdpi", 48),
    ("mipmap-hdpi", 72),
    ("mipmap-xhdpi", 96),
    ("mipmap-xxhdpi", 144),
    ("mipmap-xxxhdpi", 192)
]
for (folder, px) in densities {
    let dir = root.appendingPathComponent("android-app/app/src/main/res/\(folder)")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    try render(variant: .androidDroid, size: px, fullBleed: false)
        .write(to: dir.appendingPathComponent("ic_launcher.png"))
    try render(variant: .androidDroid, size: px, fullBleed: false)
        .write(to: dir.appendingPathComponent("ic_launcher_round.png"))
}
print("Generated Tare Pocket (iOS) and Tare Droid (Android) icons.")
