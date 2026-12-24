import Foundation
var failures = 0
func expect(_ name: String, _ ok: Bool) { print(ok ? "ok   " : "ÉCHEC", name); if !ok { failures += 1 } }

func engine() -> GestureEngine {
    let e = GestureEngine()
    e.activeEdges = Set(Edge.allCases); e.activeCorners = [.topLeft, .topRight]
    return e
}
var clock = 0.0
/// Simule un doigt qui va de a à b en 20 images, puis se lève.
func drag(_ e: GestureEngine, _ a: (Double, Double), _ b: (Double, Double), dur: Double = 0.2, button: Bool = false,
          extra: Bool = false, allow: Bool = true) -> [GestureEvent] {
    var out: [GestureEvent] = []
    for i in 0...20 {
        let k = Double(i) / 20
        var f = [Finger(id: 1, x: a.0 + (b.0 - a.0) * k, y: a.1 + (b.1 - a.1) * k)]
        if extra && i > 10 { f.append(Finger(id: 2, x: 60, y: 40)) }
        out += e.process(f, time: clock, buttonDown: button && i > 0) { allow }
        clock += dur / 20
    }
    out += e.process([], time: clock, buttonDown: false) { allow }
    return out
}
func total(_ ev: [GestureEvent]) -> Double { ev.reduce(0) { if case .changed(_, let mm) = $1 { return $0 + mm }; return $0 } }

var r = drag(engine(), (125, 20), (125, 60))
expect("bord droit vers le haut", r.first == .began(.right) && r.last == .ended(.right) && total(r) > 30)
r = drag(engine(), (2, 60), (2, 20)); expect("bord gauche vers le bas = négatif", r.first == .began(.left) && total(r) < -30)
r = drag(engine(), (30, 75), (90, 75)); expect("bord haut horizontal", r.first == .began(.top) && total(r) > 50)
r = drag(engine(), (125, 72), (125, 30)); expect("depuis un coin, le sens choisit le bord", r.first == .began(.right))
r = drag(engine(), (125, 72), (80, 72)); expect("même coin, à l'horizontale", r.first == .began(.top))
expect("départ au centre ignoré", drag(engine(), (60, 40), (126, 40)).isEmpty)
expect("quitter le bord vers le centre ignoré", drag(engine(), (125, 40), (60, 40)).isEmpty)
expect("clic physique ignoré", drag(engine(), (125, 20), (125, 60), button: true).isEmpty)
expect("frappe / touche requise bloque", drag(engine(), (125, 20), (125, 60), allow: false).isEmpty)
r = drag(engine(), (125, 20), (125, 60), extra: true); expect("second doigt arrête le geste", r.last == .ended(.right) && total(r) < 25)
var off = engine(); off.activeEdges = []; expect("bord désactivé ignoré", drag(off, (125, 20), (125, 60)).isEmpty)

var e = engine(); r = drag(e, (5, 70), (5, 70), dur: 0.08)
expect("un seul tap n'agit pas", r == [.tapped(.topLeft)])
clock += 0.12; r = drag(e, (6, 70), (6, 70), dur: 0.08); expect("double tap", r.contains(.doubleTapped(.topLeft)))
clock += 0.12; r = drag(e, (6, 70), (6, 70), dur: 0.08); expect("triple tap ne redéclenche pas", r == [.tapped(.topLeft)])
clock += 1; r = drag(e, (6, 70), (6, 70), dur: 0.08); expect("taps trop espacés", r == [.tapped(.topLeft)])
clock += 0.1; r = drag(e, (122, 70), (122, 70), dur: 0.08); expect("deux coins différents", r == [.tapped(.topRight)])
expect("appui long n'est pas un tap", drag(engine(), (5, 70), (5, 70), dur: 0.8).isEmpty)
expect("coin sans action ignoré", drag(engine(), (5, 10), (5, 10), dur: 0.08).isEmpty)
print(failures == 0 ? "Tous les tests passent" : "\(failures) échec(s)"); exit(failures == 0 ? 0 : 1)
