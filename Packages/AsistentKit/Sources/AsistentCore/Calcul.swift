import Foundation

public struct RezultatCalcul: Equatable, Sendable {
    public var rezultat: String      // rândul mare
    public var pasi: [String]        // cum s-a ajuns acolo
}

/// Motorul de calcul: aritmetică exactă, procente, ecuații, unități, baze de numerație. Fără model.
public enum Calcul {
    // MARK: Numere: fracții exacte cât se poate, altfel zecimale

    struct Nr {
        var a: Int, b: Int, d: Double
        var exact: Bool
        init(_ a: Int, _ b: Int = 1) {
            let g = Calcul.cmmdc(a, b), s = b < 0 ? -1 : 1
            self.a = s * a / max(g, 1); self.b = s * b / max(g, 1); d = Double(a) / Double(b); exact = true
        }
        init(d: Double) {
            let intreg = d == d.rounded() && abs(d) < 9e15
            a = intreg ? Int(d) : 0; b = 1; self.d = d; exact = intreg
        }
        static func op(_ x: Nr, _ y: Nr, _ e: (Nr, Nr) -> (Int, Int)?, _ z: (Double, Double) -> Double) -> Nr {
            if x.exact, y.exact, let (p, q) = e(x, y), q != 0, p != .min, q != .min { return Nr(p, q) }
            return Nr(d: z(x.d, y.d))
        }
        private static func inm(_ x: Int, _ y: Int) -> Int? { let r = x.multipliedReportingOverflow(by: y); return r.overflow ? nil : r.partialValue }
        private static func adn(_ x: Int, _ y: Int) -> Int? { let r = x.addingReportingOverflow(y); return r.overflow ? nil : r.partialValue }
        static func + (x: Nr, y: Nr) -> Nr { op(x, y, { guard let p = inm($0.a, $1.b), let q = inm($1.a, $0.b), let s = adn(p, q), let n = inm($0.b, $1.b) else { return nil }; return (s, n) }, +) }
        static func - (x: Nr, y: Nr) -> Nr { x + Nr(-1) * y }
        static func * (x: Nr, y: Nr) -> Nr { op(x, y, { guard let p = inm($0.a, $1.a), let q = inm($0.b, $1.b) else { return nil }; return (p, q) }, *) }
        static func / (x: Nr, y: Nr) -> Nr { op(x, y, { guard let p = inm($0.a, $1.b), let q = inm($0.b, $1.a) else { return nil }; return (p, q) }, /) }
        var zero: Bool { exact ? a == 0 : d == 0 }
    }

    enum Eroare: Error { case sintaxa, impartireLaZero, domeniu(String) }

    public static func cmmdc(_ a: Int, _ b: Int) -> Int { var (x, y) = (a.magnitude, b.magnitude); while y != 0 { (x, y) = (y, x % y) }; return Int(clamping: x) }

