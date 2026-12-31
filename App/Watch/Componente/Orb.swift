import SwiftUI

enum StareOrb: String, CaseIterable { case asteapta, cauta, gandeste, raspunde, nuStie, actualizeaza }

/// Tot ce poate varia la orb. Stările sunt doar valori; trecerea dintre ele e o interpolare.
struct ForeOrb {
    var a: SIMD3<Double>, b: SIMD3<Double>, c: SIMD3<Double>   // culorile luminii
    var viteza: Double, unda: Double, lumina: Double, marime: Double
    var ochi: Double, zambet: Double, inclinare: Double, privireX: Double, privireY: Double
    var baleiaj: Double      // ochii caută stânga-dreapta
    var scantei: Double, inel: Double

    static func pentru(_ s: StareOrb) -> ForeOrb {
        switch s {
        case .asteapta: ForeOrb(a: [0.36, 0.42, 1.0], b: [0.62, 0.35, 1.0], c: [0.25, 0.85, 1.0], viteza: 0.55, unda: 0.10, lumina: 0.85, marime: 1.0, ochi: 1, zambet: 0.15, inclinare: 0, privireX: 0, privireY: 0, baleiaj: 0, scantei: 0, inel: 0)
        case .cauta: ForeOrb(a: [0.10, 0.70, 1.0], b: [0.15, 0.95, 0.85], c: [0.45, 0.60, 1.0], viteza: 1.9, unda: 0.14, lumina: 1.0, marime: 0.96, ochi: 0.95, zambet: 0, inclinare: 0, privireX: 0, privireY: 0, baleiaj: 1, scantei: 1, inel: 0)
        case .gandeste: ForeOrb(a: [0.62, 0.30, 1.0], b: [0.98, 0.38, 0.85], c: [0.40, 0.45, 1.0], viteza: 1.25, unda: 0.20, lumina: 0.95, marime: 0.98, ochi: 0.55, zambet: 0, inclinare: 0.10, privireX: 0.35, privireY: -0.75, baleiaj: 0, scantei: 0.35, inel: 0)
        case .raspunde: ForeOrb(a: [0.15, 0.90, 0.62], b: [0.30, 0.72, 1.0], c: [0.80, 1.0, 0.55], viteza: 1.0, unda: 0.13, lumina: 1.12, marime: 1.05, ochi: 1, zambet: 1, inclinare: 0, privireX: 0, privireY: 0.1, baleiaj: 0, scantei: 0, inel: 0)
        case .nuStie: ForeOrb(a: [1.0, 0.62, 0.22], b: [0.95, 0.40, 0.30], c: [1.0, 0.82, 0.45], viteza: 0.35, unda: 0.07, lumina: 0.72, marime: 0.93, ochi: 0.8, zambet: -0.75, inclinare: -0.14, privireX: 0, privireY: 0.45, baleiaj: 0, scantei: 0, inel: 0)
        case .actualizeaza: ForeOrb(a: [0.25, 0.80, 1.0], b: [0.35, 0.50, 1.0], c: [0.55, 1.0, 0.90], viteza: 0.9, unda: 0.10, lumina: 0.95, marime: 0.88, ochi: 0.7, zambet: 0.2, inclinare: 0, privireX: 0, privireY: 0.3, baleiaj: 0, scantei: 0, inel: 1)
        }
    }
    static func amesteca(_ x: ForeOrb, _ y: ForeOrb, _ t: Double) -> ForeOrb {
        func m(_ p: Double, _ q: Double) -> Double { p + (q - p) * t }
        return ForeOrb(a: x.a + (y.a - x.a) * t, b: x.b + (y.b - x.b) * t, c: x.c + (y.c - x.c) * t, viteza: m(x.viteza, y.viteza), unda: m(x.unda, y.unda), lumina: m(x.lumina, y.lumina), marime: m(x.marime, y.marime),
                       ochi: m(x.ochi, y.ochi), zambet: m(x.zambet, y.zambet), inclinare: m(x.inclinare, y.inclinare), privireX: m(x.privireX, y.privireX), privireY: m(x.privireY, y.privireY), baleiaj: m(x.baleiaj, y.baleiaj), scantei: m(x.scantei, y.scantei), inel: m(x.inel, y.inel))
    }
}

/// Ține faza între cadre: viteza se poate schimba fără ca mișcarea să sară.
private final class MiscareOrb {
    var acum = ForeOrb.pentru(.asteapta)
    var faza = 0.0, ultim: Double?
    func pas(_ t: Double, spre s: StareOrb) {
        let dt = min(0.1, max(0, t - (ultim ?? t))); ultim = t
        acum = ForeOrb.amesteca(acum, .pentru(s), 1 - exp(-dt * 5.5))   // ~0,4 s până aproape de țintă
        faza += dt * acum.viteza
    }
}

