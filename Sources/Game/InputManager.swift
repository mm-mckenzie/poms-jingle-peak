import AppKit
import GameController

/// Keyboard + game controller → InputState with press edges.
final class InputManager {
    private var keys = Set<UInt16>()
    /// Keys pressed since the last poll, so a tap shorter than one frame still counts.
    private var tapped = Set<UInt16>()
    private var previous = InputState()
    private var monitor: Any?
    var onControllerDisconnected: (() -> Void)?
    var onFocusLost: (() -> Void)?
    var forced: InputState?   // debug autoplay
    /// Letters typed since they were last taken (for naming a maker level); "\u{8}" is Delete.
    private var typed: [Character] = []
    private var undoTapped = false
    /// ⌘Z since the last call.
    func takeUndo() -> Bool { defer { undoTapped = false }; return undoTapped }
    func takeTyped() -> [Character] { defer { typed.removeAll() }; return typed }

    // macOS virtual key codes
    enum K {
        static let left: UInt16 = 123, right: UInt16 = 124, down: UInt16 = 125, up: UInt16 = 126
        static let a: UInt16 = 0, d: UInt16 = 2, s: UInt16 = 1, w: UInt16 = 13
        static let space: UInt16 = 49, z: UInt16 = 6, x: UInt16 = 7, c: UInt16 = 8
        static let esc: UInt16 = 53, p: UInt16 = 35, ret: UInt16 = 36, enter: UInt16 = 76
        static let shiftL: UInt16 = 56, shiftR: UInt16 = 60
    }

    init() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] e in
            guard let self else { return e }
            // Always honour key releases (even with ⌘ held) so no key gets stuck "down".
            if e.type == .keyUp { self.keys.remove(e.keyCode); return e.modifierFlags.contains(.command) ? e : nil }
            if e.modifierFlags.contains(.command) {     // let menu shortcuts through, apart from ⌘Z (undo in the maker)
                if e.type == .keyDown && e.keyCode == K.z { self.undoTapped = true; return nil }
                return e
            }
            switch e.type {
            case .keyDown:
                if !e.isARepeat { self.tapped.insert(e.keyCode) }
                if e.keyCode == 51 { self.typed.append("\u{8}") } else if let ch = e.characters?.first, !ch.isNewline, ch.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) && $0.value < 0xF700 }) { self.typed.append(ch) }
                if self.typed.count > 64 { self.typed.removeFirst(self.typed.count - 64) }
                self.keys.insert(e.keyCode)
                NSCursor.setHiddenUntilMouseMoves(true)
                return nil
            case .keyUp: self.keys.remove(e.keyCode); return nil
            case .flagsChanged:
                for k in [K.shiftL, K.shiftR] where e.keyCode == k {
                    if e.modifierFlags.contains(.shift) { self.keys.insert(k) } else { self.keys.remove(k) }
                }
                return e
            default: return e
            }
        }
        NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            self?.onControllerDisconnected?()
        }
        // Switching away (⌘-Tab, ⌘H, clicking another app): releases never arrive, so forget held keys.
        NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.keys.removeAll(); self?.tapped.removeAll()
            self?.onFocusLost?()
        }
        GCController.startWirelessControllerDiscovery {}
    }

    /// Call once per rendered frame.
    func poll() -> InputState {
        let keys = self.keys.union(tapped); tapped.removeAll()
        var kb = InputState()
        let l = keys.contains(K.left) || keys.contains(K.a)
        let r = keys.contains(K.right) || keys.contains(K.d)
        let u = keys.contains(K.up) || keys.contains(K.w)
        let dn = keys.contains(K.down) || keys.contains(K.s)
        kb.moveX = (r ? 1 : 0) - (l ? 1 : 0)
        kb.moveY = (u ? 1 : 0) - (dn ? 1 : 0)
        kb.jumpHeld = keys.contains(K.space) || keys.contains(K.z)
        kb.rollHeld = keys.contains(K.x) || keys.contains(K.shiftL) || keys.contains(K.shiftR)
        kb.whipHeld = keys.contains(K.c)
        kb.altJumpHeld = u                      // W / Up also jump
        kb.altRollHeld = dn                     // S / Down also roll
        kb.pauseHeld = keys.contains(K.esc) || keys.contains(K.p)
        confirmHeld = keys.contains(K.ret) || keys.contains(K.enter)

        var pad = InputState()
        let gamepad = InputManager.gamepad
        hasController = gamepad != nil
        if let gp = gamepad {
            let sx = Double(gp.leftThumbstick.xAxis.value), sy = Double(gp.leftThumbstick.yAxis.value)
            let dx = Double(gp.dpad.xAxis.value), dy = Double(gp.dpad.yAxis.value)
            pad.moveX = abs(dx) > abs(sx) ? dx : (abs(sx) > 0.25 ? sx : 0)
            pad.moveY = abs(dy) > abs(sy) ? dy : (abs(sy) > 0.35 ? sy : 0)
            pad.jumpHeld = gp.buttonA.isPressed
            pad.rollHeld = gp.buttonX.isPressed || gp.rightShoulder.isPressed
            pad.whipHeld = gp.buttonB.isPressed || gp.leftShoulder.isPressed
            pad.pauseHeld = gp.buttonMenu.isPressed
            if gp.buttonA.isPressed { confirmPadHeld = true } else { confirmPadHeld = false }
        } else { confirmPadHeld = false }

        var now = InputState.merged(kb, pad)
        if let f = forced { now = InputState.merged(now, f) }
        let out = now.withEdges(previous: previous)
        previous = now
        let c = confirmHeld || confirmPadHeld
        confirmPressed = c && !confirmPrev
        confirmPrev = c
        let la = keys.contains(K.a)
        letterAPressed = la && !letterAPrev
        letterAPrev = la
        let b = keys.contains(K.esc) || (gamepad?.buttonB.isPressed ?? false)
        backPressed = b && !backPrev
        backPrev = b
        return out
    }

    /// Menu confirm (Enter / A / Space), set by poll().
    private(set) var confirmPressed = false
    private(set) var backPressed = false
    /// The keyboard's A key: confirms on screens with a single choice (elsewhere it means "left").
    private(set) var letterAPressed = false
    private var letterAPrev = false
    private(set) var hasController = InputManager.gamepad != nil
    /// The controller in use, or any connected one that has the full button set.
    static var gamepad: GCExtendedGamepad? {
        GCController.current?.extendedGamepad ?? GCController.controllers().lazy.compactMap(\.extendedGamepad).first
    }
    private var confirmHeld = false, confirmPadHeld = false, confirmPrev = false, backPrev = false
}
