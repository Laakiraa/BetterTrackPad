import AppKit
import CoreAudio

enum Volume {
    private static func address(_ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
        .init(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
    private static var device: AudioObjectID? {
        var id = AudioObjectID(0), size = UInt32(MemoryLayout<AudioObjectID>.size)
        var a = address(kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal)
        let rc = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &id)
        return rc == noErr && id != 0 ? id : nil
    }
    private static let main: AudioObjectPropertySelector = 0x766d7663 // 'vmvc', volume principal virtuel

    static var level: Double? {
        get {
            guard let d = device else { return nil }
            var v = Float32(0), size = UInt32(4), a = address(main, kAudioObjectPropertyScopeOutput)
            return AudioObjectGetPropertyData(d, &a, 0, nil, &size, &v) == noErr ? Double(v) : nil
        }
        set {
            guard let d = device, let newValue else { return }
            var v = Float32(newValue), a = address(main, kAudioObjectPropertyScopeOutput)
            AudioObjectSetPropertyData(d, &a, 0, nil, 4, &v)
        }
    }
    static var muted: Bool? {
        get {
            guard let d = device else { return nil }
            var v = UInt32(0), size = UInt32(4), a = address(kAudioDevicePropertyMute, kAudioObjectPropertyScopeOutput)
            return AudioObjectGetPropertyData(d, &a, 0, nil, &size, &v) == noErr ? v != 0 : nil
        }
        set {
            guard let d = device, let newValue else { return }
            var v = UInt32(newValue ? 1 : 0), a = address(kAudioDevicePropertyMute, kAudioObjectPropertyScopeOutput)
            AudioObjectSetPropertyData(d, &a, 0, nil, 4, &v)
        }
    }
}

/// Écrire le volume bloque ~10 ms, plus que l'intervalle entre deux images du trackpad.
/// On écrit donc en arrière-plan, en ne gardant que la dernière valeur demandée.
final class VolumeWriter {
    static let shared = VolumeWriter()
    private let queue = DispatchQueue(label: "bettertrackpad.volume", qos: .userInteractive)
    private let lock = NSLock()
    private var pending: Double?
    private var unmute = false
    private var busy = false

    /// Dernière valeur demandée si elle n'est pas encore appliquée, sinon celle du système.
    var level: Double? { lock.withLock { pending } ?? Volume.level }

    func set(_ v: Double, unmute u: Bool) {
        let start = lock.withLock { () -> Bool in
            pending = v; unmute = unmute || u
            defer { busy = true }
            return !busy
        }
        if start { queue.async { self.drain() } }
    }

    private func drain() {
        while true {
            let job = lock.withLock { () -> (Double, Bool)? in
                guard let v = pending else { busy = false; return nil }
                defer { pending = nil; unmute = false }
                return (v, unmute)
            }
            guard let (v, u) = job else { return }
            Volume.level = v
            if u, Volume.muted == true { Volume.muted = false }
        }
    }
}

enum Brightness {
    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private static let getter = dlsym(lib, "DisplayServicesGetBrightness").map { unsafeBitCast($0, to: Get.self) }
    private static let setter = dlsym(lib, "DisplayServicesSetBrightness").map { unsafeBitCast($0, to: Set.self) }

    private static var display: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n: UInt32 = 0
        CGGetOnlineDisplayList(16, &ids, &n)
        return ids.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }
    static var level: Double? {
        get { var v: Float = 0; return getter?(display, &v) == 0 ? Double(v) : nil }
        set { if let newValue { _ = setter?(display, Float(newValue)) } }
    }
}

enum Keys {
    /// Source isolée : nos touches simulées ne modifient pas l'état du vrai clavier.
    private static let source = CGEventSource(stateID: .privateState)
    private static var lastSent = -1.0

