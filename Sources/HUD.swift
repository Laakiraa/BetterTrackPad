import AppKit
import SwiftUI

final class HUDModel: ObservableObject {
    @Published var symbol = "speaker.wave.2.fill"
    @Published var text = ""
    @Published var level: Double?
}

struct HUDView: View {
    @ObservedObject var model: HUDModel
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: model.symbol).font(.system(size: 17, weight: .semibold)).frame(width: 26)
            if let level = model.level {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.primary.opacity(0.15))
                        Capsule().fill(.primary).frame(width: max(6, g.size.width * level))
                    }
                }
                .frame(width: 170, height: 6)
                Text("\(Int((level * 100).rounded()))").font(.system(size: 13, weight: .medium)).monospacedDigit().frame(width: 30, alignment: .trailing)
            } else {
                Text(model.text).font(.system(size: 13, weight: .medium)).lineLimit(1).frame(maxWidth: 320)
            }
        }
        .padding(.horizontal, 18).frame(height: 48)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.primary.opacity(0.1)))
        .fixedSize()
        .frame(width: 440, height: 80)
    }
}

final class HUD {
    static let shared = HUD()
    private let model = HUDModel()
    private var hide: DispatchWorkItem?
    private var generation = 0
    private lazy var panel: NSPanel = {
        let p = NSPanel(contentRect: .init(x: 0, y: 0, width: 440, height: 80),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .screenSaver
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.contentView = NSHostingView(rootView: HUDView(model: model))
        return p
    }()

    func show(symbol: String, text: String = "", level: Double? = nil) {
        guard Store.shared.config.showHUD else { return }
        present(symbol, text, level)
    }
    /// Toujours affiché, même HUD désactivé : sinon le geste semble ne rien faire.
    func needsAccessibility() { present("hand.raised.fill", L("Autorise BetterTrackPad dans Accessibilité", "Allow BetterTrackPad in Accessibility"), nil) }

    private func present(_ symbol: String, _ text: String, _ level: Double?) {
        model.symbol = symbol; model.text = text; model.level = level
        generation += 1
        let mouse = NSEvent.mouseLocation
        if let s = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main {
            panel.setFrameOrigin(.init(x: s.frame.midX - 220, y: s.visibleFrame.minY + 50))
        }
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        hide?.cancel()
        let g = generation
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.25; self.panel.animator().alphaValue = 0 },
                completionHandler: { if self.generation == g { self.panel.orderOut(nil) } })
        }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1, execute: work)
    }
}
