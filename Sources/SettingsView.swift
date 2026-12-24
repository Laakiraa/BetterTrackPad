import AppKit
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

enum Zone: Hashable { case edge(Edge), corner(Corner)
    var title: String {
        switch self {
        case .edge(.left): "Bord gauche"; case .edge(.right): "Bord droit"
        case .edge(.top): "Bord haut"; case .edge(.bottom): "Bord bas"
        case .corner(.topLeft): "Coin haut gauche"; case .corner(.topRight): "Coin haut droit"
        case .corner(.bottomLeft): "Coin bas gauche"; case .corner(.bottomRight): "Coin bas droit"
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store = Store.shared
    @State private var zone = Zone.edge(.right)
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        VStack(spacing: 0) {
            TrackpadMap(store: store, zone: $zone).padding([.horizontal, .top], 24).padding(.bottom, 8)
            Form {
                if !store.accessibility {
                    Section {
                        HStack {
                            Label("Autorise l'Accessibilité pour la vidéo, les touches et le blocage des clics parasites.", systemImage: "hand.raised.fill")
                            Spacer()
                            Button("Autoriser…") { Controller.shared.requestAccessibility() }
                        }
                        HStack {
                            Text("BetterTrackPad n'est pas dans la liste ? Fais glisser son icône depuis le Finder dans la liste, ou ajoute-la avec le bouton +.")
                                .font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button("Montrer l'app") { NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL]) }
                        }
                    }
                }
                Section(zone.title) {
                    switch zone {
                    case .edge(let e):
                        Picker("Glisser le doigt", selection: $store.config[e]) {
                            ForEach(SliderAction.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) }
                        }
                        if store.config[e] == .seek {
                            Text("Envoie les flèches ← → à l'app au premier plan (YouTube, VLC, QuickTime…).").font(.caption).foregroundStyle(.secondary)
                        }
                    case .corner(let c): ButtonEditor(action: $store.config[c]).id(c)
                    }
                }
                Section("Réglages") {
                    Toggle("Gestes activés", isOn: $store.config.enabled)
                    Slider(value: $store.config.sensitivity, in: 0.4...2.5) { Text("Sensibilité") }
                    LabeledContent("Largeur des bords") {
                        HStack {
                            Slider(value: $store.config.edgeWidth, in: 3...14)
                            Text("\(store.config.edgeWidth, specifier: "%.1f") mm").monospacedDigit()
                                .foregroundStyle(.secondary).frame(width: 60, alignment: .trailing)
                        }
                    }
                    Picker("Touche à maintenir", selection: $store.config.requiredKey) {
                        ForEach(RequiredKey.allCases) { Text($0.label).tag($0) }
                    }
                    Toggle("Ignorer pendant la frappe", isOn: $store.config.ignoreWhileTyping)
                    Toggle("Afficher l'indicateur à l'écran", isOn: $store.config.showHUD)
                    Toggle("Ouvrir au démarrage du Mac", isOn: $login)
                        .onChange(of: login) { _, on in setLogin(on) }
                    if let loginError { Text(loginError).font(.caption).foregroundStyle(.red) }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 520, height: 740)
    }

    private func setLogin(_ on: Bool) {
        guard on != (SMAppService.mainApp.status == .enabled) else { return }
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister(); loginError = nil }
        catch { loginError = error.localizedDescription; login = !on }
    }
}

struct TrackpadMap: View {
    @ObservedObject var store: Store
    @Binding var zone: Zone

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let scale = w / store.padSize.width             // points par mm : les zones sont à l'échelle réelle
            let t = store.config.edgeWidth * scale, k = 15 * scale + 4
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(.quaternary.opacity(0.5))
                Text("Clique une zone pour la régler.\nBords : glisser. Coins : toucher deux fois.")
                    .multilineTextAlignment(.center).font(.callout).foregroundStyle(.secondary)
                edge(.left, t, h - 2 * k).position(x: t / 2, y: h / 2)
                edge(.right, t, h - 2 * k).position(x: w - t / 2, y: h / 2)
                edge(.top, w - 2 * k, t).position(x: w / 2, y: t / 2)
                edge(.bottom, w - 2 * k, t).position(x: w / 2, y: h - t / 2)
                corner(.topLeft, k - 4).position(x: k / 2 - 2, y: k / 2 - 2)
                corner(.topRight, k - 4).position(x: w - k / 2 + 2, y: k / 2 - 2)
                corner(.bottomLeft, k - 4).position(x: k / 2 - 2, y: h - k / 2 + 2)
                corner(.bottomRight, k - 4).position(x: w - k / 2 + 2, y: h - k / 2 + 2)
                ForEach(Array(store.liveFingers.enumerated()), id: \.offset) { _, p in
                    Circle().fill(Color.accentColor.opacity(0.45)).frame(width: 24, height: 24)
                        .position(x: p.x * w, y: (1 - p.y) * h).allowsHitTesting(false)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .aspectRatio(store.padSize.width / store.padSize.height, contentMode: .fit)
    }

