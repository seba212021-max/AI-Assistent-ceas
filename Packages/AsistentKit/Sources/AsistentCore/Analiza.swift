import Foundation

/// Analiză și algebră peste funcții de o variabilă: derivate, integrale, limite, ecuații oarecare, determinanți, numere complexe.
/// Rezultatele numerice se arată exact doar când se recunosc (fracții, multipli de π, e, √n, ln n); altfel cu „≈”.
public enum Analiza {
    // MARK: Expresia

    indirect enum E: Equatable {
        case n(Double), x, ad(E, E), inm(E, E), imp(E, E), put(E, E), f(String, E)

        func val(_ v: Double) -> Double {
            switch self {
            case .n(let d): return d
            case .x: return v
            case .ad(let a, let b): return a.val(v) + b.val(v)
            case .inm(let a, let b): return a.val(v) * b.val(v)
            case .imp(let a, let b): return a.val(v) / b.val(v)
            case .put(let a, let b):
                let p = a.val(v), q = b.val(v)
                if p < 0, q != q.rounded(), case .imp(.n(let s), .n(let r)) = b, Int(r) % 2 == 1 { return (Int(s) % 2 == 0 ? 1 : -1) * pow(-p, q) }   // radical de ordin impar
                return pow(p, q)
            case .f(let n, let a):
                let u = a.val(v)
                switch n {
                case "sin": return sin(u); case "cos": return cos(u); case "tg": return tan(u); case "ctg": return 1 / tan(u)
                case "arcsin": return asin(u); case "arccos": return acos(u); case "arctg": return atan(u)
                case "ln": return u > 0 ? Foundation.log(u) : .nan
                case "abs": return abs(u); case "sqrt": return u < 0 ? .nan : u.squareRoot()
                case "sh": return sinh(u); case "ch": return cosh(u)
                default: return .nan }
            }
        }
        var areX: Bool { switch self { case .n: false; case .x: true; case .ad(let a, let b), .inm(let a, let b), .imp(let a, let b), .put(let a, let b): a.areX || b.areX; case .f(_, let a): a.areX } }
    }

    struct Cititor {
        let s: [Character]; var i = 0; var variabila: Character?
        init(_ t: String, _ v: Character?) { s = Array(t); variabila = v }
        var c: Character? { i < s.count ? s[i] : nil }
        mutating func sari() { while c == " " { i += 1 } }
        mutating func ia(_ x: Character) -> Bool { sari(); if c == x { i += 1; return true }; return false }
        mutating func suma() throws -> E {
            var r = try produs()
            while true { if ia("+") { r = .ad(r, try produs()) } else if ia("-") { r = .ad(r, .inm(.n(-1), try produs())) } else { return r } }
        }
        mutating func produs() throws -> E {
            var r = try semn()
            while true {
                if ia("*") { r = .inm(r, try semn()) } else if ia("/") { r = .imp(r, try semn()) }
                else { sari(); if let y = c, y == "(" || y == "√" || y.isLetter { r = .inm(r, try putere()) } else { return r } }
            }
        }
        mutating func semn() throws -> E { if ia("-") { return .inm(.n(-1), try semn()) }; if ia("+") { return try semn() }; return try putere() }
        mutating func putere() throws -> E { let b = try atom(); return ia("^") ? .put(b, try semn()) : b }
        mutating func paranteza() throws -> E { guard ia("(") else { throw Calcul.Eroare.sintaxa }; let r = try suma(); guard ia(")") else { throw Calcul.Eroare.sintaxa }; return r }
        mutating func argument() throws -> E {   // „sin 2x”, „ln(x+1)”, „sin^2 x” e tratat de apelant
            sari(); if c == "(" { return try paranteza() }
            var r = try putere(); while let y = c, y.isLetter || y.isNumber { r = .inm(r, try putere()) }; return r
        }
        mutating func atom() throws -> E {
            sari(); guard let y = c else { throw Calcul.Eroare.sintaxa }
            if y == "(" { return try paranteza() }
            if y == "|" { i += 1; let r = try suma(); guard ia("|") else { throw Calcul.Eroare.sintaxa }; return .f("abs", r) }
            if y == "√" { i += 1; return .f("sqrt", try argument()) }
            if y == "∛" { i += 1; return .put(try argument(), .imp(.n(1), .n(3))) }
            if y.isNumber { var k = Calcul.Cititor(String(s[i...])); let d = try k.numar(); i += k.i; if ia("!") { guard d.exact, d.b == 1, d.a >= 0, d.a < 171 else { throw Calcul.Eroare.sintaxa }; return .n((1...max(1, d.a)).reduce(1.0) { $0 * Double($1) }) }; return d.exact && d.b != 1 ? .imp(.n(Double(d.a)), .n(Double(d.b))) : .n(d.d) }
            if y == "π" { i += 1; return .n(.pi) }
            guard y.isLetter else { throw Calcul.Eroare.sintaxa }
            for n in ["arcsin", "arccos", "arctg", "arctan", "sqrt", "cbrt", "radical", "sin", "cos", "ctg", "tan", "abs", "log", "exp", "tg", "ln", "lg", "sh", "ch", "pi"] where s[i...].starts(with: n) {
                i += n.count
                if n == "pi" { return .n(.pi) }
                var baza: E?
                if n == "log" {
                    if ia("_") { baza = ia("(") ? try { let b = try suma(); guard ia(")") else { throw Calcul.Eroare.sintaxa }; return b }() : try atom() }
                    else if let z = c, z.isNumber { var d = ""; while let z = c, z.isNumber { d.append(z); i += 1 }; sari(); if c == "(" || c?.isLetter == true { baza = .n(Double(d)!) } else { return .imp(.f("ln", .n(Double(d)!)), .n(Foundation.log(10))) } }   // „log2(x)” are baza 2; „log 100” nu
                }
                var p: E?; if ia("^") { p = try atom() }   // sin^2 x
                let a = try argument()
                let r: E = switch n {
                case "tan": .f("tg", a); case "arctan": .f("arctg", a); case "exp": .put(.n(M_E), a); case "cbrt": .put(a, .imp(.n(1), .n(3))); case "radical": .f("sqrt", a)
                case "lg": .imp(.f("ln", a), .n(Foundation.log(10)))
                case "log": .imp(.f("ln", a), .f("ln", baza ?? .n(10)))
                default: .f(n, a) }
                return p.map { .put(r, $0) } ?? r
            }
            i += 1
            if y == "e", variabila != "e" { return .n(M_E) }
            guard variabila == nil || variabila == y else { throw Calcul.Eroare.sintaxa }
            variabila = y; return .x
        }
    }
    static func citeste(_ s: String, _ v: Character? = nil) -> (E, Character?)? {
        var k = Cititor(s.trimmingCharacters(in: CharacterSet(charactersIn: " .,;")), v)
        guard let r = try? k.suma() else { return nil }; k.sari()
        return k.c == nil ? (simplu(r), k.variabila) : nil
    }

    // MARK: Derivata și scrierea

