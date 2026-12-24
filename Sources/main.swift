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
        menu.addItem(withTitle: L("Gestes activés", "Gestures on"), action: #selector(toggle), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("Réglages…", "Settings…"), action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: L("Quitter BetterTrackPad", "Quit BetterTrackPad"), action: #selector(NSApplication.terminate), keyEquivalent: "q")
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
        let main = NSMenu(), app = NSMenuItem(), edit = NSMenuItem(), m = NSMenu(title: L("Édition", "Edit"))
        app.submenu = NSMenu()
        app.submenu?.addItem(withTitle: L("Fermer", "Close"), action: #selector(NSWindow.performClose), keyEquivalent: "w")
        for (t, s, k) in [(L("Couper", "Cut"), #selector(NSText.cut), "x"), (L("Copier", "Copy"), #selector(NSText.copy(_:)), "c"),
                          (L("Coller", "Paste"), #selector(NSText.paste), "v"), (L("Tout sélectionner", "Select All"), #selector(NSText.selectAll), "a")] {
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
    print("volume:", Volume.level as Any, L("muet:", "muted:"), Volume.muted as Any)
    print(L("luminosité:", "brightness:"), Brightness.level as Any)
    print(L("accessibilité:", "accessibility:"), AXIsProcessTrusted())
    // Aller-retour réel : petite variation puis restauration.
    func check(_ name: String, _ get: () -> Double?, _ set: (Double?) -> Void) {
        guard let old = get() else { return print(name, L("non réglable", "not adjustable")) }
        let target = old > 0.5 ? old - 0.1 : old + 0.1
        set(target); usleep(300_000)
        let seen = get() ?? -1
        set(old); usleep(300_000)
        print(name, abs(seen - target) < 0.04 ? "OK" : L("ÉCHEC", "FAILED"), L("visé", "target"), target, L("lu", "read"), seen, L("restauré", "restored"), get() ?? -1)
    }
    let wasMuted = Volume.muted
    check("volume", { Volume.level }, { Volume.level = $0 })
    if wasMuted == true, Volume.muted == false { Volume.muted = true }
    check(L("luminosité", "brightness"), { Brightness.level }, { Brightness.level = $0 })
    exit(0)
}

let app = NSApplication.shared
// --snapshot <dossier> : images du README, avec les réglages par défaut (rien n'est enregistré).
// Pour choisir la langue : ajouter -AppleLanguages "(en)" ou "(fr)".
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.count > i + 1 {
    let folder = CommandLine.arguments[i + 1]
    app.setActivationPolicy(.accessory)
    app.appearance = NSAppearance(named: .darkAqua)
    let store = Store.shared
    store.persists = false
    store.config = Config()
    store.accessibility = true
    func save(_ view: some View, _ size: NSSize, _ name: String, window: Bool) {
        let w = NSWindow(contentRect: .init(origin: .init(x: -5000, y: -5000), size: size),
                         styleMask: window ? [.titled, .closable, .miniaturizable] : [.borderless], backing: .buffered, defer: false)
        w.title = "BetterTrackPad"
        if !window { w.isOpaque = false; w.backgroundColor = .clear }
        w.contentView = NSHostingView(rootView: view)
        w.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        let target = window ? w.contentView!.superview! : w.contentView!   // avec la barre de titre
        let rep = target.bitmapImageRepForCachingDisplay(in: target.bounds)!
        target.cacheDisplay(in: target.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder + "/" + name))
        w.orderOut(nil)
    }
    save(SettingsView().background(Color(nsColor: .windowBackgroundColor)), .init(width: 520, height: 740), L("reglages.png", "settings.png"), window: true)
    let m = HUDModel(); m.level = 0.6
    save(HUDView(model: m), .init(width: 440, height: 80), "indicateur.png", window: false)
    exit(0)
}
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
