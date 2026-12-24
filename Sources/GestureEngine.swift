import Foundation

enum Edge: String, Codable, CaseIterable { case left, right, top, bottom
    var isVertical: Bool { self == .left || self == .right }
}
enum Corner: String, Codable, CaseIterable { case topLeft, topRight, bottomLeft, bottomRight }

/// Position en millimètres, origine en bas à gauche du trackpad.
struct Finger: Equatable { var id: Int; var x: Double; var y: Double }

enum GestureEvent: Equatable {
    case began(Edge)
    case changed(Edge, mm: Double)   // positif = vers le haut / la droite
    case ended(Edge)
    case tapped(Corner)              // un tap (peut être le premier d'un double)
    case doubleTapped(Corner)
}

/// Reconnaissance pure, sans dépendance système : testable avec des doigts simulés.
final class GestureEngine {
    var width = 127.0, height = 77.0
    var edgeWidth = 6.0
    var cornerSize = 15.0
    var activeEdges: Set<Edge> = []
    var activeCorners: Set<Corner> = []

    private let activation = 3.0, tapMove = 2.0, tapTime = 0.25, doubleTapGap = 0.4

    private enum State {
        case idle
        case pending(start: Finger, time: Double, edges: Set<Edge>, corner: Corner?, maxMove: Double)
        case sliding(Edge, last: Finger)
        case ignored                 // on attend que tous les doigts se lèvent
    }
    private var state = State.idle
    private var lastTap: (corner: Corner, time: Double)?

    var isSliding: Bool { if case .sliding = state { return true }; return false }

    /// `canStart` n'est évalué qu'à la pose d'un doigt.
    func process(_ fingers: [Finger], time: Double, buttonDown: Bool, canStart: () -> Bool) -> [GestureEvent] {
        switch state {
        case .idle:
            guard let f = fingers.first else { return [] }
            guard fingers.count == 1, !buttonDown else { state = .ignored; return [] }
            let edges = edges(at: f), corner = corner(at: f)
            if (edges.isEmpty && corner == nil) || !canStart() { state = .ignored; return [] }
            state = .pending(start: f, time: time, edges: edges, corner: corner, maxMove: 0)
            return []

        case let .pending(start, t0, edges, corner, maxMove):
            if fingers.isEmpty {
                state = .idle
                guard let corner, time - t0 <= tapTime, maxMove <= tapMove else { return [] }
                if let l = lastTap, l.corner == corner, t0 - l.time <= doubleTapGap {
                    lastTap = nil
                    return [.tapped(corner), .doubleTapped(corner)]
                }
                lastTap = (corner, time)
                return [.tapped(corner)]
            }
            guard fingers.count == 1, fingers[0].id == start.id, !buttonDown else { state = .ignored; return [] }
            let f = fingers[0], dx = f.x - start.x, dy = f.y - start.y
            let dist = (dx * dx + dy * dy).squareRoot()
            guard dist >= activation else {
                state = .pending(start: start, time: t0, edges: edges, corner: corner, maxMove: max(maxMove, dist))
                return []
            }
            let vertical = abs(dy) > 2 * abs(dx), horizontal = abs(dx) > 2 * abs(dy)
            guard let edge = edges.first(where: { $0.isVertical ? vertical : horizontal }) else {
                state = .ignored; return []
            }
            state = .sliding(edge, last: f)
            return [.began(edge)]

        case let .sliding(edge, last):
            guard fingers.count == 1, fingers[0].id == last.id, !buttonDown else {
                state = fingers.isEmpty ? .idle : .ignored
                return [.ended(edge)]
            }
            let f = fingers[0], d = edge.isVertical ? f.y - last.y : f.x - last.x
            state = .sliding(edge, last: f)
            return d == 0 ? [] : [.changed(edge, mm: d)]

        case .ignored:
            if fingers.isEmpty { state = .idle }
            return []
        }
    }

    private func edges(at f: Finger) -> Set<Edge> {
        var s: Set<Edge> = []
        if f.x <= edgeWidth { s.insert(.left) }
        if f.x >= width - edgeWidth { s.insert(.right) }
        if f.y <= edgeWidth { s.insert(.bottom) }
        if f.y >= height - edgeWidth { s.insert(.top) }
        return s.intersection(activeEdges)
    }

    private func corner(at f: Finger) -> Corner? {
        let l = f.x <= cornerSize, r = f.x >= width - cornerSize
        let b = f.y <= cornerSize, t = f.y >= height - cornerSize
        let c: Corner? = t && l ? .topLeft : t && r ? .topRight : b && l ? .bottomLeft : b && r ? .bottomRight : nil
        return c.flatMap { activeCorners.contains($0) ? $0 : nil }
    }
}