    static func deriv(_ e: E) -> E {
        switch e {
        case .n: return .n(0)
        case .x: return .n(1)
        case .ad(let a, let b): return .ad(deriv(a), deriv(b))
        case .inm(let a, let b): return .ad(.inm(deriv(a), b), .inm(a, deriv(b)))
        case .imp(let a, let b): return b.areX ? .imp(.ad(.inm(deriv(a), b), .inm(.n(-1), .inm(a, deriv(b)))), .put(b, .n(2))) : .imp(deriv(a), b)
        case .put(let a, let b):
            if !b.areX { return .inm(.inm(b, .put(a, simplu(.ad(b, .n(-1))))), deriv(a)) }
            if case .n(M_E) = a { return .inm(e, deriv(b)) }
            if !a.areX { return .inm(.inm(e, .f("ln", a)), deriv(b)) }
            return .inm(e, .ad(.inm(deriv(b), .f("ln", a)), .inm(b, .imp(deriv(a), a))))
        case .f(let n, let a):
            let d = deriv(a)
            switch n {
            case "sin": return .inm(.f("cos", a), d); case "cos": return .inm(.inm(.n(-1), .f("sin", a)), d)
            case "tg": return .imp(d, .put(.f("cos", a), .n(2))); case "ctg": return .imp(.inm(.n(-1), d), .put(.f("sin", a), .n(2)))
            case "ln": return .imp(d, a); case "sqrt": return .imp(d, .inm(.n(2), .f("sqrt", a)))
            case "arcsin": return .imp(d, .f("sqrt", .ad(.n(1), .inm(.n(-1), .put(a, .n(2)))))); case "arccos": return .imp(.inm(.n(-1), d), .f("sqrt", .ad(.n(1), .inm(.n(-1), .put(a, .n(2))))))
            case "arctg": return .imp(d, .ad(.n(1), .put(a, .n(2)))); case "abs": return .inm(.imp(a, .f("abs", a)), d)
            case "sh": return .inm(.f("ch", a), d); case "ch": return .inm(.f("sh", a), d)
            default: return .n(.nan) }
        }
    }
    static func simplu(_ e: E) -> E {
        switch e {
        case .n, .x: return e
        case .ad(let a, let b):
            let p = simplu(a), q = simplu(b)
            if case .n(let u) = p, case .n(let v) = q { return .n(u + v) }
            if case .n(0) = p { return q }; if case .n(0) = q { return p }
            if p == q { return simplu(.inm(.n(2), p)) }
            // c1·u + c2·u
            let (c1, u1) = coef(p), (c2, u2) = coef(q); if u1 == u2 { return simplu(.inm(.n(c1 + c2), u1)) }
            return .ad(p, q)
        case .inm(let a, let b):
            let p = simplu(a), q = simplu(b)
            if case .n(let u) = p, case .n(let v) = q { return .n(u * v) }
            if case .n(0) = p { return .n(0) }; if case .n(0) = q { return .n(0) }
            if case .n(1) = p { return q }; if case .n(1) = q { return p }
            if case .n = q { return simplu(.inm(q, p)) }
            if case .n(let u) = p, case .inm(.n(let v), let r) = q { return simplu(.inm(.n(u * v), r)) }
            if case .n(let u) = p, case .imp(let r, let s) = q { return simplu(.imp(simplu(.inm(.n(u), r)), s)) }
            if case .inm(.n(let u), let r) = p { return simplu(.inm(.n(u), .inm(r, q))) }
            if case .inm(.n(let u), let r) = q { return simplu(.inm(.n(u), .inm(p, r))) }
            if case .imp(let u, let v) = q { return simplu(.imp(.inm(p, u), v)) }
            if case .imp(let u, let v) = p { return simplu(.imp(.inm(u, q), v)) }
            let (b1, e1) = baza(p), (b2, e2) = baza(q); if b1 == b2 { return simplu(.put(b1, .ad(e1, e2))) }
            return .inm(p, q)
        case .imp(let a, let b):
            let p = simplu(a), q = simplu(b)
            if case .n(0) = p { return p }; if case .n(1) = q { return p }
            if p == q { return .n(1) }
            if case .n(let u) = p, case .n(let v) = q, v != 0 { let r = u / v; if r == r.rounded() { return .n(r) }; if u == u.rounded(), v == v.rounded(), abs(u) < 1e9, abs(v) < 1e9 { let g = Double(Calcul.cmmdc(Int(u), Int(v))) * (v < 0 ? -1 : 1); return .imp(.n(u / g), .n(v / g)) } }
            if case .n(let v) = q { let (c, u) = coef(p); if c != 1, (c / v) == (c / v).rounded() { return simplu(.inm(.n(c / v), u)) } }
            let (c1, u1) = coef(p), (c2, u2) = coef(q)
            if c1 != 1 || c2 != 1, c1 == c1.rounded(), c2 == c2.rounded(), abs(c1) < 1e9, abs(c2) < 1e9, c2 != 0 { let g = Double(Calcul.cmmdc(Int(c1), Int(c2))) * (c2 < 0 ? -1 : 1); if g != 1 { return simplu(.imp(simplu(.inm(.n(c1 / g), u1)), simplu(.inm(.n(c2 / g), u2)))) } }
            let (b1, e1) = baza(p), (b2, e2) = baza(q)
            if b1 == b2, case .n = b1 {} else if b1 == b2 { return simplu(.put(b1, .ad(e1, .inm(.n(-1), e2)))) }
            if case .imp(let u, let v) = p { return simplu(.imp(u, .inm(v, q))) }
            return .imp(p, q)
        case .put(let a, let b):
            let p = simplu(a), q = simplu(b)
            if case .n(0) = q { return .n(1) }; if case .n(1) = q { return p }
            if case .n(let u) = p, case .n(let v) = q, u != M_E, abs(pow(u, v)) < 1e12, pow(u, v) == pow(u, v).rounded() { return .n(pow(u, v)) }
            if case .n(let v) = q, v < 0 { return simplu(.imp(.n(1), .put(p, .n(-v)))) }
            if case .put(let u, .n(let v)) = p, case .n(let w) = q { return simplu(.put(u, .n(v * w))) }
            return .put(p, q)
        case .f(let n, let a):
            let p = simplu(a)
            if n == "ln", case .n(let u) = p { if u == 1 { return .n(0) }; if u == M_E { return .n(1) } }
            if n == "sqrt", case .n(let u) = p, u >= 0, u.squareRoot() == u.squareRoot().rounded() { return .n(u.squareRoot()) }
            return .f(n, p)
        }
    }
    private static func coef(_ e: E) -> (Double, E) { switch e { case .inm(.n(let c), let u): (c, u); case .n(let c): (c, .n(1)); default: (1, e) } }
    private static func baza(_ e: E) -> (E, E) { if case .put(let a, let b) = e { return (a, b) }; return (e, .n(1)) }

