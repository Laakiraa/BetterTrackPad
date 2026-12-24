import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private var item: NSStatusItem!
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.fill", accessibilityDescription: "BetterTrackPad")
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(withTitle: "Gestes activés", action: #selector(toggle), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Réglages…", action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quitter BetterTrackPad", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        item.menu = menu
        installEditMenu()
        Controller.shared.start()
        if !UserDefaults.standard.bool(forKey: "launched") {
            UserDefaults.standard.set(true, forKey: "launched")
            openSettings()
        }
        if CommandLine.arguments.contains("--autoriser"), !AXIsProcessTrusted() { Controller.shared.requestAccessibility() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) { menu.items[0].state = Store.shared.config.enabled ? .on : .off }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { openSettings(); return false }
    func windowWillClose(_ n: Notification) { Store.shared.settingsVisible = false; Store.shared.liveFingers = [] }
    @objc private func toggle() { Store.shared.config.enabled.toggle() }

    @objc private func openSettings() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            w.title = "BetterTrackPad"; w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false; w.delegate = self
            w.center()
            window = w
        }
        Store.shared.settingsVisible = true
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Sans menu Édition, ⌘C / ⌘V ne marcheraient pas dans les champs de texte.
    private func installEditMenu() {
        let main = NSMenu(), app = NSMenuItem(), edit = NSMenuItem(), m = NSMenu(title: "Édition")
        app.submenu = NSMenu()
        app.submenu?.addItem(withTitle: "Fermer", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        for (t, s, k) in [("Couper", #selector(NSText.cut), "x"), ("Copier", #selector(NSText.copy(_:)), "c"),
                          ("Coller", #selector(NSText.paste), "v"), ("Tout sélectionner", #selector(NSText.selectAll), "a")] {
            m.addItem(withTitle: t, action: s, keyEquivalent: k)
        }
        edit.submenu = m
        main.addItem(app); main.addItem(edit)
        NSApp.mainMenu = main
    }
}

if CommandLine.arguments.contains("--diagnostic") {
    Controller.shared.start()
    print("trackpads:", Controller.shared.trackpadCount)
    print("volume:", Volume.level as Any, "muet:", Volume.muted as Any)
    print("luminosité:", Brightness.level as Any)
    print("accessibilité:", AXIsProcessTrusted())
    // Aller-retour réel : petite variation puis restauration.
    func check(_ name: String, _ get: () -> Double?, _ set: (Double?) -> Void) {
        guard let old = get() else { return print(name, "non réglable") }
        let target = old > 0.5 ? old - 0.1 : old + 0.1
        set(target); usleep(300_000)
        let seen = get() ?? -1
        set(old); usleep(300_000)
        print(name, abs(seen - target) < 0.04 ? "OK" : "ÉCHEC", "visé", target, "lu", seen, "restauré", get() ?? -1)
    }
    let wasMuted = Volume.muted
    check("volume", { Volume.level }, { Volume.level = $0 })
    if wasMuted == true, Volume.muted == false { Volume.muted = true }
    check("luminosité", { Brightness.level }, { Brightness.level = $0 })
    exit(0)
}

let app = NSApplication.shared
// --snapshot <dossier> : enregistre l'interface en PNG, pour vérifier le rendu.
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.count > i + 1 {
    let original = Store.shared.config
    func save(_ view: some View, _ size: NSSize, _ name: String) {
        let w = NSWindow(contentRect: .init(origin: .init(x: -5000, y: -5000), size: size), styleMask: [.titled], backing: .buffered, defer: false)
        let host = NSHostingView(rootView: view)
        w.contentView = host; w.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1] + "/" + name))
        w.orderOut(nil)
    }
    save(SettingsView(), .init(width: 520, height: 740), "settings.png")
    Store.shared.config.edgeWidth = 3
    save(TrackpadMap(store: .shared, zone: .constant(.edge(.right))), .init(width: 472, height: 288), "edge3.png")
    Store.shared.config.edgeWidth = 14
    save(TrackpadMap(store: .shared, zone: .constant(.edge(.right))), .init(width: 472, height: 288), "edge14.png")
    save(Form { ButtonEditor(action: .constant(ButtonAction(kind: .url, value: "youtube.com"))) }.formStyle(.grouped), .init(width: 520, height: 200), "button.png")
    let m = HUDModel(); m.level = 0.6
    save(HUDView(model: m), .init(width: 440, height: 80), "hud.png")
    Store.shared.config = original
    exit(0)
}
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