    /// Număr scris românește: virgulă la zecimale, spațiu la mii.
    static func scrie(_ d: Double, zecimale: Int = 6) -> String {
        if d.isNaN || d.isInfinite { return "nedefinit" }
        if d != 0, abs(d) >= 1e15 || abs(d) < 1e-6 {
            var e = Int(floor(log10(abs(d)))); var m = d / pow(10, Double(e))
            if abs(m) >= 9.99995 { m /= 10; e += 1 }
            return scrie(m, zecimale: 4) + " · 10" + sus(e)
        }
        var s = String(format: "%.\(zecimale)f", d)
        if s.contains(".") { while s.hasSuffix("0") { s.removeLast() }; if s.hasSuffix(".") { s.removeLast() } }
        if s == "-0" { s = "0" }
        let p = s.split(separator: ".")
        var intreg = String(p[0]); let minus = intreg.hasPrefix("-"); if minus { intreg.removeFirst() }
        if intreg.count > 4 {
            var g = "", k = 0
            for c in intreg.reversed() { if k > 0, k % 3 == 0 { g.append("\u{202F}") }; g.append(c); k += 1 }
            intreg = String(g.reversed())
        }
        return (minus ? "−" : "") + intreg + (p.count > 1 ? "," + p[1] : "")
    }
    static func scrie(_ n: Nr) -> String {
        guard n.exact else { return scrie(n.d) }
        if n.b == 1 { return scrie(Double(n.a), zecimale: 0) }
        return scrie(n.d)
    }
    /// „0,333333 (1/3)” când fracția spune mai mult decât zecimalele
    static func scrieCuFractie(_ n: Nr) -> String {
        guard n.exact, n.b != 1 else { return scrie(n) }
        var b = n.b; while b % 2 == 0 { b /= 2 }; while b % 5 == 0 { b /= 5 }
        let f = "\(n.a < 0 ? "−" : "")\(abs(n.a))/\(n.b)"
        return b == 1 ? scrie(n) : n.b < 10000 ? "\(f) ≈ \(scrie(n.d))" : "≈ " + scrie(n.d)
    }
    static func sus(_ n: Int) -> String { String(String(n).map { ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻"][$0] ?? $0 }) }

    // MARK: Expresii (polinoame în x, până la gradul 2 la ecuații)

    /// Un polinom: coeficienți de la termenul liber în sus. Constantele au un singur coeficient.
    struct Poli {
        var c: [Nr]
        init(_ c: [Nr]) { var c = c; while c.count > 1, c.last!.zero { c.removeLast() }; self.c = c }
        var constanta: Nr? { c.count == 1 ? c[0] : nil }
        static func + (x: Poli, y: Poli) -> Poli {
            var r: [Nr] = []
            for i in 0..<max(x.c.count, y.c.count) {
                let a: Nr = i < x.c.count ? x.c[i] : Nr(0), b: Nr = i < y.c.count ? y.c[i] : Nr(0)
                r.append(a + b)
            }
            return Poli(r)
        }
        static func * (x: Poli, y: Poli) -> Poli {
            var r = [Nr](repeating: Nr(0), count: x.c.count + y.c.count - 1)
            for (i, a) in x.c.enumerated() { for (j, b) in y.c.enumerated() { r[i + j] = r[i + j] + a * b } }
            return Poli(r)
        }
    }

    struct Cititor {
        let s: [Character]; var i = 0
        var necunoscuta: Character?
        init(_ t: String) { s = Array(t) }
        mutating func sari() { while i < s.count, s[i] == " " || s[i] == "\u{202F}" { i += 1 } }
        var c: Character? { i < s.count ? s[i] : nil }
        mutating func ia(_ x: Character) -> Bool { sari(); if c == x { i += 1; return true }; return false }

        mutating func suma() throws -> Poli {
            var r = try produs()
            while true { sari(); if ia("+") { r = r + (try produs()) } else if ia("-") { r = r + Poli([Nr(-1)]) * (try produs()) } else { return r } }
        }
        mutating func produs() throws -> Poli {
            var r = try semn()
            while true {
                sari()
                if ia("*") { r = r * (try semn()) }
                else if ia("/") {
                    guard let k = try semn().constanta else { throw Eroare.sintaxa }
                    if k.zero { throw Eroare.impartireLaZero }
                    r = r * Poli([Nr(1) / k])
                }
                else if let x = c, x == "(" || x.isLetter { r = r * (try putere()) }   // 2x, 3(x+1)
                else { return r }
            }
        }
        mutating func semn() throws -> Poli {
            if ia("-") { return Poli([Nr(-1)]) * (try semn()) }
            if ia("+") { return try semn() }
            return try putere()
        }
        mutating func putere() throws -> Poli {
            let b = try atom()
            guard ia("^") else { return b }
            guard let e = try semn().constanta else { throw Eroare.sintaxa }
            if e.exact, e.b == 1, abs(e.a) <= 400 {
                if let k = b.constanta {
                    if k.zero, e.a < 0 { throw Eroare.impartireLaZero }
                    if k.zero, e.a == 0 { throw Eroare.domeniu("0⁰ nu este definit.") }
                    var r = Nr(1); for _ in 0..<abs(e.a) { r = r * k }
                    if !r.exact { return Poli([Nr(d: pow(k.d, e.d))]) }
                    return Poli([e.a < 0 ? Nr(1) / r : r])
                }
                guard e.a >= 0, e.a <= 4 else { throw Eroare.sintaxa }
                var r = Poli([Nr(1)]); for _ in 0..<e.a { r = r * b }
                return r
            }
            guard let k = b.constanta else { throw Eroare.sintaxa }
            let v = pow(k.d, e.d)
            if v.isNaN { throw Eroare.domeniu("Puterea nu este definită în numere reale.") }
            return Poli([Nr(d: v)])
        }
        mutating func atom() throws -> Poli {
            sari()
            guard let x = c else { throw Eroare.sintaxa }
            var r: Poli
            if x == "(" { i += 1; r = try suma(); guard ia(")") else { throw Eroare.sintaxa } }
            else if x.isNumber { r = Poli([try numar()]) }
            else if x == "√" { i += 1; r = Poli([try Calcul.functie("sqrt", [try atom().constanta.unwrap()])]) }
            else if x == "π" { i += 1; r = Poli([Nr(d: .pi)]) }
            else if x.isLetter {
                var n = ""; let st = i
                while let y = c, y.isLetter { n.append(y); i += 1 }
                if n == "pi" { r = Poli([Nr(d: .pi)]) }
                else if n == "e", c != "(" , necunoscuta != "e" { r = Poli([Nr(d: M_E)]) }
                else if Calcul.functii.contains(n) {
                    var arg: [Nr] = []
                    if ia("(") {
                        repeat { arg.append(try suma().constanta.unwrap()) } while ia(";")
                        guard ia(")") else { throw Eroare.sintaxa }
                    } else { arg = [try putere().constanta.unwrap()] }
                    r = Poli([try Calcul.functie(n, arg)])
                }
                else if n.count == 1 {
                    guard necunoscuta == nil || necunoscuta == n.first else { throw Eroare.sintaxa }
                    necunoscuta = n.first; r = Poli([Nr(0), Nr(1)])
                }
                else { i = st; throw Eroare.sintaxa }
            }
            else { throw Eroare.sintaxa }
            while let y = c, y == "!" || y == "%" || y == "°" {
                i += 1
                guard let k = r.constanta else { throw Eroare.sintaxa }
                if y == "!" { r = Poli([try Calcul.functie("fact", [k])]) } else if y == "%" { r = Poli([k / Nr(100)]) } else { r = Poli([Nr(d: k.d * .pi / 180)]) }
            }
            return r
        }
        mutating func numar() throws -> Nr {
            var t = "", virgula = false, dupa = 0
            while let y = c {
                if y.isASCII, y.isNumber { t.append(y); if virgula { dupa += 1 } }
                else if y == "." || y == ",", !virgula, i + 1 < s.count, s[i + 1].isNumber { virgula = true }
                else { break }
                i += 1
            }
            if dupa <= 9, let n = Int(t) { var p = 1; for _ in 0..<dupa { p *= 10 }; return Nr(n, p) }
            guard let d = Double(t) else { throw Eroare.sintaxa }
            return Nr(d: d / pow(10, Double(dupa)))
        }
    }

    static let functii: Set<String> = ["sqrt", "cbrt", "sin", "cos", "tg", "tan", "ctg", "ln", "lg", "log", "abs", "fact", "cmmdc", "cmmmc", "comb", "aranj", "mod"]

    static func functie(_ n: String, _ a: [Nr]) throws -> Nr {
        guard let x = a.first else { throw Eroare.sintaxa }
        func intregi() throws -> [Int] { try a.map { guard $0.exact, $0.b == 1 else { throw Eroare.domeniu("Funcția cere numere întregi.") }; return $0.a } }
        func curat(_ d: Double) -> Nr { abs(d - d.rounded()) < 1e-12 ? Nr(d: d.rounded()) : abs(d * 2 - (d * 2).rounded()) < 1e-12 ? Nr(Int((d * 2).rounded()), 2) : Nr(d: d) }
        switch n {
        case "sqrt":
            guard x.d >= 0 else { throw Eroare.domeniu("Radicalul de ordin 2 dintr-un număr negativ nu există în ℝ.") }
            if x.exact, let p = radical(x.a), let q = radical(x.b) { return Nr(p, q) }
            return Nr(d: x.d.squareRoot())
        case "cbrt": return curat(Foundation.cbrt(x.d))
        case "sin": return curat(sin(x.d))
        case "cos": return curat(cos(x.d))
        case "tg", "tan": guard abs(cos(x.d)) > 1e-12 else { throw Eroare.domeniu("Tangenta nu este definită aici.") }; return curat(Foundation.tan(x.d))
        case "ctg": guard abs(sin(x.d)) > 1e-12 else { throw Eroare.domeniu("Cotangenta nu este definită aici.") }; return curat(cos(x.d) / sin(x.d))
        case "ln", "lg", "log":
            guard x.d > 0 else { throw Eroare.domeniu("Logaritmul există doar pentru numere pozitive.") }
            if n == "ln" { return curat(Foundation.log(x.d)) }
            if a.count == 2 { return curat(Foundation.log(a[1].d) / Foundation.log(x.d)) }   // log(bază; număr)
            return curat(log10(x.d))
        case "abs": return x.d < 0 ? Nr(-1) * x : x
        case "fact":
            guard x.exact, x.b == 1, x.a >= 0, x.a <= 170 else { throw Eroare.domeniu("Factorialul cere un număr natural până la 170.") }
            var r = Nr(1); if x.a > 1 { for k in 2...x.a { r = r * Nr(k) } }; return r
        case "cmmdc": return Nr(try intregi().reduce(0, cmmdc))
        case "cmmmc":
            return Nr(try intregi().reduce(1) { p, y in
                guard y != 0 else { return 0 }
                let r = (p / max(1, cmmdc(p, y))).multipliedReportingOverflow(by: abs(y)); guard !r.overflow else { throw Eroare.domeniu("Număr prea mare.") }; return r.partialValue })
        case "comb", "aranj":
            let v = try intregi(); guard v.count == 2, v[0] >= v[1], v[1] >= 0, v[0] <= 170 else { throw Eroare.domeniu("Trebuie n ≥ k ≥ 0.") }
            var r = Nr(1); for k in 0..<v[1] { r = r * Nr(v[0] - k); if n == "comb" { r = r / Nr(k + 1) } }; return r
        case "mod": let v = try intregi(); guard v.count == 2, v[1] != 0 else { throw Eroare.impartireLaZero }; let r = v[0] % v[1]; return Nr(r < 0 ? r + abs(v[1]) : r)
        default: throw Eroare.sintaxa
        }
    }
    static func radical(_ n: Int) -> Int? { guard n >= 0 else { return nil }; let r = Int(Double(n).squareRoot().rounded()); return r * r == n ? r : nil }

    // MARK: Unități

    struct Unitate { let fel: String, simbol: String, factor: Double, plus: Double }
    static let unitati: [String: Unitate] = {
        var r: [String: Unitate] = [:]
        func u(_ fel: String, _ simbol: String, _ f: Double, _ nume: String, plus: Double = 0) { for n in nume.split(separator: ",") { r[String(n)] = Unitate(fel: fel, simbol: simbol, factor: f, plus: plus) } }
        u("lungime", "km", 1000, "km,kilometri,kilometru"); u("lungime", "hm", 100, "hm,hectometri,hectometru"); u("lungime", "dam", 10, "dam,decametri,decametru"); u("lungime", "m", 1, "m,metri,metru")
        u("lungime", "dm", 0.1, "dm,decimetri,decimetru"); u("lungime", "cm", 0.01, "cm,centimetri,centimetru"); u("lungime", "mm", 0.001, "mm,milimetri,milimetru"); u("lungime", "µm", 1e-6, "um,µm,micrometri,micrometru,microni"); u("lungime", "nm", 1e-9, "nm,nanometri,nanometru")
        u("lungime", "mile", 1609.344, "mile,mila,mi"); u("lungime", "inch", 0.0254, "inch,inci,inchi,toli,tol"); u("lungime", "ft", 0.3048, "ft,picioare,picior"); u("lungime", "yd", 0.9144, "yd,yarzi,yard"); u("lungime", "ani-lumină", 9.4607304725808e15, "ani lumina,an lumina,ani-lumina,an-lumina"); u("lungime", "UA", 1.495978707e11, "ua,unitati astronomice")
        u("masă", "t", 1000, "t,tone,tona"); u("masă", "q", 100, "q,chintale,chintal"); u("masă", "kg", 1, "kg,kilograme,kilogram,kile"); u("masă", "g", 0.001, "g,grame,gram"); u("masă", "mg", 1e-6, "mg,miligrame,miligram"); u("masă", "dag", 0.01, "dag,decagrame"); u("masă", "lb", 0.45359237, "lb,livre,livra,pounds"); u("masă", "oz", 0.028349523125, "oz,uncii,uncie")
        u("timp", "zile", 86400, "zile,zi"); u("timp", "h", 3600, "h,ore,ora"); u("timp", "min", 60, "min,minute,minut"); u("timp", "s", 1, "s,secunde,secunda,sec"); u("timp", "ms", 0.001, "ms,milisecunde,milisecunda"); u("timp", "săptămâni", 604800, "saptamani,saptamana")
        u("arie", "km²", 1e6, "km2,km^2,kilometri patrati"); u("arie", "ha", 1e4, "ha,hectare,hectar"); u("arie", "ari", 100, "ari,ar"); u("arie", "m²", 1, "m2,m^2,metri patrati,mp"); u("arie", "dm²", 0.01, "dm2,dm^2,decimetri patrati"); u("arie", "cm²", 1e-4, "cm2,cm^2,centimetri patrati"); u("arie", "mm²", 1e-6, "mm2,mm^2,milimetri patrati")
        u("volum", "m³", 1000, "m3,m^3,metri cubi,mc"); u("volum", "l", 1, "l,litri,litru,dm3,dm^3,decimetri cubi"); u("volum", "hl", 100, "hl,hectolitri"); u("volum", "dl", 0.1, "dl,decilitri"); u("volum", "cl", 0.01, "cl,centilitri"); u("volum", "ml", 0.001, "ml,mililitri,mililitru,cm3,cm^3,centimetri cubi"); u("volum", "galoane", 3.785411784, "galoane,galon")
        u("viteză", "km/h", 1 / 3.6, "km/h,kmh,kilometri pe ora,km pe ora,km la ora,km pe h,kilometri la ora"); u("viteză", "m/s", 1, "m/s,metri pe secunda,m pe secunda,m pe s,metri la secunda"); u("viteză", "mph", 0.44704, "mph,mile pe ora"); u("viteză", "noduri", 0.514444444, "noduri,nod")
        u("temperatură", "°C", 1, "°c,c,celsius,grade celsius,grade c", plus: 273.15); u("temperatură", "K", 1, "k,kelvin,kelvini"); u("temperatură", "°F", 5 / 9, "°f,f,fahrenheit,grade fahrenheit,grade f", plus: 459.67 * 5 / 9)
        u("presiune", "Pa", 1, "pa,pascali,pascal"); u("presiune", "kPa", 1000, "kpa"); u("presiune", "bar", 1e5, "bar,bari"); u("presiune", "atm", 101325, "atm,atmosfere,atmosfera"); u("presiune", "mmHg", 133.322387415, "mmhg,torr")
        u("energie", "J", 1, "j,jouli,joule"); u("energie", "kJ", 1000, "kj,kilojouli"); u("energie", "MJ", 1e6, "mj"); u("energie", "cal", 4.184, "cal,calorii,calorie"); u("energie", "kcal", 4184, "kcal,kilocalorii"); u("energie", "kWh", 3.6e6, "kwh,kilowatt-ora,kilowatti-ora"); u("energie", "eV", 1.602176634e-19, "ev,electronvolti,electronvolt")
        u("putere", "W", 1, "w,wati,watt,watti"); u("putere", "kW", 1000, "kw,kilowati,kilowatti"); u("putere", "MW", 1e6, "mw"); u("putere", "CP", 735.49875, "cp,cai putere,cai-putere")
        u("date", "B", 1, "b,bytes,byte,octeti,octet"); u("date", "kB", 1e3, "kb"); u("date", "MB", 1e6, "mb"); u("date", "GB", 1e9, "gb"); u("date", "TB", 1e12, "tb"); u("date", "KiB", 1024, "kib"); u("date", "MiB", 1048576, "mib"); u("date", "GiB", 1073741824, "gib"); u("date", "biți", 0.125, "biti,bit,bits")
        u("unghi", "°", .pi / 180, "°,grade"); u("unghi", "rad", 1, "rad,radiani,radian")
        return r
    }()

    // MARK: Întrebarea în cuvinte

    /// Rezolvă întrebarea dacă e un calcul; altfel întoarce nil și urmează căutarea.
    public static func rezolva(_ q: String) -> RezultatCalcul? {
        let intrebare = Probleme.semneInCuvinte(q); if let r = Probleme.viataIntai(intrebare) { return r }
        if let r = Liceu.rezolva(intrebare) { return r }
        // „x⁴”, „10⁻³”: exponenții scriși sus
        if intrebare.range(of: "[⁰¹⁴-⁹⁻]", options: .regularExpression) != nil { var t = intrebare; for (i, c) in "⁰¹²³⁴⁵⁶⁷⁸⁹".enumerated() { t = t.replacingOccurrences(of: String(c), with: "^\(i)") }; t = t.replacingOccurrences(of: "⁻^", with: "^-").replacingOccurrences(of: #"(\^-?\d+)\^(\d)"#, with: "$1$2", options: .regularExpression); if !t.contains("⁻") { return rezolva(t) } }
        // „un covor rotund cu diametrul de 2 m”: cerc
        let plat = Text.faraDiacritice(intrebare).lowercased()
        if plat.contains("rotund") || plat.contains("circular"), plat.contains("ari") || plat.contains("suprafat"), !plat.contains("cerc"), let d = gaseste(#"(diametru\w*|raza) (?:de |este |e )?([\d.,]+ ?(?:cm|dm|mm|km|m)?)\b"#, plat) { return Probleme.rezolva("aria cercului cu \(d[1]) de \(d[2])") }
        var t = Text.faraDiacritice(intrebare.replacingOccurrences(of: "²", with: "^2").replacingOccurrences(of: "³", with: "^3")).trimmingCharacters(in: .whitespacesAndNewlines)
        for (a, b) in [("×", "*"), ("·", "*"), ("⋅", "*"), ("÷", "/"), (":", "/"), ("−", "-"), ("–", "-"), ("²", "^2"), ("³", "^3"), ("**", "^"), ("?", " "), ("\"", " "), ("„", " "), ("”", " ")] { t = t.replacingOccurrences(of: a, with: b) }
        while t.hasSuffix(".") || t.hasSuffix(" ") { t.removeLast() }
        guard t.contains(where: \.isNumber) || t.contains("pi") || t.hasPrefix("cat") || ["integral", "primitiv", "derivat", "limita", "lim ", "x tinde"].contains(where: t.contains) else { return nil }
        for p in ["cat face", "cat fac", "cat este", "cat e", "cat inseamna", "cat inseamna in", "calculeaza", "calculeaza-mi", "calculati", "calcul", "rezultatul pentru", "rezolva ecuatia", "rezolvati ecuatia", "rezolva", "ecuatia", "solutiile ecuatiei", "solutia ecuatiei",
                  "radacinile ecuatiei", "transforma", "transformati", "converteste", "cat inseamna", "spune-mi", "care este", "care e", "cat ar fi", "cat da", "rezolva inecuatia", "rezolvati inecuatia", "inecuatia", "rezolva in r", "cati", "cate", "cat"].sorted(by: { $0.count > $1.count }) where t.hasPrefix(p + " ") {
            t = String(t.dropFirst(p.count + 1)); break
        }
        t = t.trimmingCharacters(in: .whitespaces)
        t = t.replacingOccurrences(of: #"(\d+) supra (\d+) (?=din )"#, with: "$1/$2 ", options: .regularExpression)
        // „3 sferturi din 80”, „două treimi din 90”, „jumătate din 7”, „3/4 din 80”
        if let g = gaseste(#"^(?:(o|un|doua|trei|patru|cinci|sase|sapte|opt|noua|\d+) )?(jumatate|jumatati|sfert|sferturi|treime|treimi|patrime|patrimi|cincime|cincimi|sesime|sesimi|septime|septimi|optime|optimi|zecime|zecimi) (?:din|de) (\d+(?:[.,]\d+)?)( ?(?:lei|ron|euro|km|m|cm|kg|g|l|ml|ore|minute|min|elevi|copii|pagini))?$"#, t) ?? gaseste(#"^()(\d+/\d+) din (\d+(?:[.,]\d+)?)( ?(?:lei|ron|euro|km|m|cm|kg|g|l|ml|ore|minute|min|elevi|copii|pagini))?$"#, t), let n = Double(g[3].replacingOccurrences(of: ",", with: ".")) {
            let numerale: [String: Double] = ["o": 1, "un": 1, "doua": 2, "trei": 3, "patru": 4, "cinci": 5, "sase": 6, "sapte": 7, "opt": 8, "noua": 9, "": 1]
            let parti: [String: Double] = ["ju": 2, "sf": 4, "tr": 3, "pa": 4, "ci": 5, "op": 8, "ze": 10, "se": g[2].hasPrefix("ses") ? 6 : 7]
            let f: [Double] = g[2].split(separator: "/").compactMap { Double($0) }
            let a: Double = f.count == 2 ? f[0] : numerale[g[1]] ?? Double(g[1]) ?? 1, d: Double = f.count == 2 ? f[1] : parti[String(g[2].prefix(2))] ?? 1
            if d != 0 { func s(_ x: Double) -> String { Probleme.s(x) }; return RezultatCalcul(rezultat: s(n * a / d) + g[4], pasi: ["\(s(n)) : \(s(d)) = \(s(n / d))", "\(s(n / d)) · \(s(a)) = \(s(n * a / d))"]) }
        }
        // „radical din 2 cu 3 zecimale”
        if let z = gaseste(#"^(.+?),? (?:cu|la|rotunjit la) (\d) zecimale(?: exacte)?$"#, t), let k = Int(z[2]) {
            var c = Cititor(expresie(z[1])); if let v = try? c.suma().constanta { c.sari(); if c.c == nil { return RezultatCalcul(rezultat: "≈ " + String(format: "%.\(k)f", v.d).replacingOccurrences(of: ".", with: ","), pasi: ["\(frumos(expresie(z[1]))) = \(scrie(v.d, zecimale: 8))"]) } }
        }
        t = t.replacingOccurrences(of: #"\b(are|au|intr-) ?(?:o|un) (?=[a-z]+$)"#, with: "$1 1 ", options: .regularExpression)
        do {
            if let r = secol(t) ?? baze(t) ?? unitati(t) ?? intregi(t) { return r }
            if let r = Analiza.rezolva(t) { return r }
            if let r = try procente(t) { return r }
            let e = expresie(t)
            if e.range(of: "[<>≤≥]", options: .regularExpression) != nil { return Analiza.inecuatie(e) }
            // „log2(x)”: cifra e baza logaritmului, iar gradul 3 sau mai mare se rezolvă numeric
            if e.contains("=") { return e.range(of: #"log[\d_]"#, options: .regularExpression) == nil ? try ecuatie(e) ?? Analiza.ecuatie(e) : Analiza.ecuatie(e) }
            if let r = Analiza.complex(e) { return r }
            // o expresie adevărată: are un semn sau o funcție, nu doar un număr sau un an
            if e.range(of: #"log[\d_]"#, options: .regularExpression) != nil { guard let (x, _) = Analiza.citeste(e), !x.areX, x.val(0).isFinite else { return nil }; return RezultatCalcul(rezultat: Analiza.valoare(x.val(0)), pasi: [frumos(e)]) }
            guard e.contains(where: { "+-*/^!%√".contains($0) }) || functii.contains(where: { e.contains($0) }) else { return nil }
            if e.range(of: #"^\d+/\d+/\d+$"#, options: .regularExpression) != nil { return nil }   // o dată
            var c = Cititor(e)
            let v = try c.suma(); c.sari()
            guard c.c == nil, let k = v.constanta else { return nil }
            return RezultatCalcul(rezultat: scrieCuFractie(k), pasi: ["\(frumos(e)) = \(scrieCuFractie(k))"])
        } catch Eroare.impartireLaZero { return RezultatCalcul(rezultat: "Nu se poate", pasi: ["Împărțirea la zero nu este definită."])
        } catch Eroare.domeniu(let m) { return RezultatCalcul(rezultat: "Nu se poate", pasi: [m])
        } catch { return expresie(t).contains("=") ? Analiza.ecuatie(expresie(t)) : nil }
    }

    /// „radical din 144 plus 3 la puterea 2” → „sqrt(144)+3^2”
    static func expresie(_ s: String) -> String {
        var t = " " + s + " "
        for (a, b) in [(#"(\d+(?:[.,]\d+)?) ?(?:%|la suta) din (\d+(?:[.,]\d+)?)"#, "($1/100*$2)"), (#"\bla a (\d+)-?a\b"#, "^$1"), (#"\blog ?(\d+) (?:din|de) (\d+)"#, "log($1;$2)"), (#"\blogaritm(?:ul)? (?:in baza|de baza) (\d+) (?:din|al lui) (\d+)"#, "log($1;$2)"), (#"\bradical(?:ul)? (?:de ordin(?:ul)? 3|cubic) din (\d[\d.,]*)"#, "cbrt($1)"), (#"\bradical(?:ul)? din (-?\d[\d.,]*)"#, "sqrt($1)"), (#"\bradical(?:ul)? din\b"#, "sqrt"), (#"\bradical\b"#, "sqrt"),
                       (#"\b(?:la puterea|ridicat la puterea|la a)\b"#, "^"), (#"\bla patrat\b"#, "^2"), (#"\bla cub\b"#, "^3"), (#"\b(?:inmultit cu|ori|inmultit)\b"#, "*"), (#"\b(?:impartit la|supra|impartit)\b"#, "/"), (#"\bplus\b"#, "+"), (#"\bminus\b"#, "-"), (#"\begal(?: cu)?\b"#, "="),
                       (#"\b(?:sinus)\b"#, "sin"), (#"\b(?:cosinus)\b"#, "cos"), (#"\b(?:tangenta)\b"#, "tg"), (#"\bfactorial de (\d+)"#, "$1!"), (#"(\d+) factorial"#, "$1!"), (#"(\d)\s*(?:de )?grade\b"#, "$1°"), (#"\b(sin|cos|tg|ctg|tan|ln|lg|log|sqrt)\s+(?:de |din )"#, "$1 "),
                       (#"(\d)\s*x\s*(\d)"#, "$1*$2"), (#"\bcombinari de (\d+) luate cate (\d+)"#, "comb($1;$2)"), (#"\b(?:cate )?combina(?:tii|ri) de (\d+) (?:numere )?din (\d+)(?: numere)?(?: (?:sunt|exista|se pot face))?"#, "comb($2;$1)"), (#"\baranjamente de (\d+) luate cate (\d+)"#, "aranj($1;$2)"), (#"\blog(?:aritm)? in baza (\d+) din (\d+)"#, "log($1;$2)"),
                       (#"\b(?:cm+dc|cel mai mare divizor comun)\s*(?:al|a|dintre|pentru|numerelor|\s)*\(?\s*(\d+)\s*(?:,|;|si)\s*(\d+)\)?"#, "cmmdc($1;$2)"), (#"\b(?:cmmmc|cel mai mic multiplu comun)\s*(?:al|a|dintre|pentru|numerelor|\s)*\(?\s*(\d+)\s*(?:,|;|si)\s*(\d+)\)?"#, "cmmmc($1;$2)"),
                       (#"\brestul impartirii (?:lui )?(\d+) la (\d+)"#, "mod($1;$2)"), (#"(\d+) mod (\d+)"#, "mod($1;$2)")] {
            t = t.replacingOccurrences(of: a, with: b, options: .regularExpression)
        }
        // „sinus de 30”: la școală sunt grade; semnul ° se vede în răspuns
        if t.range(of: #"\brad|\bpi\b|π|°|x"#, options: .regularExpression) == nil { t = t.replacingOccurrences(of: #"\b(sin|cos|tg|ctg|tan)(\s*\(?\s*)(\d?\d[05])(?![\d.,])"#, with: "$1$2$3°", options: .regularExpression) }
        return t.trimmingCharacters(in: .whitespaces)
    }
    static func frumos(_ s: String) -> String {
        s.replacingOccurrences(of: "sqrt", with: "√").replacingOccurrences(of: "cbrt", with: "∛").replacingOccurrences(of: "*", with: "·").replacingOccurrences(of: "-", with: "−")
            .replacingOccurrences(of: "^2", with: "²").replacingOccurrences(of: "^3", with: "³")
    }

    static func gaseste(_ m: String, _ s: String) -> [String]? {
        guard let r = try? NSRegularExpression(pattern: m), let x = r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (0..<x.numberOfRanges).map { Range(x.range(at: $0), in: s).map { String(s[$0]) } ?? "" }
    }
    static func numar(_ s: String) -> Nr? { var c = Cititor(s.replacingOccurrences(of: " ", with: "")); let minus = c.ia("-"); guard let n = try? c.numar(), c.c == nil else { return nil }; return minus ? Nr(-1) * n : n }

    static func procente(_ t: String) throws -> RezultatCalcul? {
        let N = #"(\d[\d ]*(?:[.,]\d+)?)"#, P = #"\s*(?:%|la suta|procente|de procente)"#
        if let g = gaseste("^\(N)\(P) (?:din|dintr-un|dintr-o) \(N)(?: [^\\d%+*/-]*)?$", t), !["plus", "minus", " ori ", "adunat", "impart"].contains(where: g[0].contains), let p = numar(g[1]), let x = numar(g[2]) {
            let r = p * x / Nr(100)
            return RezultatCalcul(rezultat: scrie(r), pasi: ["\(scrie(p))% din \(scrie(x)) = \(scrie(p))/100 · \(scrie(x)) = \(scrie(r))"])
        }
        if let g = gaseste("^\(N)(?: \\w+)? (?:redus|scumpit|majorat|marit|micsorat|ieftinit|crescut|scazut|\\+|-|plus|minus) ?(?:cu )?\(N)\(P)$", t), let x = numar(g[1]), let p = numar(g[2]) {
            let minus = ["redus", "micsorat", "ieftinit", "scazut", " -", "minus"].contains { t.contains($0) }
            let d = x * p / Nr(100), r = minus ? x - d : x + d
            return RezultatCalcul(rezultat: scrie(r), pasi: ["\(scrie(p))% din \(scrie(x)) = \(scrie(d))", "\(scrie(x)) \(minus ? "−" : "+") \(scrie(d)) = \(scrie(r))"])
        }
        if let g = gaseste("(?:ce procent|la suta|procente?|ce procentaj)\\D* \(N) din \(N)$", t), let a = numar(g[1]), let b = numar(g[2]), !b.zero {
            let r = a * Nr(100) / b
            return RezultatCalcul(rezultat: scrie(r) + "%", pasi: ["\(scrie(a)) / \(scrie(b)) · 100 = \(scrie(r))%"])
        }
        return nil
    }

    static func ecuatie(_ e: String) throws -> RezultatCalcul? {
        let p = e.split(separator: "=", omittingEmptySubsequences: false)
        guard p.count == 2 else { return nil }
        var s = Cititor(String(p[0])), d = Cititor(String(p[1]))
        let st = try s.suma(); s.sari(); d.necunoscuta = s.necunoscuta
        let dr = try d.suma(); d.sari()
        guard s.c == nil, d.c == nil else { return nil }
        let x = String(d.necunoscuta ?? s.necunoscuta ?? "x")
        let f = st + Poli([Nr(-1)]) * dr
        if s.necunoscuta == nil, d.necunoscuta == nil {
            let bine = f.c[0].exact ? f.c[0].zero : abs(f.c[0].d) < 1e-9
            return RezultatCalcul(rezultat: bine ? "Adevărat" : "Fals", pasi: ["\(frumos(String(p[0]))) = \(scrieCuFractie(st.c[0]))", "\(frumos(String(p[1]))) = \(scrieCuFractie(dr.c[0]))"])
        }
        switch f.c.count {
        case 1: return RezultatCalcul(rezultat: f.c[0].zero ? "Orice \(x) real" : "Fără soluție", pasi: [f.c[0].zero ? "Cele două părți sunt egale pentru orice \(x)." : "Se ajunge la \(scrie(f.c[0])) = 0, fals."])
        case 2:
            let (b, a) = (f.c[0], f.c[1]), r = Nr(-1) * b / a
            return RezultatCalcul(rezultat: "\(x) = \(scrieCuFractie(r))", pasi: ["Aducem la forma a\(x) + b = 0: a = \(scrie(a)), b = \(scrie(b))", "\(x) = −b/a = \(scrieCuFractie(r))"])
        case 3:
            let (c, b, a) = (f.c[0], f.c[1], f.c[2])
            let delta = b * b - Nr(4) * a * c
            var pasi = ["a = \(scrie(a)), b = \(scrie(b)), c = \(scrie(c))", "Δ = b² − 4ac = \(scrie(delta))"]
            if delta.d < 0 {
                let re = Nr(-1) * b / (Nr(2) * a), im = Nr(d: (-delta.d).squareRoot() / abs(2 * a.d))
                pasi.append("Δ < 0: nu are soluții reale.")
                let im2 = (try? functie("sqrt", [Nr(-1) * delta])).map { $0 / (Nr(2) * a) } ?? im
                pasi.append("În ℂ: \(x) = \(re.zero ? "" : scrieCuFractie(re) + " ")± \(scrie(Nr(d: abs(im2.d))))i")
                return RezultatCalcul(rezultat: "Fără soluții reale", pasi: pasi)
            }
            let r = try functie("sqrt", [delta])
            let x1 = (Nr(-1) * b - r) / (Nr(2) * a), x2 = (Nr(-1) * b + r) / (Nr(2) * a)
            pasi.append("\(x) = (−b ± √Δ) / 2a, √Δ = \(scrie(r))")
            if delta.zero { return RezultatCalcul(rezultat: "\(x)₁ = \(x)₂ = \(scrieCuFractie(x1))", pasi: pasi) }
            let (m, n) = x1.d <= x2.d ? (x1, x2) : (x2, x1)
            return RezultatCalcul(rezultat: "\(x)₁ = \(scrieCuFractie(m)), \(x)₂ = \(scrieCuFractie(n))", pasi: pasi)
        default: return nil
        }
    }

    static func unitati(_ t: String) -> RezultatCalcul? {
        guard let g = gaseste(#"^(-?\d[\d ]*(?:[.,]\d+)?(?:/\d+)?)\s*(?:de )?([a-zµ°][a-z0-9µ°/^ -]*?) (?:in|sunt in|inseamna in|la|cati|cate|=) ([a-zµ°][a-z0-9µ°/^ -]*)$"#, t) ??
                gaseste(#"^()([a-zµ°][a-z0-9µ°/^ -]*?) (?:are|au|sunt in|sunt intr-|intr-|inseamna|in) ?(-?\d[\d ]*(?:[.,]\d+)?)\s*(?:de )?([a-zµ°][a-z0-9µ°/^ -]*)$"#, t) else { return nil }
        let invers = g.count == 5
        guard let n = numar(invers ? g[3] : g[1]), let a = unitati[(invers ? g[4] : g[2]).trimmingCharacters(in: .whitespaces)], let b = unitati[(invers ? g[2] : g[3]).trimmingCharacters(in: .whitespaces)] else { return nil }
        guard a.fel == b.fel else { return RezultatCalcul(rezultat: "Nu se poate", pasi: ["\(a.simbol) măsoară \(a.fel), iar \(b.simbol) măsoară \(b.fel)."]) }
        let v = (n.d * a.factor + a.plus - b.plus) / b.factor
        let curat = Double(String(format: "%.12g", v)) ?? v
        let r = scrie(curat, zecimale: abs(curat) < 0.01 ? 9 : 4)
        let pas = a.fel == "temperatură" ? "\(scrie(n)) \(a.simbol) = \(r) \(b.simbol)" : "1 \(a.simbol) = \(scrie(Double(String(format: "%.10g", a.factor / b.factor)) ?? 0, zecimale: 9)) \(b.simbol)"
        return RezultatCalcul(rezultat: "\(r) \(b.simbol)", pasi: [pas])
    }

    static let numeBaze = ["binar": 2, "baza 2": 2, "octal": 8, "baza 8": 8, "zecimal": 10, "baza 10": 10, "hexazecimal": 16, "hexa": 16, "hex": 16, "baza 16": 16]
    static func baza(_ s: String) -> Int? {
        let t = s.trimmingCharacters(in: .whitespaces)
        if let b = numeBaze[t] { return b }
        return t.hasPrefix("baza ") ? Int(t.dropFirst(5)).flatMap { (2...36).contains($0) ? $0 : nil } : nil
    }
    static func baze(_ t: String) -> RezultatCalcul? {
        guard let g = gaseste(#"^(?:numarul )?(?:0x|0b)?([0-9a-z]+)(?: (?:din|in|scris in) ((?:baza \d+)|binar|octal|zecimal|hexazecimal|hexa|hex))? (?:in|to|la) ((?:baza \d+)|binar|octal|zecimal|hexazecimal|hexa|hex)$"#, t), let spre = baza(g[3]) else { return nil }
        let din = g[2].isEmpty ? (t.contains("0x") ? 16 : t.contains("0b") ? 2 : 10) : baza(g[2]) ?? 10
        // „conversie din baza 10 în baza 2” este o întrebare de lecție, nu un număr.
        guard g[1].contains(where: \.isNumber) || Int(g[1], radix: din) != nil else { return nil }
        guard let v = Int(g[1], radix: din) else { return RezultatCalcul(rezultat: "Nu se poate", pasi: ["„\(g[1].uppercased())” nu este un număr în baza \(din)."]) }
        let r = String(v, radix: spre).uppercased()
        var pasi = ["\(g[1].uppercased())₍\(din)₎ = \(r)₍\(spre)₎"]
        if din != 10, spre != 10 { pasi.append("În baza 10: \(v)") }
        if din == 10, v < 1 << 16, spre == 2 { // împărțiri succesive
            var x = v, l: [String] = []; while x > 0, l.count < 17 { l.append(String(x % 2)); x /= 2 }
            pasi.append("Resturile împărțirii la 2, citite invers: \(l.reversed().joined())")
        }
        return RezultatCalcul(rezultat: r, pasi: pasi)
    }

    /// „în ce secol e anul 1702” → secolul al XVIII-lea; „în ce secol e 44 î.Hr.” → secolul I î.Hr.
    static func secol(_ t: String) -> RezultatCalcul? {
        guard let g = gaseste(#"^(?:in |din )?(?:ce|care|al catelea) secol (?:e |este |era |a fost |cade |vine )?(?:anul )?(\d{1,4})( (?:i\.? ?hr\.?|i\.?e\.?n\.?|inainte de hristos))?(?: d\.? ?hr\.?)?$|^(?:anul )?(\d{1,4}) (?:e |este )?(?:in |din )?ce secol(?: e| este)?$"#, t), let an = Int(g[1] + g[3]), an > 0 else { return nil }
        let s = (an - 1) / 100 + 1, r = roman(s), i = g[2].isEmpty ? "" : " î.Hr."
        let nume = s == 1 ? "secolul I" : "secolul al \(r)-lea"
        return RezultatCalcul(rezultat: nume + i, pasi: ["Secolul \(r)\(i): anii \(i.isEmpty ? "\((s - 1) * 100 + 1)-\(s * 100)" : "\(s * 100)-\((s - 1) * 100 + 1)")\(i)"])
    }
    static func roman(_ n: Int) -> String {
        var n = n, r = ""
        for (v, s) in [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"), (50, "L"), (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")] { while n >= v { r += s; n -= v } }
        return r
    }

    static func intregi(_ t: String) -> RezultatCalcul? {
        if let g = gaseste(#"^(?:este |e )?(\d{1,15}) (?:este |e )?(?:numar )?prim$|^(?:este |e )(\d{1,15}) (?:un )?numar prim$|^(?:este |e )?numarul (\d{1,15}) (?:este |e )?prim$"#, t), let n = Int(g[1] + g[2] + g[3]) {
            guard let d = divizor(n) else { return RezultatCalcul(rezultat: n > 1 ? "Da, \(n) e prim" : "Nu", pasi: [n > 1 ? "Nu are divizori în afară de 1 și de el însuși." : "Numerele prime încep de la 2."]) }
            return RezultatCalcul(rezultat: "Nu, \(n) nu e prim", pasi: ["\(n) = \(d) · \(n / d)"])
        }
        if let g = gaseste(#"^(?:descompune|descompunerea|factorizeaza|factorii primi)(?: in factori(?: primi)?)?(?: a| ai)?(?: lui| numarul| numarului)? (\d{1,15})(?: in factori(?: primi)?)?$"#, t), var n = Int(g[1]), n > 1 {
            let v = n; var f: [(Int, Int)] = []
            while n > 1 { let d = divizor(n) ?? n; if f.last?.0 == d { f[f.count - 1].1 += 1 } else { f.append((d, 1)) }; n /= d }
            let r = f.map { $0.1 == 1 ? "\($0.0)" : "\($0.0)\(sus($0.1))" }.joined(separator: " · ")
            return RezultatCalcul(rezultat: r, pasi: ["\(v) = \(r)"])
        }
        return nil
    }
    static func divizor(_ n: Int) -> Int? { guard n > 3 else { return nil }; if n % 2 == 0 { return 2 }; var d = 3; while d * d <= n { if n % d == 0 { return d }; d += 2 }; return nil }
}

private extension Optional { func unwrap() throws -> Wrapped { guard let s = self else { throw Calcul.Eroare.sintaxa }; return s } }