    static func numarul(_ d: Double) -> String { d == M_E ? "e" : d == .pi ? "π" : Calcul.scrie(d) }
    static func scrie(_ e: E, _ v: String = "x", _ loc: Int = 0) -> String {   // loc: 0 sumă, 1 produs, 2 putere
        func p(_ s: String, _ nivel: Int) -> String { loc > nivel ? "(\(s))" : s }
        switch e {
        case .n(let d): return d < 0 && loc > 0 ? "(\(numarul(d)))" : numarul(d)
        case .x: return v
        case .ad(let a, let b):
            let s = scrie(b, v); return p(scrie(a, v) + (s.hasPrefix("−") ? " − " + s.dropFirst() : " + " + s), 0)
        case .inm(.n(-1), let b): return p("−" + scrie(b, v, 1), 0)
        case .inm(let a, let b):
            if case .n(let d) = a { let s = scrie(b, v, 1); return p(numarul(d) + (s.first.map { $0.isNumber } ?? false ? "·" : "") + s, 1) }
            if case .f = a, case .put = b { return p(scrie(b, v, 1) + "·" + scrie(a, v, 1), 1) }
            return p(scrie(a, v, 1) + "·" + scrie(b, v, 1), 1)
        case .imp(let a, let b):
            if case .inm(.n(let c), let u) = a, c < 0 { return p("−" + scrie(simplu(.imp(simplu(.inm(.n(-c), u)), b)), v, 1), 0) }
            if case .n(let c) = a, c < 0 { return p("−" + scrie(.imp(.n(-c), b), v, 1), 0) }
            return p(scrie(a, v, 1) + "/" + scrie(b, v, 2), 1)
        case .put(let a, let b):
            let j = scrie(a, v, 3)
            if case .n(let d) = b, d == d.rounded(), abs(d) < 100 { return j + Calcul.sus(Int(d)) }
            let t = scrie(b, v); return j + "^" + (t.count == 1 || t.allSatisfy { $0.isNumber } ? t : "(\(t))")
        case .f("sqrt", let a): let s = scrie(a, v); return "√" + (s.count == 1 ? s : "(\(s))")
        case .f("abs", let a): return "|\(scrie(a, v))|"
        case .f(let n, let a): return "\(n)(\(scrie(a, v)))"
        }
    }

    // MARK: Recunoașterea valorilor

    /// „e − 1”, „π/4”, „√2”, „1/6”; nil dacă numărul nu seamănă cu nimic simplu.
    static func exact(_ d: Double, _ eps: Double = 1e-9) -> String? {
        guard d.isFinite else { return nil }
        if abs(d) < eps { return "0" }
        func fr(_ x: Double, _ m: Int) -> (Int, Int)? { for q in 1...m { let p = (x * Double(q)).rounded(); if abs(x * Double(q) - p) < eps * Double(q) * max(1, abs(x)), abs(p) < 1e7 { return (Int(p), q) } }; return nil }
        func s(_ f: (Int, Int), _ c: String) -> String { let m = f.0 < 0 ? "−" : "", a = abs(f.0); return m + (c.isEmpty ? "\(a)" : a == 1 ? c : "\(a)\(c)") + (f.1 == 1 ? "" : "/\(f.1)") }
        if let f = fr(d, 400) { return s(f, "") }
        if let f = fr(d / .pi, 60) { return s(f, "π") }
        if let f = fr(d / M_E, 12) { return s(f, "e") }
        if let f = fr(d * M_E, 12) { return s(f, "") + (f.1 == 1 ? "/e" : "·1/e") }
        for r in [2, 3, 5, 6, 7, 10] { if let f = fr(d / Double(r).squareRoot(), 24) { return s(f, "√\(r)") } }
        for l in [2, 3, 5, 7, 10] { if let f = fr(d / Foundation.log(Double(l)), 12) { return s(f, "ln \(l)") } }
        for q in 1...4 { for b in -6...6 where b != 0 {   // a + b·e, a + b·π, a + b·ln 2
            for (k, n) in [(M_E, "e"), (Double.pi, "π"), (Foundation.log(2), "ln 2"), (2.0.squareRoot(), "√2"), (3.0.squareRoot(), "√3"), (1 / M_E, "1/e"), (M_E * M_E, "e²")] {
                let a = d - Double(b) / Double(q) * k
                if let f = fr(a, 6), abs(f.0) < 60 { let t = s((b, q), n); return s(f, "") == "0" ? t : t.hasPrefix("−") ? "\(s(f, "")) − \(t.dropFirst())" : f.0 < 0 ? "\(t) − \(s((-f.0, f.1), ""))" : "\(t) + \(s(f, ""))" }
            } } }
        return nil
    }
    static func valoare(_ d: Double) -> String {
        guard let e = exact(d) else { return "≈ " + Calcul.scrie(d) }
        return e.allSatisfy({ $0.isNumber || $0 == "−" }) ? Calcul.scrie(d.rounded()) : "\(e) ≈ \(Calcul.scrie(d))"
    }

    // MARK: Integrale, limite, rădăcini

