import AppKit

/// Relie trackpad → moteur de gestes → actions. Tout l'état vit sur le thread principal.
final class Controller {
    static let shared = Controller()
    private var devices: [MTDeviceRef: GestureEngine] = [:]
    private var lastCount: [MTDeviceRef: Int] = [:]
    private var deviceList: CFArray?          // garde les MTDeviceRef en vie
    private var tap: CFMachPort?
    private var sliding = false
    private var anchor = CGPoint.zero
    private var level: Double?
    private var seekRemainder = 0.0
    private var lastCornerTap = -1.0
    private var swallowUp = false

    private init() {}

    func start() {
        reloadDevices()
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.reloadDevices() }
        }
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in self.poll() }
        poll()
    }

    private func poll() {
        let n = CFArrayGetCount(MTDeviceCreateList())
        if n != deviceList.map(CFArrayGetCount) ?? 0 { reloadDevices() }
        let trusted = AXIsProcessTrusted()
        if Store.shared.accessibility != trusted { Store.shared.accessibility = trusted }
        if trusted, tap == nil { installTap() }
        if !trusted, let t = tap { CFMachPortInvalidate(t); tap = nil }
    }

    private func reloadDevices() {
        endSlide()
        for d in devices.keys { MTUnregisterContactFrameCallback(d, contactCallback); MTDeviceStop(d) }
        devices = [:]; lastCount = [:]
        let list = MTDeviceCreateList()!
        deviceList = list
        for i in 0..<CFArrayGetCount(list) {
            let d = UnsafeMutableRawPointer(mutating: CFArrayGetValueAtIndex(list, i)!)
            var w: Int32 = 0, h: Int32 = 0
            MTDeviceGetSensorSurfaceDimensions(d, &w, &h)
            guard w > h, h > 3000 else { continue }    // écarte Magic Mouse et Touch Bar
            let e = GestureEngine()
            e.width = Double(w) / 100; e.height = Double(h) / 100
            devices[d] = e
            Store.shared.padSize = CGSize(width: e.width, height: e.height)
            MTRegisterContactFrameCallback(d, contactCallback)
            MTDeviceStart(d, 0)
        }
    }
    /// Fait inscrire BetterTrackPad dans la liste Accessibilité, puis ouvre cette page.
    func requestAccessibility() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        _ = CGRequestPostEventAccess()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    var trackpadCount: Int { devices.count }

    // MARK: Gestes

    func frame(_ device: MTDeviceRef, _ points: [(id: Int, x: Double, y: Double)]) {
        guard let engine = devices[device] else { return }
        let before = lastCount[device] ?? 0
        if points.isEmpty && before == 0 { return }
        lastCount[device] = points.count
        let store = Store.shared, c = store.config
        if store.settingsVisible { store.liveFingers = points.map { CGPoint(x: $0.x, y: $0.y) } }

        engine.edgeWidth = c.edgeWidth
        engine.activeEdges = Set(Edge.allCases.filter { c[$0] != .none })
        engine.activeCorners = Set(Corner.allCases.filter { c[$0].kind != .none })
        if before == 0, !sliding { anchor = CGEvent(source: nil)?.location ?? anchor }

        let now = ProcessInfo.processInfo.systemUptime
        let events = engine.process(points.map { Finger(id: $0.id, x: $0.x * engine.width, y: $0.y * engine.height) },
                                    time: now, buttonDown: NSEvent.pressedMouseButtons != 0) {
            // Touche maintenue = geste volontaire : le filtre anti-frappe ne sert alors à rien.
            c.enabled && (c.requiredKey == .none ? !(c.ignoreWhileTyping && Keys.userIsTyping) : c.requiredKey.isHeld)
        }
        for e in events {
            switch e {
            case .began(let edge): beginSlide(edge, c[edge])
            case .changed(let edge, let mm):
                slide(c[edge], mm: mm * c.sensitivity, length: edge.isVertical ? engine.height : engine.width)
            case .ended: endSlide()
            case .tapped: lastCornerTap = now
            case .doubleTapped(let corner): Buttons.run(c[corner])
            }
        }
        if sliding { CGWarpMouseCursorPosition(anchor) }
    }

    private func beginSlide(_ edge: Edge, _ action: SliderAction) {
        sliding = true; seekRemainder = 0
        CGAssociateMouseAndMouseCursorPosition(0)      // le curseur reste en place
        level = action == .volume ? VolumeWriter.shared.level : action == .brightness ? Brightness.level : nil
        if Store.shared.settingsVisible { Store.shared.activeEdge = edge }
        slide(action, mm: 0, length: 1)
    }

    private func slide(_ action: SliderAction, mm: Double, length: Double) {
        switch action {
        case .none: break
        case .volume, .brightness:
            guard let old = level else {
                return HUD.shared.show(symbol: action.symbol, text: L("Non réglable sur cet appareil", "Not adjustable on this device"))
            }
            let v = min(1, max(0, old + mm / length * 1.25))
            level = v
            if action == .volume {
                if v != old || mm > 0 { VolumeWriter.shared.set(v, unmute: mm > 0) }
                let s = v == 0 ? "speaker.slash.fill" : v < 0.34 ? "speaker.wave.1.fill" : v < 0.67 ? "speaker.wave.2.fill" : "speaker.wave.3.fill"
                HUD.shared.show(symbol: s, level: v)
            } else {
                if mm != 0 { Brightness.level = v }
                HUD.shared.show(symbol: v < 0.5 ? "sun.min.fill" : "sun.max.fill", level: v)
            }
        case .seek:
            guard AXIsProcessTrusted() else { return HUD.shared.needsAccessibility() }
            seekRemainder += mm / 6                    // une flèche ←/→ tous les 6 mm
            while abs(seekRemainder) >= 1 {
                let forward = seekRemainder > 0
                Keys.press(forward ? 124 : 123)
                seekRemainder -= forward ? 1 : -1
                HUD.shared.show(symbol: forward ? "forward.fill" : "backward.fill", text: forward ? L("Avancer", "Forward") : L("Reculer", "Back"))
            }
        }
    }

    private func endSlide() {
        guard sliding else { return }
        sliding = false; level = nil
        CGWarpMouseCursorPosition(anchor)
        CGAssociateMouseAndMouseCursorPosition(1)
        if Store.shared.activeEdge != nil { Store.shared.activeEdge = nil }
    }

    // MARK: Filtre souris (avec Accessibilité) : pas de clic parasite pendant un geste

    private func installTap() {
        let types: [CGEventType] = [.leftMouseDown, .leftMouseUp, .mouseMoved]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                        eventsOfInterest: mask, callback: { _, type, event, _ in
            Controller.shared.filter(type) ? nil : Unmanaged.passUnretained(event)
        }, userInfo: nil) else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        tap = t
    }

    /// Renvoie vrai si l'événement doit être avalé.
    private func filter(_ type: CGEventType) -> Bool {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        case .mouseMoved: return sliding
        case .leftMouseDown:
            // Un « toucher pour cliquer » arrive doigt levé, juste après le tap ; un vrai clic arrive doigt posé.
            let fingerDown = lastCount.values.contains { $0 > 0 }
            swallowUp = !fingerDown && ProcessInfo.processInfo.systemUptime - lastCornerTap < 0.4
            return swallowUp
        case .leftMouseUp:
            defer { swallowUp = false }
            return swallowUp
        default: return false
        }
    }
}

/// Appelé sur un thread de MultitouchSupport : on copie puis on repasse sur le principal.
private let contactCallback: MTContactCallback = { device, touches, count, _, _ in
    guard let device else { return 0 }
    var points: [(id: Int, x: Double, y: Double)] = []
    if let touches {
        for i in 0..<Int(count) where touches[i].state == 3 || touches[i].state == 4 {
            let p = touches[i].normalized.position
            points.append((Int(touches[i].identifier), Double(p.x), Double(p.y)))
        }
    }
    DispatchQueue.main.async { Controller.shared.frame(device, points) }
    return 0
}