    private func edge(_ e: Edge, _ w: Double, _ h: Double) -> some View {
        cell(.edge(e), store.config[e].symbol, store.config[e] == .none, store.activeEdge == e, w, h)
    }
    private func corner(_ c: Corner, _ s: Double) -> some View {
        cell(.corner(c), store.config[c].kind.symbol, store.config[c].kind == .none, false, s, s)
    }
    private func cell(_ z: Zone, _ symbol: String, _ off: Bool, _ live: Bool, _ w: Double, _ h: Double) -> some View {
        let radius = min(11, min(w, h) / 2)
        return Button { zone = z } label: {
            ZStack {
                RoundedRectangle(cornerRadius: radius).fill(live ? Color.accentColor : Color.primary.opacity(0.08))
                RoundedRectangle(cornerRadius: radius).strokeBorder(zone == z ? Color.accentColor : .clear, lineWidth: 2)
                Image(systemName: symbol).font(.system(size: min(15, min(w, h) * 0.62))).foregroundStyle(live ? .white : off ? Color.secondary.opacity(0.5) : .primary)
            }
            .frame(width: w, height: h).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(z.title)
    }
}

struct ButtonEditor: View {
    @Binding var action: ButtonAction
    var body: some View {
        Picker("Toucher deux fois", selection: Binding(get: { action.kind }, set: { action = ButtonAction(kind: $0) })) {
            Text("Aucune").tag(ButtonKind.none)
            Section("Intégrées") { ForEach(ButtonKind.builtin) { Label($0.label, systemImage: $0.symbol).tag($0) } }
            Section("Perso") { ForEach(ButtonKind.custom) { Label($0.label, systemImage: $0.symbol).tag($0) } }
        }
        switch action.kind {
        case .app:
            LabeledContent("App") {
                Button(action.value.isEmpty ? "Choisir…" : Buttons.appName(action.value)) {
                    let p = NSOpenPanel()
                    p.allowedContentTypes = [.application]; p.directoryURL = URL(fileURLWithPath: "/Applications")
                    if p.runModal() == .OK, let u = p.url { action.value = u.path }
                }
            }
        case .url: TextField("Lien", text: $action.value, prompt: Text("youtube.com"))
        case .shortcut: TextField("Nom du raccourci", text: $action.value, prompt: Text("Mode cinéma"))
        case .shell: TextField("Commande", text: $action.value, prompt: Text("open ~/Downloads"))
        case .keys: LabeledContent("Touches") { KeyRecorder(action: $action) }
        default: EmptyView()
        }
        if action.kind != .none { Button("Tester") { Buttons.run(action) } }
    }
}

struct KeyRecorder: View {
    @Binding var action: ButtonAction
    @State private var monitor: Any?
    var body: some View {
        Button(monitor != nil ? "Appuie sur les touches…" : action.value.isEmpty ? "Enregistrer…" : action.value) {
            if monitor != nil { return stop() }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
                let m = e.modifierFlags.intersection([.control, .option, .shift, .command, .function])
                action.keyCode = e.keyCode; action.modifiers = m.rawValue
                action.value = Self.describe(e, m)
                stop()
                return nil
            }
        }
        .onDisappear(perform: stop)
    }
    private func stop() { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }

    static func describe(_ e: NSEvent, _ m: NSEvent.ModifierFlags) -> String {
        let named: [UInt16: String] = [36: "↩", 48: "⇥", 49: "Espace", 51: "⌫", 53: "⎋", 117: "⌦", 123: "←", 124: "→", 125: "↓", 126: "↑",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"]
        return (m.contains(.control) ? "⌃" : "") + (m.contains(.option) ? "⌥" : "") + (m.contains(.shift) ? "⇧" : "")
            + (m.contains(.command) ? "⌘" : "") + (named[e.keyCode] ?? e.charactersIgnoringModifiers?.uppercased() ?? "?")
    }
}