    /// Cuadratură tanh-sinh: suportă și capete unde funcția nu e definită (ln x în 0).
    static func integrala(_ f: (Double) -> Double, _ a: Double, _ b: Double) -> Double? {
        func calc(_ h: Double) -> Double? {
            let c = (a + b) / 2, d = (b - a) / 2; var s = 0.0
            for k in Int(-3.6 / h)...Int(3.6 / h) {
                let t = Double(k) * h, u = Double.pi / 2 * sinh(t), w = Double.pi / 2 * cosh(t) / (cosh(u) * cosh(u)), x = c + d * tanh(u)
                guard x > min(a, b), x < max(a, b) else { continue }
                let y = f(x); guard y.isFinite else { return nil }; s += w * y
            }
            return s * h * d
        }
        // o discontinuitate în interior înseamnă că rezultatul ar fi fals
        var ant = f(a + (b - a) * 0.0005)
        for i in 1..<1000 { let y = f(a + (b - a) * (Double(i) + 0.5) / 1000); if !y.isFinite || (abs(y) > 1e4 && ant * y < 0) { return nil }; ant = y }
        guard let p = calc(1 / 32), let q = calc(1 / 64), abs(p - q) < 1e-9 * max(1, abs(q)) else { return nil }
        return q
    }
    enum Limita: Equatable { case finita(Double), plus, minus, nuExista }
    static func limita(_ f: (Double) -> Double, _ x0: Double) -> Limita? {
        func parte(_ s: Double) -> Limita? {
            // Richardson pe h = 2^-k; se păstrează estimarea cea mai stabilă
            var t: [[Double]] = [], bun: (Double, Double)?
            var v: [Double] = []
            for k in 1...22 {
                let h = pow(2, -Double(k)), y = x0.isInfinite ? f((x0 > 0 ? 1 : -1) / h) : f(x0 + s * h)
                guard y.isFinite else { if k > 6 { break }; t = []; v = []; continue }
                v.append(y); var r = [y]
                if let p = t.last { for j in 0..<min(p.count, 8) { r.append(r[j] + (r[j] - p[j]) / (pow(2, Double(j + 1)) - 1)) } }
                if let p = t.last { for j in 0..<min(p.count, r.count) { let e = abs(r[j] - p[j]); if e < (bun?.1 ?? .infinity) { bun = (r[j], e) } } }
                t.append(r)
            }
            guard v.count > 6, let b = bun else { return nil }
            let u = v.suffix(4)
            if abs(u.last!) > 1e3, abs(v[v.count - 1]) > 1.3 * abs(v[v.count - 3]), b.1 > 1e-7 * abs(b.0) || abs(b.0) < abs(u.last!) / 100 || abs(v[v.count - 1]) > 1.9 * abs(v[v.count - 2]) { return u.allSatisfy { $0 > 0 } ? .plus : u.allSatisfy { $0 < 0 } ? .minus : .nuExista }
            return b.1 < 1e-7 * max(1, abs(b.0)) ? .finita(b.0) : nil
        }
        if x0.isInfinite { return parte(1) }
        guard let d = parte(1) else { return parte(-1) }
        guard let s = parte(-1) else { return d }   // funcția există doar la dreapta
        if case .finita(let p) = d, case .finita(let q) = s { return abs(p - q) < 1e-6 * max(1, abs(p)) ? d : .nuExista }
        return d == s ? d : .nuExista
    }
    /// Rădăcinile găsite între -1000 și 1000, prin schimbare de semn sau atingerea lui 0.
    static func radacini(_ f: (Double) -> Double) -> [Double] {
        var r: [Double] = []
        func pune(_ x: Double) { let y = abs(x - x.rounded()) < 1e-7 ? x.rounded() : x; if abs(f(y)) < 1e-6, !r.contains(where: { abs($0 - y) < 1e-6 * max(1, abs(y)) }) { r.append(y == 0 ? 0 : y) } }
        var puncte: [Double] = []; for i in -20000...20000 { puncte.append(Double(i) / 1000 + 0.000137) }; for i in 1...4000 { let v = 20 + Double(i) * 0.245; puncte.append(v); puncte.append(-v) }
        puncte.sort(); var a = puncte[0], fa = f(a), ant = Double.nan
        for b in puncte.dropFirst() {
            let fb = f(b)
            if fa.isFinite, fb.isFinite {
                if fa * fb <= 0 {
                    var (p, q, fp) = (a, b, fa); for _ in 0..<80 { let m = (p + q) / 2, fm = f(m); if fp * fm <= 0 { q = m } else { p = m; fp = fm } }; pune((p + q) / 2)
                } else if ant.isFinite, abs(fa) < abs(ant), abs(fa) < abs(fb), abs(fa) < 1e-3 {   // atinge axa fără s-o taie
                    var (p, q) = (a - (b - a), b); for _ in 0..<90 { let m1 = p + (q - p) / 3, m2 = q - (q - p) / 3; if abs(f(m1)) < abs(f(m2)) { q = m2 } else { p = m1 } }; if abs(f((p + q) / 2)) < 1e-10 { let x = (p + q) / 2, k = (x * 1e5).rounded() / 1e5; pune(abs(f(k)) <= 1e-9 ? k : x) }
                }
            }
            ant = fa; a = b; fa = fb
        }
        return r.sorted()
    }

    /// Primitiva sumelor de termeni simpli și a produselor polinom · e^x, sin, cos; nil când nu se știe.
    static func primitiva(_ e: E) -> E? {
        func liniar(_ a: E) -> Double? { let d = simplu(deriv(a)); if case .n(let k) = d, k != 0 { return k }; if case .imp(.n(let p), .n(let q)) = d, p != 0 { return p / q }; return nil }
        func im(_ a: E, _ k: Double) -> E { k == 1 ? a : k == k.rounded() ? .imp(a, .n(k)) : .inm(.n(1 / k), a) }
        switch e {
        case .n: return .inm(e, .x)
        case .x: return .imp(.put(.x, .n(2)), .n(2))
        case .ad(let a, let b): guard let p = primitiva(a), let q = primitiva(b) else { return nil }; return .ad(p, q)
        case .inm(let a, let b):
            if !a.areX { return primitiva(b).map { .inm(a, $0) } }; if !b.areX { return primitiva(a).map { .inm(b, $0) } }
            // prin părți: polinomul se derivează până dispare
            for (p, g) in [(a, b), (b, a)] {
                var d = p, grade = 0; while d.areX, grade < 6 { d = simplu(deriv(d)); grade += 1 }
                guard !d.areX, grade < 6 else { continue }
                if g == .f("ln", .x), let P = primitiva(p) { return primitiva(simplu(.imp(P, .x))).map { .ad(.inm(simplu(P), .f("ln", .x)), .inm(.n(-1), $0)) } }
                guard case .f(let n, _) = g, n == "sin" || n == "cos" else { if case .put(.n, _) = g {} else { continue }; guard let G = primitiva(g), let r = primitiva(simplu(.inm(simplu(deriv(p)), G))) ?? (simplu(deriv(p)) == .n(0) ? .n(0) : nil) else { continue }; return .ad(.inm(p, G), .inm(.n(-1), r)) }
                guard let G = primitiva(g), let r = primitiva(simplu(.inm(simplu(deriv(p)), simplu(G)))) else { continue }; return .ad(.inm(p, simplu(G)), .inm(.n(-1), r))
            }
            return nil
        case .imp(let a, let b):
            if !b.areX { return primitiva(a).map { .imp($0, b) } }
            if !a.areX {
                if let k = liniar(b) { return .inm(a, im(.f("ln", .f("abs", b)), k)) }
                if case .put(let u, .n(let n)) = b, let k = liniar(u), n != 1 { return .inm(a, im(.imp(.n(1), .put(u, .n(n - 1))), k * (1 - n))) }
                if simplu(b) == .ad(.put(.x, .n(2)), .n(1)) || simplu(b) == .ad(.n(1), .put(.x, .n(2))) { return .inm(a, .f("arctg", .x)) }
                if case .put(.f("cos", let u), .n(2)) = b, let k = liniar(u) { return .inm(a, im(.f("tg", u), k)) }
                if case .put(.f("sin", let u), .n(2)) = b, let k = liniar(u) { return .inm(a, im(.f("ctg", u), -k)) }
                if case .f("sqrt", let u) = b, let k = liniar(u) { return .inm(a, im(.inm(.n(2), .f("sqrt", u)), k)) }
            }
            return nil
        case .put(let u, .n(let n)): guard let k = liniar(u) else { return nil }; return im(.put(u, .n(n + 1)), k * (n + 1))
        case .put(let a, let b): guard !a.areX, let k = liniar(b) else { return nil }; return im(a == .n(M_E) ? e : .imp(e, .f("ln", a)), k)
        case .f(let n, let u):
            guard let k = liniar(u) else { return nil }
            switch n {
            case "sin": return im(.inm(.n(-1), .f("cos", u)), k); case "cos": return im(.f("sin", u), k)
            case "ln": return im(.ad(.inm(u, .f("ln", u)), .inm(.n(-1), u)), k)
            case "sqrt": return im(.imp(.inm(.n(2), .inm(u, .f("sqrt", u))), .n(3)), k)
            case "tg": return im(.inm(.n(-1), .f("ln", .f("abs", .f("cos", u)))), k)
            default: return nil }
        }
    }

