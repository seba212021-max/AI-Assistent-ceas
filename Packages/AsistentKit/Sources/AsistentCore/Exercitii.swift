import Foundation

/// Restul tipurilor de exerciții școlare: funcții, geometrie, numărare, mecanică, circuite, soluții și cumpărături.
extension Liceu {
    static let NT = #"(-?\d+(?:[.,]\d+)?)"#
    /// Expresia unei funcții scrise în întrebare: „f(x) = x² − 4x + 1”, „y = …”, „funcției x³ + x”.
    static func expresia(_ x: Text1) -> (String, Analiza.E)? {
        guard let g = x.g(#"(?:f ?\(x\) ?= ?|\by ?= ?|(?:functi(?:a|ei|ii)|\blui) )((?:[-+*/^().,|\dx√ ]|sin|cos|tg|ln|lg|log\d*|sqrt|radical(?: din)?|e(?=\^))*x(?:[-+*/^().,|\dx√ ]|sin|cos|tg|ln|lg|log\d*|sqrt|radical(?: din)?|e(?=\^))*)"#) else { return nil }
        var e = g[1].replacingOccurrences(of: "radical din", with: "sqrt").replacingOccurrences(of: ", ", with: " ; ").components(separatedBy: " ; ")[0].trimmingCharacters(in: CharacterSet(charactersIn: " .,"))
        while e.filter({ $0 == "(" }).count < e.filter({ $0 == ")" }).count, e.hasSuffix(")") { e.removeLast() }
        return Analiza.citeste(e, "x").map { (e, $0.0) }
    }
    static func f(_ d: Double) -> String { Analiza.exact(d).map { $0.replacingOccurrences(of: "-", with: "−") } ?? s(d).replacingOccurrences(of: "-", with: "−") }
    static func liniara(_ m: Double, _ n: Double) -> String { let a = m == 1 ? "x" : m == -1 ? "−x" : m == 0 ? "" : f(m).contains("/") ? "(\(f(m)))x" : f(m) + "x"; return a.isEmpty ? f(n) : a + (n == 0 ? "" : n > 0 ? " + " + f(n) : " − " + f(-n)) }

    static func functii2(_ x: Text1) -> R? {
        // „C(10,3)”, „A(5,2)”
        if let g = Calcul.gaseste(#"^\W*(?:(?i:cât este|cat este|cât e|cat e|calculează|calculeaza) )?([CA]) ?\( ?(\d+) ?[,;] ?(\d+) ?\)\W*$"#, x.brut), let n = Int(g[2]), let k = Int(g[3]), k <= n, n < 170 { let c = comb(n, k), fk = (1...max(1, k)).reduce(1.0) { $0 * Double($1) }; return R(rezultat: s(g[1] == "C" ? c : c * fk), pasi: [g[1] == "C" ? "Combinări: n!/(k!(n − k)!)" : "Aranjamente: n!/(n − k)!"]) }
        // sin²(30°), cos² 45°
        if let g = x.g(#"^\W*(?:cat (?:este|e|face) |calculeaza )?([-+*/(). \d]*(?:(?:sin|cos|tg)\^2 ?\(?\d+ ?(?:°|de grade|grade)?\)?[-+*/(). \d]*)+)\W*$"#) { return Calcul.rezolva(g[1].replacingOccurrences(of: #"(sin|cos|tg)\^2 ?\(?(\d+) ?(?:°|de grade|grade)?\)?"#, with: "($1($2°))^2", options: .regularExpression)) }
        // ecuația cercului din centru și rază
        if x.are("cerc"), x.are("ecuati"), let c = x.g(#"\( ?\#(NT) ?[,;] ?\#(NT) ?\)"#), let r = x.g(#"\braza\w* (?:de |este |e |= ?)?(\#(N))"#).map({ nr($0[1]) }) { func b(_ v: String, _ a: Double) -> String { a == 0 ? "\(v)²" : "(\(v) \(a > 0 ? "−" : "+") \(f(abs(a))))²" }; return R(rezultat: "\(b("x", nr(c[1]))) + \(b("y", nr(c[2]))) = \(f(r * r))", pasi: ["(x − a)² + (y − b)² = r², cu centrul (a; b)"]) }
        // două drepte: paralele sau perpendiculare; dreapta printr-un punct
        let dr = x.toate(#"\by ?= ?(-?\d*(?:[.,/]\d+)?)x ?(?:([+-]) ?(\d+(?:[.,]\d+)?))?(?!\^)"#).map { g -> (Double, Double) in (g[1].isEmpty ? 1 : g[1] == "-" ? -1 : fr(g[1]), g[3].isEmpty ? 0 : (g[2] == "-" ? -1 : 1) * nr(g[3])) }
        if dr.count == 2, x.are("paralel|perpendicular|pozitia") { let (m1, n1) = dr[0], (m2, n2) = dr[1], p = ["m₁ = \(f(m1)), m₂ = \(f(m2))"]; if m1 == m2 { return R(rezultat: n1 == n2 ? "Sunt aceeași dreaptă" : x.are("perpendicular") ? "Nu sunt perpendiculare, sunt paralele" : "Da, sunt paralele", pasi: p + ["Pante egale."]) }; let per = abs(m1 * m2 + 1) < 1e-12; return R(rezultat: per ? "Sunt perpendiculare" : x.are("paralel") ? "Nu sunt paralele" : "Nu sunt perpendiculare", pasi: p + ["m₁·m₂ = \(f(m1 * m2))"]) }
        if dr.count == 1, x.are("paralel|perpendicular"), let c = x.g(#"\( ?\#(NT) ?[,;] ?\#(NT) ?\)"#) { let per = x.are("perpendicular"), m0 = dr[0].0; guard !per || m0 != 0 else { return R(rezultat: "x = \(f(nr(c[1])))", pasi: ["Perpendiculara pe o dreaptă orizontală este verticală."]) }; let m = per ? -1 / m0 : m0; return R(rezultat: "y = \(liniara(m, nr(c[2]) - m * nr(c[1])))", pasi: [per ? "Perpendiculara are panta −1/m = \(f(m))" : "Paralela are aceeași pantă, \(f(m))", "y − y₀ = m(x − x₀)"]) }
        if x.are("origine"), x.are("distant|departe"), let c = x.g(#"\( ?\#(NT) ?[,;] ?\#(NT) ?\)"#) { return R(rezultat: val(hypot(nr(c[1]), nr(c[2]))), pasi: ["d = √(x² + y²) = √(\(f(nr(c[1]) * nr(c[1]))) + \(f(nr(c[2]) * nr(c[2]))))"]) }
        // integralele lui sin²x și cos²x
        if x.are("integral|primitiv"), !x.are("de la|\\["), let g = x.g(#"\b(sin|cos)\^2 ?\(?x\)?(?: ?dx)?\W*$"#) { let p = g[1] == "sin"; return R(rezultat: "x/2 \(p ? "−" : "+") sin(2x)/4 + C", pasi: [p ? "sin²x = (1 − cos 2x)/2" : "cos²x = (1 + cos 2x)/2"]) }
        // relațiile lui Viète
        if x.are(#"radacin|soluti"#), x.are(#"\bsuma\b|\bprodus|x1|x_1|x₁"#), let g = x.g(#"((?:-?\d*[.,]?\d*)x\^2(?: ?[+-] ?\d*[.,]?\d*x)?(?: ?[+-] ?\d+(?:[.,]\d+)?)?) ?= ?0"#), let k = coef(g[1]), k[0] != 0 {
            let S = -k[1] / k[0], P = k[2] / k[0], t = x.t.replacingOccurrences(of: "x_", with: "x").replacingOccurrences(of: "₁", with: "1").replacingOccurrences(of: "₂", with: "2").replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "·", with: "")
            let baza = ["S = x₁ + x₂ = −b/a = \(f(S))", "P = x₁·x₂ = c/a = \(f(P))"]
            func cere(_ m: String) -> Bool { t.range(of: m, options: .regularExpression) != nil }
            if cere(#"x1\^2\+x2\^2"#) || x.are("suma patratelor") { return R(rezultat: f(S * S - 2 * P), pasi: baza + ["x₁² + x₂² = S² − 2P"]) }
            if cere(#"x1\^3\+x2\^3"#) { return R(rezultat: f(S * S * S - 3 * S * P), pasi: baza + ["x₁³ + x₂³ = S³ − 3SP"]) }
            if cere(#"1/x1\+1/x2"#) || x.are("suma inverselor") { return P == 0 ? nil : R(rezultat: f(S / P), pasi: baza + ["1/x₁ + 1/x₂ = S/P"]) }
            if x.are(#"\bsuma\b"#), x.are(#"\bprodus"#) { return R(rezultat: "S = \(f(S)), P = \(f(P))", pasi: baza) }
            if cere(#"x1\+x2"#) || x.are(#"\bsuma (?:radacin|soluti)"#) { return R(rezultat: f(S), pasi: [baza[0]]) }
            if cere(#"x1x2"#) || x.are(#"\bprodusul (?:radacin|soluti)"#) { return R(rezultat: f(P), pasi: [baza[1]]) }
        }
        // m pentru o singură rădăcină, funcția fără „= 0”
        if x.are(#"(?:o|singura) (?:singura )?(?:radacina|solutie)|radacina dubla|tangent\w* (?:la )?axei"#), !x.t.contains("= 0"), let g = x.g(#"(\d*x\^2 ?[+-] ?\d*m\*?x ?[+-] ?\d+)"#) { return algebra(Text1(g[1] + " = 0 soluție dublă")) }
        // panta unei drepte
        if x.are(#"\bpanta\b"#), let g = x.g(#"(-?\d*[.,]?\d*)x ?([+-]) ?(\d*[.,]?\d*)y ?(?:[+-] ?\d+(?:[.,]\d+)?)? ?= ?-?\d+"#) { let c = { (z: String) in z.isEmpty ? 1.0 : z == "-" ? -1 : nr(z) }, a = c(g[1]), b = c(g[3]) * (g[2] == "-" ? -1 : 1); guard b != 0 else { return R(rezultat: "Nu are pantă", pasi: ["Dreapta este verticală."]) }; return R(rezultat: "m = \(f(-a / b))", pasi: ["Din ax + by + c = 0: m = −a/b = \(f(-a))/\(f(b))"]) }
        // conjugatul
        if x.are("conjugat"), let g = x.g(#"(-?\d*(?:[.,]\d+)?) ?([+-]) ?(\d*(?:[.,]\d+)?)i\b"#), !x.are("/") { return R(rezultat: "\(g[1]) \(g[2] == "-" ? "+" : "−") \(g[3])i".trimmingCharacters(in: .whitespaces), pasi: ["Conjugatul lui a + bi este a − bi: se schimbă semnul părții imaginare."]) }
        guard x.t.contains("x"), let (e, fx) = expresia(x) else { return nil }
        let e2 = Calcul.frumos(e)
        // tangenta la grafic
        if x.are("tangent"), x.are("ecuati|dreapt"), let g = x.g(#"\b(?:in|pentru|punctul|abscisa)\b[^=]{0,30}?(?:x(?:0|_0)? ?= ?|abscisa )\#(NT)"#) { let a = nr(g[1]), m = Analiza.deriv(fx).val(a), y = fx.val(a); guard m.isFinite, y.isFinite else { return nil }; return R(rezultat: "y = \(liniara(m, y - m * a))", pasi: ["f(\(f(a))) = \(f(y))", "Panta: f′(\(f(a))) = \(f(m))", "y − f(x₀) = f′(x₀)(x − x₀)"]) }
        // intervalele de monotonie
        if x.are("monoton|crescatoare|descrescatoare"), !x.are("sir") {
            let d = Analiza.deriv(fx); guard fx.val(0.31).isFinite || fx.val(3.1).isFinite, !e.contains("/"), !e.contains("l") else { return nil }
            let r = Analiza.radacini { d.val($0) }.sorted(), cap = ["−∞"] + r.map(f) + ["∞"]; var cresc: [String] = [], desc: [String] = []
            for i in 0...r.count { let m = r.isEmpty ? 0 : i == 0 ? r[0] - 1 : i == r.count ? r[r.count - 1] + 1 : (r[i - 1] + r[i]) / 2, v = d.val(m); guard v.isFinite else { return nil }; let t = "(\(cap[i]); \(cap[i + 1]))"; if v > 0 { cresc.append(t) } else if v < 0 { desc.append(t) } }
            return R(rezultat: [cresc.isEmpty ? "" : "crescătoare pe \(cresc.joined(separator: " și pe "))", desc.isEmpty ? "" : "descrescătoare pe \(desc.joined(separator: " și pe "))"].filter { !$0.isEmpty }.joined(separator: "; "), pasi: ["f′(x) = \(Analiza.scrie(Analiza.simplu(d)))", r.isEmpty ? "Derivata nu se anulează." : "f′(x) = 0 pentru x = \(r.map(f).joined(separator: "; "))"])
        }
        // paritate
        if x.are(#"\b(?:im)?para\b|paritat"#), !x.are("numar") { let p = [0.3, 0.7, 1.1, 1.9, 2.3], bune = p.filter { fx.val($0).isFinite && fx.val(-$0).isFinite }; guard bune.count > 2 else { return R(rezultat: "Nici pară, nici impară", pasi: ["Domeniul nu este simetric față de 0."]) }; let par = bune.allSatisfy { abs(fx.val($0) - fx.val(-$0)) < 1e-9 }, imp = bune.allSatisfy { abs(fx.val($0) + fx.val(-$0)) < 1e-9 }; return R(rezultat: par ? "Este pară" : imp ? "Este impară" : "Nici pară, nici impară", pasi: ["f(x) = \(e2)", par ? "f(−x) = f(x)" : imp ? "f(−x) = −f(x)" : "f(−x) nu este nici f(x), nici −f(x)."]) }
        // domeniul: o singură condiție
        if x.are("domeni") {
            var c: [(String, String)] = []   // condiția scrisă, rezultatul
            for (m, semn, nume) in [("(?:√|sqrt) ?", ">=", "Sub radical"), (#"(?:ln|lg|log\d*) ?"#, ">", "Sub logaritm")] { if let r = e.range(of: m, options: .regularExpression), let a = argument(e, r.upperBound), let z = Analiza.inecuatie("\(a)\(semn)0") { c.append(("\(nume): \(Calcul.frumos(a)) \(semn == ">" ? ">" : "≥") 0", z.rezultat.replacingOccurrences(of: "x ∈ ", with: ""))) } }
            if let r = e.range(of: "/ ?", options: .regularExpression), let a = argument(e, r.upperBound), a.contains("x"), let k = coef(a) { let d = k[1] * k[1] - 4 * k[0] * k[2], z = k[0] == 0 ? [-k[2] / k[1]] : d < 0 ? [] : Array(Set([(-k[1] - d.squareRoot()) / (2 * k[0]), (-k[1] + d.squareRoot()) / (2 * k[0])])).sorted(); c.append(("Numitorul diferit de 0: \(Calcul.frumos(a)) ≠ 0", z.isEmpty ? "R" : "R ∖ {\(z.map(f).joined(separator: "; "))}")) }
            if c.isEmpty, !e.contains(where: { "/√".contains($0) }), !e.contains("sqrt"), !e.contains("l") { return R(rezultat: "R", pasi: ["O funcție polinomială este definită pentru orice x real."]) }
            return c.count == 1 ? R(rezultat: "D = \(c[0].1)", pasi: [c[0].0]) : nil
        }
        // parabola: vârf, axă, imagine
        if x.are(#"\bvarf|axa de simetrie|\bimaginea\b"#), let k = coef(e), k[0] != 0 { let v = -k[1] / (2 * k[0]), y = fx.val(v), p = ["x_V = −b/(2a) = \(f(v))", "y_V = f(\(f(v))) = \(f(y))"]; return x.are("imaginea") ? R(rezultat: k[0] > 0 ? "[\(f(y)); ∞)" : "(−∞; \(f(y))]", pasi: p + [k[0] > 0 ? "a > 0: \(f(y)) este valoarea minimă." : "a < 0: \(f(y)) este valoarea maximă."]) : x.are("axa de") ? R(rezultat: "x = \(f(v))", pasi: [p[0]]) : R(rezultat: "V(\(f(v)); \(f(y)))", pasi: p) }
        // aria dintre grafic și axa Ox
        if x.are(#"\bari[ae]\b"#), x.are("axa|ox"), let g = x.g(#"x ?= ?\#(NT) ?(?:si|,) ?x ?= ?\#(NT)"#) ?? x.g(#"\[ ?\#(NT) ?[;,] ?\#(NT) ?\]"#) { let a = nr(g[1]), b = nr(g[2]); guard b > a, let r = Analiza.integrala({ abs(fx.val($0)) }, a, b) else { return nil }; return R(rezultat: Analiza.valoare(r), pasi: ["A = ∫ de la \(f(a)) la \(f(b)) din |f(x)| dx", "f(x) = \(e2)"]) }
        return nil
    }
    /// Argumentul care începe la `i`: paranteza întreagă sau termenul fără paranteză.
    static func argument(_ e: String, _ i: String.Index) -> String? {
        guard i < e.endIndex else { return nil }
        if e[i] == "(" { var n = 0, j = i; while j < e.endIndex { if e[j] == "(" { n += 1 } else if e[j] == ")" { n -= 1; if n == 0 { return String(e[e.index(after: i)..<j]) } }; j = e.index(after: j) }; return nil }
        return Calcul.gaseste(#"^(\d*x(?:\^\d+)?)"#, String(e[i...]))?[1]
    }
    /// Integrale cu funcția interioară la vedere: 2x·e^(x²), x/(x²+1), sin³x·cos x.
    static func substitutie(_ e: Analiza.E) -> Analiza.E? {
        var u: [Analiza.E] = []
        func aduna(_ z: Analiza.E) { switch z { case .n, .x: break; case .ad(let a, let b): if z.areX { u.append(z) }; aduna(a); aduna(b); case .inm(let a, let b), .imp(let a, let b), .put(let a, let b): aduna(a); aduna(b); if case .put(_, let b) = z, b.areX { u.append(b) }; if case .put(let a, _) = z { u.append(a) }; case .f(_, let a): u.append(z); u.append(a); aduna(a) } }
        aduna(e); let puncte = [0.37, 0.61, 0.83, 1.13, 1.41, 2.03]
        for v in u where v != .x && v.areX { for c in [.put(.n(M_E), v), .f("ln", .f("abs", v)), .f("sin", v), .f("cos", v), .f("sqrt", v), .put(v, .n(2)), .put(v, .n(3)), .put(v, .n(4)), .put(v, .n(5)), .put(v, .n(6)), .imp(.n(1), v), .imp(.n(1), .put(v, .n(2)))] as [Analiza.E] {
            func d(_ x: Double) -> Double { (c.val(x + 1e-5) - c.val(x - 1e-5)) / 2e-5 }
            let k = puncte.map { e.val($0) / d($0) }.filter(\.isFinite); guard k.count >= 4, let k0 = k.first, abs(k0) > 1e-6, k.allSatisfy({ abs($0 - k0) < 1e-5 * max(1, abs(k0)) }) else { continue }
            for n in 1...24 { let r = k0 * Double(n); if abs(r - r.rounded()) < 1e-4 { let p = r.rounded(); return Analiza.simplu(n == 1 ? (p == 1 ? c : .inm(.n(p), c)) : .imp(p == 1 ? c : .inm(.n(p), c), .n(Double(n)))) } }
        } }
        return nil
    }

    static func geometrie2(_ x: Text1) -> R? {
        let u = x.p.una("lungime")?.simbol ?? "", u2 = u.isEmpty ? "" : " \(u)²", u3 = u.isEmpty ? "" : " \(u)³", u1 = u.isEmpty ? "" : " \(u)"
        // cub sau pătrat dat prin arie, volum, perimetru ori diagonală
        if let g = x.g(#"\b(?:un |unui )?(cub|patrat)(?:ul|ului)? (?:care )?(?:are|cu) (?:o )?(aria(?: totala| laterala)?|volumul|perimetrul|diagonala|arie|volum|perimetru|diagonala) (?:totala |laterala )?(?:de |este |e |egala cu |egal cu )?(\#(N))"#) {
            let v = nr(g[3]), cub = g[1] == "cub", d = g[2], l: Double = d.hasPrefix("ari") ? (cub ? (x.are("laterala") ? v / 4 : v / 6) : v).squareRoot() : d.hasPrefix("vol") ? cbrt(v) : d.hasPrefix("per") ? v / 4 : v / (cub ? 3.0 : 2.0).squareRoot()
            let rest = x.t.components(separatedBy: g[0]).last ?? "", pas = ["Latura: \(f(l))"]; func ce(_ m: String) -> Bool { rest.range(of: m, options: .regularExpression) != nil }
            if ce("volum") { return R(rezultat: val(l * l * l), pasi: pas + ["V = l³"]) }; if ce(#"\bari[ae]\b"#) { return R(rezultat: val(cub ? 6 * l * l : l * l), pasi: pas + [cub ? "A = 6l²" : "A = l²"]) }
            if cub, ce("suma (?:tuturor )?muchi") { return R(rezultat: f(12 * l), pasi: ["Din \(d) = \(f(v)) rezultă latura \(f(l))", "12 muchii: 12 · \(f(l))"]) }; if ce("diagonal") { return R(rezultat: val(l * (cub ? 3.0 : 2.0).squareRoot()), pasi: pas + [cub ? "d = l√3" : "d = l√2"]) }; if ce("perimetr") { return R(rezultat: f((cub ? 12 : 4) * l), pasi: pas) }; if ce("latur|muchi") { return R(rezultat: val(l), pasi: [d.hasPrefix("ari") ? (cub ? "6l² = \(f(v))" : "l² = \(f(v))") : "Din \(d) = \(f(v))"]) }
        }
        // sector și arc de cerc
        if x.are("sector|arc"), x.are("cerc"), let r = x.g(#"\braza\w* (?:de |este |e )?(\#(N))"#).map({ nr($0[1]) }), let a = x.g(#"(\#(N)) ?(?:°|de grade|grade)"#).map({ nr($0[1]) }) { let k = a / 360; return x.are(#"\bari[ae]\b"#) ? R(rezultat: cuPi(k * r * r, u2), pasi: ["A = πr² · α/360° = π · \(f(r * r)) · \(f(a))/360"]) : x.are("lungime") ? R(rezultat: cuPi(2 * k * r, u1), pasi: ["l = 2πr · α/360°"]) : nil }
        // trapezul isoscel: înălțimea din baze și latura neparalelă
        if x.are("trapez"), x.are("isoscel"), let b = x.g(#"baze\w* (?:de |sunt )?(\#(N)) ?(?:cm|m)? ?(?:si|,) ?(?:de )?(\#(N))"#), let l = x.g(#"latur\w* (?:neparalel\w* )?(?:de |egale cu |sunt |= ?)?(\#(N))"#).map({ nr($0[1]) }) { let B = nr(b[1]), m = nr(b[2]), d = abs(B - m) / 2; guard l > d else { return nil }; let h = (l * l - d * d).squareRoot(), pas = ["Proiecția laturii pe bază: (\(f(max(B, m))) − \(f(min(B, m))))/2 = \(f(d))", "h = √(\(f(l))² − \(f(d))²) = \(f(h))"]; return x.are("inaltime") ? R(rezultat: val(h) + u1, pasi: pas) : x.are(#"\bari[ae]\b"#) ? R(rezultat: val((B + m) * h / 2) + u2, pasi: pas + ["A = (B + b)·h/2"]) : x.are("perimetr") ? R(rezultat: f(B + m + 2 * l) + u1, pasi: ["P = B + b + 2l"]) : nil }
        func latura(_ m: String = #"latur\w*|muchi\w*"#) -> Double? { x.g("(?:\(m)) (?:de |este |e |egala cu |= ?)?(\(N))").map { nr($0[1]) } }
        // triunghi dat prin vârfuri
        if x.are("triunghi"), x.are(#"\bari[ae]\b|perimetr"#) { let v = x.toate(#"\( ?\#(NT) ?[,;] ?\#(NT) ?\)"#).map { (nr($0[1]), nr($0[2])) }; if v.count == 3 { let D = v[0].0 * (v[1].1 - v[2].1) + v[1].0 * (v[2].1 - v[0].1) + v[2].0 * (v[0].1 - v[1].1); if x.are("perimetr") { let l = [(0, 1), (1, 2), (0, 2)].map { hypot(v[$0].0 - v[$1].0, v[$0].1 - v[$1].1) }; return R(rezultat: val(l.reduce(0, +)), pasi: ["Laturile: \(l.map { f($0) }.joined(separator: ", "))"]) }; return D == 0 ? R(rezultat: "Punctele sunt coliniare", pasi: ["Determinantul este 0."]) : R(rezultat: f(abs(D) / 2), pasi: ["A = ½·|x₁(y₂ − y₃) + x₂(y₃ − y₁) + x₃(y₁ − y₂)|", "= ½ · |\(f(D))|"]) } }
        // triunghi dreptunghic: înălțimea, mediana, razele
        let laturi = x.g(#"laturi\w* (?:de |egale cu )?(\#(N)) ?(?:cm|m)?(?:,| si) ?(\#(N)) ?(?:cm|m)?(?:,| si) ?(?:si )?(\#(N))"#).map { [nr($0[1]), nr($0[2]), nr($0[3])].sorted() }
        let catete = x.g(#"catete\w* (?:de |sunt |egale cu )?(\#(N)) ?(?:cm|m)? ?(?:si|,) ?(?:de )?(\#(N))"#).map { [nr($0[1]), nr($0[2])] }
        if x.are("triunghi"), x.are(#"\braza\b"#) {
            if x.are("inscris") { if let l = laturi ?? catete.map({ $0 + [hypot($0[0], $0[1])] }) { let p = l.reduce(0, +) / 2, S = (p * (p - l[0]) * (p - l[1]) * (p - l[2])).squareRoot(); guard S > 0 else { return R(rezultat: "Nu există un astfel de triunghi", pasi: []) }; return R(rezultat: "r = \(val(S / p))\(u1)", pasi: ["r = S/p; p = \(f(p))", "S = √(p(p − a)(p − b)(p − c)) = \(f(S))"]) } }
            if x.are("circumscris") {
                if let c = x.g(#"ipotenuza (?:de |este |e |= ?)?(\#(N))"#).map({ nr($0[1]) }) ?? catete.map({ hypot($0[0], $0[1]) }) { return R(rezultat: "R = \(val(c / 2))\(u1)", pasi: ["În triunghiul dreptunghic, R este jumătate din ipotenuză: \(f(c)) / 2"]) }
                if let l = laturi { let p = l.reduce(0, +) / 2, S = (p * (p - l[0]) * (p - l[1]) * (p - l[2])).squareRoot(); guard S > 0 else { return nil }; return R(rezultat: "R = \(val(l[0] * l[1] * l[2] / (4 * S)))\(u1)", pasi: ["R = abc/(4S); S = \(f(S))"]) }
            }
        }
        if let k = catete, x.are("inaltime"), !x.are("prism|piramid") { let c = hypot(k[0], k[1]); return R(rezultat: val(k[0] * k[1] / c) + u1, pasi: ["Ipotenuza: √(\(f(k[0]))² + \(f(k[1]))²) = \(f(c))", "h = b·c/a = \(f(k[0])) · \(f(k[1])) / \(f(c))"]) }
        if let k = catete, x.are("median") , x.are("ipotenuz|unghiul drept") { let c = hypot(k[0], k[1]); return R(rezultat: val(c / 2) + u1, pasi: ["Mediana din unghiul drept este jumătate din ipotenuză: \(f(c)) / 2"]) }
        if x.are("hexagon"), x.are("regulat"), let l = latura() { if x.are(#"\bari[ae]\b"#) { return R(rezultat: val(1.5 * 3.0.squareRoot() * l * l) + u2, pasi: ["A = 3√3·l²/2 (șase triunghiuri echilaterale)"]) }; if x.are("perimetr") { return R(rezultat: f(6 * l) + u1, pasi: ["P = 6l"]) } }
        if x.are("tetraedru"), x.are("regulat"), let l = latura() { if x.are("volum") { return R(rezultat: val(l * l * l * 2.0.squareRoot() / 12) + u3, pasi: ["V = l³√2/12"]) }; if x.are(#"\bari[ae]\b"#) { return R(rezultat: val(3.0.squareRoot() * l * l) + u2, pasi: ["Aria totală: 4 · l²√3/4 = l²√3"]) }; if x.are("inaltime") { return R(rezultat: val(l * 6.0.squareRoot() / 3) + u1, pasi: ["h = l√6/3"]) } }
        // hectare în metri pătrați și invers
        if let g = x.g(#"(\#(N)) ?(?:de )?(hectar\w*|ha|ari)\b"#), x.are(#"metri patrati|m\^2|mp\b"#), x.are(#"\bcat"#), x.p.m.count == 1 { let k = g[2] == "ari" ? 100.0 : 10_000; return R(rezultat: "\(s(nr(g[1]) * k)) m²", pasi: ["1 \(g[2] == "ari" ? "ar" : "hectar") = \(s(k)) m²", "\(g[1]) · \(s(k)) = \(s(nr(g[1]) * k))"]) }
        // „lungimea e cu 4 mai mare decât lățimea, perimetrul e 40”
        if x.are("dreptunghi"), let g = x.g(#"\b(lungimea|latimea) (?:unui dreptunghi )?(?:e|este) (?:cu (\#(N)) ?(?:cm|m)? ?mai (mare|mica|mic|lunga)|de (\#(N)) ori mai mare|(dublul|triplul))"#), let P = x.g(#"perimetrul (?:e|este|de|=)? ?(?:de )?(\#(N))"#).map({ nr($0[1]) }) {
            let d = g[2].isEmpty ? 0 : nr(g[2]), k = g[5] == "dublul" ? 2 : g[5] == "triplul" ? 3 : g[4].isEmpty ? 1 : nr(g[4]), l = (P / 2 - d) / (1 + k), L = k * l + d; guard l > 0 else { return nil }
            let pas = ["Semiperimetrul: \(f(P / 2)); lățimea x, lungimea \(k == 1 ? "" : f(k))x\(d == 0 ? "" : " + " + f(d))", "Lățimea \(f(l)), lungimea \(f(L))"]
            return x.are(#"\bari[ae]\b"#) ? R(rezultat: f(L * l) + u2, pasi: pas) : R(rezultat: "lungimea \(f(L))\(u1), lățimea \(f(l))\(u1)", pasi: pas)
        }
        return nil
    }

    static func numarare(_ x: Text1) -> R? {
        if let g = x.g(#"\b(?:cate|in cate moduri)\b.*?\b(?:echipe|grupe|comitete|comisii|delegatii|perechi|alege|alegem|aleg|formeaza o echipa)\b[^\d]*(\d+)?[^\d]*?\b(?:din|dintre) (\d+)\b"#), let n = Int(g[2]), let k = g[1].isEmpty ? (x.are("perechi") ? 2 : nil) : Int(g[1]), k <= n, n < 200, !x.are("sef|presedinte|ordine|fete|baieti") { return R(rezultat: s(comb(n, k)), pasi: ["Ordinea nu contează: combinări de \(n) luate câte \(k)", "C(\(n), \(k)) = \(s(comb(n, k)))"]) }
        // coeficientul din binomul lui Newton
        if x.are("coeficient"), let g = x.g(#"\bx(?:\^(\d+))?\b.*\(([^()]+)\) ?\^ ?(\d+)"#), let k = Int(g[1].isEmpty ? "1" : g[1]), let n = Int(g[3]), let c = coef(g[2]), c[0] == 0, k <= n, n < 60 { let v = comb(n, k) * pow(c[1], Double(k)) * pow(c[2], Double(n - k)); return R(rezultat: f(v), pasi: ["Termenul în x^\(k): C(\(n), \(k)) · (\(f(c[1])))^\(k) · (\(f(c[2])))^\(n - k)", "C(\(n), \(k)) = \(s(comb(n, k)))"]) }
        // cărți de joc
        if x.are(#"\bcart[ie]\b|pachet"#), x.are("probabilit|sansa"), let N0 = x.g(#"\b(52|32|36)\b"#).flatMap({ Int($0[1]) }) ?? (x.are("carti de joc") ? 52 : nil), let k = x.g(#"\b(?:extrag|trag|scot|iau) (\d+|o) cart"#).map({ $0[1] == "o" ? 1 : Int($0[1])! }) {
            let r = x.are(#"\bas\b|\basi\b|\brege|\bregi\b|\bdam[ae]\b|\bvalet"#) ? 4 : x.are("inima|trefla|romb|pica") ? N0 / 4 : x.are("rosie|rosii|neagra|negre") ? N0 / 2 : 0
            if r > 0, k == 1 || x.are("ambii|ambele|amandou|toate|toti|doi|doua|2 asi") { let a = comb(r, k), b = comb(N0, k); return R(rezultat: "\(fractie(Int(a), Int(b))) ≈ \(s(a / b * 100, 2))%", pasi: ["Cazuri favorabile: C(\(r), \(k)) = \(s(a))", "Cazuri posibile: C(\(N0), \(k)) = \(s(b))"]) }
        }
        if x.are("probabilit"), x.are(#"numar de (?:\d+|o) cifre?"#), let k = x.g(#"numar de (\d+) cifre"#).flatMap({ Int($0[1]) }), k < 6, !x.are("intre|de la") { return probabilitati(Text1(x.brut.replacingOccurrences(of: #"(?i)num[aă]r (?:natural )?de (?:\d+|dou[aă]|trei|patru) cifre"#, with: "număr de la \(Int(pow(10, Double(k - 1)))) la \(Int(pow(10, Double(k))) - 1)", options: .regularExpression))) }
        // progresie aritmetică dată prin primul termen și rație
        if let a = x.g(#"(?:primul termen|\ba_?1) (?:de |este |e |= ?|egal cu )*\#(NT)"#).map({ nr($0[1]) }), let r = x.g(#"(?:ratia|\br) (?:de |este |e |= ?|egala cu )*\#(NT)"#).map({ nr($0[1]) }), let n = x.g(#"\ba_?(\d+)\b(?! ?=)[^=]*$"#).flatMap({ Int($0[1]) }) ?? x.g(#"al (\d+)-lea"#).flatMap({ Int($0[1]) }), n > 1, !x.are("geometric|suma") { return R(rezultat: f(a + Double(n - 1) * r), pasi: ["a\(n) = a₁ + (n − 1)·r = \(f(a)) + \(n - 1) · \(f(r))"]) }
        if x.are("suma cifrelor"), let g = x.g(#"(\d+)(?: ?\^ ?(\d+))?\W*$"#) { let v = pow(nr(g[1]), g[2].isEmpty ? 1 : nr(g[2])); guard v < 9e15 else { return nil }; let c = String(Int(v)); return R(rezultat: "\(c.compactMap(\.wholeNumberValue).reduce(0, +))", pasi: ["\(g[2].isEmpty ? "" : "\(g[1])^\(g[2]) = ")\(c)", c.map(String.init).joined(separator: " + ")]) }
        if x.are(#"\bcate cifre are"#), let g = x.g(#"(\d+) ?\^ ?(\d+)"#), nr(g[1]) > 1 { let v = nr(g[2]) * log10(nr(g[1])); return R(rezultat: "\(Int(floor(v + 1e-12)) + 1) cifre", pasi: ["\(g[2]) · lg \(g[1]) ≈ \(s(v))", "Numărul de cifre este partea întreagă plus 1."]) }
        if x.are("produs"), x.are("consecutiv"), let g = x.g(#"\b(\d+) numere (?:naturale |intregi )?(?:pare |impare )?consecutive[^\d]*(\d+)"#), g[1] == "2", let P = Int(g[2]) { let d = x.are(#"\bimpare\b|\bpare\b"#) ? 2 : 1; for a in 0...max(1, Int(Double(P).squareRoot()) + 1) where a * (a + d) == P { return R(rezultat: "\(a) și \(a + d)", pasi: ["x(x + \(d)) = \(P), deci x = \(a)"]) }; return R(rezultat: "Nu există astfel de numere naturale", pasi: ["x(x + \(d)) = \(P) nu are soluție naturală."]) }
        return nil
    }

    // MARK: Fizică și chimie

    static func fizica2(_ x: Text1) -> R? {
        let p = x.p, (g, gt) = p.grav; func kg(_ m: Probleme.Marime) -> Double { m.simbol == "g" ? m.n / 1000 : m.simbol == "t" ? m.n * 1000 : m.n }
        func ms(_ v: Probleme.Marime) -> Double { v.simbol == "km/h" ? v.n / 3.6 : v.n }
        let mu = x.g(#"(?:coeficient\w*(?: de frecare)?|\bμ|\bmiu) ?(?:de |este |e |= ?|egal cu )*(\#(N))"#).map { nr($0[1]) }
        // energia cinetică la sosirea pe sol
        if x.are("cade|cadere"), x.are("energie cinetica|energia cinetica"), let m = p.una("masă"), let h = p.una("lungime"), p.toate("viteză").isEmpty { let E = kg(m) * g * h.v; return R(rezultat: "\(s(E)) J", pasi: ["Energia potențială trece în cinetică: Ec = m·g·h", "\(s(kg(m))) · \(s(g)) · \(s(h.v)) = \(s(E)) J"]) }
        // ciocnirea plastică
        if x.are("ciocn"), x.are("plastic|raman (?:lipite|impreuna)|se cupleaza|se lipesc"), p.toate("masă").count == 2, p.toate("viteză").count == 2 || p.toate("viteză").count == 1 && x.are("repaus") { let m = p.toate("masă").map(kg), v = p.toate("viteză").map(ms), semn: Double = x.are("sens opus|sensuri opuse|una spre alta|contrar") ? -1 : 1, v2 = v.count == 2 ? semn * v[1] : 0, r = (m[0] * v[0] + m[1] * v2) / (m[0] + m[1]); return R(rezultat: "\(s(abs(r))) m/s", pasi: ["Impulsul se păstrează: m₁v₁ + m₂v₂ = (m₁ + m₂)v", "\(s(m[0])) · \(s(v[0])) \(v2 < 0 ? "−" : "+") \(s(m[1])) · \(s(abs(v2))) = \(s(m[0] + m[1])) · v"]) }
        // urcare cu viteză constantă
        if x.are(#"\bputere"#), x.are("urc|ridic"), let m = p.una("masă"), let v = p.una("viteză") { return R(rezultat: "\(s(kg(m) * g * ms(v))) W", pasi: ["La viteză constantă forța este greutatea: G = \(s(kg(m))) · \(s(g)) = \(s(kg(m) * g)) N", "P = F·v = \(s(kg(m) * g)) · \(s(ms(v)))"]) }
        if x.are(#"kilowat\w*[ -]?ora|\bkwh"#), x.are(#"\bcat[ie] (?:mega)?jouli|in jouli"#) { let n = x.g(#"(\#(N)) ?kwh"#).map { nr($0[1]) } ?? 1; return R(rezultat: "\(s(n * 3_600_000)) J = \(s(n * 3.6)) MJ", pasi: ["1 kWh = 1000 W · 3600 s = 3.600.000 J"]) }
        // plan înclinat
        if x.are("plan(?:ul)? inclinat"), x.are("acceleratie"), let u = x.g(#"(\#(N)) ?(?:°|de grade|grade)"#).map({ nr($0[1]) * .pi / 180 }) { let a = g * (sin(u) - (mu ?? 0) * cos(u)); return a <= 0 ? R(rezultat: "Corpul nu alunecă", pasi: ["Frecarea este mai mare decât componenta greutății."]) : R(rezultat: "a = \(s(a)) m/s²", pasi: [mu == nil ? "Fără frecare: a = g·sin α" : "a = g(sin α − μ·cos α)", "α = \(s(u * 180 / .pi))°; " + gt + "; masa nu contează (\(p.una("masă").map { s($0.n) + " " + $0.simbol } ?? "orice masă"))"]) }
        // forțe opuse
        if x.are("acceleratie"), x.are("opus|spre stanga|sens contrar|in sens"), let m = p.una("masă"), p.toate("forță").count == 2 { let F = p.toate("forță"), a = F[0].v, b = F[1].v; return R(rezultat: "a = \(s(abs(a - b) / kg(m))) m/s²", pasi: ["Rezultanta: \(s(max(a, b))) − \(s(min(a, b))) = \(s(abs(a - b))) N, în sensul forței mai mari", "a = F/m = \(s(abs(a - b))) / \(s(kg(m)))"]) }
        if x.are("forta de frecare"), let mu, let m = p.una("masă"), !x.are("inclinat|acceleratie") { return R(rezultat: "\(s(mu * kg(m) * g)) N", pasi: ["Pe orizontală: Ff = μ·m·g = \(s(mu)) · \(s(kg(m))) · \(s(g))", gt]) }
        // frânare până la oprire
        if x.are("opre"), x.are("fran|incetin"), let v = p.una("viteză"), let a = p.una("accelerație"), a.n > 0 { let w = ms(v); return x.are("timp|cat dureaza") ? R(rezultat: "\(s(w / a.n)) s", pasi: ["t = v/a = \(s(w)) / \(s(a.n))"]) : R(rezultat: "\(s(w * w / (2 * a.n))) m", pasi: ["v² = 2·a·d, deci d = v²/(2a) = \(s(w * w)) / \(s(2 * a.n))"]) }
        // aruncare în sus
        if x.are("arunc"), x.are(#"\bin sus\b|vertical"#), let v = p.una("viteză") { let w = ms(v), h = w * w / (2 * g), t = w / g; return x.are("inaltime|cat de sus") ? R(rezultat: "\(s(h, 2)) m", pasi: ["h = v²/(2g) = \(s(w))² / (2 · \(s(g)))", "Urcă \(s(t, 2)) s."]) : x.are("timp|cat dureaza") ? R(rezultat: x.are("revin|cade|inapoi") ? "\(s(2 * t, 2)) s" : "\(s(t, 2)) s până sus", pasi: ["t = v/g = \(s(w)) / \(s(g))"]) : nil }
        // ridicarea unei greutăți
        if x.are("ridic|urc"), let m = p.una("masă"), let h = p.una("lungime"), x.are(#"\bputere"#) || x.are("lucru mecanic|energie") { let L = kg(m) * g * h.v, pas = ["L = m·g·h = \(s(kg(m))) · \(s(g)) · \(s(h.v)) = \(s(L)) J"]; if x.are(#"\bputere"#) { guard let t = p.una("timp") else { return nil }; return R(rezultat: "\(s(L / t.v)) W", pasi: pas + ["P = L/t = \(s(L)) / \(s(t.v))", gt]) }; return R(rezultat: "\(s(L)) J", pasi: pas + [gt]) }
        // masa din densitate și volum
        if x.are("densitat"), x.are(#"\bce masa|\bcat cantareste|\bmasa\b"#), let v = p.una("volum"), let d = x.g(#"(\#(N)) ?(kg/l|g/cm\^3|kg/dm\^3|g/ml|kg/m\^3)"#), p.toate("masă").filter({ $0.loc != (x.p.t as NSString).range(of: d[0]).location }).isEmpty || x.are("ce masa") { let ro = nr(d[1]) * (d[2] == "kg/m^3" ? 1 : 1000), m3 = v.v > 0 && v.simbol == "l" ? v.n / 1000 : v.simbol == "ml" || v.simbol == "cm³" ? v.n / 1e6 : v.simbol == "dm³" ? v.n / 1000 : v.simbol == "m³" ? v.n : Double.nan; guard m3.isFinite else { return nil }; let m = ro * m3; return R(rezultat: m < 1 ? "\(s(m * 1000)) g" : "\(s(m)) kg", pasi: ["m = ρ·V = \(d[1]) \(d[2].replacingOccurrences(of: "^3", with: "³")) · \(s(v.n)) \(v.simbol)"]) }
        // fotonul, din frecvență
        if x.are("foton"), x.are("energi"), let g = x.g(#"(\#(N)) ?(?:[·*x×] ?10 ?\^ ?(\d+))? ?(thz|ghz|mhz|hz)"#) { let nu = nr(g[1]) * pow(10, Double(g[2].isEmpty ? "0" : g[2])!) * (["thz": 1e12, "ghz": 1e9, "mhz": 1e6][g[3]] ?? 1), e = 6.626e-34 * nu; return R(rezultat: "≈ \(stiint(e)) J ≈ \(s(e / 1.602e-19, 2)) eV", pasi: ["E = h·ν, h = 6,626·10⁻³⁴ J·s", "ν = \(stiint(nu)) Hz"]) }
        // circuite: rezistența internă; rezistoare și o tensiune
        let rez = x.toate(#"(\#(N))(?=(?: ?(?:ohmi|ohm|ω|Ω))|(?: ?, ?\d+)*(?: si \d+)? ?(?:ohmi|ohm|ω|Ω))"#).map { nr($0[1]) }
        if x.are("rezistenta (?:sa )?interna|rezistenta interioara"), let E = p.una("tensiune"), let r = x.g(#"interna (?:de |este |e |= ?|r ?= ?)*(\#(N))"#).map({ nr($0[1]) }) ?? x.g(#"interioara (?:de |este |e )*(\#(N))"#).map({ nr($0[1]) }), rez.count == 2 { let R0 = rez.first { $0 != r } ?? r, I = E.v / (R0 + r); if x.are("ce curent|intensitat|curentul") { return R(rezultat: "I = \(s(I)) A", pasi: ["I = E/(R + r) = \(s(E.v)) / (\(s(R0)) + \(s(r)))"]) }; if x.are("tensiune") { return R(rezultat: "U = \(s(I * R0)) V", pasi: ["I = E/(R + r) = \(s(I)) A", "U = I·R"]) } }
        if x.are("curent|intensitat"), let U = p.una("tensiune"), rez.count >= 2, x.are("serie") != x.are("paralel"), !x.are("intern") { let ser = x.are("serie"), Re = ser ? rez.reduce(0, +) : 1 / rez.reduce(0) { $0 + 1 / $1 }; return R(rezultat: "I = \(s(U.v / Re)) A", pasi: [ser ? "În serie: R = \(rez.map { s($0) }.joined(separator: " + ")) = \(s(Re)) Ω" : "În paralel: 1/R = \(rez.map { "1/\(s($0))" }.joined(separator: " + ")), R = \(s(Re)) Ω", "I = U/R = \(s(U.v)) / \(s(Re))"]) }
        // căldura
        if x.are("caldura|energie"), x.are("incalz"), let m = p.una("masă") ?? p.una("volum"), let dt = x.g(#"\bcu (\#(N)) ?(?:de )?(?:°|grade)"#).map({ nr($0[1]) }) ?? x.g(#"de la (\#(N))[^\d]{0,20}la (\#(N))"#).map({ nr($0[2]) - nr($0[1]) }), x.are(#"\bapa\b|\bc ?="#) { let c = x.g(#"\bc ?= ?(\d+)"#).map { nr($0[1]) } ?? 4180, k = m.fel == "volum" ? m.n * (m.simbol == "ml" ? 0.001 : 1) : kg(m), Q = k * c * dt; return R(rezultat: "\(s(Q)) J = \(s(Q / 1000)) kJ", pasi: ["Q = m·c·Δt = \(s(k)) · \(s(c)) · \(s(dt))"] + (x.g(#"de la (\#(N))[^\d]{0,20}la (\#(N))"#).map { ["Δt = \($0[2]) − \($0[1]) = \(s(dt)) °C"] } ?? [])) }
        // lentile
        if x.are("lentil"), let F = x.g(#"(?:focal[ae]\w*|\bf\b) (?:de |este |e |= ?)?(\#(N)) ?(cm|m|mm)\b"#) {
            let fm = nr(F[1]) * (F[2] == "cm" ? 0.01 : F[2] == "mm" ? 0.001 : 1) * (x.are("divergent") ? -1 : 1)
            if x.are("convergent[ae] are|ce convergenta|dioptri"), !x.are("obiect") { return R(rezultat: "\(s(1 / fm)) dioptrii", pasi: ["C = 1/f, cu f în metri: 1 / \(s(fm))"]) }
            if x.are("marire"), let o = x.g(#"\b(?:obiect\w*|asezat) (?:e |este |se afla |sta )?(?:la )?(?:o distanta de )?(\#(N)) ?(cm|m)\b"#) { let ff = nr(F[1]) * (x.are("divergent") ? -1 : 1), d = nr(o[1]), i = ff * d / (d - ff); return R(rezultat: "de \(s(abs(i / d))) ori, imagine \(i > 0 ? "răsturnată" : "dreaptă")", pasi: ["d′ = f·d/(d − f) = \(s(ff)) · \(s(d)) / \(s(d - ff)) = \(s(i)) \(o[2])", "β = −d′/d = \(s(-i / d))"]) }
        }
        // Boyle: aceeași temperatură
        if x.are(#"\bgaz"#), x.are("aceeasi temperatura|temperatura constanta|izoterm"), let V = p.una("volum") { let P = x.toate(#"(\#(N)) ?(atm|atmosfere|kpa|pa|bari|bar)\b"#).map { nr($0[1]) }; if P.count == 2, x.are("ce volum"), P[1] > 0 { return R(rezultat: "\(s(P[0] * V.n / P[1])) \(V.simbol)", pasi: ["p₁V₁ = p₂V₂", "V₂ = \(s(P[0])) · \(s(V.n)) / \(s(P[1]))"]) }; if P.count == 1, p.toate("volum").count == 2, x.are("ce presiune") { let W = p.toate("volum"); return R(rezultat: "\(s(P[0] * W[0].v / W[1].v)) \(x.g(#"(atm|kpa|pa|bari|bar)\b"#)?[1] ?? "atm")", pasi: ["p₁V₁ = p₂V₂"]) } }
        // tren prin tunel, cu viteza dată
        if x.are(#"\btren"#), x.are(#"\bpod|tunel"#), let v = p.una("viteză"), p.toate("lungime").count == 2 { let l = p.toate("lungime"), d = l[0].v + l[1].v; return R(rezultat: "\(s(d / ms(v))) s", pasi: ["Parcurge tunelul și propria lungime: \(s(l[0].n)) + \(s(l[1].n)) = \(s(d)) m", "\(s(v.n)) \(v.simbol) = \(s(ms(v))) m/s; t = \(s(d)) / \(s(ms(v)))"]) }
        // urmărire
        if x.are("ajung"), x.are(#"\bdupa\b"#), p.toate("viteză").count == 2, let t = p.una("timp") { let v = p.toate("viteză"), a = v[0].n, b = v[1].n; guard b > a, v[0].simbol == v[1].simbol, t.loc > v[0].loc || t.loc < v[1].loc else { return nil }; let av = a * t.v / 3600, h = av / (b - a); return R(rezultat: Probleme.durata(h * 3600), pasi: ["Avansul primului: \(s(a)) · \(s(t.v / 3600)) h = \(s(av)) km", "Se apropie cu \(s(b)) − \(s(a)) = \(s(b - a)) km/h", "\(s(av)) / \(s(b - a)) = \(s(h)) h de la plecarea celui de-al doilea"]) }
        return nil
    }
    static func chimie2(_ x: Text1) -> R? {
        if x.are(#"\bph(?:-ul)?\b"#), x.are("concentrati"), let v = x.g(#"\bph(?:-ul)? ?(?:de |este |e |= ?|egal cu )*(\#(N))"#).map({ nr($0[1]) }) { let oh = x.are(#"\boh"#), e = oh ? 14 - v : v; return R(rezultat: "[\(oh ? "OH⁻" : "H⁺")] = \(e == e.rounded() ? "10⁻" + String(Int(e)).map { ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"][String($0)]! }.joined() : stiint(pow(10, -e))) mol/l", pasi: [oh ? "pOH = 14 − pH = \(s(e))" : "[H⁺] = 10^(−pH)"]) }
        // substanța dizolvată dintr-o soluție
        if x.are(#"\bcat[ea]? "#), x.are("sirop|soluti|saramur|otet|lapte|vin"), !x.are("adaug|amestec|evapor|concentratie|obtin"), p1(x), solut(x), let m = x.p.una("masă") ?? x.p.una("volum"), let q = x.p.una("procent"), x.are("grame|kg|cat zahar|cata sare|cat alcool|cata grasime|ml ") { return R(rezultat: "\(s(m.n * q.v)) \(m.simbol)", pasi: ["\(s(q.n))% din \(s(m.n)) \(m.simbol) = \(s(m.n * q.v)) \(m.simbol)"]) }
        // „200 g de soluție conțin 30 g de sare”
        if x.are("concentrati"), x.are("solutie|saramura|sirop"), x.p.toate("masă").count == 2, x.p.toate("procent").isEmpty, let g = x.g(#"\bsoluti\w* (?:de |cu masa de |are |cu masa )?(\#(N)) ?(g|kg)\b.*?\b(?:contin|sunt|are|cu)\w* (\#(N)) ?(g|kg)"#) { let a = nr(g[1]) * (g[2] == "kg" ? 1000 : 1), b = nr(g[3]) * (g[4] == "kg" ? 1000 : 1); guard b <= a else { return nil }; return R(rezultat: "\(s(b / a * 100, 2))%", pasi: ["c = m(dizolvat)/m(soluție) · 100 = \(s(b)) / \(s(a)) · 100"]) }
        // neutroni
        if x.are("neutroni"), let A = x.g(#"\ba ?= ?(\d+)|numar\w* de masa (?:de |este |e )?(\d+)|(?:-| )(\d+)\W*$"#).flatMap({ Int($0[1] + $0[2] + $0[3]) }) { let c = Set(Text.cuvinte(x.brut).map(Text.radacina)), sim = x.brut.split(whereSeparator: { !$0.isLetter }).map(String.init).dropFirst(); if let i = Probleme.elemente.firstIndex(where: { c.contains(Text.radacina(Text.faraDiacritice($0.1))) }) ?? Probleme.elemente.firstIndex(where: { e in sim.contains(e.0) && e.0 != "A" }), A > i { return R(rezultat: "\(A - i - 1) neutroni", pasi: ["\(Probleme.elemente[i].1.capitalized): Z = \(i + 1)", "N = A − Z = \(A) − \(i + 1)"]) } }
        var t = x; if x.are(#"\b(?:acidului|hidroxidului|dioxidului|oxidului|carbonatului|clorurii|sulfatului)\b"#) { t = Text1(x.brut.replacingOccurrences(of: #"(?i)\b(acid|hidroxid|dioxid|oxid|carbonat|sulfat)ului\b"#, with: "$1", options: .regularExpression).replacingOccurrences(of: #"(?i)\bclorurii\b"#, with: "clorură", options: .regularExpression)) }
        let f = Probleme.gasite(t.p); guard let (sub, _) = f.first(where: { (Probleme.formula($0.0)?.count ?? 0) > 1 }) ?? f.first, let el = Probleme.formula(sub) else { return nil }; let M = Probleme.masaMolara(el)
        if x.are("masa molar"), f.count == 1 || f.allSatisfy({ $0.0 == sub }), x.p.m.filter({ !$0.fel.isEmpty }).isEmpty { return R(rezultat: "\(s(M)) g/mol", pasi: ["\(Probleme.jos(sub)): " + el.sorted { $0.key < $1.key }.map { "\($0.value) · \(s(Probleme.masaMolara([$0.key: 1])))" }.joined(separator: " + ")]) }
        if x.are("procent"), x.are(#"\b(?:din|in|al)\b"#), !x.are("dizolvat|\\baer|\\blac|\\bmar(?:e|ii)\\b|sange|corp|provin|alge|plante"), Text.cuvinte(x.brut).count <= 10, el.count > 1, x.p.m.filter({ $0.fel == "masă" }).isEmpty { let c = Set(Text.cuvinte(x.brut).map(Text.radacina)); if let e = el.keys.first(where: { k in Probleme.elemente.first { $0.0 == k }.map { c.contains(Text.radacina(Text.faraDiacritice($0.1))) } ?? false }) { let m = Probleme.masaMolara([e: el[e]!]); return R(rezultat: "\(s(m / M * 100, 2))% \(e)", pasi: ["\(Probleme.jos(sub)) are M = \(s(M)) g/mol, din care \(e): \(s(m))", "\(s(m)) / \(s(M)) · 100"]) } }
        // volumul molar: în condiții normale
        if x.are("conditii normale|\\bc\\.? ?n\\b"), x.are("ce volum|cati litri"), let m = x.p.una("masă"), m.simbol == "g" {
            if f.count == 1, !x.are("rezulta|obtin|degaj|reactio") { let n = m.n / M; return R(rezultat: "\(s(n * 22.4)) l", pasi: ["n = \(s(m.n)) / \(s(M)) = \(s(n)) mol", "V = n · 22,4 l/mol"]) }
            // metal + acid: câți moli de H₂ dă un mol de metal
            if f.contains(where: { $0.0 == "H2" }), x.are("hcl|clorhidric|h2so4|sulfuric") { let val: [String: Double] = ["Zn": 2, "Mg": 2, "Fe": 2, "Al": 3, "Na": 1, "K": 1, "Ca": 2], c = Set(Text.cuvinte(x.brut).map(Text.radacina)), sim = x.brut.split(whereSeparator: { !$0.isLetter }).map(String.init); if let e = Probleme.elemente.first(where: { val[$0.0] != nil && (c.contains(Text.radacina(Text.faraDiacritice($0.1))) || $0.0.count > 1 && sim.contains($0.0)) }) { let A = Probleme.masaMolara([e.0: 1]), n = m.n / A, h = n * val[e.0]! / 2; return R(rezultat: "\(s(h * 22.4)) l H₂", pasi: ["n(\(e.0)) = \(s(m.n)) / \(s(A)) = \(s(n)) mol", "Un mol de \(e.0) dă \(s(val[e.0]! / 2)) mol de H₂", "V = \(s(h)) · 22,4 l"]) } }
        }
        // descompunerea unui carbonat
        if let m = x.p.una("masă"), f.count == 2, let c = f.first(where: { $0.0.hasSuffix("CO3") }), let o = f.first(where: { $0.0.hasSuffix("O") || $0.0 == "CO2" }), let fc = Probleme.formula(c.0), let fo = Probleme.formula(o.0), x.are("obtin|rezulta|formeaza|descompun"), !x.are("randament|→|->|hcl") { let Mc = Probleme.masaMolara(fc), Mo = Probleme.masaMolara(fo); return R(rezultat: "\(s(m.n * Mo / Mc)) \(m.simbol) \(Probleme.jos(o.0))", pasi: ["\(Probleme.jos(c.0)) → oxid + CO₂, un mol la un mol", "\(s(m.n)) / \(s(Mc)) · \(s(Mo)) = \(s(m.n * Mo / Mc)) \(m.simbol)"]) }
        return nil
    }
    /// Procentul e al substanței întrebate: 3,5% grăsime nu spune nimic despre zahărul din lapte.
    private static func solut(_ x: Text1) -> Bool {
        let S = ["zahar", "sare", "alcool", "grasim", "acid", "soda", "etanol", "proteine", "fier"], cerut = x.g(#"\bcat[ea]? (?:grame |ml |g |kg )?(?:de )?([a-z]{3,})"#)?[1] ?? "", dat = x.g(#"(?:%|la suta) (?:de |concentratie de )?([a-z]{3,})"#)?[1] ?? ""
        guard let c = S.first(where: { cerut.hasPrefix($0.prefix(4)) }) else { return cerut.isEmpty || !["in", "la", "pentru"].contains(cerut) }
        if let d = S.first(where: { dat.hasPrefix($0.prefix(4)) }) { return d == c }
        let al = [("vin|bere|tuica|palinca|whisky", ["alcool", "etanol"]), ("lapte|smantana|iaurt", ["grasim"]), ("otet", ["acid"]), ("sirop|suc", ["zahar"]), ("saramura", ["sare"])]
        return al.first { x.are($0.0) }.map { $0.1.contains(c) } ?? true
    }
    private static func p1(_ x: Text1) -> Bool { x.p.toate("procent").count == 1 && x.p.toate("masă").count + x.p.toate("volum").count == 1 }

    // MARK: Viața de zi cu zi

    static func cuvinte2(_ x: Text1) -> R? {
        let p = x.p, u = p.una("bani")?.simbol ?? "lei"; func c(_ v: Double) -> String { Probleme.bani(v, u) }
        // „a face lucrarea în 12 zile, b în 6; împreună?”
        if x.are("impreuna"), !x.are(#"\bgol|scurg"#), x.are("cat timp|cate zile|cate ore"), p.toate("timp").count + p.m.filter({ $0.fel.isEmpty }).count == 2, let g = x.g(#"\bin (\#(N)) (zile|ore|minute)\b[^\d]*?\bin (\#(N))\b"#) { let a = nr(g[1]), b = nr(g[3]), t = a * b / (a + b); return R(rezultat: "\(s(t)) \(g[2])", pasi: ["Pe \(g[2] == "zile" ? "zi" : g[2] == "ore" ? "oră" : "minut"): 1/\(s(a)) + 1/\(s(b)) = \(fractieDin(1 / a + 1 / b))", "t = 1 : \(fractieDin(1 / a + 1 / b)) = \(s(t)) \(g[2])"]) }
        // săptămâni într-un an
        if x.are(#"^\W*cate saptamani (?:are|sunt|exista|incap) ?(?:un |intr-un |in )an(?:ul)?(?: bisect| obisnuit| normal| nebisect)?\W*$"#) { let b = x.are("bisect"); return R(rezultat: "52 de săptămâni și \(b ? "2 zile" : "o zi")", pasi: ["Un an\(b ? " bisect" : "") are \(b ? 366 : 365) de zile; \(b ? 366 : 365) = 52 · 7 + \(b ? 2 : 1)"]) }
        // capete și picioare
        if let g = x.g(#"\b(gaini|rate|curci|gaste|pasari) si (iepuri|vaci|oi|capre|porci|caini|pisici|cai)\b[^\d]*(\d+) (?:de )?capete[^\d]*(\d+) (?:de )?picioare"#) ?? x.g(#"\b(iepuri|vaci|oi|capre|porci|caini|pisici|cai) si (gaini|rate|curci|gaste|pasari)\b[^\d]*(\d+) (?:de )?capete[^\d]*(\d+) (?:de )?picioare"#).map({ [$0[0], $0[2], $0[1], $0[3], $0[4]] }) { let n = nr(g[3]), k = nr(g[4]), y = (k - 2 * n) / 2; guard y >= 0, y <= n, y == y.rounded() else { return R(rezultat: "Nu se potrivește", pasi: ["Niciun număr întreg de animale nu dă aceste totaluri."]) }; return R(rezultat: "\(s(n - y)) \(g[1] == "gaini" ? "găini" : g[1] == "rate" ? "rațe" : g[1] == "gaste" ? "gâște" : g[1] == "pasari" ? "păsări" : g[1]) și \(s(y)) \(g[2])", pasi: ["Dacă toate ar avea 2 picioare: 2 · \(s(n)) = \(s(2 * n))", "Diferența \(s(k)) − \(s(2 * n)) = \(s(k - 2 * n)) vine de la cele cu 4: \(s(k - 2 * n)) / 2 = \(s(y))"]) }
        // muncitori și zile, invers proporționale
        if let g = x.g(#"\b(\d+) (muncitori|robinete|masini|oameni|elevi|persoane|zidari|utilaje|pompe)\b[^\d]*?\bin (\#(N)) (?:de )?(zile|ore|minute)\b.*?\bcat[ie] (?:muncitori|robinete|masini|oameni|elevi|persoane|zidari|utilaje|pompe)\b[^\d]*(\#(N)) (?:de )?(?:zile|ore|minute)"#) { let k = nr(g[1]) * nr(g[3]), v = k / nr(g[5]); return R(rezultat: "\(s(ceil(v - 1e-9))) \(g[2])", pasi: ["Toată munca: \(g[1]) · \(g[3]) = \(s(k)) \(g[4]) de muncă", "\(s(k)) / \(g[5]) = \(s(v))"]) }
        // „mărit cu 20% dă 144”
        if let g = x.g(#"\bnumar(?:ul)? (?:care )?(?:se )?(marit|mareste|crescut|micsorat|micsoreaza|scazut|redus) cu (\#(N)) ?(?:%|la suta)[^\d]*(\#(N))"#) { let k = g[1].hasPrefix("mar") || g[1].hasPrefix("cres") ? 1 + nr(g[2]) / 100 : 1 - nr(g[2]) / 100; guard k > 0 else { return nil }; return R(rezultat: s(nr(g[3]) / k), pasi: ["x · \(s(k)) = \(g[3])", "x = \(g[3]) / \(s(k)); \(g[2])% din x s-a \(k > 1 ? "adunat" : "scăzut")"]) }
        // reducerea totală din reduceri succesive
        if p.toate("procent").count >= 2, p.toate("bani").isEmpty, x.are("total|in total|una singura|echivalent"), x.are("reduc|ieftin|scump|cresc|crest") { var k = 1.0; var pas: [String] = []; for q in p.toate("procent") { let inainte = (x.t as NSString).substring(to: min(q.loc, (x.t as NSString).length)), sc = inainte.range(of: "scump|cresc|crest|marit|major", options: [.regularExpression, .backwards]), re = inainte.range(of: "reduc|ieftin|scad", options: [.regularExpression, .backwards]); let sus = sc != nil && (re == nil || sc!.lowerBound > re!.lowerBound); k *= sus ? 1 + q.v : 1 - q.v; pas.append("\(sus ? "+" : "−")\(s(q.n))%: rămâne \(s(k * 100))% din prețul inițial") }; return R(rezultat: "\(s(abs(1 - k) * 100, 2))% \(k < 1 ? "reducere" : "creștere")", pasi: pas) }
        // creștere în fiecare an
        if x.are("in fiecare (?:an|luna)|anual|pe an|in fiecare"), !x.are("dobanda|simpla|depun"), let b = p.una("bani") ?? p.m.first(where: { $0.fel.isEmpty && $0.n > 100 }), let q = p.una("procent"), p.toate("procent").count == 1, let n = x.g(#"\b(?:dupa|peste|in) (\d+) (?:de )?(?:ani|luni)"#).map({ nr($0[1]) }), let g = x.g(#"\b(cresc|creste|scad|scade|pierde|se mareste|se ieftineste|se scumpeste|inflati)"#) { let k = ["scad", "scade", "pierde", "se ieftineste"].contains(g[1]) ? 1 - q.v : 1 + q.v, v = b.n * pow(k, n); return R(rezultat: b.fel == "bani" ? c(v) : s(v, 2), pasi: ["De fiecare dată se înmulțește cu \(s(k)) (\(s(q.n))%)", "\(s(b.n)) · \(s(k))^\(s(n)) = \(s(v, 2))"]) }
        // „triplul unui număr minus 7 este 20”
        if let g = x.g(#"\b(dublul|triplul|jumatatea|sfertul|treimea|de (\d+) ori) (?:unui numar|un numar|numarul)(?:,)? (?:(plus|minus|adunat cu|marit cu|micsorat cu|la care se adauga|din care se scade) (\#(N)),? )?(?:este|e|da|face|inseamna|obtin|egal cu|este egal cu) (\#(N))"#) { let multipli: [String: Double] = ["dublul": 2, "triplul": 3, "jumatatea": 0.5, "sfertul": 0.25, "treimea": 1 / 3.0], k: Double = multipli[g[1]] ?? nr(g[2]), b: Double = g[4].isEmpty ? 0 : nr(g[4]) * (["minus", "micsorat cu", "din care se scade"].contains(g[3]) ? -1 : 1), t = nr(g[5]), v = (t - b) / k; return R(rezultat: s(v), pasi: ["\(fractieDin(k))x\(b == 0 ? "" : b > 0 ? " + \(s(b))" : " − \(s(-b))") = \(s(t))", "x = \(s(t - b)) : \(fractieDin(k)) = \(s(v))"]) }
        // sumă și diferență în cuvinte
        if let g = p.g(#"\b(?:suma|impreuna|in total)\b[^\d]*(\#(N))[^\d]*\bcu (\#(N)) ?(?:de )?(?:ani|lei|kg|cm|m|euro)? ?mai (?:mare|mult|multi|multe|batran|scump|inalt|greu)"#), !x.are("dreptunghi|consecutiv|dopul"), p.m.count == 2 { let S = nr(g[1]), d = nr(g[2]), a = (S - d) / 2; guard a >= 0 else { return nil }; return R(rezultat: "\(s(a)) și \(s(a + d))", pasi: ["x + (x + \(s(d))) = \(s(S))", "x = (\(s(S)) − \(s(d))) / 2 = \(s(a))"]) }
        // restul de la casă; mai multe produse cu prețul pe bucată sau pe kilogram
        let produse = x.toate(#"\b(\#(N)) (?:(?:kg|kilograme|kile|l|litri|bucati|m|metri|pungi|sticle|cutii|pachete) (?:de )?)?([a-z]+(?: [a-z]+)?) (?:de|cu|la|a|a cate) (\#(N)) ?(?:lei|euro|ron)\b(?! ?(?:in total|toate))"#).filter { !["lei", "euro", "la suta"].contains($0[2]) }
        if !produse.isEmpty, x.are(#"\brest(?:ul)?\b|imi ramane|mai raman|raman cu|cat (?:mai )?(?:am|costa|platesc)|cat fac|total"#), p.toate("procent").isEmpty, !x.are("pe zi|pe luna|rate|reducere|tva|bacsis|kwh|discount") {
            let tot = produse.reduce(0) { $0 + nr($1[1]) * nr($1[3]) }, folosite = produse.map { nr($0[3]) }, alti = p.toate("bani").filter { b in !folosite.contains(b.n) }
            let pas = produse.map { "\($0[1]) · \($0[3]) = \(c(nr($0[1]) * nr($0[3])))" }
            if alti.count == 1, x.are(#"\brest|ramane|raman|mai am"#) { let d = alti[0].v - tot; return R(rezultat: d >= 0 ? c(d) : "Nu ajung: lipsesc \(c(-d))", pasi: pas + ["\(s(alti[0].v)) − \(s(tot)) = \(c(d))"]) }
            if alti.isEmpty, produse.count > 1 { return R(rezultat: c(tot), pasi: pas + ["În total \(c(tot))"]) }
        }
        // la pachet sau la bucată
        if x.are("economis"), let g = x.g(#"\b(?:pachet\w*|set\w*|bax\w*|cutie|cutia) (?:de|cu) (\d+)[^\d]*(\#(N)) ?(?:de )?(?:lei|euro)"#), let h = x.g(#"\b(?:una|unul|o|un|bucata)(?: singura| singur)?(?: [a-z]+)? (?:e|este|costa) (\#(N)) ?(?:de )?(?:lei|euro)"#) ?? x.g(#"\b(?:una singura|unul singur|bucata) (?:e |este |costa )?(\#(N)) ?(?:de )?(?:lei|euro)"#) { let n = nr(g[1]), P = nr(g[2]), b = nr(h[1]); return R(rezultat: n * b >= P ? c(n * b - P) : "Nimic: pachetul e mai scump cu \(c(P - n * b))", pasi: ["La bucată: \(s(n)) · \(s(b)) = \(c(n * b))", "\(s(n * b)) − \(s(P)) = \(c(n * b - P))"]) }
        // „ce procent sunt fete?” dintr-un grup de două feluri
        if x.are("ce procent|cat la suta|cate procente"), let g = x.g(#"\b(\d+) (?:de )?([a-z]{3,}) si (\d+) (?:de )?([a-z]{3,})\b"#), let h = x.g(#"(?:ce procent|cat la suta|cate procente)(?: din [a-z]+)?(?: (?:sunt|reprezinta|e|este|au))? ([a-z]{3,})"#) { let r = { (w: String) in String(Text.radacina(w).prefix(4)) }, a = nr(g[1]), b = nr(g[3]), v: Double? = r(h[1]) == r(g[2]) ? a : r(h[1]) == r(g[4]) ? b : nil; if let v { return R(rezultat: "\(s(v / (a + b) * 100, 2))%", pasi: ["În total: \(g[1]) + \(g[3]) = \(s(a + b))", "\(s(v)) / \(s(a + b)) · 100"]) } }
        // cât la sută din altceva
        if x.are("cat la suta|ce procent|cate procente"), !x.are("reduc|ieftin|scump|cresc|scaz|adaos|profit|lipsit|dobanda|mai mult|mai putin"), p.toate("procent").isEmpty {
            if let g = x.g(#"\b(\#(N)) ?(?:de )?([a-z]+)?(?: [a-z]+)? din (?:cei |cele |un total de )?(\#(N))\b"#), nr(g[1]) <= nr(g[3]), p.m.count == 2 { return R(rezultat: "\(s(nr(g[1]) / nr(g[3]) * 100, 2))%", pasi: ["\(g[1]) / \(g[3]) · 100"]) }
            if x.are("din zi|dintr-o zi|pe zi"), let h = p.una("timp"), p.m.count == 1, h.simbol != "zi" { return R(rezultat: "\(s(h.v / 86400 * 100, 1))%", pasi: ["O zi are 24 de ore: \(s(h.v / 3600)) / 24 · 100"]) }
        }
        // „3/4 au trecut; câți nu au trecut?”
        if let g = x.g(#"\bdin (\d+) (?:de )?([a-z]+),? (?:(\d+/\d+)|(\#(N)) ?(?:%|la suta)|(?:o |un )?(jumatate|sfert|treime))\b.*\bcat[ie]\b"#) { let n = nr(g[1]), k = !g[3].isEmpty ? fr(g[3]) : !g[4].isEmpty ? nr(g[4]) / 100 : parte(g[5]), nu = x.are(#"\bcat[ie] (?:[a-z]+ )?nu\b"#), v = nu ? n - k * n : k * n; guard k < 1, abs(v - v.rounded()) < 1e-9 else { return nil }; return R(rezultat: s(v), pasi: ["\(g[3] + g[4] + g[5])\(g[4].isEmpty ? "" : "%") din \(g[1]) = \(s(k * n))"] + (!nu ? [] : ["\(g[1]) − \(s(k * n)) = \(s(v))"])) }
        // împărțire după cât a muncit fiecare
        if x.are("dupa cat|in functie de cat|proportional cu (?:cat|orele|zilele)"), !x.are("invers"), let b = p.una("bani"), p.toate("bani").count == 1, let g = x.g(#"((?:\#(N) ?(?:,|si) ?)+\#(N)) (?:de )?(?:ore|zile|kg|parti)"#) { let k = Probleme.toateGrupurile(#"\d+(?:[.,]\d+)?(?!\d)"#, g[1].replacingOccurrences(of: ", ", with: " ; ")).map { nr($0[0]) }, S = k.reduce(0, +); guard k.count > 1, S > 0 else { return nil }; return R(rezultat: k.map { c(b.v * $0 / S) }.joined(separator: ", "), pasi: ["În total \(k.map { s($0) }.joined(separator: " + ")) = \(s(S)) părți", "O parte: \(s(b.v)) / \(s(S)) = \(c(b.v / S))"]) }
        // cât timp pentru toate paginile
        if x.are("in cat timp|cate zile|cat timp"), let g = x.g(#"\b(\d+) (?:de )?(pagini|probleme|exercitii|cuvinte|km|lectii|capitole)\b.*?\b(\#(N)) (?:de )?(?:pagini |probleme |exercitii |cuvinte |km |lectii |capitole )?(?:pe|in fiecare|/) ?(zi|ora|minut)"#) { let t = nr(g[1]) / nr(g[3]), um = g[4] == "zi" ? "zile" : g[4] == "ora" ? "ore" : "minute"; return R(rezultat: "\(s(um == "zile" ? ceil(t - 1e-9) : t)) \(um)", pasi: ["\(g[1]) / \(g[3]) = \(s(t))"]) }
        return nil
    }

    // MARK: Completări

    /// Matrice 2×2 sau 3×3 scrise pe rânduri: „(1,2;3,4)”, „1 2 3 / 4 5 6 / 7 8 10”, „(1,2),(3,4)”.
    static func matricele(_ x: Text1) -> [[[Double]]] {
        let rand = { (l: Substring) in l.split(whereSeparator: { ", ".contains($0) }).compactMap { Double($0) } }
        let grup = Probleme.toateGrupurile(#"[(\[]([-\d,. ]+(?:[;/|][-\d,. ]+)+)[)\]]"#, x.t).map { $0[1] } + (x.g(#"matric\w* (?:a )?(-?\d+(?: -?\d+)+(?: ?/ ?-?\d+(?: -?\d+)+)+)"#).map { [$0[1]] } ?? [])
        return grup.map { $0.split(whereSeparator: { ";/|".contains($0) }).map(rand) }.filter { m in (2...3).contains(m.count) && m.allSatisfy { $0.count == m[0].count && !$0.isEmpty } }
    }
    static func liceu3(_ x: Text1) -> R? {
        let brut = x.brut
        if x.are("matric|determinant"), let m = matricele(x).first {
            let toate = matricele(x)
            if x.are("determinant"), toate.count == 1, m.count == m[0].count { return Calcul.rezolva("determinantul (" + m.map { $0.map { s($0).replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: ",", with: ".") }.joined(separator: ", ") }.joined(separator: "), (") + ")") }
            if x.are(#"\brang"#), toate.count == 1 { var a = m, r = 0; for c in 0..<a[0].count { guard r < a.count, let p = (r..<a.count).first(where: { abs(a[$0][c]) > 1e-9 }) else { continue }; a.swapAt(r, p); for i in r + 1..<max(r + 1, a.count) { let k = a[i][c] / a[r][c]; for j in 0..<a[0].count { a[i][j] -= k * a[r][j] } }; r += 1 }; return R(rezultat: "rang = \(r)", pasi: ["După reducerea pe linii rămân \(r) linii nenule."]) }
            if toate.count == 2, x.are(#"\bprodus|inmult|\bsuma\b|adun"#) { let b = toate[1], pr = x.are(#"\bprodus|inmult"#); guard pr ? m[0].count == b.count : m.count == b.count && m[0].count == b[0].count else { return R(rezultat: "Nu se poate", pasi: ["Dimensiunile matricelor nu se potrivesc."]) }; var r: [[Double]] = []
                for i in m.indices { var l: [Double] = []; for j in b[0].indices { var t = 0.0; if pr { for k in b.indices { t += m[i][k] * b[k][j] } } else { t = m[i][j] + b[i][j] }; l.append(t) }; r.append(l) }
                var pas = "Se adună elementele de pe aceleași poziții."; if pr { let c: [String] = b[0].indices.map { j in b.indices.map { k in f(m[0][k]) + "·" + f(b[k][j]) }.joined(separator: " + ") }; pas = "Linie ori coloană; prima linie: " + c.joined(separator: "; ") }
                return R(rezultat: "(" + r.map { $0.map(f).joined(separator: ", ") }.joined(separator: "; ") + ")", pasi: [pas]) }
        }
        // sin din cos și invers, cu cadranul
        if let g = x.g(#"\b(sin|cos) ?\(?[a-zα]\)? ?= ?(-?\d+(?:[.,/]\d+)?)\b.*\b(sin|cos|tg) ?\(?[a-zα]\)?"#), g[1] != g[3], x.are("cadran|ascutit|obtuz|interval") {
            let v = fr(g[2]); guard abs(v) <= 1 else { return R(rezultat: "Imposibil", pasi: ["Sinusul și cosinusul sunt între −1 și 1."]) }
            let q = x.are("ascutit") ? 1 : x.are("obtuz") ? 2 : x.g(#"cadranul (?:al )?(iv|iii|ii|i|[1-4])\b"#).map { ["i": 1, "ii": 2, "iii": 3, "iv": 4][$0[1]] ?? Int($0[1])! } ?? 0; guard q > 0 else { return nil }
            let sinus = q <= 2 ? 1.0 : -1, cosinus = q == 1 || q == 4 ? 1.0 : -1, alt = (1 - v * v).squareRoot(); guard v == 0 || (v > 0) == ((g[1] == "sin" ? sinus : cosinus) > 0) else { return R(rezultat: "Imposibil", pasi: ["În cadranul \(q), \(g[1]) are alt semn."]) }
            let w = alt * (g[1] == "sin" ? cosinus : sinus), si = g[1] == "sin" ? v : w, co = g[1] == "sin" ? w : v; if g[3] == "tg", co == 0 { return nil }
            return R(rezultat: f(g[3] == "tg" ? si / co : w), pasi: ["sin²x + cos²x = 1, deci \(g[1] == "sin" ? "cos" : "sin")²x = 1 − \(f(v * v)) = \(f(1 - v * v))", "În cadranul \(q), \(g[1] == "sin" ? "cosinusul" : "sinusul") este \(w < 0 ? "negativ" : "pozitiv")."])
        }
        // m pentru rădăcini reale: a și c numere, b multiplu de m
        if x.are("radacini|solutii"), x.are(#"\breale\b|nu are|distincte"#), !x.are("complex"), let g = x.g(#"(\d*)x\^2 ?([+-]) ?(\d*)m\*?x ?([+-]) ?(\d+) ?= ?0"#) { let a = g[1].isEmpty ? 1 : nr(g[1]), b = g[3].isEmpty ? 1 : nr(g[3]), c = (g[4] == "-" ? -1 : 1) * nr(g[5]), k = 4 * a * c / (b * b), pas = ["Δ = \(f(b * b))m² − \(f(4 * a * c))"]; let fara = x.are("nu are"), strict = x.are("distinct|diferite"); if k < 0 { return R(rezultat: fara ? "Pentru niciun m" : "Pentru orice m real", pasi: pas + ["Δ > 0 mereu"]) }; let r = f(k.squareRoot()), n = f(-k.squareRoot()); return R(rezultat: fara ? "m ∈ (\(n); \(r))" : strict ? "m ∈ (−∞; \(n)) ∪ (\(r); ∞)" : "m ∈ (−∞; \(n)] ∪ [\(r); ∞)", pasi: pas + [fara ? "Condiția: Δ < 0" : strict ? "Condiția: Δ > 0" : "Condiția: Δ ≥ 0"]) }
        // f(x) = ax + b din două valori
        if x.are(#"f ?\(x\) ?= ?ax ?\+ ?b|functia (?:liniara|de gradul (?:i|1|intai))"#) { let v = x.toate(#"f ?\( ?\#(NT) ?\) ?= ?\#(NT)"#).map { (nr($0[1]), nr($0[2])) }; if v.count == 2, v[0].0 != v[1].0 { let a = (v[1].1 - v[0].1) / (v[1].0 - v[0].0), b = v[0].1 - a * v[0].0; return R(rezultat: "a = \(f(a)), b = \(f(b)); f(x) = \(liniara(a, b))", pasi: ["a = (\(f(v[1].1)) − \(f(v[0].1)))/(\(f(v[1].0)) − \(f(v[0].0))) = \(f(a))", "b = f(\(f(v[0].0))) − a·\(f(v[0].0)) = \(f(b))"]) } }
        // compunerea și inversa
        if let g = x.g(#"\bf ?\(x\) ?= ?(.+?)(?:,| si| iar) g ?\(x\) ?= ?([-+*/^(). \dx]+)"#), let a = Analiza.citeste(g[1], "x")?.0, let b = Analiza.citeste(g[2].trimmingCharacters(in: CharacterSet(charactersIn: " .")), "x")?.0 {
            let fg = x.are(#"f ?\( ?g|f ?[∘o] ?g"#), gf = x.are(#"g ?\( ?f|g ?[∘o] ?f"#); if fg != gf { func in_(_ e: Analiza.E, _ y: Analiza.E) -> Analiza.E { switch e { case .x: y; case .n: e; case .ad(let p, let q): .ad(in_(p, y), in_(q, y)); case .inm(let p, let q): .inm(in_(p, y), in_(q, y)); case .imp(let p, let q): .imp(in_(p, y), in_(q, y)); case .put(let p, let q): .put(in_(p, y), in_(q, y)); case .f(let n, let p): .f(n, in_(p, y)) } }
                if let v = x.g(#"(?:[fg] ?\( ?[fg] ?\( ?|[∘o] ?[fg]\)? ?\( ?)\#(NT)"#).map({ nr($0[1]) }) { let i = (fg ? b : a).val(v), r = (fg ? a : b).val(i); return R(rezultat: f(r), pasi: ["\(fg ? "g" : "f")(\(f(v))) = \(f(i))", "\(fg ? "f" : "g")(\(f(i))) = \(f(r))"]) }
                let e = fg ? in_(a, b) : in_(b, a); return R(rezultat: "\(fg ? "f(g(x))" : "g(f(x))") = \(Analiza.scrie(Analiza.simplu(e)))", pasi: ["În \(fg ? "f" : "g") se pune \(fg ? "g(x)" : "f(x)") în locul lui x."]) } }
        if x.are(#"\binvers[aei]*\b"#), !x.are("matric"), let (_, fx) = expresia(x), let b = Optional(fx.val(0)), case let a = fx.val(1) - b, a != 0, a.isFinite, b.isFinite, abs(fx.val(7) - 7 * a - b) < 1e-9, abs(fx.val(-3) + 3 * a - b) < 1e-9 { let sus = b == 0 ? "x" : "x \(b > 0 ? "−" : "+") \(f(abs(b)))"; return R(rezultat: "f⁻¹(x) = " + (a == 1 ? sus : a == a.rounded() ? "\(b == 0 ? sus : "(\(sus))")/\(a < 0 ? "(\(f(a)))" : f(a))" : liniara(1 / a, -b / a)), pasi: ["y = \(liniara(a, b)), deci x = (y \(b > 0 ? "−" : "+") \(f(abs(b))))/\(f(a))", "Se schimbă numele: y devine x."]) }
        // medii
        if let g = x.g(#"\bmedia (geometrica|armonica|proportionala|patratica) (?:a |dintre |pentru )?(?:lui |numerelor? )?(\#(N)(?:(?: ?, ?| si )\#(N))+)"#) { let v = Probleme.toateGrupurile(#"\d+(?:[.,]\d+)?(?=\D|$)"#, g[2].replacingOccurrences(of: ", ", with: " ; ")).map { nr($0[0]) }, n = Double(v.count); guard n > 1, v.allSatisfy({ $0 > 0 }) else { return nil }; switch g[1] { case "armonica": return R(rezultat: val(n / v.reduce(0) { $0 + 1 / $1 }), pasi: ["m = n / (\(v.map { "1/\(f($0))" }.joined(separator: " + ")))"]); case "patratica": return R(rezultat: val((v.reduce(0) { $0 + $1 * $1 } / n).squareRoot()), pasi: ["√(media pătratelor)"]); default: let P = v.reduce(1, *); return R(rezultat: val(v.count == 2 ? P.squareRoot() : pow(P, 1 / n)), pasi: ["\(v.count == 2 ? "√" : "radical de ordin \(v.count) din ")(\(v.map(f).joined(separator: " · ")))"]) } }
        // progresii: x necunoscut între trei termeni
        if x.are("progresie|progresii"), let g = x.g(#"((?:[-+()\dx. ]*[\dx)]) ?(?:,|;) ?(?:[-+()\dx. ]*[\dx)])(?: ?, ?| si )(?:[-+()\dx. ]*[\dx)])) (?:sunt |sa fie |formeaza |in |termeni)"#) {
            let v = g[1].replacingOccurrences(of: " si ", with: ",").split(whereSeparator: { ",;".contains($0) }).compactMap { Analiza.citeste($0.trimmingCharacters(in: .whitespaces), "x")?.0 }; guard v.count == 3, v.contains(where: \.areX) else { return nil }; let geo = x.are("geometric"), h = { (t: Double) in geo ? v[1].val(t) * v[1].val(t) - v[0].val(t) * v[2].val(t) : 2 * v[1].val(t) - v[0].val(t) - v[2].val(t) }
            let r = Analiza.radacini(h).filter { t in !geo || v.allSatisfy { abs($0.val(t)) > 1e-9 } }.sorted(), t = v.map { Analiza.scrie($0) }; return r.isEmpty ? nil : R(rezultat: r.map { "x = \(f($0))" }.joined(separator: " sau "), pasi: [geo ? "Termenul din mijloc la pătrat: (\(t[1]))² = (\(t[0]))·(\(t[2]))" : "Dublul termenului din mijloc: 2(\(t[1])) = (\(t[0])) + (\(t[2]))"]) }
        if x.are("geometric"), x.are(#"\bsuma\b"#), let b = x.g(#"\bb_?1 ?= ?\#(NT)"#).map({ nr($0[1]) }) ?? x.g(#"primul termen (?:de |este |e |= ?)?\#(NT)"#).map({ nr($0[1]) }), let q = x.g(#"(?:\bq|\bratia) (?:de |este |e )?=? ?\#(NT)"#).map({ nr($0[1]) }), let n = x.g(#"primi(?:lor|i)? (\d+)"#)?[1] ?? x.g(#"primelor (\d+)"#)?[1], let N = Double(n), N < 200 { let S = q == 1 ? N * b : b * (pow(q, N) - 1) / (q - 1); return R(rezultat: s(S), pasi: ["S = b₁·(qⁿ − 1)/(q − 1)", "= \(f(b)) · (\(f(q))^\(n) − 1)/\(f(q - 1))"]) }
        // ecuația de gradul al doilea în mulțimea numerelor complexe
        if x.are("complex|\\bin (?:multimea )?c\\b"), x.are("rezolva|radacini|solutii|ecuati"), let g = Text1(x.t.replacingOccurrences(of: "z^2", with: "x^2").replacingOccurrences(of: "z", with: x.t.contains("z^2") ? "x" : "z")).g(#"((?:-?\d*)x\^2(?: ?[+-] ?\d*x)?(?: ?[+-] ?\d+)?) ?= ?0"#), let k = coef(g[1]), case let D = k[1] * k[1] - 4 * k[0] * k[2], D < 0 { let re = -k[1] / (2 * k[0]), im = (-D).squareRoot() / (2 * abs(k[0])), i = f(im) == "1" ? "i" : f(im).contains("/") ? "(\(f(im)))i" : "\(f(im))i"; return R(rezultat: re == 0 ? "x = ±\(i)" : "x = \(f(re)) ± \(i)", pasi: ["Δ = b² − 4ac = \(f(D)) < 0", "x = (−b ± i√|Δ|)/(2a)"]) }
        // punctele de inflexiune
        if x.are("inflexiune"), let (e, fx) = expresia(x), !e.contains("/"), !e.contains("l") { let d2 = Analiza.simplu(Analiza.deriv(Analiza.simplu(Analiza.deriv(fx)))), r = Analiza.radacini({ d2.val($0) }).filter { d2.val($0 - 1e-3) * d2.val($0 + 1e-3) < 0 }.sorted(); return R(rezultat: r.isEmpty ? "Nu are puncte de inflexiune" : r.map { "x = \(f($0)), punctul (\(f($0)); \(f(fx.val($0))))" }.joined(separator: "; "), pasi: ["f″(x) = \(Analiza.scrie(d2))", r.isEmpty ? "f″ nu își schimbă semnul." : "f″ se anulează și își schimbă semnul."]) }
        // împărțirea cu rest, cu necunoscută
        if x.are(#"\bcatul\b"#), x.are(#"\brestul\b"#), let i = x.g(#"\b(?:impartit la|impartitorul(?: este| e)?) (\d+)"#), let c = x.g(#"\bcatul (?:este |e |= ?)?(\d+)"#), let r = x.g(#"\brestul (?:este |e |= ?)?(\d+)"#), x.are("numarul|deimpartit") { let a = nr(i[1]), b = nr(c[1]), d = nr(r[1]); guard d < a else { return R(rezultat: "Imposibil", pasi: ["Restul trebuie să fie mai mic decât împărțitorul."]) }; return R(rezultat: s(a * b + d), pasi: ["D = Î · C + R = \(i[1]) · \(c[1]) + \(r[1])"]) }
        // numărul de oxidare al unui element dintr-un compus cu oxigen
        if x.are("numar(?:ul)? de oxidare|\\bno\\b|stare de oxidare"), let h = Calcul.gaseste(#"\b(?:în|in|din)\s+((?:[A-Z][a-z]?\d*|\(|\)\d*)+)"#, brut), let el = Probleme.formula(h[1]), let E = brut.components(separatedBy: h[0])[0].split(whereSeparator: { !$0.isLetter }).map(String.init).last(where: { el[$0] != nil }) ?? el.keys.first(where: { k in Probleme.elemente.first { $0.0 == k }.map { e in Set(Text.cuvinte(brut).map(Text.radacina)).contains(Text.radacina(Text.faraDiacritice(e.1))) } ?? false }), case let g = [h[0], E, h[1]], el.count > 1, g[2].contains(where: \.isUppercase) {
            let fix = ["Li": 1, "Na": 1, "K": 1, "Rb": 1, "Cs": 1, "Ag": 1, "Be": 2, "Mg": 2, "Ca": 2, "Sr": 2, "Ba": 2, "Zn": 2, "Al": 3, "F": -1]; var no = fix; if !el.keys.contains(where: { fix[$0] ?? 0 > 0 }) || el["O"] != nil || el.count > 2 { no["H"] = 1 } else { no["H"] = -1 }
            if el["O"] != nil, g[2] != "H2O2", g[2] != "Na2O2", el["F"] == nil { no["O"] = -2 }; if el["O"] == nil, no[g[1]] == nil || el.count == 2 { for h in ["Cl", "Br", "I"] where h != g[1] && el[h] != nil && !el.keys.contains("F") { no[h] = -1 }; if g[1] != "S", el["S"] != nil { no["S"] = -2 } }
            let nec = el.keys.filter { no[$0] == nil || $0 == g[1] && fix[$0] == nil && !["H", "O"].contains($0) }; if nec.isEmpty, let v = no[g[1]] { return R(rezultat: v > 0 ? "+\(v)" : "−\(-v)", pasi: ["În combinații, \(g[1]) are de obicei acest număr de oxidare."]) }
            if nec.count == 1, nec[0] == g[1] { let S = el.filter { $0.key != g[1] }.reduce(0) { $0 + $1.value * no[$1.key]! }, v = Double(-S) / Double(el[g[1]]!); return R(rezultat: v > 0 ? "+\(s(v))" : v < 0 ? "−\(s(-v))" : "0", pasi: ["Suma numerelor de oxidare într-un compus neutru este 0.", el.filter { $0.key != g[1] }.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value) · (\(no[$0.key]!))" }.joined(separator: ", ")]) }
        }
        // salariul net sau o reținere procentuală
        if let g = x.g(#"\bbrut\w* (?:de |este |e )?(\#(N))\b[^\d]*(\#(N)) ?(?:%|la suta)"#), x.are(#"\bnet\b|raman|primesc"#), x.p.toate("procent").count == 1 { let r = nr(g[1]) * (1 - nr(g[2]) / 100); return R(rezultat: Probleme.bani(r, "lei"), pasi: ["Reținerile: \(g[2])% din \(g[1]) = \(s(nr(g[1]) * nr(g[2]) / 100))", "\(g[1]) − \(s(nr(g[1]) * nr(g[2]) / 100))"]) }
        return nil
    }
    /// „x² − 4” din text, ca polinom de gradul cel mult 2.
    static func grad2(_ k: [Double]) -> String { var t = ""; for (c, v) in zip(k, ["x²", "x", ""]) where c != 0 { let m = abs(c) == 1 && !v.isEmpty ? v : f(abs(c)) + v; t += t.isEmpty ? (c < 0 ? "−" + m : m) : (c < 0 ? " − " : " + ") + m }; return t.isEmpty ? "0" : t }
    static func algebra3(_ x: Text1) -> R? {
        // câtul și restul împărțirii la x − a, cu schema lui Horner
        if x.are(#"\bcatul\b"#), x.are("impart"), let g = x.g(#"(?:polinomului|impartirii(?: lui)?) (?:(?:f|p) ?(?:\(x\))? ?= ?)?([-+\dx^ ]+?) (?:la|prin) \(?x ?([+-]) ?(\d+)\)?"#), let e = Analiza.citeste(g[1], "x")?.0 {
            let a = (g[2] == "-" ? 1 : -1) * nr(g[3]), n = Probleme.toateGrupurile(#"x\^(\d+)"#, g[1]).compactMap { Int($0[1]) }.max() ?? 1; guard n <= 8 else { return nil }
            var c = [Double](repeating: 0, count: n + 1); for i in 0...n { c[i] = Probleme.toateGrupurile(i == 0 ? #"([+-]?) ?(\d+)(?![\d^x])(?<!\^\d)"# : i == 1 ? #"([+-]?) ?(\d*)x(?!\^)"# : #"([+-]?) ?(\d*)x\^\#(i)(?!\d)"#, g[1]).reduce(0) { $0 + ($1[1] == "-" ? -1 : 1) * ($1[2].isEmpty ? 1 : nr($1[2])) } }
            guard [0.3, 1.7, -2.1].allSatisfy({ t in abs(c.enumerated().reduce(0) { $0 + $1.element * pow(t, Double($1.offset)) } - e.val(t)) < 1e-6 }) else { return nil }
            var h: [Double] = []; for k in c.reversed() { h.append(k + (h.last ?? 0) * a) }; let rest = h.removeLast(); var cat = ""
            for (i, k) in h.enumerated() where k != 0 { let gr = h.count - 1 - i, v = gr == 0 ? "" : gr == 1 ? "x" : "x" + Calcul.sus(gr), m = abs(k) == 1 && gr > 0 ? v : f(abs(k)) + v; cat += cat.isEmpty ? (k < 0 ? "−" + m : m) : (k < 0 ? " − " : " + ") + m }
            return R(rezultat: "câtul \(cat), restul \(f(rest))", pasi: ["Schema lui Horner pentru a = \(f(a)): " + (h + [rest]).map(f).joined(separator: ", "), "Ultimul număr este restul, P(\(f(a)))."])
        }
        if x.are("suma coeficientilor"), let g = x.g(#"(\([^()]*x[^()]*\) ?\^ ?\d+|(?:[-+]? ?\d*x\^\d+|[-+] ?\d*x\b|[-+] ?\d+| )+)\W*$"#), let e = Analiza.citeste(g[1].trimmingCharacters(in: .whitespaces), "x")?.0 { return R(rezultat: s(e.val(1)), pasi: ["Suma coeficienților este P(1)."]) }
        // termenul de rang k din binom
        if let g = x.g(#"\btermenul (?:al )?(doilea|treilea|patrulea|cincilea|saselea|(\d+)-lea|t_?(\d+))[^(]*\(([^()]+)\) ?\^ ?(\d+)"#), let n = Int(g[5]), let k = coef(g[4]), k[0] == 0, n < 40 { let r = ["doilea": 2, "treilea": 3, "patrulea": 4, "cincilea": 5, "saselea": 6][g[1]] ?? Int(g[2] + g[3])!; guard r >= 1, r <= n + 1 else { return nil }; let j = r - 1, xIntai = g[4].range(of: "x").map { a in !g[4][..<a.lowerBound].contains(where: { "+-".contains($0) }) || g[4].hasPrefix("-") } ?? true, px = xIntai ? n - j : j, v = comb(n, j) * pow(k[1], Double(px)) * pow(k[2], Double(n - px)), vx = px == 0 ? "" : px == 1 ? "x" : "x" + Calcul.sus(px); return R(rezultat: "T\(r) = \(abs(v) == 1 && px > 0 ? (v < 0 ? "−" : "") : f(v))\(vx)", pasi: ["T(k+1) = C(n, k)·a^(n−k)·b^k, cu k = \(j)", "C(\(n), \(j)) = \(s(comb(n, j)))"]) }
        // descompunere și simplificare
        if let g = x.g(#"\b(?:descompune|factorizeaza|descompunerea|factorii)\b[^\dx-]*(-?\d*x\^2(?: ?[+-] ?\d*x)?(?: ?[+-] ?\d+)?)\W*(?:in factori)?\W*$"#), let k = coef(g[1]), k[0] != 0 { let D = k[1] * k[1] - 4 * k[0] * k[2]; guard D >= 0 else { return R(rezultat: "Nu se descompune în R", pasi: ["Δ = \(f(D)) < 0"]) }; let a = (-k[1] - D.squareRoot()) / (2 * k[0]), b = (-k[1] + D.squareRoot()) / (2 * k[0]), t = { (r: Double) in r == 0 ? "x" : "(x \(r > 0 ? "−" : "+") \(f(abs(r))))" }, c = k[0] == 1 ? "" : k[0] == -1 ? "−" : f(k[0]); return R(rezultat: c + (a == b ? t(a) + "²" : t(min(a, b)) + t(max(a, b))), pasi: ["Rădăcinile: \(f(min(a, b))) și \(f(max(a, b)))", "ax² + bx + c = a(x − x₁)(x − x₂)"]) }
        if x.are("simplific"), let g = x.g(#"\(([^()]*x[^()]*)\) ?/ ?\(([^()]*x[^()]*)\)"#), let a = coef(g[1]), let b = coef(g[2]) {
            func rad(_ k: [Double]) -> (Double, [Double])? { if k[0] == 0 { return k[1] == 0 ? nil : (k[1], [-k[2] / k[1]]) }; let D = k[1] * k[1] - 4 * k[0] * k[2]; return D < 0 ? nil : (k[0], [(-k[1] - D.squareRoot()) / (2 * k[0]), (-k[1] + D.squareRoot()) / (2 * k[0])]) }
            guard let (ca, ra0) = rad(a), let (cb, rb0) = rad(b) else { return nil }; var ra = ra0, rb = rb0; let com = ra0.filter { r in if let i = rb.firstIndex(where: { abs($0 - r) < 1e-9 }), let j = ra.firstIndex(where: { abs($0 - r) < 1e-9 }) { rb.remove(at: i); ra.remove(at: j); return true }; return false }
            guard !com.isEmpty else { return R(rezultat: "Nu se simplifică", pasi: ["Numărătorul și numitorul nu au rădăcini comune."]) }
            func p(_ c: Double, _ r: [Double]) -> [Double] { r.count == 2 ? [c, -c * (r[0] + r[1]), c * r[0] * r[1]] : r.count == 1 ? [0, c, -c * r[0]] : [0, 0, c] }; let sus = grad2(p(ca, ra)), jos = p(cb, rb), j = grad2(jos), par = { (t: String) in t.contains(" ") ? "(\(t))" : t }
            return R(rezultat: j == "1" ? sus : "\(par(sus))/\(par(j))", pasi: ["Factor comun: " + com.map { $0 == 0 ? "x" : "(x \($0 > 0 ? "−" : "+") \(f(abs($0))))" }.joined(separator: "·"), "Pentru x diferit de " + com.map(f).joined(separator: " și ")])
        }
        // raționalizarea: c/√a, c/(√a ± b)
        if x.are("rationalizea|amplific"), let g = x.g(#"(\d+) ?/ ?\(? ?(?:(?:√|sqrt|radical din) ?\(?(\d+)\)?|(\d+)) ?(?:([+-]) ?(?:(?:√|sqrt|radical din) ?\(?(\d+)\)?|(\d+)))?"#), !(g[2].isEmpty && g[5].isEmpty) {
            let c = nr(g[1]); if g[4].isEmpty { let a = nr(g[2]), k = c / a; return R(rezultat: k == 1 ? "√\(g[2])" : k == k.rounded() ? "\(s(k))√\(g[2])" : { let d = fractie(Int(c), Int(a)).split(separator: "/"); return "\(d[0] == "1" ? "" : String(d[0]))√\(g[2])/\(d[1])" }(), pasi: ["Se amplifică cu √\(g[2])."]) }
            let r1 = !g[2].isEmpty, r2 = !g[5].isEmpty, a = nr(r1 ? g[2] : g[3]), b = nr(r2 ? g[5] : g[6]), num = (r1 ? a : a * a) - (r2 ? b : b * b); guard num != 0 else { return nil }; let q = c / num, u = r1 ? "√\(g[2])" : g[3], w = r2 ? "√\(g[5])" : g[6], con = num < 0 ? (g[4] == "+" ? "\(w) − \(u)" : "\(u) + \(w)") : "\(u) \(g[4] == "+" ? "−" : "+") \(w)", semn = num < 0 && g[4] == "-" ? "−" : "", m = abs(q)
            let t = m == 1 ? (semn.isEmpty ? con : "−(\(con))") : m == m.rounded() ? "\(semn)\(s(m))(\(con))" : { let d = fractie(Int(c), Int(abs(num))).split(separator: "/"); return "\(semn)\(d[0] == "1" ? "" : String(d[0]))(\(con))/\(d[1])" }(); return R(rezultat: t, pasi: ["Se amplifică cu conjugatul: \(u) \(g[4] == "+" ? "−" : "+") \(w)", "Numitorul devine \(f(num))."])
        }
        // √50 − √18
        if let g = x.g(#"^\W*(?:cat (?:este|e|face|fac) |calculeaza |calculati |simplifica )?((?:[+-]? ?\d*[*·]? ?(?:√|sqrt) ?\(?\d+\)? ?){2,})\W*$"#) { var d: [Int: Int] = [:], pas: [String] = []; for h in Probleme.toateGrupurile(#"([+-]?) ?(\d*)[*·]? ?(?:√|sqrt) ?\(?(\d+)\)?"#, g[1]) { guard let n0 = Int(h[3]), n0 > 0, n0 < 1_000_000 else { return nil }; var n = n0, k = 1, i = 2; while i * i <= n { while n % (i * i) == 0 { n /= i * i; k *= i }; i += 1 }; let c = Int(h[2]) ?? 1; d[n, default: 0] += (h[1] == "-" ? -1 : 1) * c * k; pas.append("√\(n0) = \(n == 1 ? "\(k)" : k == 1 ? "√\(n)" : "\(k)√\(n)")") }; var t = ""; for (n, k) in d.sorted(by: { $0.key < $1.key }) where k != 0 { let m = n == 1 ? "\(abs(k))" : "\(abs(k) == 1 ? "" : "\(abs(k))")√\(n)"; t += t.isEmpty ? (k < 0 ? "−" + m : m) : (k < 0 ? " − " : " + ") + m }; let v = d.reduce(0.0) { $0 + Double($1.value) * Double($1.key).squareRoot() }; return R(rezultat: t.isEmpty ? "0" : t.contains("√") ? "\(t) ≈ \(s(v))" : t, pasi: pas) }
        // „dacă log2(3) = a, cât e log2(12)?”
        if let g = x.g(#"\blog_?(\d+) ?\(? ?(\d+) ?\)? ?= ?([a-z])\b.*\blog_?\1 ?\(? ?(\d+) ?\)?"#), let b = Int(g[1]), let p = Int(g[2]), var n = Int(g[4]), b > 1, p > 1, n > 0 { let n0 = n; var i = 0, j = 0; while n % p == 0 { n /= p; i += 1 }; while n % b == 0 { n /= b; j += 1 }; guard n == 1 else { return nil }; let ta = i == 0 ? "" : i == 1 ? g[3] : "\(i)\(g[3])"; return R(rezultat: ta.isEmpty ? "\(j)" : j == 0 ? ta : "\(ta) + \(j)", pasi: ["\(n0) = \(p)^\(i) · \(b)^\(j)", "Logaritmul produsului este suma logaritmilor."]) }
        // ordonarea fracțiilor
        if let g = x.g(#"\bordonea\w* (?:in ordine )?(des)?cresc\w*[^\d-]*((?:-?\d+(?:[.,]\d+)?(?:/\d+)?(?:, |; | si | )?){3,})"#) { let v = Probleme.toateGrupurile(#"-?\d+(?:[.,]\d+)?(?:/\d+)?"#, g[2].replacingOccurrences(of: ", ", with: " ; ")).map { $0[0] }; let o = v.sorted { g[1].isEmpty ? fr($0) < fr($1) : fr($0) > fr($1) }; return R(rezultat: o.joined(separator: g[1].isEmpty ? " < " : " > "), pasi: v.contains { $0.contains("/") } ? [o.map { "\($0) ≈ \(s(fr($0), 3))" }.joined(separator: ", ")] : []) }
        // congruența ax ≡ b (mod n)
        if let g = x.g(#"(\d*)x ?≡ ?(\d+) ?\(? ?mod(?:ulo)? ?(\d+)"#), let n = Int(g[3]), n > 0, n < 100_000 { let a = Int(g[1]) ?? 1, b = Int(g[2])! % n, sol = (0..<n).filter { (a % n) * $0 % n == b }; return R(rezultat: sol.isEmpty ? "Nu are soluții" : sol.count > 6 ? "\(sol.count) soluții" : "x ≡ \(sol.map(String.init).joined(separator: "; ")) (mod \(n))", pasi: sol.first.map { ["\(a) · \($0) = \(a * $0) ≡ \(b) (mod \(n))"] } ?? ["Cel mai mare divizor comun nu împarte termenul liber."]) }
        // injectivitate pentru funcții de gradul întâi și al doilea
        if x.are(#"\b(?:injectiv|surjectiv|bijectiv)"#), !x.are("exemplu|restric"), let (e, _) = expresia(x), let k = coef(e), !x.are(#"\[|\(0|n ?→|z ?→"#) { let ce = x.are("bijectiv") ? "bijectivă" : x.are("surjectiv") ? "surjectivă" : "injectivă"; if k[0] == 0, k[1] != 0 { return R(rezultat: "Da, este \(ce) pe R", pasi: ["Funcție de gradul întâi, strict \(k[1] > 0 ? "crescătoare" : "descrescătoare"), cu imaginea R."]) }; if k[0] != 0 { let v = -k[1] / (2 * k[0]), y = k[0] * v * v + k[1] * v + k[2]; return R(rezultat: "Nu este \(ce) pe R", pasi: [ce == "surjectivă" ? "Imaginea este \(k[0] > 0 ? "[\(f(y)); ∞)" : "(−∞; \(f(y))]"), nu tot R." : "f(\(f(v - 1))) = f(\(f(v + 1))) = \(f(y + k[0])), deși numerele sunt diferite."]) } }
        return nil
    }
    static func geometrie3(_ x: Text1) -> R? {
        let v = x.toate(#"\( ?\#(NT) ?[,;] ?\#(NT) ?\)"#).map { (nr($0[1]), nr($0[2])) }
        if v.count == 2, x.are("vector"), x.are("perpendicular|ortogonal|coliniar|paralel") { let d = v[0].0 * v[1].0 + v[0].1 * v[1].1, k = v[0].0 * v[1].1 - v[0].1 * v[1].0, per = x.are("perpendicular|ortogonal"); return R(rezultat: per ? (d == 0 ? "Da, sunt perpendiculari" : "Nu sunt perpendiculari") : (k == 0 ? "Da, sunt coliniari" : "Nu sunt coliniari"), pasi: [per ? "Produsul scalar: \(f(v[0].0))·\(f(v[1].0)) + \(f(v[0].1))·\(f(v[1].1)) = \(f(d))" : "x₁y₂ − x₂y₁ = \(f(k))"]) }
        if v.count == 3, x.are("centru\\w* de greutate") { let a = (v[0].0 + v[1].0 + v[2].0) / 3, b = (v[0].1 + v[1].1 + v[2].1) / 3; return R(rezultat: "G(\(f(a)); \(f(b)))", pasi: ["Media coordonatelor celor trei vârfuri."]) }
        if v.count == 2, x.are("simetric") { return R(rezultat: "(\(f(2 * v[1].0 - v[0].0)); \(f(2 * v[1].1 - v[0].1)))", pasi: ["B este mijlocul segmentului: x = 2x_B − x_A, y = 2y_B − y_A"]) }
        // teorema sinusurilor pentru raza cercului circumscris
        if x.are("circumscris"), x.are(#"\braza\b"#), let a = x.g(#"\b([abc]) ?= ?(\#(N)) ?(?:°|grade)"#), let l = x.g(#"\b(ab|ba|bc|cb|ac|ca) ?= ?(\#(N))"#), !l[1].contains(a[1]) { let q = nr(a[2]) * .pi / 180; guard sin(q) > 1e-9 else { return nil }; return R(rezultat: "R = \(val(nr(l[2]) / (2 * sin(q))))", pasi: ["Teorema sinusurilor, cu unghiul de \(a[2])°: \(l[1].uppercased())/sin \(a[1].uppercased()) = 2R"]) }
        // piramida patrulateră sau triunghiulară regulată: aria laterală
        if x.are("piramid"), x.are("regulat"), let l = x.g(#"latura bazei (?:de |este |e |= ?)?(\#(N))"#).map({ nr($0[1]) }), let h = x.g(#"inaltimea? (?:de |este |e |= ?)?(\#(N))"#).map({ nr($0[1]) }), x.are("aria|apotema|muchi"), x.are("patrulater|triunghiular") { let pat = x.are("patrulater"), ab = pat ? l / 2 : l * 3.0.squareRoot() / 6, ap = (h * h + ab * ab).squareRoot(), Al = (pat ? 4 : 3) * l * ap / 2, B = pat ? l * l : l * l * 3.0.squareRoot() / 4, pas = ["Apotema piramidei: √(h² + a_b²) = \(f(ap)), cu a_b = \(f(ab))"]; if x.are("totala") { return R(rezultat: val(Al + B), pasi: pas + ["A = A_l + A_b = \(f(Al)) + \(f(B))"]) }; if x.are("lateral"), x.are(#"\bari[ae]\b"#) { return R(rezultat: val(Al), pasi: pas + ["A_l = perimetrul bazei · apotema / 2"]) }; if x.are("apotema") { return R(rezultat: val(ap), pasi: pas) } }
        if x.are("doua zaruri|2 zaruri"), x.are("probabilit|sansa"), x.are("amandoua|ambele") { let r = x.are(#"\bimpare"#) || x.are(#"\bpare"#) ? 3 : x.are("prime") ? 3 : x.are(#"\bsase\b|\b6\b"#) ? 1 : 0; if r > 0 { return R(rezultat: "\(fractie(r * r, 36)) ≈ \(s(Double(r * r) / 36 * 100, 2))%", pasi: ["Pe fiecare zar: \(fractie(r, 6))", "Zarurile sunt independente: se înmulțește."]) } }
        return nil
    }
    static func fizica3(_ x: Text1) -> R? {
        let p = x.p, (g, gt) = p.grav; func kg(_ m: Probleme.Marime) -> Double { m.simbol == "g" ? m.n / 1000 : m.simbol == "t" ? m.n * 1000 : m.n }
        if x.are("centripet"), let v = p.una("viteză"), let r = p.una("lungime") { let w = v.simbol == "km/h" ? v.n / 3.6 : v.n, a = w * w / r.v; if x.are("fort"), let m = p.una("masă") { return R(rezultat: "\(s(kg(m) * a)) N", pasi: ["F = m·v²/r = \(s(kg(m))) · \(s(w))² / \(s(r.v))"]) }; if x.are("acceleratie") { return R(rezultat: "\(s(a)) m/s²", pasi: ["a = v²/r = \(s(w))² / \(s(r.v))"]) } }
        if x.are("resort|arc"), x.are("energi"), let k = x.g(#"(\#(N)) ?n/m"#).map({ nr($0[1]) }), let d = p.una("lungime") { return R(rezultat: "\(s(k * d.v * d.v / 2)) J", pasi: ["E = k·x²/2 = \(s(k)) · \(s(d.v))² / 2 (\(s(d.n)) \(d.simbol))"]) }
        if x.are("ce rezistenta|rezistenta (?:lui|unui|sa)|cati ohmi"), let P = p.una("putere"), let U = p.una("tensiune") { return R(rezultat: "\(s(U.v * U.v / P.v)) Ω", pasi: ["P = U²/R, deci R = U²/P = \(s(U.v))² / \(s(P.v))"]) }
        if x.are("ce sarcina|cata sarcina"), let I = x.g(#"(\#(N)) ?(ma|a)\b"#), let t = p.una("timp") { let i = nr(I[1]) * (I[2] == "ma" ? 0.001 : 1); return R(rezultat: "\(s(i * t.v)) C", pasi: ["Q = I·t = \(s(i)) · \(s(t.v)) (\(s(t.n)) \(t.simbol))"]) }
        if x.are(#"\bcati atomi (?:are|contine|sunt in)\b"#), x.are("molecul"), p.una("masă") == nil, let f0 = Probleme.gasite(p).first, let el = Probleme.formula(f0.0) { return R(rezultat: "\(el.values.reduce(0, +)) atomi", pasi: [el.sorted { $0.key < $1.key }.map { "\($0.value) \($0.key)" }.joined(separator: " + ")]) }
        // arderea hidrogenului: 2 H₂ + O₂ → 2 H₂O
        if x.are(#"\bo2|oxigen"#), x.are(#"\bh2\b|hidrogen"#), x.are(#"\bard|\barz|reactio|\barde"#), let m = p.una("masă"), x.are("cate grame|ce masa|cat oxigen|cata apa") { let apa = x.are("apa|h2o"), deO = x.g(#"\#(N) ?(?:g|kg|grame) (?:de )?(o2|oxigen)"#) != nil; let M = deO ? 32.0 : 4, k = apa ? 36.0 : deO ? 4 : 32; return R(rezultat: "\(s(m.n * k / M)) \(m.simbol) \(apa ? "H₂O" : deO ? "H₂" : "O₂")", pasi: ["2 H₂ + O₂ → 2 H₂O: 4 g H₂ + 32 g O₂ → 36 g H₂O", "\(s(m.n)) · \(s(k)) / \(s(M))"]) }
        // sarea dintr-o soluție cu masă și procent date
        if x.are("ce masa de|cata (?:sare|soda|zahar)|cat zahar|cate grame de"), x.are("soluti"), !x.are("adaug|amestec|evapor|obtin"), p.toate("masă").count == 1, p.toate("procent").count == 1, let m = p.una("masă"), let q = p.una("procent") { return R(rezultat: "\(s(m.n * q.v)) \(m.simbol)", pasi: ["\(s(q.n))% din \(s(m.n)) \(m.simbol)"]) }
        // „12 vagoane cu câte 64 de locuri”
        if let g = x.g(#"\b(\d+) (?:de )?[a-z]{3,} (?:cu|a|are|au) cate (\d+) (?:de )?([a-z]{3,})\b.*\bcat[ie] ([a-z]{3,})"#), Text.radacina(g[3]).prefix(4) == Text.radacina(g[4]).prefix(4), x.p.m.count == 2 { return R(rezultat: s(nr(g[1]) * nr(g[2])), pasi: ["\(g[1]) · \(g[2])"]) }
        // „am 3/4 din… și mănânc jumătate din ea”
        if let g = x.g(#"\bam (?:mai )?(\d+/\d+|jumatate|un sfert|o treime|trei sferturi|doua treimi) (?:din|dintr)\b.*?\b(?:mananc|dau|folosesc|consum|beau|vand|cheltui|impart|ofer) (?:cu cineva )?(\d+/\d+|jumatate|un sfert|o treime|trei sferturi|doua treimi) (?:din (?:ea|el|ce|asta|rest|cat)|cui)"#) { func v(_ t: String) -> Double { ["jumatate": 0.5, "un sfert": 0.25, "o treime": 1 / 3.0, "trei sferturi": 0.75, "doua treimi": 2 / 3.0][t] ?? fr(t) }; let a = v(g[1]), b = v(g[2]), r = x.are("ramane|raman|mai am") ? a * (1 - b) : a * b; return R(rezultat: fractieDin(r), pasi: ["Se ia \(fractieDin(b)) din \(fractieDin(a)): \(fractieDin(a * b))", x.are("ramane|raman|mai am") ? "Rămâne \(fractieDin(a)) − \(fractieDin(a * b))" : ""].filter { !$0.isEmpty }) }
        // mișcare din repaus
        if x.are("repaus|pleaca de pe loc|porneste"), let a = p.una("accelerație"), let t = p.una("timp"), p.toate("viteză").isEmpty, p.una("masă") == nil { if x.are("ce distanta|ce spatiu|cat parcurge|cati metri") { return R(rezultat: "\(s(a.n * t.v * t.v / 2)) m", pasi: ["d = a·t²/2 = \(s(a.n)) · \(s(t.v))² / 2"]) }; if x.are("ce viteza") { return R(rezultat: "\(s(a.n * t.v)) m/s", pasi: ["v = a·t = \(s(a.n)) · \(s(t.v))"]) } }
        // forța arhimedică
        if x.are("arhimed"), let V = p.una("volum"), let v = ["m³": 1.0, "dm³": 1e-3, "l": 1e-3, "cm³": 1e-6, "ml": 1e-6][V.simbol] { let ro = x.g(#"(\d+(?:[.,]\d+)?) ?kg/m\^?3"#).map { nr($0[1]) } ?? (x.are("ulei|mercur|alcool|sare|sarata") ? nil : 1000), k = x.are("jumatate") ? 0.5 : 1; guard let ro else { return nil }; return R(rezultat: "\(s(ro * V.n * v * k * g)) N", pasi: ["F = ρ·g·V = \(s(ro)) · \(s(g)) · \(s(V.n * v * k)) (\(s(V.n)) \(V.simbol)\(k == 1 ? "" : ", jumătate scufundat"))", gt]) }
        // viteza luminii într-un mediu
        if x.are("viteza"), x.are("lumin"), let n = x.g(#"(?:refractie|\bn\b)[a-z ]*?(?:de |este |e |= ?)?(\d(?:[.,]\d+)?)\b"#).map({ nr($0[1]) }), n >= 1 { return R(rezultat: "\(stiint(3e8 / n)) m/s", pasi: ["v = c/n = 3·10⁸ / \(s(n))"]) }
        // concentrația molară din moli și volum
        if x.are("concentrati"), let n = x.g(#"(\#(N)) ?mol(?:i)?\b(?!/)"#).map({ nr($0[1]) }), let V = p.una("volum"), ["l", "ml", "dm³", "cm³"].contains(V.simbol) { let l = V.n * (["ml", "cm³"].contains(V.simbol) ? 0.001 : 1); return R(rezultat: "\(s(n / l)) mol/l", pasi: ["c = n/V = \(s(n)) / \(s(l)) (\(s(V.n)) \(V.simbol))"]) }
        return nil
    }

    // MARK: Exemplu cu alte numere

    /// Întrebarea dă numere și cere un rezultat, iar textul găsit e un exemplu cu alte numere: nu e răspunsul ei.
    static func altExemplu(_ q: String, _ text: String) -> Bool {
        func numere(_ s: String) -> [String] { Probleme.toateGrupurile(#"(?<![\p{L}\d.,₀-₉])\d+(?:[.,]\d+)?(?![\p{L}\d])|(?<=\d)[a-z](?=\^|²|³)"#, s.replacingOccurrences(of: "\u{202F}", with: "")).map { $0[0] } }
        let t = Text.faraDiacritice(q).lowercased(), n = numere(q).filter { $0 != "2" || !q.contains("^2") }
        guard !n.isEmpty, t.range(of: #"\b(?:cat|cata|cati|cate|ce|calculeaza|afla|rezolva|determina|aria|volumul|raza|coeficientul|ecuatia|derivata|integrala|panta|domeniul|varful|imaginea|inversa|probabilitatea|limita|suma|conjugatul)\b"#, options: .regularExpression) != nil else { return false }
        // cer calcul: o expresie cu x, o unitate de măsură sau cel puțin două numere
        let calcul = t.range(of: #"\bf ?\(x\)|[xy]\^|\dx\b|x ?[+=-] ?\d|\( ?-?\d+ ?[,;] ?-?\d"#, options: .regularExpression) != nil || !Probleme.Problema(q).m.filter({ !$0.fel.isEmpty && !($0.fel == "timp" && $0.simbol.hasPrefix("an")) }).isEmpty || n.count >= 3
        guard calcul else { return false }
        let ale = Set(numere(text)); return ale.count > 1 && Double(n.filter { !ale.contains($0) }.count) >= 0.5 * Double(n.count)
    }
}
