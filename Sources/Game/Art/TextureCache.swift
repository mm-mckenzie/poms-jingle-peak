import SpriteKit
import CoreGraphics

/// Draws art once with CoreGraphics at 2× and caches the texture by key.
final class TextureCache {
    static let shared = TextureCache()
    private var cache: [String: SKTexture] = [:]
    static let outlineWidth: CGFloat = 4

    func texture(_ key: String, size: CGSize, draw: (CGContext) -> Void) -> SKTexture {
        if let t = cache[key] { return t }
        let scale: CGFloat = 2
        let w = max(1, Int(ceil(size.width * scale))), h = max(1, Int(ceil(size.height * scale)))
        let cs = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: scale, y: scale)
        ctx.setLineJoin(.round); ctx.setLineCap(.round)
        draw(ctx)
        let tex = SKTexture(cgImage: ctx.makeImage()!)
        tex.filteringMode = .linear
        cache[key] = tex
        return tex
    }

    /// Sprite sized to `size` points, drawn by `draw` in a size-sized coordinate space (y up).
    func sprite(_ key: String, size: CGSize, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5), draw: (CGContext) -> Void) -> SKSpriteNode {
        let s = SKSpriteNode(texture: texture(key, size: size, draw: draw), size: size)
        s.anchorPoint = anchor
        return s
    }
}

/// Drawing helpers for the thick-outline cartoon style.
extension CGContext {
    func fillStroke(_ path: CGPath, fill: SKColor, stroke: SKColor = Palette.outline, width: CGFloat = TextureCache.outlineWidth) {
        addPath(path); setFillColor(fill.cgColor); fillPath()
        if width > 0 { addPath(path); setStrokeColor(stroke.cgColor); setLineWidth(width); strokePath() }
    }
    func circle(_ c: CGPoint, _ r: CGFloat, fill: SKColor, stroke: SKColor = Palette.outline, width: CGFloat = TextureCache.outlineWidth) {
        fillStroke(CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r), transform: nil), fill: fill, stroke: stroke, width: width)
    }
    func ellipse(_ rect: CGRect, fill: SKColor, stroke: SKColor = Palette.outline, width: CGFloat = TextureCache.outlineWidth) {
        fillStroke(CGPath(ellipseIn: rect, transform: nil), fill: fill, stroke: stroke, width: width)
    }
    func roundRect(_ rect: CGRect, _ r: CGFloat, fill: SKColor, stroke: SKColor = Palette.outline, width: CGFloat = TextureCache.outlineWidth) {
        fillStroke(CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil), fill: fill, stroke: stroke, width: width)
    }
    func poly(_ pts: [CGPoint], fill: SKColor, stroke: SKColor = Palette.outline, width: CGFloat = TextureCache.outlineWidth) {
        let p = CGMutablePath(); p.addLines(between: pts); p.closeSubpath()
        fillStroke(p, fill: fill, stroke: stroke, width: width)
    }
    func line(_ a: CGPoint, _ b: CGPoint, color: SKColor, width: CGFloat) {
        move(to: a); addLine(to: b); setStrokeColor(color.cgColor); setLineWidth(width); strokePath()
    }
    /// Soft radial glow.
    func glow(_ c: CGPoint, _ r: CGFloat, color: SKColor, alpha: CGFloat = 0.6) {
        let cs = CGColorSpaceCreateDeviceRGB()
        let colors = [color.withAlphaComponent(alpha).cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        if let g = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 1]) {
            drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: r, options: [])
        }
    }
}