    // MARK: Întrebarea

    static let N = #"[-−]?\d+(?:[.,]\d+)?"#
    static func punct(_ s: String) -> Double? {   // capăt de interval sau punctul limitei
        let t = s.trimmingCharacters(in: CharacterSet(charactersIn: " .,;"))
        if let r = ["infinit": Double.infinity, "+infinit": .infinity, "plus infinit": .infinity, "∞": .infinity, "+∞": .infinity, "-infinit": -.infinity, "minus infinit": -.infinity, "-∞": -.infinity][t] { return r }
        guard let (e, _) = citeste(t), !e.areX else { return nil }; let v = e.val(0); return v.isFinite ? v : nil
    }
    static func rezolva(_ t: String) -> RezultatCalcul? {
        let g = { (m: String) in Calcul.gaseste(m, t) }
        // integrale
        if t.contains("integral") || t.contains("∫") || t.contains("primitiv") {
            let cap = #"(?:de la|intre) ([^ ]+(?: infinit)?) (?:la|si) ([^ ]+?(?: infinit)?)(?=[ ,]|$)"#
            if let m = g(#"(?:integrala(?: definita)?|∫)\s*(?:\#(cap)\s*)?(?:din|lui|a|functiei|pentru)?\s*(.+?)(?:\s*d[xt])?(?:,?\s+(?:pe|\#(cap)))?$"#), !(m[1].isEmpty && m[4].isEmpty) || g(#"\[ ?\#(N) ?[,;] ?\#(N) ?\]"#) != nil {
                var (a, b, f) = (m[1].isEmpty ? m[4] : m[1], m[2].isEmpty ? m[5] : m[2], m[3])
                if a.isEmpty, let i = Calcul.gaseste(#"\s*(?:pe|,)?\s*(?:intervalul )?\[ ?([^,;\]]+)[,;]([^\]]+)\]"#, f) ?? g(#"\s*(?:pe|,)?\s*(?:intervalul )?\[ ?([^,;\]]+)[,;]([^\]]+)\]"#) { a = i[1]; b = i[2]; f = f.replacingOccurrences(of: i[0], with: "") }
                f = f.replacingOccurrences(of: #"\s*d[xt]$|^(?:din|lui|functiei) |\s+pe$"#, with: "", options: .regularExpression)
                guard let p = punct(a), let q = punct(b), p.isFinite, q.isFinite, let (e, v) = citeste(f) else { return nil }
                guard let r = integrala(e.val, p, q) else { return nil }
                var pasi = ["∫ de la \(Self.valoareScurta(p)) la \(Self.valoareScurta(q)) din \(scrie(e, String(v ?? "x"))) d\(v ?? "x")"]
                if let F = primitiva(e).map({ simplu(simplu($0)) }), verifica(F, e, p, q) { pasi.append("O primitivă este \(scrie(F, String(v ?? "x"))).") }
                return RezultatCalcul(rezultat: valoare(r), pasi: pasi)
            }
            if let m = g(#"(?:integrala(?: nedefinita)?|∫|primitivele|primitiva)\s*(?:din|lui|a|ale|functiei|pentru)?\s*(?:functiei\s*)?(?:f\([a-z]\) ?= ?)?(.+?)(?:\s*d[xt])?$"#), let (e, v) = citeste(m[1]), e.areX, let F = (primitiva(e) ?? Liceu.substitutie(e)).map({ simplu(simplu($0)) }), verifica(F, e, 0.7, 1.9) {
                return RezultatCalcul(rezultat: scrie(F, String(v ?? "x")) + " + C", pasi: ["Verificare: derivata rezultatului este \(scrie(e, String(v ?? "x")))."])
            }
            return nil
        }
        // limite
        if let m = g(#"(?:^|\b)(?:limita|lim)\s*(?:de|din|lui|functiei)?\s*(?:cand )?(?:([a-z]) ?(?:→|->|tinde (?:la|spre|catre)) ?([^ ]+(?: infinit)?) (?:din |de )?)?(.+?)(?:,? (?:cand |pentru )?([a-z]) ?(?:→|->|tinde (?:la|spre|catre)) ?(.+?))?$"#), !(m[1].isEmpty && m[4].isEmpty) {
            guard let x0 = punct(m[1].isEmpty ? m[5] : m[2]), let (e, v) = citeste(m[3], (m[1] + m[4]).first), let l = limita(e.val, x0) else { return nil }
            let r = switch l { case .finita(let d): valoare(d); case .plus: "+∞"; case .minus: "−∞"; case .nuExista: "Limita nu există" }
            var pasi = ["lim din \(scrie(e, String(v ?? "x"))), când \(v ?? "x") → \(x0.isInfinite ? (x0 > 0 ? "∞" : "−∞") : valoareScurta(x0))"]
            if l == .nuExista { pasi.append("Limitele laterale sunt diferite.") } else if x0.isFinite, !e.val(x0).isFinite { pasi.append("Prin înlocuire directă iese un caz de nedeterminare, deci am urmărit valorile tot mai aproape de punct.") }
            return RezultatCalcul(rezultat: r, pasi: pasi)
        }
        // derivate
        if let m = g(#"(?:derivata|derivati|deriveaza)(?: (?:a )?doua)?(?: a)?\s*(?:lui|functiei|de|din|a|pentru|functia)?\s*(?:f\([a-z]\) ?= ?)?(.+?)(?: (?:in|pentru|in punctul)(?: punctul)? (?:x(?:0)? ?= ?)?([^ ]+))?$"#), let (e, v) = citeste(m[1]), e.areX {
            let n = String(v ?? "x"), d1 = simplu(simplu(deriv(e))), doua = t.contains(" doua"), d = doua ? simplu(simplu(deriv(d1))) : d1
            let semn = doua ? "f″(\(n))" : "f′(\(n))"
            if m[2].isEmpty { return RezultatCalcul(rezultat: scrie(d, n), pasi: ["f(\(n)) = \(scrie(e, n))"] + (doua ? ["f′(\(n)) = \(scrie(d1, n))"] : [])) }
            guard let p = punct(m[2]), p.isFinite else { return nil }; let y = d.val(p); guard y.isFinite else { return nil }
            return RezultatCalcul(rezultat: valoare(y), pasi: ["\(semn) = \(scrie(d, n))", "\(semn.replacingOccurrences(of: "(\(n))", with: "(\(valoareScurta(p)))")) = \(valoare(y))"])
        }
        return arie(t) ?? determinant(t) ?? modular(t) ?? viete(t) ?? geometrie(t) ?? sistem(t)
    }
    static func valoareScurta(_ d: Double) -> String { exact(d) ?? Calcul.scrie(d) }
    private static func verifica(_ F: E, _ f: E, _ a: Double, _ b: Double) -> Bool {
        let d = deriv(F); var n = 0
        for k in 1...7 { let x = a + (b - a) * Double(k) / 8.3, p = d.val(x), q = f.val(x); if p.isFinite, q.isFinite { n += 1; if abs(p - q) > 1e-6 * max(1, abs(q)) { return false } } }
        return n > 2
    }

    /// Aria dintre două grafice sau dintre grafic și axa Ox.
    static func arie(_ t: String) -> RezultatCalcul? {
        guard t.contains("arie") || t.contains("aria"), t.contains("=") || t.contains("grafic") else { return nil }
        let f = t.replacingOccurrences(of: #"\by ?= ?"#, with: "§", options: .regularExpression).split(separator: "§").dropFirst().map { String($0).replacingOccurrences(of: #"\s*(?:,|\bsi (?:axa|ox|dreptele)|\bsi\s*$|\bpe\b|\bintre\b|\bde la\b|\bpentru\b).*$"#, with: "", options: .regularExpression) }
        guard (1...2).contains(f.count), let (a, _) = citeste(f[0], "x") else { return nil }
        var b = E.n(0); if f.count == 2 { guard let (k, _) = citeste(f[1], "x") else { return nil }; b = k } else if !t.contains("ox") { return nil }
        let h = { (x: Double) in a.val(x) - b.val(x) }
        var rad = radacini(h)
        if let i = Calcul.gaseste(#"(?:\[|intre |de la )\s*(?:x ?= ?)?([^ ,;\[\]]+) ?(?:,|;|la|si) ?(?:x ?= ?)?([^ ,;\[\]]+)\]?$"#, t), let p = punct(i[1]), let q = punct(i[2]), p < q { rad = [p] + rad.filter { $0 > p && $0 < q } + [q] }
        guard rad.count >= 2, rad.count < 8 else { return nil }
        var s = 0.0; for (p, q) in zip(rad, rad.dropFirst()) { guard let v = integrala(h, p, q) else { return nil }; s += abs(v) }
        return RezultatCalcul(rezultat: valoare(s), pasi: ["Limitele: x = " + rad.map(valoareScurta).joined(separator: ", x = "), "Aria = ∫ |\(scrie(a)) − (\(scrie(b)))| dx = \(valoare(s))"])
    }

    // MARK: Matrice și sisteme

    static func det(_ m: [[Calcul.Nr]]) -> Calcul.Nr {
        var a = m, r = Calcul.Nr(1); let n = a.count
        for k in 0..<n {
            guard let p = (k..<n).first(where: { !a[$0][k].zero }) else { return Calcul.Nr(0) }
            if p != k { a.swapAt(p, k); r = Calcul.Nr(-1) * r }
            r = r * a[k][k]
            for i in (k + 1)..<max(n, k + 1) { let f = a[i][k] / a[k][k]; for j in k..<n { a[i][j] = a[i][j] - f * a[k][j] } }
        }
        return r
    }
    static func determinant(_ t: String) -> RezultatCalcul? {
        guard t.contains("determinant") || t.hasPrefix("det") else { return nil }
        var linii: [[Calcul.Nr]] = []
        let reg = try! NSRegularExpression(pattern: #"[(\[]([^()\[\]]+)[)\]]"#), z = NSRange(t.startIndex..., in: t)
        var bucati = reg.matches(in: t, range: z).map { String(t[Range($0.range(at: 1), in: t)!]) }
        if bucati.count == 1 { bucati = bucati[0].split(whereSeparator: { $0 == ";" || $0 == "|" }).map(String.init) }
        for b in bucati { let n = b.split(whereSeparator: { ", ;".contains($0) }).map { Calcul.numar(String($0)) }; guard !n.contains(where: { $0 == nil }) else { return nil }; linii.append(n.map { $0! }) }
        let n = linii.count; guard (2...6).contains(n), linii.allSatisfy({ $0.count == n }) else { return nil }
        let d = det(linii), w = { (x: Calcul.Nr) in Calcul.scrie(x) }
        var pasi: [String] = []
        if n == 2 { pasi = ["\(w(linii[0][0]))·\(w(linii[1][1])) − \(w(linii[0][1]))·\(w(linii[1][0])) = \(w(d))"] }
        if n == 3 { let l = linii; pasi = ["Dezvoltare după prima linie:"] + (0..<3).map { j in let c = (0..<3).filter { $0 != j }, m = l[1][c[0]] * l[2][c[1]] - l[1][c[1]] * l[2][c[0]]; return "\(j == 1 ? "−" : "+") \(w(l[0][j]))·(\(w(m)))" } }
        return RezultatCalcul(rezultat: Calcul.scrieCuFractie(d), pasi: pasi)
    }
    /// Sistem liniar cu 2 sau 3 necunoscute: „x + y = 10, x − y = 2”.
    static func sistem(_ t: String) -> RezultatCalcul? {
        guard t.filter({ $0 == "=" }).count >= 2 else { return nil }
        let e = t.replacingOccurrences(of: #"^.*?(?:sistemul|rezolva)\W*"#, with: "", options: .regularExpression).replacingOccurrences(of: " si ", with: ",").split(whereSeparator: { ",;{}\n".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard (2...3).contains(e.count), e.allSatisfy({ $0.contains("=") }) else { return nil }
        let nec = Array(Set(e.joined().filter(\.isLetter))).sorted(); guard nec.count == e.count else { return nil }
        var a: [[Calcul.Nr]] = [], b: [Calcul.Nr] = []
        for l in e {
            var rand = [Calcul.Nr](repeating: Calcul.Nr(0), count: nec.count), lib = Calcul.Nr(0)
            let p = l.split(separator: "=", omittingEmptySubsequences: false); guard p.count == 2 else { return nil }
            for (k, parte) in p.enumerated() {
                let s = parte.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "-", with: "+-").split(separator: "+")
                for x in s {
                    var y = String(x), u: Int?; if let c = y.last, let i = nec.firstIndex(of: c) { u = i; y.removeLast(); if y.isEmpty { y = "1" } else if y == "-" { y = "-1" } }
                    guard let v = Calcul.numar(y) else { return nil }; let w = k == 0 ? v : Calcul.Nr(-1) * v
                    if let u { rand[u] = rand[u] + w } else { lib = lib - w }
                }
            }
            a.append(rand); b.append(lib)
        }
        let d = det(a); if d.zero { return RezultatCalcul(rezultat: "Nu are soluție unică", pasi: ["Determinantul sistemului este 0."]) }
        let r = nec.indices.map { j in var m = a; for i in m.indices { m[i][j] = b[i] }; return "\(nec[j]) = \(Calcul.scrieCuFractie(det(m) / d))" }
        return RezultatCalcul(rezultat: r.joined(separator: ", "), pasi: ["Regula lui Cramer: Δ = \(Calcul.scrie(d))"])
    }

    // MARK: Aritmetică și geometrie

    static func putMod(_ a: Int, _ e: Int, _ m: Int) -> Int {
        var r = 1 % m, b = ((a % m) + m) % m, e = e; func inm(_ x: Int, _ y: Int) -> Int { let p = x.multipliedFullWidth(by: y); return m.dividingFullWidth(p).remainder }
        while e > 0 { if e & 1 == 1 { r = inm(r, b) }; b = inm(b, b); e >>= 1 }; return r
    }
    static func modular(_ t: String) -> RezultatCalcul? {
        if let g = Calcul.gaseste(#"restul (?:impartirii )?(?:lui |numarului )?(\d+) ?\^ ?(\d+) (?:la|impartit la|prin) (\d+)|(\d+) ?\^ ?(\d+) mod(?:ulo)? (\d+)"#, t), let a = Int(g[1] + g[4]), let e = Int(g[2] + g[5]), let m = Int(g[3] + g[6]), m > 0 {
            let r = putMod(a, e, m); var pasi = ["\(a)\(Calcul.sus(e)) = q·\(m) + \(r)"]
            if m > 1, let p = (1...60).first(where: { putMod(a, $0, m) == 1 }) { pasi.insert("\(a)\(Calcul.sus(p)) dă restul 1 la \(m), deci resturile se repetă din \(p) în \(p); \(e) = \(p)·\(e / p) + \(e % p).", at: 0) }
            return RezultatCalcul(rezultat: "\(r)", pasi: pasi)
        }
        if let g = Calcul.gaseste(#"ultim(?:a|ele) (?:(doua|trei) )?cifr[ae] (?:a |ale )?(?:lui |numarului )?(\d+) ?\^ ?(\d+)"#, t), let a = Int(g[2]), let e = Int(g[3]) {
            let k = g[1] == "doua" ? 100 : g[1] == "trei" ? 1000 : 10, r = String(putMod(a, e, k)); let l = String(k).count - 1
            return RezultatCalcul(rezultat: String(repeating: "0", count: max(0, l - r.count)) + r, pasi: ["Este restul împărțirii lui \(a)\(Calcul.sus(e)) la \(k)."])
        }
        return nil
    }
    /// Suma, produsul, suma pătratelor sau a cuburilor rădăcinilor, fără a le calcula.
    static func viete(_ t: String) -> RezultatCalcul? {
        guard let g = Calcul.gaseste(#"(suma|produsul)(?: (patratelor|cuburilor|inverselor))? (?:radacinilor|solutiilor)(?: ecuatiei| polinomului)?\s*:?\s*(.+)$"#, t) else { return nil }
        let p = g[3].split(separator: "=", omittingEmptySubsequences: false); var s = Calcul.Cititor(String(p[0])); guard let f = try? s.suma(), p.count <= 2 else { return nil }; s.sari(); guard s.c == nil else { return nil }
        var h = f; if p.count == 2 { var d = Calcul.Cititor(String(p[1])); guard let q = try? d.suma() else { return nil }; h = f + Calcul.Poli([Calcul.Nr(-1)]) * q }
        let n = h.c.count - 1; guard n >= 2 else { return nil }
        let a = h.c[n], S = Calcul.Nr(-1) * h.c[n - 1] / a, P = (n % 2 == 0 ? Calcul.Nr(1) : Calcul.Nr(-1)) * h.c[0] / a, S2 = h.c[n - 2] / a, w = Calcul.scrieCuFractie
        if g[1] == "produsul" { return g[2].isEmpty ? RezultatCalcul(rezultat: w(P), pasi: ["Relațiile lui Viète: P = \(w(P))"]) : nil }
        let patrate = S * S - Calcul.Nr(2) * S2
        switch g[2] {
        case "": return RezultatCalcul(rezultat: w(S), pasi: ["Relațiile lui Viète: S = −b/a = \(w(S))"])
        case "patratelor": return RezultatCalcul(rezultat: w(patrate), pasi: ["S = \(w(S)), suma produselor câte două = \(w(S2))", "S² − 2·\(w(S2)) = \(w(patrate))"])
        case "cuburilor": guard n <= 3 else { return nil }; let r = n == 2 ? S * S * S - Calcul.Nr(3) * S * P : S * S * S - Calcul.Nr(3) * S * S2 + Calcul.Nr(3) * P; return RezultatCalcul(rezultat: w(r), pasi: ["S = \(w(S)), P = \(w(P))", n == 2 ? "S³ − 3SP = \(w(r))" : "S³ − 3S·S₂ + 3P = \(w(r))"])
        default: guard n == 2, !P.zero else { return nil }; return RezultatCalcul(rezultat: w(S / P), pasi: ["1/x₁ + 1/x₂ = S/P = \(w(S / P))"])
        }
    }
    static func geometrie(_ t: String) -> RezultatCalcul? {
        let P = #"\(? ?(\#(N)) ?[,;] ?(\#(N)) ?\)"#; func n(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "−", with: "-")) ?? .nan }
        if t.contains("distant"), let g = Calcul.gaseste("(?:la|si)\\D*\\(?\(P)", t) ?? Calcul.gaseste(P, t) {
            if let d = Calcul.gaseste(#"dreapta\s*(?:de ecuatie\s*)?(?:d ?: ?|d ?/ ?)?([^=]+)=\s*([^?]+)$"#, t), let pct = Calcul.gaseste(P, t) {
                func c(_ s: String) -> (Double, Double, Double)? {
                    var r = (0.0, 0.0, 0.0); for x in s.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "-", with: "+-").split(separator: "+") { var y = String(x), v: Character?; if let l = y.last, l == "x" || l == "y" { v = l; y.removeLast(); if y.isEmpty || y == "-" { y += "1" } }; let k = n(y); guard k.isFinite else { return nil }; if v == "x" { r.0 += k } else if v == "y" { r.1 += k } else { r.2 += k } }; return r }
                guard let s = c(d[1]), let q = c(d[2]) else { return nil }; let (A, B, C) = (s.0 - q.0, s.1 - q.1, s.2 - q.2), x = n(pct[1]), y = n(pct[2]), sus = abs(A * x + B * y + C), jos = (A * A + B * B).squareRoot(); guard jos > 0 else { return nil }
                return RezultatCalcul(rezultat: valoare(sus / jos), pasi: ["d = |a·x₀ + b·y₀ + c| / √(a² + b²)", "d = \(Calcul.scrie(sus)) / \(valoareScurta(jos)) = \(valoare(sus / jos))"])
            }
            if let g2 = Calcul.gaseste("\(P)\\D*?\(P)", t) { let a = n(g2[3]) - n(g2[1]), b = n(g2[4]) - n(g2[2]), d = (a * a + b * b).squareRoot(); return RezultatCalcul(rezultat: valoare(d), pasi: ["√((\(Calcul.scrie(a)))² + (\(Calcul.scrie(b)))²) = \(valoare(d))"]) }
            _ = g
        }
        return nil
    }

    // MARK: Ecuații oarecare și inecuații

    static func ecuatie(_ e: String) -> RezultatCalcul? {
        let p = e.split(separator: "=", omittingEmptySubsequences: false); guard p.count == 2, let (a, v) = citeste(String(p[0])), let (b, w) = citeste(String(p[1]), v), a.areX || b.areX else { return nil }
        let n = String(w ?? v ?? "x"), r = radacini { a.val($0) - b.val($0) }
        guard r.count <= 6 else { return nil }   // sin x = 0 are o infinitate de soluții; acolo ajută lecția
        let baza = "Căutate numeric între −1000 și 1000, doar unde expresiile sunt definite."
        if r.isEmpty { return RezultatCalcul(rezultat: "Nu am găsit soluții reale", pasi: [baza]) }
        let i = ["₁", "₂", "₃", "₄", "₅", "₆"]
        return RezultatCalcul(rezultat: r.enumerated().map { "\(n)\(r.count > 1 ? i[$0.offset] : "") = \(valoare($0.element))".replacingOccurrences(of: "= ≈", with: "≈") }.joined(separator: ", "), pasi: ["\(scrie(a, n)) = \(scrie(b, n))", baza])
    }
    static func inecuatie(_ s: String) -> RezultatCalcul? {
        guard let g = Calcul.gaseste(#"^([^<>≤≥=]+)(<=|>=|<|>|≤|≥)([^<>≤≥=]+)$"#, s), let (a, v) = citeste(g[1]), let (b, w) = citeste(g[3], v), a.areX || b.areX else { return nil }
        let f = { (x: Double) in a.val(x) - b.val(x) }, mare = g[2].hasPrefix(">") || g[2] == "≥", egal = g[2].hasSuffix("=") || "≤≥".contains(g[2]), n = String(w ?? v ?? "x")
        // punctele unde se poate schimba semnul: rădăcini și locuri unde expresia nu e definită
        var rupturi: [Double] = []; func nod(_ e: E) { switch e { case .n, .x: break; case .imp(let p, let q): nod(p); nod(q); if q.areX { rupturi += radacini(q.val) }; case .ad(let p, let q), .inm(let p, let q), .put(let p, let q): nod(p); nod(q); case .f(let k, let p): nod(p); if k == "ln" || k == "sqrt" { rupturi += radacini(p.val) } } }
        nod(a); nod(b); let r = radacini(f); guard r.count <= 6, rupturi.count <= 6 else { return nil }
        let c = Array(Set((r + rupturi).map { ($0 * 1e9).rounded() / 1e9 })).sorted(); func bun(_ x: Double) -> Bool { let y = f(x); return y.isFinite && (mare ? y > 0 : y < 0) }
        func inchis(_ x: Double) -> Bool { egal && abs(f(x)) < 1e-6 }
        if c.isEmpty { return RezultatCalcul(rezultat: bun(0.3) ? "Orice \(n) real" : "Nicio soluție reală", pasi: ["Expresia nu își schimbă semnul."]) }
        var u: [String] = [], st: (Double, Bool)?; let l = [-Double.infinity] + c + [Double.infinity]
        func scr(_ x: Double) -> String { x.isInfinite ? (x > 0 ? "∞" : "−∞") : valoareScurta(x) }
        func inchide(_ x: Double, _ k: Bool) { if let s = st { u.append("\(s.1 ? "[" : "(")\(scr(s.0)); \(scr(x))\(k ? "]" : ")")") }; st = nil }
        for i in 0..<(l.count - 1) {
            let m = l[i].isInfinite ? l[i + 1] - 1 : l[i + 1].isInfinite ? l[i] + 1 : (l[i] + l[i + 1]) / 2
            if bun(m) { if st == nil { st = (l[i], l[i].isFinite && inchis(l[i])) }; if l[i + 1].isInfinite || !(egal && inchis(l[i + 1]) && i + 2 < l.count && bun(l[i + 2].isInfinite ? l[i + 1] + 1 : (l[i + 1] + l[i + 2]) / 2)) { inchide(l[i + 1], l[i + 1].isFinite && inchis(l[i + 1])) } }
            else if l[i].isFinite, inchis(l[i]), !(u.last?.hasSuffix("\(scr(l[i]))]") ?? false) { u.append("{\(scr(l[i]))}") }
        }
        return RezultatCalcul(rezultat: u.isEmpty ? "Nicio soluție reală" : "\(n) ∈ " + u.joined(separator: " ∪ "), pasi: ["Semnul se poate schimba la \(n) = " + c.map(valoareScurta).joined(separator: ", ") + "."])
    }

    // MARK: Numere complexe

    /// „(1+i)^10”, „(2+3i)(1−i)”. Doar când „i” e singura literă.
    static func complex(_ s: String) -> RezultatCalcul? {
        guard s.contains("i"), s.filter(\.isLetter).allSatisfy({ $0 == "i" }) else { return nil }
        typealias C = (r: Double, i: Double); let z = Array(s.filter { $0 != " " }); var k = 0
        func m(_ a: C, _ b: C) -> C { (a.r * b.r - a.i * b.i, a.r * b.i + a.i * b.r) }
        func ia(_ x: Character) -> Bool { if k < z.count, z[k] == x { k += 1; return true }; return false }
        func suma() -> C? { guard var r = produs() else { return nil }; while true { if ia("+") { guard let b = produs() else { return nil }; r = (r.r + b.r, r.i + b.i) } else if ia("-") { guard let b = produs() else { return nil }; r = (r.r - b.r, r.i - b.i) } else { return r } } }
        func produs() -> C? {
            guard var r = put() else { return nil }
            while k < z.count { if ia("*") || z[k] == "(" || z[k] == "i" { guard let b = put() else { return nil }; r = m(r, b) } else if ia("/") { guard let b = put() else { return nil }; let d = b.r * b.r + b.i * b.i; guard d > 0 else { return nil }; let q = m(r, (b.r, -b.i)); r = (q.r / d, q.i / d) } else { break } }
            return r }
        func put() -> C? { if ia("-") { return put().map { (-$0.r, -$0.i) } }; guard let b = atom() else { return nil }; guard ia("^") else { return b }; var n = ""; while k < z.count, z[k].isNumber { n.append(z[k]); k += 1 }; guard let e = Int(n), e <= 1000 else { return nil }; return (0..<e).reduce((1, 0)) { x, _ in m(x, b) } }
        func atom() -> C? { if ia("(") { let r = suma(); return ia(")") ? r : nil }; if ia("i") { return (0, 1) }; var n = ""; while k < z.count, z[k].isNumber || z[k] == "." || z[k] == "," { n.append(z[k] == "," ? "." : z[k]); k += 1 }; return Double(n).map { ($0, 0) } }
        guard let r = suma(), k == z.count, r.r.isFinite, r.i.isFinite else { return nil }
        let a = valoareScurta(r.r), b = valoareScurta(abs(r.i)), im = b == "1" ? "i" : b + "i"
        let t = abs(r.i) < 1e-12 ? a : abs(r.r) < 1e-12 ? (r.i < 0 ? "−" : "") + im : "\(a) \(r.i < 0 ? "−" : "+") \(im)"
        return RezultatCalcul(rezultat: t, pasi: ["\(Calcul.frumos(s)) = \(t)", "i² = −1"])
    }
}