struct Orb: View {
    var stare: StareOrb
    var progres: Double = 0
    var simplu = false          // în timpul generării: mai puține cadre și fără detalii
    @State private var m = MiscareOrb()
    @Environment(\.accessibilityReduceMotion) private var faraMiscare
    @Environment(\.isLuminanceReduced) private var ecranStins
    @Environment(\.scenePhase) private var faza

    var body: some View {
        let oprit = ecranStins || faza == .background
        Group {
            if faraMiscare || oprit {
                Canvas { g, s in deseneaza(&g, s, .pentru(stare), faza: 0.8, clipit: 1) }
                    .id(stare).transition(.opacity).animation(.easeInOut(duration: 0.3), value: stare)
            } else {
                TimelineView(.animation(minimumInterval: simplu ? 1 / 20 : 1 / 60)) { tl in
                    Canvas(rendersAsynchronously: false) { g, s in
                        let t = tl.date.timeIntervalSinceReferenceDate
                        m.pas(t, spre: stare)
                        // clipește la ~4 secunde, uneori de două ori
                        let c = t.truncatingRemainder(dividingBy: 4.3), d = min(abs(c - 0.12), abs(c - (Int(t / 4.3) % 3 == 0 ? 0.42 : 0.12)))
                        deseneaza(&g, s, m.acum, faza: m.faza, clipit: min(1, d / 0.09))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(ecranStins ? 0.45 : 1)
        .accessibilityElement().accessibilityLabel(eticheta)
    }

    private var eticheta: String { switch stare { case .asteapta: "Assistant is waiting"; case .cauta: "Searching"; case .gandeste: "Thinking"; case .raspunde: "Answering"; case .nuStie: "Does not know"; case .actualizeaza: "Updating" } }

    private func culoare(_ v: SIMD3<Double>, _ a: Double = 1) -> Color { Color(.sRGB, red: v.x, green: v.y, blue: v.z, opacity: a) }

    private func deseneaza(_ g: inout GraphicsContext, _ s: CGSize, _ f: ForeOrb, faza t: Double, clipit: Double) {
        let L = min(s.width, s.height), centru = CGPoint(x: s.width / 2, y: s.height / 2)
        let respira = 1 + 0.018 * sin(t * 2.1)
        let R = L * 0.36 * f.marime * respira

        // 1. aura
        g.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s.width, height: s.height)),
               with: .radialGradient(Gradient(stops: [.init(color: culoare(f.a, 0.50 * f.lumina), location: 0), .init(color: culoare(f.b, 0.20 * f.lumina), location: 0.45), .init(color: .clear, location: 1)]), center: centru, startRadius: R * 0.72, endRadius: L * 0.5))

        // 2. corpul, cu margine vie
        let corp = forma(centru, R, f.unda, t, simplu ? 24 : 48)
        g.drawLayer { k in
            k.clip(to: corp)
            k.fill(corp, with: .radialGradient(Gradient(colors: [culoare(f.a * 0.42), culoare(f.b * 0.20), culoare(f.a * 0.10)]), center: CGPoint(x: centru.x, y: centru.y - R * 0.25), startRadius: 0, endRadius: R * 1.25))
            k.blendMode = .plusLighter
            // luminile din interior, care se rotesc cu viteze diferite
            let lumini: [(SIMD3<Double>, Double, Double, Double, Double)] = [(f.a, 0.0, 1.00, 0.52, 0.95), (f.b, 2.1, -0.73, 0.55, 0.90), (f.c, 4.2, 1.31, 0.50, 0.70), (f.b, 5.3, 0.57, 0.36, 0.65), (f.c, 1.2, -1.17, 0.62, 0.55)]
            for (i, l) in lumini.enumerated() where !simplu || i < 3 {
                let u = l.1 + t * l.2, p = CGPoint(x: centru.x + cos(u) * R * l.3, y: centru.y + sin(u * 1.13 + Double(i)) * R * l.3 * 0.85), r = R * l.4
                k.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)),
                       with: .radialGradient(Gradient(stops: [.init(color: culoare(l.0, 0.78 * f.lumina), location: 0), .init(color: culoare(l.0, 0.26 * f.lumina), location: 0.5), .init(color: .clear, location: 1)]), center: p, startRadius: 0, endRadius: r))
            }
            // sclipirea de sticlă, sus
            let h = CGRect(x: centru.x - R * 0.62, y: centru.y - R * 0.98, width: R * 1.24, height: R * 0.75)
            k.fill(Path(ellipseIn: h), with: .linearGradient(Gradient(colors: [.white.opacity(0.42), .clear]), startPoint: CGPoint(x: h.midX, y: h.minY), endPoint: CGPoint(x: h.midX, y: h.maxY)))
        }
        // marginea luminată
        g.stroke(corp, with: .linearGradient(Gradient(colors: [.white.opacity(0.55), culoare(f.c, 0.25), culoare(f.a, 0.65)]), startPoint: CGPoint(x: centru.x, y: centru.y - R), endPoint: CGPoint(x: centru.x, y: centru.y + R)), lineWidth: max(0.8, L * 0.008))

        // 3. scântei în jur, când caută
        if f.scantei > 0.02, !simplu {
            for i in 0..<9 {
                let k = Double(i), u = k * 0.698 + t * (1.1 + 0.07 * k), rr = R * (1.17 + 0.10 * sin(t * 1.7 + k * 1.9)), q = L * (0.011 + 0.007 * sin(t * 3 + k * 2.3))
                let p = CGPoint(x: centru.x + cos(u) * rr, y: centru.y + sin(u) * rr * 0.96)
                g.fill(Path(ellipseIn: CGRect(x: p.x - q, y: p.y - q, width: 2 * q, height: 2 * q)), with: .color(culoare(i % 2 == 0 ? f.c : f.a, 0.85 * f.scantei)))
            }
        }

        // 4. inelul de progres
        if f.inel > 0.02 {
            let ri = L * 0.455, w = L * 0.032
            g.stroke(Path { $0.addArc(center: centru, radius: ri, startAngle: .zero, endAngle: .degrees(360), clockwise: false) }, with: .color(.white.opacity(0.13 * f.inel)), lineWidth: w)
            let st = progres > 0 ? -90 : t * 140, lung = progres > 0 ? 360 * progres : 80
            g.stroke(Path { $0.addArc(center: centru, radius: ri, startAngle: .degrees(st), endAngle: .degrees(st + max(4, lung)), clockwise: false) }, with: .color(culoare(f.c, f.inel)), style: StrokeStyle(lineWidth: w, lineCap: .round))
        }

        // 5. ochii
        let cauta = f.baleiaj * sin(t * 2.0)
        let ox = centru.x + R * (0.16 * f.privireX + 0.24 * cauta), oy = centru.y + R * (-0.02 + 0.13 * f.privireY)
        let lat = R * 0.155, inalt = R * 0.44 * f.ochi * max(0.08, clipit)
        for semn in [-1.0, 1.0] {
            let p = CGPoint(x: ox + semn * R * 0.29, y: oy)
            g.drawLayer { k in
                k.translateBy(x: p.x, y: p.y); k.rotate(by: .radians(semn * f.inclinare))
                k.addFilter(.shadow(color: .white.opacity(0.7), radius: simplu ? 0 : R * 0.07))
                if f.zambet > 0.55, clipit > 0.5 {     // ochi zâmbitori: arce
                    let z = (f.zambet - 0.55) / 0.45
                    var c = Path(); let h = R * 0.20
                    c.move(to: CGPoint(x: -lat * 1.25, y: h * 0.4)); c.addQuadCurve(to: CGPoint(x: lat * 1.25, y: h * 0.4), control: CGPoint(x: 0, y: -h * (0.6 + z)))
                    k.stroke(c, with: .color(.white), style: StrokeStyle(lineWidth: R * 0.105, lineCap: .round))
                } else {
                    k.fill(Path(roundedRect: CGRect(x: -lat / 2 - 0.5, y: -inalt / 2, width: lat + 1, height: max(inalt, R * 0.05)), cornerRadius: lat / 2), with: .color(.white))
                }
            }
        }
        // gura apare doar când nu știe: o linie mică, lăsată
        if f.zambet < -0.2 {
            let z = min(1, (-f.zambet - 0.2) / 0.5), y = centru.y + R * 0.42
            var c = Path(); c.move(to: CGPoint(x: centru.x - R * 0.15, y: y + R * 0.05)); c.addQuadCurve(to: CGPoint(x: centru.x + R * 0.15, y: y + R * 0.05), control: CGPoint(x: centru.x, y: y - R * 0.09))
            g.stroke(c, with: .color(.white.opacity(0.9 * z)), style: StrokeStyle(lineWidth: R * 0.065, lineCap: .round))
        }
    }

    /// Un cerc ușor ondulat, închis cu curbe line.
    private func forma(_ c: CGPoint, _ R: Double, _ unda: Double, _ t: Double, _ n: Int) -> Path {
        var p: [CGPoint] = []; p.reserveCapacity(n)
        for i in 0..<n {
            let u = Double(i) / Double(n) * 2 * .pi
            let r = R * (1 + unda * 0.30 * (sin(u * 3 + t * 1.6) * 0.5 + sin(u * 2 - t * 1.1) * 0.35 + sin(u * 5 + t * 2.3) * 0.15))
            p.append(CGPoint(x: c.x + cos(u) * r, y: c.y + sin(u) * r))
        }
        func mij(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        return Path { q in q.move(to: mij(p[n - 1], p[0])); for i in 0..<n { q.addQuadCurve(to: mij(p[i], p[(i + 1) % n]), control: p[i]) }; q.closeSubpath() }
    }
}
