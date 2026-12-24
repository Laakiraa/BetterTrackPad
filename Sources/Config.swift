import AppKit
import Combine

enum SliderAction: String, Codable, CaseIterable, Identifiable {
    case none, volume, brightness, seek
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: "Aucune"; case .volume: "Volume"
        case .brightness: "Luminosité"; case .seek: "Avancer / reculer la vidéo"
        }
    }
    var symbol: String {
        switch self {
        case .none: "circle.dashed"; case .volume: "speaker.wave.2.fill"
        case .brightness: "sun.max.fill"; case .seek: "forward.fill"
        }
    }
}

enum ButtonKind: String, Codable, CaseIterable, Identifiable {
    case none, playPause, next, previous, mute, lock, screenshot, app, url, keys, shortcut, shell
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: "Aucune"; case .playPause: "Lecture / pause"
        case .next: "Piste suivante"; case .previous: "Piste précédente"
        case .mute: "Couper le son"; case .lock: "Verrouiller l'écran"
        case .screenshot: "Capture d'écran"; case .app: "Ouvrir une app…"
        case .url: "Ouvrir un lien…"; case .keys: "Raccourci clavier…"
        case .shortcut: "Raccourci Apple (Shortcuts)…"; case .shell: "Commande Terminal…"
        }
    }
    var symbol: String {
        switch self {
        case .none: "circle.dashed"; case .playPause: "playpause.fill"
        case .next: "forward.end.fill"; case .previous: "backward.end.fill"
        case .mute: "speaker.slash.fill"; case .lock: "lock.fill"
        case .screenshot: "camera.viewfinder"; case .app: "app.fill"
        case .url: "link"; case .keys: "keyboard"
        case .shortcut: "square.stack.3d.up.fill"; case .shell: "terminal.fill"
        }
    }
    static let builtin: [ButtonKind] = [.playPause, .next, .previous, .mute, .lock, .screenshot]
    static let custom: [ButtonKind] = [.app, .url, .keys, .shortcut, .shell]
}

struct ButtonAction: Codable, Equatable {
    var kind = ButtonKind.none
    var value = ""              // chemin d'app, URL, nom de raccourci, commande, ou libellé des touches
    var keyCode: UInt16 = 0
    var modifiers: UInt = 0
}

enum RequiredKey: String, Codable, CaseIterable, Identifiable {
    case none, control, option, command, function
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: "Aucune"; case .control: "⌃ Contrôle"; case .option: "⌥ Option"
        case .command: "⌘ Commande"; case .function: "fn"
        }
    }
    /// État physique du clavier. NSEvent.modifierFlags ne convient pas : les touches que BetterTrackPad
    /// simule (flèches ← →) y effacent la touche que l'utilisateur maintient.
    var isHeld: Bool {
        let (flag, keys): (CGEventFlags, [CGKeyCode])
        switch self {
        case .none: return true
        case .control: (flag, keys) = (.maskControl, [59, 62])
        case .option: (flag, keys) = (.maskAlternate, [58, 61])
        case .command: (flag, keys) = (.maskCommand, [55, 54])
        case .function: (flag, keys) = (.maskSecondaryFn, [63])
        }
        return CGEventSource.flagsState(.hidSystemState).contains(flag)
            || keys.contains { CGEventSource.keyState(.hidSystemState, key: $0) }
    }
}

struct Config: Codable, Equatable {
    var enabled = true
    var left = SliderAction.brightness, right = SliderAction.volume
    var top = SliderAction.seek, bottom = SliderAction.none
    var topLeft = ButtonAction(kind: .mute), topRight = ButtonAction(kind: .playPause)
    var bottomLeft = ButtonAction(), bottomRight = ButtonAction()
    var sensitivity = 1.0
    var edgeWidth = 6.0
    var requiredKey = RequiredKey.none
    var ignoreWhileTyping = true
    var showHUD = true

    subscript(e: Edge) -> SliderAction {
        get { switch e { case .left: left; case .right: right; case .top: top; case .bottom: bottom } }
        set { switch e { case .left: left = newValue; case .right: right = newValue
                         case .top: top = newValue; case .bottom: bottom = newValue } }
    }
    subscript(c: Corner) -> ButtonAction {
        get { switch c { case .topLeft: topLeft; case .topRight: topRight
                         case .bottomLeft: bottomLeft; case .bottomRight: bottomRight } }
        set { switch c { case .topLeft: topLeft = newValue; case .topRight: topRight = newValue
                         case .bottomLeft: bottomLeft = newValue; case .bottomRight: bottomRight = newValue } }
    }
}

final class Store: ObservableObject {
    static let shared = Store()
    @Published var config: Config { didSet { if config != oldValue, persists { save() } } }
    /// Doigts normalisés (0…1), publiés seulement quand la fenêtre de réglages est visible.
    @Published var liveFingers: [CGPoint] = []
    /// Taille physique du trackpad en mm, pour dessiner les zones à l'échelle.
    @Published var padSize = CGSize(width: 127, height: 77)
    @Published var activeEdge: Edge?
    @Published var accessibility = AXIsProcessTrusted()
    var settingsVisible = false
    var persists = true

    private init() {
        config = UserDefaults.standard.data(forKey: "config")
            .flatMap { try? JSONDecoder().decode(Config.self, from: $0) } ?? Config()
    }
    private func save() { UserDefaults.standard.set(try? JSONEncoder().encode(config), forKey: "config") }
}