    /// Vraie frappe récente, sans compter les touches envoyées par BetterTrackPad.
    static var userIsTyping: Bool {
        let since = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
        return since < 0.5 && ProcessInfo.processInfo.systemUptime - since > lastSent + 0.1
    }

    static func press(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) {
        lastSent = ProcessInfo.processInfo.systemUptime
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down)
            e?.flags = CGEventFlags(rawValue: UInt64(flags.rawValue))
            e?.post(tap: .cgSessionEventTap)
        }
    }
    /// Touches multimédia : 16 lecture/pause, 17 suivant, 18 précédent.
    static func media(_ key: Int) {
        lastSent = ProcessInfo.processInfo.systemUptime
        for down in [true, false] {
            NSEvent.otherEvent(with: .systemDefined, location: .zero,
                               modifierFlags: .init(rawValue: down ? 0xa00 : 0xb00), timestamp: 0,
                               windowNumber: 0, context: nil, subtype: 8,
                               data1: (key << 16) | ((down ? 0xa : 0xb) << 8), data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }
}

enum Buttons {
    /// Ces actions simulent des touches : macOS exige l'autorisation Accessibilité.
    static func needsAccessibility(_ k: ButtonKind) -> Bool {
        [.playPause, .next, .previous, .lock, .keys].contains(k)
    }

    static func run(_ a: ButtonAction) {
        guard a.kind != .none else { return }
        if needsAccessibility(a.kind), !AXIsProcessTrusted() { return HUD.shared.needsAccessibility() }
        var text = a.kind.label.replacingOccurrences(of: "…", with: ""), symbol = a.kind.symbol, ok = true
        switch a.kind {
        case .none: return
        case .playPause: Keys.media(16)
        case .next: Keys.media(17)
        case .previous: Keys.media(18)
        case .mute:
            guard let m = Volume.muted else { ok = false; break }
            Volume.muted = !m
            text = m ? L("Son activé", "Sound on") : L("Son coupé", "Muted")
            symbol = m ? "speaker.wave.2.fill" : "speaker.slash.fill"
        case .lock: Keys.press(12, [.control, .command]) // ⌃⌘Q
        case .screenshot: open(URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app"))
        case .app:
            ok = FileManager.default.fileExists(atPath: a.value)
            if ok { open(URL(fileURLWithPath: a.value)); text = appName(a.value) }
        case .url:
            let s = a.value.contains(":") ? a.value : "https://" + a.value
            if !a.value.isEmpty, let u = URL(string: s) { ok = NSWorkspace.shared.open(u); text = a.value } else { ok = false }
        case .keys:
            ok = !a.value.isEmpty
            if ok { Keys.press(a.keyCode, .init(rawValue: a.modifiers)); text = a.value }
        case .shortcut:
            ok = !a.value.isEmpty
            if ok { launch("/usr/bin/shortcuts", ["run", a.value]); text = a.value }
        case .shell:
            ok = !a.value.isEmpty
            if ok { launch("/bin/zsh", ["-lc", a.value]); text = L("Commande lancée", "Command started") }
        }
        HUD.shared.show(symbol: ok ? symbol : "exclamationmark.triangle.fill", text: ok ? text : L("Action indisponible ou non configurée", "Action unavailable or not set up"))
    }

    static func appName(_ path: String) -> String {
        FileManager.default.displayName(atPath: path).replacingOccurrences(of: ".app", with: "")
    }
    private static func open(_ u: URL) { NSWorkspace.shared.openApplication(at: u, configuration: .init()) }
    private static func launch(_ path: String, _ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path); p.arguments = args
        p.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        p.terminationHandler = { p in
            if p.terminationStatus != 0 {
                DispatchQueue.main.async { HUD.shared.show(symbol: "exclamationmark.triangle.fill", text: L("Échec (code \(p.terminationStatus))", "Failed (code \(p.terminationStatus))")) }
            }
        }
        do { try p.run() } catch { NSLog("BetterTrackPad: %@", "\(error)") }
    }
}
