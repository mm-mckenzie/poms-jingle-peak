import AppKit
import Metal
import SpriteKit

/// Launch flags for development and automated verification.
struct DebugOptions {
    var level: String?
    var screenshot: String?
    var frames = 60
    var autoplay = false
    var scene: String?
    var inputScript: [(InputState, Double)] = []
    var startAt: [Double]?
    var defeatBoss = false
    var keys: [(code: UInt16, frame: Int)] = []
    var bossHits: Int?
    var clicks: [(at: CGPoint, frame: Int)] = []
    var allowUpdates = false
    var showUpdated = false
    var showUpdate: String?    // pretend an update is "getting" or "ready"
    var noLessons = false
    /// Where the community hub's list is read from (a file:// list, or a dead address to see the offline message).
    var hubURL: URL?
    var offscreen = false  // draw without a window (works while the screen is locked)
    var tour: String?      // folder for a picture of the level at every checkpoint
    var tourShift = 0.0    // …taken this many tiles further on
    /// Scripted runs never look for updates (unless --allow-updates says so).
    var isAutomated: Bool { screenshot != nil || level != nil || scene != nil || !inputScript.isEmpty || !keys.isEmpty || !clicks.isEmpty }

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
            case "--offscreen": o.offscreen = true
            case "--tour": o.tour = next; i += 1
            case "--tour-shift": o.tourShift = Double(next ?? "") ?? 0; i += 1
            case "--show-updated": o.showUpdated = true
            case "--show-update": o.showUpdate = next; i += 1
            case "--no-lessons": o.noLessons = true
            case "--hub-url": o.hubURL = URL(string: next ?? ""); i += 1
            case "--allow-updates": o.allowUpdates = true
            case "--autoplay": o.autoplay = true
            case "--defeat-boss": o.defeatBoss = true
            case "--key":     // "0@60": a real key-down/key-up event (macOS key code) on that frame
                for part in (next ?? "").split(separator: ";") {
                    let n = part.split(separator: "@").compactMap { Int($0) }
                    if n.count == 2 { o.keys.append((UInt16(n[0]), n[1])) }
                }
                i += 1
            case "--boss-hits": o.bossHits = Int(next ?? ""); i += 1
            case "--click":   // "640,300@60; 640,200@120"
                for part in (next ?? "").split(separator: ";") {
                    let n = part.split(whereSeparator: { ",@ ".contains($0) }).compactMap { Double($0) }
                    if n.count == 3 { o.clicks.append((CGPoint(x: n[0], y: n[1]), Int(n[2]))) }
                }
                i += 1
            case "--audio-report": AudioReport.run(); exit(0)
            case "--at": o.startAt = (next ?? "").split(separator: ",").compactMap { Double($0) }; i += 1
            case "--input": o.inputScript = DebugOptions.parseScript(next ?? ""); i += 1
            default: break
            }
            i += 1
        }
        return o
    }
}

extension DebugOptions {
    /// "right 1.5; right+jump 0.4; left+roll 0.2; none 1" → timed held-input steps.
    static func parseScript(_ s: String) -> [(InputState, Double)] {
        s.split(separator: ";").compactMap { part in
            let bits = part.split(separator: " ").map(String.init)
            guard bits.count == 2, let d = Double(bits[1]) else { return nil }
            var i = InputState()
            for k in bits[0].split(separator: "+") {
                switch k {
                case "right": i.moveX = 1
                case "left": i.moveX = -1
                case "up": i.moveY = 1; i.altJumpHeld = true
                case "down": i.moveY = -1; i.altRollHeld = true
                case "jump": i.jumpHeld = true
                case "roll": i.rollHeld = true
                case "whip": i.whipHeld = true
                case "pause": i.pauseHeld = true
                default: break
                }
            }
            return (i, d)
        }
    }
}

/// Runs the game at a steady 60 frames a second into a texture instead of a window.
final class OffscreenLoop {
    static var current: OffscreenLoop?
    private let device = MTLCreateSystemDefaultDevice()!
    private lazy var renderer = SKRenderer(device: device)
    private lazy var queue = device.makeCommandQueue()!
    private var timer: Timer?
    private(set) var time = 0.0

    init(view: SKView) {
        timer = Timer.scheduledTimer(withTimeInterval: 0.002, repeats: true) { [unowned self, weak view] _ in
            guard let s = view?.scene else { return }
            if renderer.scene !== s { renderer.scene = s }
            time += 1.0 / 60
            renderer.update(atTime: time)
        }
    }
    func picture() -> CGImage? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 1280, height: 720, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        guard let tex = device.makeTexture(descriptor: d), let buf = queue.makeCommandBuffer() else { return nil }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = tex; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
        renderer.render(withViewport: CGRect(x: 0, y: 0, width: 1280, height: 720), commandBuffer: buf, renderPassDescriptor: pass)
        if tex.storageMode == .managed, let b = buf.makeBlitCommandEncoder() { b.synchronize(resource: tex); b.endEncoding() }
        buf.commit(); buf.waitUntilCompleted()
        var px = [UInt8](repeating: 0, count: 1280 * 720 * 4)
        tex.getBytes(&px, bytesPerRow: 5120, from: MTLRegionMake2D(0, 0, 1280, 720), mipmapLevel: 0)
        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue
        return px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 1280, height: 720, bitsPerComponent: 8, bytesPerRow: 5120, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info)?.makeImage() }
    }
}

enum Screenshot {
    /// Renders the current scene into a PNG at the scene's logical size.
    static func write(view: SKView, to path: String) {
        guard let scene = view.scene, let cg = OffscreenLoop.current.map({ $0.picture() }) ?? view.texture(from: scene)?.cgImage() else { return }
        let rep = NSBitmapImageRep(cgImage: cg)
        rep.size = NSSize(width: scene.size.width, height: scene.size.height)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }
}

/// Prints peak/RMS for every song and sound effect (checks clipping and silence).
enum AudioReport {
    static func run() {
        func stats(_ b: [Float]) -> String {
            var peak: Float = 0, sum: Double = 0
            for v in b { peak = max(peak, abs(v)); sum += Double(v * v) }
            return String(format: "peak %.2f rms %.3f len %.1fs", peak, (sum / Double(max(1, b.count))).squareRoot(), Double(b.count) / Synth.sr)
        }
        for id in Songs.specs.keys.sorted() {
            let t0 = Date(); let b = Songs.render(id)!
            print("song \(id): \(stats(b)) render \(String(format: "%.2f", Date().timeIntervalSince(t0)))s")
        }
        for id in SFXId.allCases { print("sfx \(id): \(stats(SFXBank.render(id)))") }
    }
}
