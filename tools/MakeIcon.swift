import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Draws the app icon (Pom's face on a snowy night-blue tile) at every size iconutil needs.
func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let outline = rgb(0x2B2440)

func draw(_ c: CGContext, _ s: CGFloat) {
    let k = s / 1024
    c.scaleBy(x: k, y: k)
    // Rounded night tile
    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState(); c.addPath(tile); c.clip()
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [rgb(0x3D4C8F), rgb(0x1B2A5C)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(grad, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    // Snowflakes
    var seed: UInt64 = 7
    for _ in 0..<46 {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        let x = CGFloat(seed >> 33 % 1000) / 1000 * 824 + 100
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        let y = CGFloat(seed >> 33 % 1000) / 1000 * 824 + 100
        let r = CGFloat(5 + (seed >> 20) % 9)
        c.setFillColor(rgb(0xF6FBFF, 0.85)); c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }
    // Snowy ground
    c.setFillColor(rgb(0xF6FBFF)); c.fillEllipse(in: CGRect(x: -100, y: -260, width: 1224, height: 520))
    c.restoreGState()

    func fillStroke(_ p: CGPath, _ fill: CGColor, _ w: CGFloat = 16) {
        c.addPath(p); c.setFillColor(fill); c.fillPath()
        c.addPath(p); c.setStrokeColor(outline); c.setLineWidth(w); c.setLineJoin(.round); c.strokePath()
    }
    // Head
    fillStroke(CGPath(ellipseIn: CGRect(x: 262, y: 230, width: 500, height: 480), transform: nil), rgb(0xF6FBFF))
    c.setFillColor(rgb(0xC9DDF2, 0.7)); c.fillEllipse(in: CGRect(x: 300, y: 250, width: 420, height: 120))
    // Scarf (red/white stripes)
    let scarf = CGPath(roundedRect: CGRect(x: 250, y: 205, width: 524, height: 92), cornerWidth: 40, cornerHeight: 40, transform: nil)
    fillStroke(scarf, rgb(0xE23B3B))
    c.saveGState(); c.addPath(scarf); c.clip(); c.setFillColor(rgb(0xFFF4E6))
    for x in stride(from: 260.0, to: 780, by: 76) { c.fill(CGRect(x: x, y: 205, width: 30, height: 92)) }
    c.restoreGState()
    c.addPath(scarf); c.setStrokeColor(outline); c.setLineWidth(16); c.strokePath()
    // Beanie
    let hat = CGMutablePath()
    hat.move(to: CGPoint(x: 300, y: 600)); hat.addQuadCurve(to: CGPoint(x: 724, y: 600), control: CGPoint(x: 512, y: 900))
    hat.closeSubpath()
    fillStroke(hat, rgb(0xE23B3B))
    fillStroke(CGPath(roundedRect: CGRect(x: 278, y: 566, width: 468, height: 76), cornerWidth: 34, cornerHeight: 34, transform: nil), rgb(0xFFF4E6))
    fillStroke(CGPath(ellipseIn: CGRect(x: 458, y: 774, width: 108, height: 108), transform: nil), rgb(0xFFF4E6))
    // Eyes and cheeks
    for x in [412.0, 612.0] {
        c.setFillColor(rgb(0x2E2A33)); c.fillEllipse(in: CGRect(x: x - 30, y: 455, width: 60, height: 70))
        c.setFillColor(rgb(0xFFFFFF)); c.fillEllipse(in: CGRect(x: x - 12, y: 495, width: 20, height: 20))
        c.setFillColor(rgb(0xFF9AA8, 0.6)); c.fillEllipse(in: CGRect(x: x + (x < 512 ? -70 : 10), y: 380, width: 60, height: 36))
    }
    // Carrot nose
    let nose = CGMutablePath()
    nose.move(to: CGPoint(x: 500, y: 450)); nose.addLine(to: CGPoint(x: 690, y: 410)); nose.addLine(to: CGPoint(x: 500, y: 400)); nose.closeSubpath()
    fillStroke(nose, rgb(0xFF8A2B), 12)
    // Coal smile
    for (i, a) in stride(from: -0.9, through: 0.9, by: 0.3).enumerated() {
        let x = 512 + sin(a) * 120, y = 395 - cos(a) * 90 + 50
        let r: CGFloat = i == 0 || i == 6 ? 12 : 15
        c.setFillColor(rgb(0x2E2A33)); c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }
}

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(ctx, CGFloat(px))
        let name = "icon_\(base)x\(base)\(scale == 2 ? "@2x" : "").png"
        let dest = CGImageDestinationCreateWithURL(out.appendingPathComponent(name) as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
        CGImageDestinationFinalize(dest)
    }
}
print("icons → \(out.path)")
