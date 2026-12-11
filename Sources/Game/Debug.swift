import AppKit
import SpriteKit

/// Launch flags for development and automated verification.
struct DebugOptions {
    var level: String?
    var screenshot: String?
    var frames = 60
    var autoplay = false
    var scene: String?

    static func parse(_ args: [String]) -> DebugOptions {
        var o = DebugOptions()
        var i = 1
        while i < args.count {
            let a = args[i]
            let next = i + 1 < args.count ? args[i + 1] : nil
            switch a {
            case "--level": o.level = next; i += 1
            case "--screenshot": o.screenshot = next; i += 1
            case "--frames": o.frames = Int(next ?? "") ?? 60; i += 1
            case "--scene": o.scene = next; i += 1
            case "--autoplay": o.autoplay = true
            default: break
            }
            i += 1
        }
        return o
    }
}

enum Screenshot {
    /// Renders the current scene into a PNG at the scene's logical size.
    static func write(view: SKView, to path: String) {
        guard let scene = view.scene, let tex = view.texture(from: scene) else { return }
        let cg = tex.cgImage()
        let rep = NSBitmapImageRep(cgImage: cg)
        rep.size = NSSize(width: scene.size.width, height: scene.size.height)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }
}
