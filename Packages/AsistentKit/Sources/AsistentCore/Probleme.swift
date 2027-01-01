import Foundation

/// Probleme în cuvinte: se citesc mărimile din text, se recunoaște felul problemei și se aplică formula.
/// Dacă lipsește o mărime sau felul problemei nu e sigur, întoarce nil și urmează căutarea.
public enum Probleme {
    static let N = #"(?:\d{1,3}(?:[. ]\d{3})+(?:,\d+)?(?!\d)|\d+(?:[.,]\d+)?)"#
    static func nr(_ s: String) -> Double {
        var t = s.replacingOccurrences(of: " ", with: "")
        if t.range(of: #"^\d{1,3}(\.\d{3})+(,\d+)?$"#, options: .regularExpression) != nil { t = t.replacingOccurrences(of: ".", with: "") }
        return Double(t.replacingOccurrences(of: ",", with: ".")) ?? .nan
    }

    struct Marime { let n: Double, fel: String, simbol: String, factor: Double, loc: Int, cuvant: String; var v: Double { n * factor } }

    static let unitati: [(String, String, String, Double)] = {   // nume, fel, simbol, factor
        var r = Calcul.unitati.filter { !["temperatură", "date"].contains($0.value.fel) && !["f", "nod", "ari", "ar", "mi", "tol", "q"].contains($0.key) }.map { ($0.key, $0.value.fel, $0.value.simbol, $0.value.factor) }
        func u(_ fel: String, _ simbol: String, _ f: Double, _ nume: String) { for n in nume.split(separator: ",") { r.append((String(n), fel, simbol, f)) } }
        u("bani", "lei", 1, "lei,leu,ron"); u("bani", "€", 1, "euro,eur,€"); u("bani", "$", 1, "dolari,usd,$"); u("bani", "lei", 0.01, "bani")
        u("lei/l", "lei/l", 1, "lei/l,lei/litru,lei pe litru,lei litrul"); u("lei/kWh", "lei/kWh", 1, "lei/kwh,lei pe kwh,lei kwh,lei kilowatul,lei kilowattul,lei/kw"); u("consum", "l/100 km", 1, "l/100 km,l/100km,l la 100 km,l la 100km,litri/100 km,litri la 100 km,litri la suta,l la suta,%% la suta")
        u("procent", "%", 0.01, "%,la suta,procente"); u("rezistență", "Ω", 1, "ohmi,ohm,Ω,ω"); u("rezistență", "kΩ", 1000, "kohmi,kohm,kω"); u("tensiune", "V", 1, "v,volti,volt"); u("curent", "A", 1, "a,amperi,amper"); u("curent", "mA", 0.001, "ma,miliamperi")
        u("forță", "N", 1, "n,newtoni,newton"); u("constantă", "N/m", 1, "n/m"); u("accelerație", "m/s²", 1, "m/s^2,m/s2"); u("cantitate", "mol", 1, "mol,moli"); u("concentrație", "mol/l", 1, "mol/l,molar")
        u("temperatură", "K", 1, "k,kelvin"); u("grade", "°C", 1, "°c,grade celsius,grade c,celsius"); u("unghi", "°", .pi / 180, "de grade")
        u("debit", "Mbps", 125_000, "mbps,mbiti/s,megabiti pe secunda,megabiti/s,mb pe secunda"); u("debit", "Gbps", 125_000_000, "gbps,gigabiti pe secunda"); u("debit", "MB/s", 1e6, "mb/s,megabytes pe secunda,megaocteti pe secunda"); u("debit", "kbps", 125, "kbps")
        u("date", "MB", 1e6, "mb,megabytes,mega"); u("date", "GB", 1e9, "gb,gigabytes,giga"); u("date", "TB", 1e12, "tb"); u("date", "kB", 1e3, "kb")
        u("timp", "ani", 31_557_600, "ani,an"); u("timp", "luni", 2_629_800, "luni,luna")
        return r.sorted { $0.0.count > $1.0.count }
    }()
    static let regUnitati = try! NSRegularExpression(pattern: "(?<![\\w.,^])(\(N))\\s*(?:de )?(" + unitati.map { NSRegularExpression.escapedPattern(for: $0.0) }.joined(separator: "|") + ")(?![a-z0-9^/]|-(?:a|au)\\b)|(?<![\\w.,^])(\(N))(?:\\s+(?:de )?([a-z]{3,}))?")
    static let dupaNume = Dictionary(unitati.map { ($0.0, $0) }, uniquingKeysWith: { a, _ in a })

    struct Problema {
        let brut: String, t: String, m: [Marime]
        /// Același enunț cu numerele scrise altfel (`normal`), pentru regulile din `cuvinte`.
        init(_ t: String, brut: String) { self.init(t); self = Problema(brut: brut, t: self.t, m: m) }
        private init(brut: String, t: String, m: [Marime]) { self.brut = brut; self.t = t; self.m = m }
        init(_ q: String) {
            brut = q.replacingOccurrences(of: "²", with: "^2").replacingOccurrences(of: "³", with: "^3").replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "−", with: "-")
            t = Text.faraDiacritice(brut).lowercased()
            var r: [Marime] = []; let s = t
            Probleme.regUnitati.enumerateMatches(in: s, range: NSRange(s.startIndex..., in: s)) { x, _, _ in
                guard let x else { return }
                func g(_ i: Int) -> String { Range(x.range(at: i), in: s).map { String(s[$0]) } ?? "" }
                if !g(1).isEmpty { let u = Probleme.dupaNume[g(2)]!; r.append(Marime(n: Probleme.nr(g(1)), fel: u.1, simbol: u.2, factor: u.3, loc: x.range.location, cuvant: g(2))) }
                else { r.append(Marime(n: Probleme.nr(g(3)), fel: "", simbol: g(4), factor: 1, loc: x.range.location, cuvant: g(4))) }
            }
            // „MB/s” și „Mb/s” diferă de opt ori
            r = Probleme.uneste(r, t)
            m = r.map { $0.cuvant == "mb/s" && !q.contains("MB/s") ? Marime(n: $0.n, fel: "debit", simbol: "Mb/s", factor: 125_000, loc: $0.loc, cuvant: $0.cuvant) : $0 }
        }
        func toate(_ fel: String) -> [Marime] { m.filter { $0.fel == fel } }
        func una(_ fel: String) -> Marime? { toate(fel).first }
        func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        func g(_ r: String) -> [String]? { Calcul.gaseste(r, t) }
        /// „g=10”, „n = 1,5”
        func litera(_ l: String) -> Double? { g(#"\b\#(l) ?= ?(\#(N))"#).map { nr($0[1]) } }
        var grav: (Double, String) { litera("g").map { ($0, "g = \(s($0)) m/s²") } ?? (9.81, "g = 9,81 m/s²") }
    }
    /// „2 ore și 45 de minute” e o singură durată, nu două.
    static func uneste(_ m: [Marime], _ t: String) -> [Marime] {
        var r: [Marime] = []; let ns = t as NSString
        for x in m {
            if let a = r.last, a.fel == "timp", x.fel == "timp", x.factor < a.factor, x.v < a.factor, a.factor <= 86400 {
                let intre = ns.substring(with: NSRange(location: a.loc, length: x.loc - a.loc))
                if intre.range(of: #"^\#(N) ?(?:de )?[a-z]+,? ?(?:si )?$"#, options: .regularExpression) != nil { r[r.count - 1] = Marime(n: a.n + x.v / a.factor, fel: a.fel, simbol: a.simbol, factor: a.factor, loc: a.loc, cuvant: a.cuvant); continue }
            }
            r.append(x)
        }
        return r
    }
    static func s(_ d: Double, _ z: Int? = nil) -> String {
        let a = abs(d); if a > 0, a < 1e-4 || a >= 1e12 { return Calcul.scrie(d < 1 ? d : d) }
        return Calcul.scrie((d * 1e10).rounded() / 1e10, zecimale: z ?? (a >= 100 ? 2 : a >= 1 ? 3 : 4))
    }
    static func bani(_ d: Double, _ u: String = "lei") -> String { let x = (d * 100).rounded() / 100; return (x == x.rounded() ? Calcul.scrie(x) : String(format: "%.2f", x).replacingOccurrences(of: ".", with: ",")) + " " + u }
    static func durata(_ sec: Double) -> String {
        if sec < 60 { return "\(s(sec, 2)) s" }
        let t = Int(sec.rounded()), z = t / 86400, h = t % 86400 / 3600, m = t % 3600 / 60, x = t % 60
        var r: [String] = []; if z > 0 { r.append(z == 1 ? "o zi" : "\(z) zile") }; if h > 0 { r.append("\(h) h") }; if m > 0 { r.append("\(m) min") }; if x > 0, z == 0, h == 0 { r.append("\(x) s") }
        return r.joined(separator: " ")
    }
    /// Numerele cu unitate din problemă care nu apar nicăieri în rezolvare. O problemă rezolvată fără un procent sau un preț din enunț are, aproape sigur, rezultatul greșit.
    static func nefolosite(_ q: String, _ r: RezultatCalcul) -> [String] {
        let p = Problema(normal(Problema(q).t)); guard p.m.contains(where: { !$0.fel.isEmpty && $0.simbol != "" }), q.split(separator: " ").count > 6 else { return [] }
        let t = ([r.rezultat] + r.pasi).joined(separator: " ; ").replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " ")
        let re = try! NSRegularExpression(pattern: #"\d{1,3}(?:[. ]\d{3})+(?:,\d+)?(?!\d)|\d+(?:[.,]\d+)?"#)
        var are: [Double] = []
        for x in re.matches(in: t, range: NSRange(t.startIndex..., in: t)) { are.append(nr(String(t[Range(x.range, in: t)!]))) }
        for z in t.components(separatedBy: " ") where z.contains("⁄") || z.contains("/") { let k = z.split(whereSeparator: { "/⁄".contains($0) }).map { nr(String($0)) }; if k.count == 2, k[1] != 0 { are.append(k[0] / k[1]) } }
        // durate scrise „2 h 18 min”
        for x in try! NSRegularExpression(pattern: #"(\d+) (?:h|min) (\d+) (?:min|s)\b"#).matches(in: t, range: NSRange(t.startIndex..., in: t)) { are.append(nr(String(t[Range(x.range(at: 1), in: t)!])) * 60 + nr(String(t[Range(x.range(at: 2), in: t)!]))) }
        let scari: [Double] = [1, 100, 1000, 60, 3600, 3.6, 10, 1e6, 1e9, 24, 7, 12, 30, 2].flatMap { [$0, 1 / $0] }
        return p.m.filter { x in
            guard x.n.isFinite, x.n != 1 else { return false }
            // „8 oameni”, „12 vagoane”: și numărul de lucruri trebuie folosit; anii calendaristici, clasele și rangurile nu sunt cantități
            if x.fel.isEmpty { guard x.simbol.count >= 4, !x.simbol.hasPrefix("part"), x.n >= 2, !(1000...2100).contains(x.n), !["este", "sunt", "pentru", "care", "daca", "atunci", "apoi", "radacini", "solutii", "cifre", "dupa", "inainte", "prin", "calculeaza", "unde", "cand", "este", "egal", "minus", "plus"].contains(x.simbol), !p.are(#"gratis|gratuit|cadou|la pret(?:ul)? de \d"#) else { return false } }
            var c = scari.map { x.n * $0 } + [x.n * x.n]; if x.fel.isEmpty { c += [x.n + 1, x.n - 1] }; if x.fel == "procent" { c += [1 + x.v, 1 - x.v, 100 - x.n, 100 + x.n] }
            return !c.contains { y in are.contains { abs($0 - y) <= 2e-3 * max(abs(y), 1e-9) } }
        }.map { s($0.n) + ($0.simbol == "%" ? "%" : $0.simbol.isEmpty ? "" : " " + $0.simbol) }
    }
    typealias R = RezultatCalcul

    public static func rezolva(_ intrebare: String) -> RezultatCalcul? {
        // „x⁴”: exponentul scris sus nu se pierde
        var q = intrebare; for (i, c) in "⁴⁵⁶⁷⁸⁹".enumerated() { q = q.replacingOccurrences(of: "([a-z)])\(c)", with: "$1^\(i + 4)", options: .regularExpression) }
        guard q.contains(where: \.isNumber) || q.contains("→") || q.contains("->") || q.contains("anagrame") || q.contains("izomeri") || q.contains(where: \.isUppercase) || Text.faraDiacritice(q).range(of: #"(?i)fahr|celsius|kelvin|molar|jumatat|sfert|treim|electron|cati protoni|cate zile|atomic|simbol|unitat|masoar|masuram|\binch|\btol\b|\bmil[ae]\b|\bcati (?:cm|km|m)\b"#, options: .regularExpression) != nil else { return nil }
        // întâi regula care folosește toate numerele din enunț; dacă niciuna nu o face, prima găsită (iar `nefolosite` o oprește mai departe)
        let p = Problema(q), n = Problema(normal(p.t), brut: p.brut); var rezerva: R?
        func bun(_ r: R?) -> R? { guard let r else { return nil }; if nefolosite(q, r).isEmpty, !Liceu.nepotrivit(q, r) { return r }; rezerva = rezerva ?? r; return nil }
        if let r = bun(viata(n)) ?? bun(cuvinte(n)) ?? bun(scoala(p)) ?? bun(cotidian(p)) { return r }
        for f in [ecuatieChimica, ph, stoechiometrie, gaze, incrucisare, legatDeX, adn, complement, numarare, zile, ore, rate, tva, dobanda, inflatie, elasticitate, bacsis, reduceri, vopsea, rotunde, drum, curent, descarcare, medie, harta,
                  cadere, rezistente, carnot, optica, franare, foton, injumatatire, oscilatii, energie, mase, miscare, regulaDeTrei] { if let r = bun(f(p)) { return r } }
        return rezerva
    }

    // MARK: Bani

    static func rate(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) (?:de )?rate(?: lunare)?(?: egale)? (?:a cate|a|de cate|de|x|cate) (\#(N))"#) else { return nil }
        let n = nr(g[1]), x = nr(g[2]), tot = n * x, b = p.una("bani")
        guard let pret = p.toate("bani").first(where: { $0.n != x }) else { return R(rezultat: bani(tot, b?.simbol ?? "lei"), pasi: ["\(s(n)) · \(s(x)) = \(bani(tot))"]) }
        let d = tot - pret.v
        return R(rezultat: d >= 0 ? "\(bani(d, pret.simbol)) în plus" : "\(bani(-d, pret.simbol)) în minus", pasi: ["În rate: \(s(n)) · \(s(x)) = \(bani(tot, pret.simbol))", "\(s(tot)) − \(s(pret.v)) = \(bani(d, pret.simbol)), adică \(s(d / pret.v * 100, 1))% din preț"])
    }
    static func tva(_ p: Problema) -> R? {
        guard p.are("\\btva"), let x = p.una("bani") else { return nil }
        // fără cotă în întrebare: cea standard, spusă pe față
        guard let c = p.una("procent") else {
            guard p.m.count == 1, p.are(#"\bcat\b|\bce tva|^tva"#), !p.are("redus") else { return nil }
            if p.are(#"includ|inclus|fara tva"#) { let f = x.v / 1.21; return R(rezultat: "TVA \(bani(x.v - f, x.simbol)), preț fără TVA \(bani(f, x.simbol))", pasi: ["Cu cota standard de 21%, în vigoare din august 2025: \(s(x.v)) / 1,21 = \(bani(f, x.simbol))"]) }
            return R(rezultat: "\(bani(x.v * 0.21, x.simbol)) TVA, în total \(bani(x.v * 1.21, x.simbol))", pasi: ["Cota standard este 21%, în vigoare din august 2025.", "21% din \(s(x.v)) = \(bani(x.v * 0.21, x.simbol))"])
        }
        let k = 1 + c.v
        if p.are(#"includ|inclus|cu tva\b.*(?:fara|cat e tva)|contine"#) && !p.are(#"fara tva.*cu tva"#) {
            let f = x.v / k; if p.are(#"^\W*(?:cat e(?:ste)? |care e(?:ste)? |afla |calculeaza |ce )?tva\b|\bcat (?:e(?:ste)? |reprezinta )?tva"#) { return R(rezultat: "TVA \(bani(x.v - f, x.simbol))", pasi: ["Preț fără TVA: \(s(x.v)) / \(s(k)) = \(bani(f, x.simbol))", "\(s(x.v)) − \(s(f)) = \(bani(x.v - f, x.simbol))"]) }; return R(rezultat: "\(bani(f, x.simbol)) fără TVA", pasi: ["Prețul cu TVA = preț fără TVA · \(s(k))", "\(s(x.v)) / \(s(k)) = \(bani(f, x.simbol)); TVA = \(bani(x.v - f, x.simbol))"])
        }
        return R(rezultat: "\(bani(x.v * k, x.simbol)) cu TVA", pasi: ["TVA = \(s(c.n))% din \(s(x.v)) = \(bani(x.v * c.v, x.simbol))"])
    }
    static func dobanda(_ p: Problema) -> R? {
        guard p.are("dobanda|depozit|depun"), let c = p.una("procent"), let x = p.una("bani") else { return nil }
        let luni = p.m.first { $0.simbol == "luni" }?.n, n = p.m.first { $0.simbol == "ani" }?.n ?? luni.map { $0 / 12 } ?? 1
        if p.are("simpla") || n <= 1 { let d = x.v * c.v * n; return R(rezultat: bani(x.v + d, x.simbol), pasi: ["Dobânda = \(s(x.v)) · \(s(c.v)) · \(s(n)) = \(bani(d, x.simbol))", "În total: \(bani(x.v + d, x.simbol))"]) }
        let f = x.v * pow(1 + c.v, n)
        return R(rezultat: bani(f, x.simbol), pasi: ["Dobândă compusă: S = P · (1 + p)ⁿ", "\(s(x.v)) · \(s(1 + c.v))^\(s(n)) = \(bani(f, x.simbol)); dobânda = \(bani(f - x.v, x.simbol))"] + (p.are("compus") ? [] : ["Cu dobândă simplă ar fi \(bani(x.v * (1 + c.v * n), x.simbol))."]))
    }
    static func semn(_ p: Problema, _ x: Marime, dupa: Int) -> Double? {
        let ns = p.t as NSString; let a = ns.substring(with: NSRange(location: dupa, length: max(0, x.loc - dupa))), b = String(ns.substring(from: x.loc).prefix(40)).replacingOccurrences(of: #"[,.;].*$"#, with: "", options: .regularExpression)
        for t in [a, b] {
            let jos = t.range(of: #"reduc|redus|ieftin|scad|scaz|discount|scaz|mai mic|pierd|minus|-\s*$|micsor"#, options: [.regularExpression, .backwards])?.lowerBound, sus = t.range(of: #"scump|cres|mari|major|adaos|castig|plus|\+\s*$|urca"#, options: [.regularExpression, .backwards])?.lowerBound
            if let j = jos, let u = sus { return j > u ? -1 : 1 }; if jos != nil { return -1 }; if sus != nil { return 1 }
        }
        return nil
    }
    static func inflatie(_ p: Problema) -> R? {
        let c = p.toate("procent"); guard c.count == 2, p.are("inflati"), !p.are("dobanda") else { return nil }
        let i = (p.t as NSString).range(of: "inflati").location, inf = c.first { $0.loc > i && $0.loc - i < 22 } ?? c.last { $0.loc < i } ?? c[1], sal = c.first { $0.loc != inf.loc }!
        let a = (semn(p, sal, dupa: 0) ?? 1) * sal.v, r = (1 + a) / (1 + inf.v) - 1
        return R(rezultat: "\(r < 0 ? "Scade" : "Crește") real cu ≈ \(s(abs(r) * 100, 2))%", pasi: ["(1 + \(s(a))) / (1 + \(s(inf.v))) − 1 = \(s(r, 4))", "Aproximativ: \(s(a * 100)) − \(s(inf.n)) = \(s(a * 100 - inf.n)) puncte procentuale"])
    }
    static func elasticitate(_ p: Problema) -> R? {
        let c = p.toate("procent"); guard c.count == 2, p.are("elasticit") else { return nil }
        let i = (p.t as NSString).range(of: "cerere").location; guard i != NSNotFound else { return nil }
        let pretPrimul = p.g(#"pret"#).map { _ in (p.t as NSString).range(of: "pret").location < i } ?? true
        let (pr, ce) = pretPrimul ? (c[0], c[1]) : (c[1], c[0])
        func semnul(_ x: Marime) -> Double { x.loc == ce.loc ? semn(p, ce, dupa: pretPrimul ? pr.loc + 3 : 0) ?? -1 : semn(p, pr, dupa: pretPrimul ? 0 : ce.loc + 3) ?? 1 }
        let e = semnul(ce) * ce.v / (semnul(pr) * pr.v)
        return R(rezultat: s(e), pasi: ["E = variația cererii / variația prețului = \(s(semnul(ce) * ce.n))% / \(s(semnul(pr) * pr.n))% = \(s(e))", abs(e) > 1 ? "|E| > 1: cererea este elastică." : abs(e) < 1 ? "|E| < 1: cererea este inelastică." : "|E| = 1: elasticitate unitară."])
    }
    static func persoane(_ p: Problema) -> Double? { p.g(#"(\#(N)) (?:de )?(?:persoane|oameni|prieteni|colegi|insi|copii|elevi|amici)|(?:suntem|in|la) (\#(N))\b(?! ?(?:%|lei|la suta))"#).map { nr($0[1].isEmpty ? $0[2] : $0[1]) } }
    static func bacsis(_ p: Problema) -> R? {
        guard let x = p.una("bani"), p.are("bacsis|nota de plata|nota de|tips"), p.are("bacsis|tips|persoane|prieteni|fiecare|impart") else { return nil }
        let c = p.una("procent")?.v ?? 0, tot = x.v * (1 + c), n = persoane(p); guard c > 0 || n != nil else { return nil }
        var pasi = c > 0 ? ["Cu bacșiș: \(s(x.v)) · \(s(1 + c)) = \(bani(tot, x.simbol))"] : []
        guard let n, n > 1 else { return R(rezultat: bani(tot, x.simbol), pasi: pasi) }
        pasi.append("\(bani(tot, x.simbol)) / \(s(n)) = \(bani(tot / n, x.simbol))"); return R(rezultat: "\(bani(tot / n, x.simbol)) de persoană", pasi: pasi)
    }
    static func reduceri(_ p: Problema) -> R? {
        let c = p.toate("procent"); guard !c.isEmpty, let x = p.una("bani") ?? (c.count > 1 ? p.m.first { $0.fel != "procent" } : nil), p.toate("bani").count <= 1 else { return nil }
        var v = x.v, dupa = 0, ant: Double?, pasi: [String] = []
        let invers = p.are(#"initial|inainte de|la inceput|pretul vechi"#) && !p.are(#"pret(?:ul)? initial(?: (?:e|este|era|de))? ?\d"#)
        for k in c { guard let z = semn(p, k, dupa: dupa) ?? ant else { return nil }; ant = z; dupa = min(k.loc + 3, (p.t as NSString).length)
            let f = 1 + z * k.v, nou = invers ? v / f : v * f; pasi.append("\(s(v)) \(invers ? "/" : "·") \(s(f)) = \(bani(nou, x.fel == "bani" ? x.simbol : ""))"); v = nou }
        if c.count > 1 { let t = (invers ? x.v / v : v / x.v) - 1; pasi.append("În total \(t < 0 ? "o reducere" : "o creștere") de \(s(abs(t) * 100, 2))%, nu suma procentelor.") }
        return R(rezultat: x.fel == "bani" ? bani(v, x.simbol) : s(v), pasi: pasi)
    }

    // MARK: Casă, drum, timp

    static func cuvantNumar(_ c: String) -> Double? { ["un": 1, "o": 1, "doua": 2, "doi": 2, "trei": 3, "patru": 4, "cinci": 5][c] ?? Double(c) }
    static func vopsea(_ p: Problema) -> R? {
        guard p.are("vopse|zugrav|lavabil|pereti|tapet"), let g = p.g(#"(\#(N)) ?(?:m )?(?:x|pe|\*|ori) ?(\#(N))"#), let h = p.g(#"inalt\w*(?: de| e| este)? ?(\#(N))|(\#(N)) ?m inalt"#) else { return nil }
        let a = nr(g[1]), b = nr(g[2]), i = nr(h[1].isEmpty ? h[2] : h[1]), arie = 2 * (a + b) * i
        var pasi = ["Pereții: 2 · (\(s(a)) + \(s(b))) · \(s(i)) = \(s(arie)) m² (fără să scazi ușile și ferestrele)"]
        let strat = p.g(#"(un|o|doua|trei|patru|\d) (?:strat|straturi|maini|mana)"#).flatMap { cuvantNumar($0[1]) } ?? 1
        guard let ac = p.g(#"(\#(N)) ?l(?:itru|itri)? (?:la|pentru|acopera|ajunge pentru|ajunge la|/) (\#(N)) ?m"#).map({ nr($0[2]) / nr($0[1]) }) ?? p.g(#"(\#(N)) ?m(?:\^?2|p| patrati)? ?(?:/|pe|cu un|la un|la fiecare) ?l"#).map({ nr($0[1]) }) else { return R(rezultat: "\(s(arie)) m²", pasi: pasi) }
        let l = arie * strat / ac; pasi.append("\(s(arie)) · \(s(strat)) \(strat == 1 ? "strat" : "straturi") / \(s(ac)) m² pe litru = \(s(l)) l"); return R(rezultat: "\(s(l)) l", pasi: pasi)
    }
    static func rotunde(_ p: Problema) -> R? {
        guard p.are("pizza|rotund|diametr"), p.toate("bani").count == 2 else { return nil }
        let d = p.toate("lungime"), c = p.toate("bani"); guard d.count == 2 else { return nil }
        let r = p.are("raza"), a = d.map { .pi * pow($0.v * 100 / (r ? 1 : 2), 2) }, u = zip(c, a).map { $0.v / $1 * 100 }, b = u[0] <= u[1] ? 0 : 1
        return R(rezultat: "Cea de \(s(d[b].n)) \(d[b].simbol) e mai avantajoasă", pasi: (0..<2).map { "\(s(d[$0].n)) \(d[$0].simbol): aria π·r² ≈ \(s(a[$0], 0)) cm² cu \(bani(c[$0].v, c[$0].simbol)), deci \(bani(u[$0], c[$0].simbol)) la 100 cm²" } + ["Aria crește cu pătratul diametrului: de \(s(max(a[0], a[1]) / min(a[0], a[1]), 2)) ori mai multă."])
    }
    static func drum(_ p: Problema) -> R? {
        guard let c = p.una("consum"), let d = p.toate("lungime").first(where: { $0.simbol == "km" && !(($0.n == 100) && p.toate("lungime").count > 1) }) else { return nil }
        let l = d.n * c.n / 100; let pas = "Combustibil: \(s(d.n)) · \(s(c.n)) / 100 = \(s(l)) l"
        guard let pr = p.una("lei/l")?.n ?? p.una("bani")?.v else { return R(rezultat: "\(s(l)) l", pasi: [pas]) }
        var pasi = [pas, "\(s(l)) · \(s(pr)) = \(bani(l * pr))"]; if p.are("persoane|prieteni|fiecare"), let n = persoane(p), n > 1 { pasi.append("De persoană: \(bani(l * pr / n))") }
        return R(rezultat: bani(l * pr), pasi: pasi)
    }
    static func curent(_ p: Problema) -> R? {
        guard let w = p.una("putere"), let h = p.g(#"(\#(N)) ?(?:de )?(?:ore|h|ora)\b"#), p.are("kwh|consum|cost|factura|energie|plat") else { return nil }
        let z = p.g(#"(\#(N)) (?:de )?zile"#).map { nr($0[1]) } ?? (p.are("pe luna|lunar|intr-o luna|/luna") ? 30 : 1), e = w.v / 1000 * nr(h[1]) * z
        let pas = "\(s(w.v / 1000)) kW · \(s(nr(h[1]))) h\(z > 1 ? " · \(s(z)) zile" : "") = \(s(e)) kWh"
        guard let pr = p.una("lei/kWh")?.n ?? p.una("bani")?.v else { return R(rezultat: "\(s(e)) kWh", pasi: [pas]) }
        return R(rezultat: bani(e * pr), pasi: [pas, "\(s(e)) · \(s(pr)) = \(bani(e * pr))"])
    }
    static func descarcare(_ p: Problema) -> R? {
        guard let d = p.una("date"), let v = p.una("debit") else { return nil }
        let t = d.v / v.v; return R(rezultat: "≈ \(durata(t))", pasi: ["1 byte = 8 biți: \(s(v.n)) \(v.simbol) = \(s(v.v / 1e6)) MB/s", "\(s(d.v / 1e6)) MB / \(s(v.v / 1e6)) MB/s = \(s(t)) s", "În practică durează mai mult, pentru că viteza variază."])
    }
    static func medie(_ p: Problema) -> R? {
        guard p.are(#"\bnot[ae]|\bmedi[ae]"#), !p.are(#"\b\#(NL) (?:de )?note\b"#), p.m.allSatisfy({ $0.fel == "" || $0.n <= 10 }) else { return nil }
        let tinta = p.g(#"\bmedi[ae](?: finala| generala)?(?: de| sa fie| la|:| sa iasa)? ?(?:de )?(?:minim |cel putin )?(\#(N))"#).map { nr($0[1]) }
        var v = p.m.map(\.n).filter { $0 >= 1 && $0 <= 10 }
        if let t = tinta, p.are("trebui|nevoie|iau|iei|sa am|obtin") {
            guard let i = v.lastIndex(of: t) else { return nil }; v.remove(at: i); guard !v.isEmpty else { return nil }
            let n = Double(v.count + 1), x = n * t - v.reduce(0, +), pas = ["\(s(n)) · \(s(t)) − (\(v.map { s($0) }.joined(separator: " + "))) = \(s(x))"]
            return x > 10 ? R(rezultat: "Nu ajunge o singură notă", pasi: pas + ["Ar fi nevoie de \(s(x)), mai mult decât 10."]) : R(rezultat: x <= 1 ? "Orice notă" : "Nota \(s(x))", pasi: pas)
        }
        guard tinta == nil || p.are("media notelor|media aritmetica"), v.count >= 2, v.count == p.m.count else { return nil }
        let m = v.reduce(0, +) / Double(v.count); return R(rezultat: s(m, 2), pasi: ["(\(v.map { s($0) }.joined(separator: " + "))) / \(v.count) = \(s(m, 2))"])
    }
    static func harta(_ p: Problema) -> R? {
        guard p.are("hart|scar"), let g = p.g(#"1 ?[:/] ?(\#(N))"#) else { return nil }
        let k = nr(g[1]), l = p.toate("lungime"); guard let x = l.first else { return nil }
        if x.simbol == "km" || x.simbol == "m" { let h = x.v / k; return R(rezultat: "\(s(h * 100)) cm pe hartă", pasi: ["\(s(x.n)) \(x.simbol) / \(s(k)) = \(s(h * 100)) cm"]) }
        let r = x.v * k; return R(rezultat: r >= 1000 ? "\(s(r / 1000)) km" : "\(s(r)) m", pasi: ["1 cm pe hartă = \(s(k / 100)) m în teren", "\(s(x.n)) \(x.simbol) · \(s(k)) = \(s(r)) m"])
    }

    /// Diferența față de ora universală iarna și felul în care locul trece la ora de vară.
    static let fusuri: [(String, String, Double, Character)] = {
        var r: [(String, String, Double, Character)] = []
        func f(_ o: Double, _ v: Character, _ n: String) { for x in n.split(separator: ",") { let a = x.split(separator: "="); r.append((String(a[0]), String(a.count > 1 ? a[1] : a[0].capitalized[...]), o, v)) } }
        f(2, "e", "bucuresti=București,romania=România,iasi=Iași,cluj,timisoara=Timișoara,constanta=Constanța,chisinau=Chișinău,atena,grecia,sofia,helsinki,kiev,vilnius,riga,cairo,tel aviv=Tel Aviv,ierusalim")
        f(1, "e", "paris,berlin,roma,madrid,barcelona,viena,budapesta,praga,bruxelles,amsterdam,zurich,geneva,varsovia,stockholm,oslo,copenhaga,belgrad,milano,munchen=München,frankfurt,italia,spania,franta=Franța,germania,austria,ungaria,polonia,elvetia=Elveția,belgia,olanda,suedia,norvegia,danemarca")
        f(0, "e", "londra,anglia,marea britanie=Marea Britanie,dublin,irlanda,lisabona,portugalia,edinburgh"); f(0, "n", "reykjavik,islanda,accra,utc=UTC,gmt=GMT"); f(1, "n", "lagos,alger,tunis"); f(2, "n", "johannesburg,cape town=Cape Town")
        f(3, "n", "moscova,istanbul,turcia,doha,riad,nairobi,bagdad"); f(4, "n", "dubai,abu dhabi=Abu Dhabi,baku,tbilisi"); f(5, "n", "karachi,maldive,taskent=Tașkent"); f(5.5, "n", "delhi,new delhi=New Delhi,mumbai,india"); f(6, "n", "dhaka")
        f(7, "n", "bangkok,thailanda,hanoi,vietnam,jakarta,phuket"); f(8, "n", "beijing,shanghai,china,hong kong=Hong Kong,singapore,manila,kuala lumpur=Kuala Lumpur,taipei,bali,perth"); f(9, "n", "tokyo,tokio=Tokyo,japonia,osaka,kyoto,seul,seoul=Seul,coreea de sud=Coreea de Sud")
        f(10, "s", "sydney,melbourne,canberra"); f(10, "n", "brisbane"); f(12, "s", "auckland,wellington"); f(-3, "n", "brasilia,sao paulo=São Paulo,rio de janeiro=Rio de Janeiro,buenos aires=Buenos Aires,argentina")
        f(-5, "a", "new york=New York,washington,boston,miami,toronto,ottawa,montreal,atlanta,philadelphia"); f(-6, "a", "chicago,houston,dallas"); f(-6, "n", "mexico city=Mexico City"); f(-7, "a", "denver"); f(-8, "a", "los angeles=Los Angeles,san francisco=San Francisco,seattle,vancouver,las vegas=Las Vegas,california"); f(-10, "n", "honolulu,hawaii"); f(-5, "n", "lima,bogota")
        return r.sorted { $0.0.count > $1.0.count }
    }()
    static func locuri(_ p: Problema) -> [(String, Double, Int)] {
        var r: [(String, Double, Int)] = [], t = p.t; let vara = p.are(#"\b(?:vara|iulie|august|iunie)\b"#)
        for f in fusuri { while let x = t.range(of: "\\b\(f.0)\\b", options: .regularExpression) { r.append((f.1, f.2 + (f.3 == "s" ? (vara ? 0 : 1) : vara && f.3 != "n" ? 1 : 0), t.distance(from: t.startIndex, to: x.lowerBound))); t.replaceSubrange(x, with: String(repeating: "·", count: f.0.count)) } }
        return r.sorted { $0.2 < $1.2 }
    }
    static func timp(_ p: Problema) -> Double? {   // în minute
        if let g = p.g(#"(\d+) ?(?:h|ore|ora|de ore) ?(?:si )?(?:(\d+) ?(?:de )?(?:min|m\b)|(jumatate))"#) { return Double(g[1])! * 60 + (g[3].isEmpty ? Double(g[2])! : 30) }
        if let g = p.g(#"(\#(N)) ?(?:de )?(?:h|ore|ora)\b"#) { return nr(g[1]) * 60 }
        return p.g(#"(\#(N)) ?(?:de )?min"#).map { nr($0[1]) }
    }
    static func ora(_ m: Double) -> (String, Int) { let x = Int(m.rounded()), z = Int(floor(Double(x) / 1440)), r = x - z * 1440; return ("\(r / 60):" + String(format: "%02d", r % 60), z) }
    static func ore(_ p: Problema) -> R? {
        let r = try! NSRegularExpression(pattern: #"\b([01]?\d|2[0-3]):([0-5]\d)\b|\bora ([01]?\d|2[0-3])\b(?![:.])"#), ns = p.t as NSString
        let h = r.matches(in: p.t, range: NSRange(location: 0, length: ns.length)).map { x -> Double in x.range(at: 1).length > 0 ? Double(ns.substring(with: x.range(at: 1)))! * 60 + Double(ns.substring(with: x.range(at: 2)))! : Double(ns.substring(with: x.range(at: 3)))! * 60 }
        guard let st = h.first else { return nil }
        func zi(_ z: Int) -> String { z == 0 ? "" : z == 1 ? ", a doua zi" : z == -1 ? ", cu o zi înainte" : ", după \(z) zile" }
        let l = locuri(p), sezon = p.are(#"\b(?:vara|iulie|august|iunie)\b"#) ? "ora de vară" : "ora de iarnă"
        func u(_ d: Double) -> String { let a = abs(d); return "UTC" + (d < 0 ? "−" : "+") + s(a) }
        if h.count == 2, l.isEmpty { let d = h[1] >= h[0] ? h[1] - h[0] : h[1] + 1440 - h[0]; guard p.are("cat|dur|timp") else { return nil }; return R(rezultat: durata(d * 60), pasi: ["De la \(ora(h[0]).0) la \(ora(h[1]).0)\(h[1] < h[0] ? ", a doua zi" : "")"]) }
        guard h.count == 1 else { return nil }
        let d = timp(p)
        if l.count >= 2 {
            let a = l[0], b = l[1], x = ora(st + (d ?? 0) - a.1 * 60 + b.1 * 60)
            return R(rezultat: x.0 + zi(x.1), pasi: (d.map { ["\(ora(st).0) + \(durata($0 * 60)) = \(ora(st + $0).0)\(zi(ora(st + $0).1)), ora din \(a.0)"] } ?? []) + ["\(a.0): \(u(a.1)), \(b.0): \(u(b.1)) (\(sezon)); diferența este de \(s(abs(b.1 - a.1))) h"])
        }
        let d2 = d ?? p.una("lungime").flatMap { l in p.una("viteză").map { l.v / $0.v / 60 } }
        guard let d = d2, d > 0, p.are("cand|la ce ora|ce ora|ajung|termin|sosi|se incheie") || p.are(#"\bcat (?:e|este|va fi|o sa fie|arata|era|a fost)\b[^.?]*\b(?:ceas\w*|ora)\b|\b(?:ceas\w*|ora)\b[^.?]*\b(?:va fi|o sa fie|va arata|arata|era)\b"#) else { return nil }
        // „cât era ceasul acum 20 de minute?”
        if p.are(#"\b(?:acum|cu) (?:\#(N)|o|un|jumatate) ?(?:de )?(?:ore|ora|minute|min|h)\b"#), p.are(#"\bera\b|\ba fost\b"#), !p.are(#"\bpeste\b|\bdupa\b"#) { let x = ora(st - d); return R(rezultat: "Era \(x.0)\(zi(x.1))", pasi: ["\(ora(st).0) − \(durata(d * 60)) = \(x.0)"]) }
        if let g = p.g(#"cu (\#(NL)) (?:ore|ora) (in urma|inapoi|mai putin|inainte|in fata|mai mult|in plus|in minus)"#) {
            let k = nl(g[1]) * (["in urma", "inapoi", "mai putin", "in minus"].contains(g[2]) ? -1 : 1), a = ora(st + d), b = ora(st + d + k * 60)
            return R(rezultat: "\(b.0)\(zi(b.1)), ora locală", pasi: ["\(ora(st).0) + \(durata(d * 60)) = \(a.0)\(zi(a.1)), ora de acasă", "Decalajul: \(k < 0 ? "−" : "+") \(s(abs(k))) h"])
        }
        let x = ora(p.are("trebuie sa (?:fiu|ajung)|ca sa ajung|cand (?:sa )?plec") ? st - d : st + d); return R(rezultat: "La \(x.0)\(zi(x.1))", pasi: ["\(ora(st).0) \(p.are("trebuie sa (?:fiu|ajung)|ca sa ajung|cand (?:sa )?plec") ? "−" : "+") \(durata(d * 60)) = \(x.0)"])
    }
    static let luni = ["ianuarie", "februarie", "martie", "aprilie", "mai", "iunie", "iulie", "august", "septembrie", "octombrie", "noiembrie", "decembrie"]
    static func ziua(_ z: Int, _ l: Int, _ a: Int) -> Int { let y = l <= 2 ? a - 1 : a, e = (y >= 0 ? y : y - 399) / 400, yo = y - e * 400, d = (153 * (l + (l > 2 ? -3 : 9)) + 2) / 5 + z - 1; return e * 146097 + yo * 365 + yo / 4 - yo / 100 + d - 719468 }
    static func zile(_ p: Problema) -> R? {
        guard p.are(#"\bce zi\b|cate zile"#) else { return nil }
        let r = try! NSRegularExpression(pattern: #"\b(\d{1,2}) (\#(luni.joined(separator: "|")))(?: (\d{4}))?\b"#), ns = p.t as NSString
        let d = r.matches(in: p.t, range: NSRange(location: 0, length: ns.length)).map { x in (Int(ns.substring(with: x.range(at: 1)))!, luni.firstIndex(of: ns.substring(with: x.range(at: 2)))! + 1, x.range(at: 3).length > 0 ? Int(ns.substring(with: x.range(at: 3))) : nil) }
        guard let a = d.first, d.allSatisfy({ (1...31).contains($0.0) }) else { return nil }
        if d.count == 2, p.are("cate zile") { let an = a.2 ?? d[1].2 ?? 2025; var k = ziua(d[1].0, d[1].1, d[1].2 ?? an) - ziua(a.0, a.1, an); if k < 0, d[1].2 == nil { k = ziua(d[1].0, d[1].1, an + 1) - ziua(a.0, a.1, an) }; return R(rezultat: "\(abs(k)) de zile".replacingOccurrences(of: abs(k) < 20 ? " de" : "§", with: ""), pasi: ["De la \(a.0) \(luni[a.1 - 1]) la \(d[1].0) \(luni[d[1].1 - 1])" + (a.2 ?? d[1].2 == nil ? ", într-un an obișnuit (365 de zile)" : "")]) }
        guard d.count == 1, p.are(#"\bce zi\b"#), let an = a.2, an > 1582 else { return nil }
        let n = ziua(a.0, a.1, an), i = ((n % 7) + 11) % 7; return R(rezultat: ["luni", "marți", "miercuri", "joi", "vineri", "sâmbătă", "duminică"][(i + 6) % 7].capitalized, pasi: ["\(a.0) \(luni[a.1 - 1]) \(an), în calendarul gregorian (stil nou)"])
    }

    // MARK: Fizică

    static func miscare(_ p: Problema) -> R? {
        guard p.m.count == 2 else { return nil }
        let d = p.una("lungime"), v = p.una("viteză"), t = p.una("timp"); guard !p.are("accelerat|franeaz|cade|raza") else { return nil }
        if let d, let v, p.are("cat timp|cat dureaza|in cat|cand|cate ore|cate minute") { let x = d.v / v.v; return R(rezultat: durata(x), pasi: ["t = d / v = \(s(d.n)) \(d.simbol) / \(s(v.n)) \(v.simbol)"]) }
        if let v, let t, p.are("distant|cat parcurge|cati km|cati kilometri|cat merge|drum") { let x = v.v * t.v; return R(rezultat: x >= 1000 ? "\(s(x / 1000)) km" : "\(s(x)) m", pasi: ["d = v · t = \(s(v.n)) \(v.simbol) · \(s(t.n)) \(t.simbol)"]) }
        if let d, let t, p.are("vitez") { let x = d.v / t.v; return R(rezultat: "\(s(x)) m/s = \(s(x * 3.6)) km/h", pasi: ["v = d / t = \(s(d.n)) \(d.simbol) / \(s(t.n)) \(t.simbol)"]) }
        return nil
    }
    static func cadere(_ p: Problema) -> R? {
        guard p.are(#"cade\b|cadere|lasat sa cada|arunc\w+ (?:vertical )?(?:in sus|vertical)"#), !p.are("de ce|zapada|ploaie") else { return nil }
        let (g, nume) = p.grav
        if p.are("in sus|vertical in sus"), let v = p.una("viteză") { return R(rezultat: "h = \(s(v.v * v.v / 2 / g)) m, urcă \(s(v.v / g)) s", pasi: ["h = v² / 2g, t = v / g, cu \(nume), fără frecarea cu aerul"]) }
        if let h = p.una("lungime") { let t = (2 * h.v / g).squareRoot(), v = (2 * g * h.v).squareRoot(); return R(rezultat: "t = \(s(t)) s, v = \(s(v)) m/s", pasi: ["t = √(2h/g) = √(2 · \(s(h.v)) / \(s(g))) = \(s(t)) s", "v = √(2gh) = \(s(v)) m/s = \(s(v * 3.6)) km/h", "Cu \(nume), fără frecarea cu aerul."]) }
        if let t = p.una("timp") { return R(rezultat: "h = \(s(g * t.v * t.v / 2)) m, v = \(s(g * t.v)) m/s", pasi: ["h = g·t²/2, v = g·t", "Cu \(nume), fără frecarea cu aerul."]) }
        return nil
    }
    static func rezistente(_ p: Problema) -> R? {
        let r = p.toate("rezistență"), u = p.una("tensiune"), i = p.una("curent"); let ns = p.t as NSString
        func par(_ x: [Double]) -> Double { 1 / x.reduce(0) { $0 + 1 / $1 } }; func su(_ x: [Double]) -> Double { x.reduce(0, +) }
        if r.count >= 2, p.are("paralel|serie|deriva") {
            let pa = ns.range(of: "paralel").location, se = ns.range(of: "serie").location; var rez: Double, pasi: [String]; let v = r.map(\.v), l = v.map { s($0) }
            if pa != NSNotFound, se != NSNotFound, r.count > 2 {
                let k = min(pa, se), a = r.filter { $0.loc < k }.map(\.v), b = r.filter { $0.loc > k }.map(\.v); guard a.count > 1, !b.isEmpty else { return nil }
                let g = pa < se ? par(a) : su(a); rez = pa < se ? su([g] + b) : par([g] + b)
                pasi = ["\(a.map { s($0) }.joined(separator: " și ")) Ω în \(pa < se ? "paralel" : "serie"): \(s(g)) Ω", "Împreună cu \(b.map { s($0) }.joined(separator: ", ")) Ω în \(pa < se ? "serie" : "paralel"): \(s(rez)) Ω"]
            } else if pa != NSNotFound { rez = par(v); pasi = ["1/R = \(l.map { "1/\($0)" }.joined(separator: " + ")), deci R = \(s(rez)) Ω"] } else { rez = su(v); pasi = ["R = \(l.joined(separator: " + ")) = \(s(rez)) Ω"] }
            guard let u else { return R(rezultat: "\(s(rez)) Ω", pasi: pasi) }
            pasi.append("I = U / R = \(s(u.v)) / \(s(rez)) = \(s(u.v / rez)) A"); return R(rezultat: "I = \(s(u.v / rez)) A, R = \(s(rez)) Ω", pasi: pasi)
        }
        let w = p.una("putere"); guard p.m.count == 2 else { return nil }
        if let u, let x = r.first { return R(rezultat: "I = \(s(u.v / x.v)) A", pasi: ["Legea lui Ohm: I = U / R = \(s(u.v)) / \(s(x.v))", "P = U² / R = \(s(u.v * u.v / x.v)) W"]) }
        if let u, let i { return R(rezultat: p.are("putere") ? "P = \(s(u.v * i.v)) W" : "R = \(s(u.v / i.v)) Ω", pasi: ["R = U / I = \(s(u.v / i.v)) Ω", "P = U · I = \(s(u.v * i.v)) W"]) }
        if let i, let x = r.first { return R(rezultat: "U = \(s(i.v * x.v)) V", pasi: ["U = I · R = \(s(i.v)) · \(s(x.v))"]) }
        if let u, let w { return R(rezultat: "I = \(s(w.v / u.v)) A", pasi: ["I = P / U = \(s(w.v)) / \(s(u.v))", "R = U² / P = \(s(u.v * u.v / w.v)) Ω"]) }
        return nil
    }
    static func carnot(_ p: Problema) -> R? {
        guard p.are("carnot|randament"), !p.are("lucru mecanic") else { return nil }
        let k = p.toate("temperatură").map(\.n) + p.toate("grade").map { $0.n + 273.15 }; guard k.count == 2, let c = k.max(), let f = k.min(), c > f else { return nil }
        return R(rezultat: "\(s((1 - f / c) * 100, 1))%", pasi: ["η = 1 − T₂/T₁ = 1 − \(s(f)) / \(s(c)) = \(s(1 - f / c))"] + (p.toate("grade").isEmpty ? [] : ["Temperaturile se trec în kelvini: T = t + 273,15."]))
    }
    static func optica(_ p: Problema) -> R? {
        guard p.are(#"unghi\w* limita|reflexi\w+ total|refracti"#) else { return nil }
        let medii: [(String, Double)] = [("diamant", 2.42), ("sticla", 1.5), ("apa", 1.33), ("gheata", 1.31), ("aer", 1), ("vid", 1)]
        var n = [String: Double](), ordine: [String] = []; for (m, i) in medii { if let g = p.g(#"\b\#(m)\w*(?: ?\(?,? ?(?:cu )?(?:n|indice\w*(?: de refractie)?(?: de)?) ?=? ?(\#(N))\)?)?"#) { n[m] = g[1].isEmpty ? i : nr(g[1]); ordine.append(m) } }
        let liber = p.litera("n"); if n.isEmpty, let liber { n = ["mediu": liber, "aer": 1]; ordine = ["mediu", "aer"] }
        ordine.sort { (p.t as NSString).range(of: $0).location < (p.t as NSString).range(of: $1).location }
        guard ordine.count == 2, let n1 = n[ordine[0]], let n2 = n[ordine[1]] else { return nil }
        if let i = p.g(#"(\#(N)) ?(?:°|de grade|grade)"#).map({ nr($0[1]) }), !p.are("unghi\\w* limita") {
            let r = n1 * sin(i * .pi / 180) / n2; return r > 1 ? R(rezultat: "Reflexie totală", pasi: ["n₁·sin i / n₂ = \(s(r)) > 1, deci raza nu iese."]) : R(rezultat: "r ≈ \(s(asin(r) * 180 / .pi, 1))°", pasi: ["Legea refracției: \(s(n1))·sin \(s(i))° = \(s(n2))·sin r", "sin r = \(s(r))"])
        }
        guard p.are("limita|total") else { return nil }; let a = max(n1, n2), b = min(n1, n2); guard a > b else { return nil }
        return R(rezultat: "≈ \(s(asin(b / a) * 180 / .pi, 1))°", pasi: ["sin l = n₂/n₁ = \(s(b)) / \(s(a)) = \(s(b / a))", "Peste acest unghi, lumina nu mai iese: reflexie totală."])
    }
    static func franare(_ p: Problema) -> R? {
        guard p.are(#"franeaz|franare|se opreste|\bopreste|accelereaz|acceleratia|forta"#), let v = p.una("viteză") else { return nil }
        let m = p.una("masă"), d = p.una("lungime"), t = p.una("timp"), v2 = p.toate("viteză").dropFirst().first
        let v0 = v.v, vf = v2?.v ?? 0, a: Double, pas: String
        if let d, d.v > 0 { a = (v0 * v0 - vf * vf) / 2 / d.v; pas = "a = \(vf == 0 ? "v²" : "(v₀² − v²)") / 2d = \(vf == 0 ? "\(s(v0))²" : "(\(s(v0))² − \(s(vf))²)") / (2 · \(s(d.v))) = \(s(abs(a))) m/s²" } else if let t { a = (v0 - vf) / t.v; pas = "a = Δv / t = \(s(abs(a))) m/s²" } else { return nil }
        guard let m else { return R(rezultat: "a = \(s(abs(a))) m/s²", pasi: [pas]) }
        return R(rezultat: "F = \(s(m.v * abs(a))) N", pasi: [pas, "F = m · a = \(s(m.v)) · \(s(abs(a))) = \(s(m.v * abs(a))) N"] + (a > 0 ? ["Forța este opusă mișcării."] : []))
    }
    static func foton(_ p: Problema) -> R? {
        guard p.are("foton|lungime\\w* de unda"), let l = p.una("lungime"), l.v < 1e-2, !p.are("vitez") else { return nil }
        let e = 6.62607015e-34 * 299_792_458 / l.v, ev = e / 1.602176634e-19; return R(rezultat: "≈ \(s(ev, 2)) eV", pasi: ["E = h·c / λ, cu λ = \(s(l.v * 1e9)) nm, h = 6,626·10⁻³⁴ J·s și c = 3·10⁸ m/s", "E ≈ \(Calcul.scrie(e)) J; 1 eV = 1,602·10⁻¹⁹ J"])
    }
    static func injumatatire(_ p: Problema) -> R? {
        guard p.are("injumatatir"), p.toate("timp").count == 2 else { return nil }
        let t = p.toate("timp"), i = (p.t as NSString).range(of: "injumatatir").location, T = t.min { abs($0.loc - i) < abs($1.loc - i) }!, x = t.first { $0.loc != T.loc }!, n = x.v / T.v, f = pow(0.5, n), m = p.una("masă")
        return R(rezultat: (m.map { "\(s($0.n * f)) \($0.simbol), adică " } ?? "") + (n == n.rounded() && n <= 20 ? "1/\(Int(pow(2, n))) (\(s(f * 100)))%".replacingOccurrences(of: "))%", with: ")").replacingOccurrences(of: ")%", with: "%)") : "\(s(f * 100, 2))%"), pasi: ["Au trecut \(s(x.v)) / \(s(T.v)) = \(s(n)) timpi de înjumătățire".replacingOccurrences(of: "\(s(x.v)) / \(s(T.v))", with: "\(s(x.n)) \(x.simbol) / \(s(T.n)) \(T.simbol)"), "Rămâne (1/2)^\(s(n)) = \(s(f))"])
    }
    static func oscilatii(_ p: Problema) -> R? {
        if p.are("pendul"), let l = p.una("lungime") { let (g, nume) = p.grav, T = 2 * .pi * (l.v / g).squareRoot(); return R(rezultat: "T ≈ \(s(T)) s", pasi: ["T = 2π·√(l/g), cu \(nume)", "Frecvența: \(s(1 / T)) Hz"]) }
        guard p.are("oscil|resort|arc\\b|pulsat"), let m = p.una("masă"), let k = p.una("constantă")?.v ?? p.litera("k") else { return nil }
        let T = 2 * .pi * (m.v / k).squareRoot(); return R(rezultat: "T ≈ \(s(T)) s", pasi: ["T = 2π·√(m/k) = 2π·√(\(s(m.v)) / \(s(k)))", "Frecvența: \(s(1 / T)) Hz"])
    }
    static func energie(_ p: Problema) -> R? {
        guard let m = p.una("masă") else { return nil }
        if p.are("energi\\w+ cinetic"), let v = p.una("viteză") { return R(rezultat: "\(s(m.v * v.v * v.v / 2)) J", pasi: ["E = m·v²/2 = \(s(m.v)) · \(s(v.v))² / 2"]) }
        if p.are("energi\\w+ potential"), let h = p.una("lungime") { let (g, nume) = p.grav; return R(rezultat: "\(s(m.v * g * h.v)) J", pasi: ["E = m·g·h = \(s(m.v)) · \(s(g)) · \(s(h.v)), cu \(nume)"]) }
        if p.are("indice\\w* de masa|\\bimc\\b|\\bbmi\\b"), let h = p.una("lungime") { let i = m.v / h.v / h.v; return R(rezultat: "IMC ≈ \(s(i, 1))", pasi: ["IMC = masa / înălțime² = \(s(m.v)) / \(s(h.v))²", "La adulți, intervalul obișnuit este 18,5-24,9. La copii și adolescenți se folosesc tabele pe vârste."]) }
        if p.are("\\bforta|\\baccelerat"), let a = p.una("accelerație") { return R(rezultat: "F = \(s(m.v * a.v)) N", pasi: ["F = m · a = \(s(m.v)) · \(s(a.v))"]) }
        if p.are("\\baccelerat"), let f = p.una("forță") { return R(rezultat: "a = \(s(f.v / m.v)) m/s²", pasi: ["a = F / m = \(s(f.v)) / \(s(m.v))"]) }
        return nil
    }

    // MARK: Chimie

    static let atomi: [String: Double] = ["H": 1, "He": 4, "Li": 7, "Be": 9, "B": 11, "C": 12, "N": 14, "O": 16, "F": 19, "Ne": 20, "Na": 23, "Mg": 24, "Al": 27, "Si": 28, "P": 31, "S": 32, "Cl": 35.5, "Ar": 40, "K": 39, "Ca": 40, "Ti": 48, "V": 51, "Cr": 52, "Mn": 55, "Fe": 56, "Co": 59, "Ni": 59, "Cu": 64, "Zn": 65, "As": 75, "Br": 80, "Ag": 108, "Cd": 112, "Sn": 119, "I": 127, "Ba": 137, "W": 184, "Pt": 195, "Au": 197, "Hg": 201, "Pb": 207, "Bi": 209, "U": 238]
    /// „Ca(OH)2” → Ca 1, O 2, H 2; nil dacă nu e o formulă.
    static func formula(_ f: String) -> [String: Int]? {
        let c = Array(f.map { "₀₁₂₃₄₅₆₇₈₉".firstIndex(of: $0).map { Character(String("₀₁₂₃₄₅₆₇₈₉".distance(from: "₀₁₂₃₄₅₆₇₈₉".startIndex, to: $0))) } ?? $0 }); var i = 0
        func numar() -> Int { var n = ""; while i < c.count, c[i].isNumber { n.append(c[i]); i += 1 }; return Int(n) ?? 1 }
        func grup() -> [String: Int]? {
            var r: [String: Int] = [:]
            while i < c.count, c[i] != ")" {
                if c[i] == "(" { i += 1; guard let g = grup(), i < c.count, c[i] == ")" else { return nil }; i += 1; let n = numar(); for (k, v) in g { r[k, default: 0] += v * n }; continue }
                guard c[i].isUppercase else { return nil }; var e = String(c[i]); i += 1
                if i < c.count, c[i].isLowercase, atomi[e + String(c[i])] != nil { e.append(c[i]); i += 1 }
                guard atomi[e] != nil else { return nil }; r[e, default: 0] += numar()
            }
            return r.isEmpty ? nil : r
        }
        let r = grup(); return i == c.count ? r : nil
    }
    static func masaMolara(_ f: [String: Int]) -> Double { f.reduce(0) { $0 + atomi[$1.key]! * Double($1.value) } }
    static func jos(_ f: String) -> String { String(f.map { $0.isNumber ? Array("₀₁₂₃₄₅₆₇₈₉")[$0.wholeNumberValue ?? 0] : $0 }) }
    /// Coeficienții întregi cei mai mici, din conservarea atomilor.
    static func echilibreaza(_ st: [[String: Int]], _ dr: [[String: Int]]) -> [Int]? {
        let toate = st + dr, el = Array(Set(toate.flatMap(\.keys))).sorted(), n = toate.count; guard n <= 10, n >= 2 else { return nil }
        var a = el.map { e in toate.enumerated().map { Calcul.Nr(($0.element[e] ?? 0) * ($0.offset < st.count ? 1 : -1)) } }, piv: [Int] = [], l = 0
        for c in 0..<n { guard l < a.count, let p = (l..<a.count).first(where: { !a[$0][c].zero }) else { continue }; a.swapAt(p, l); let d = a[l][c]; for j in 0..<n { a[l][j] = a[l][j] / d }
            for i in a.indices where i != l && !a[i][c].zero { let f = a[i][c]; for j in 0..<n { a[i][j] = a[i][j] - f * a[l][j] } }; piv.append(c); l += 1 }
        guard piv.count == n - 1, let liber = (0..<n).first(where: { !piv.contains($0) }) else { return nil }
        var x = [Calcul.Nr](repeating: Calcul.Nr(1), count: n); for (i, c) in piv.enumerated() { x[c] = Calcul.Nr(-1) * a[i][liber] }
        guard x.allSatisfy({ $0.exact && $0.a > 0 }) else { return nil }
        let m = x.reduce(1) { $0 / Calcul.cmmdc($0, $1.b) * $1.b }, r = x.map { $0.a * (m / $0.b) }, g = r.reduce(0) { Calcul.cmmdc($0, $1) }; return r.map { $0 / g }
    }
    static func reactie(_ q: String) -> ([String], [String])? {
        guard let sg = ["→", "->", "⟶", "=>", "="].first(where: q.contains) else { return nil }
        let p = q.components(separatedBy: sg); guard p.count == 2 else { return nil }
        func f(_ s: String, _ st: Bool) -> [String]? {
            var r: [String] = []; let b = s.components(separatedBy: "+")
            for (i, x) in b.enumerated() { let w = x.split(whereSeparator: { " ,;:?.\n„”\"".contains($0) }).map(String.init); guard let y = (st && i == 0 ? w.last : w.first) else { return nil }; let z = y.replacingOccurrences(of: #"^\d+"#, with: "", options: .regularExpression); guard formula(z) != nil else { return nil }; r.append(z) }
            return r }
        guard let a = f(p[0], true), let b = f(p[1], false) else { return nil }; return (a, b)
    }
    static func scrieReactia(_ a: [String], _ b: [String], _ k: [Int]) -> String { func l(_ f: [String], _ c: ArraySlice<Int>) -> String { zip(f, c).map { ($1 == 1 ? "" : "\($1) ") + jos($0) }.joined(separator: " + ") }; return l(a, k[..<a.count]) + " → " + l(b, k[a.count...]) }
    static func ecuatieChimica(_ p: Problema) -> R? {
        guard p.toate("masă").isEmpty, p.toate("cantitate").isEmpty, let (a, b) = reactie(p.brut), let k = echilibreaza(a.map { formula($0)! }, b.map { formula($0)! }) else { return nil }
        let el = Array(Set((a + b).flatMap { formula($0)!.keys })).sorted()
        return R(rezultat: scrieReactia(a, b, k), pasi: ["Atomi de fiecare parte: " + el.map { e in "\(e) \(zip(a, k).reduce(0) { $0 + (formula($1.0)![e] ?? 0) * $1.1 })" }.joined(separator: ", ")])
    }
    static let substante: [(String, String)] = [("acid sulfuric", "H2SO4"), ("acid clorhidric", "HCl"), ("acid azotic", "HNO3"), ("hidroxid de sodiu", "NaOH"), ("dioxid de carbon", "CO2"), ("carbonat de calciu", "CaCO3"), ("clorura de sodiu", "NaCl"), ("alcool etilic", "C2H6O"), ("alcool metilic", "CH4O"),
        ("acetilena", "C2H2"), ("etanol", "C2H6O"), ("metanol", "CH4O"), ("glucoza", "C6H12O6"), ("hidrogen", "H2"), ("magneziu", "Mg"), ("amoniac", "NH3"), ("benzen", "C6H6"), ("propena", "C3H6"), ("etena", "C2H4"), ("etina", "C2H2"), ("metan", "CH4"), ("propan", "C3H8"), ("pentan", "C5H12"), ("heptan", "C7H16"), ("octan", "C8H18"), ("hexan", "C6H14"), ("butan", "C4H10"), ("etan", "C2H6"), ("carbon", "C"), ("oxigen", "O2"), ("sulf", "S"), ("azot", "N2"), ("apa", "H2O"), ("fier", "Fe"), ("sare", "NaCl"), ("calciu", "Ca"), ("sodiu", "Na"), ("clor", "Cl2")]
    /// Substanțele din text, în ordine, cu locul lor: formule scrise sau nume.
    static func gasite(_ p: Problema) -> [(String, Int)] {
        var r: [(String, Int)] = []; let ns = p.brut as NSString
        try! NSRegularExpression(pattern: #"(?<![\w'])(?:[A-Z][a-z]?\d*|\((?:[A-Z][a-z]?\d*)+\)\d*)+(?!\w)"#).enumerateMatches(in: p.brut, range: NSRange(location: 0, length: ns.length)) { x, _, _ in let f = ns.substring(with: x!.range); if formula(f) != nil, f.contains(where: \.isNumber) || f.count > 2 { r.append((f, x!.range.location)) } }
        var t = p.t; for (n, f) in substante { while let x = t.range(of: "\\b\(n)(?:ul|ului|a|ei|i)?\\b", options: .regularExpression) { r.append((f, t.distance(from: t.startIndex, to: x.lowerBound))); t.replaceSubrange(x, with: String(repeating: "·", count: t.distance(from: x.lowerBound, to: x.upperBound))) } }
        return r.sorted { $0.1 < $1.1 }
    }
    static func stoechiometrie(_ p: Problema) -> R? {
        guard let d = p.una("masă") ?? p.una("cantitate") ?? p.una("volum") else { return nil }
        var a: [String], b: [String]; let g = gasite(p)
        guard let x = g.first(where: { $0.1 > d.loc })?.0, let fx = formula(x) else { return nil }
        if let r = reactie(p.brut) { (a, b) = r } else {
            guard p.are(#"\bard|\bars|arder|combust"#), Set(fx.keys).isSubset(of: ["C", "H", "O", "S", "Mg"]), x != "O2", x != "CO2" else { return nil }
            a = [x, "O2"]; b = []; if fx["C"] != nil { b.append("CO2") }; if fx["H"] != nil { b.append("H2O") }; if fx["S"] != nil { b.append("SO2") }; if fx["Mg"] != nil { b.append("MgO") }
        }
        guard let y = g.first(where: { $0.0 != x && (a + b).contains($0.0) })?.0, let i = (a + b).firstIndex(of: x), let j = (a + b).firstIndex(of: y), let k = echilibreaza(a.map { formula($0)! }, b.map { formula($0)! }) else { return nil }
        let mx = masaMolara(fx), my = masaMolara(formula(y)!), n = d.fel == "masă" ? d.v * 1000 / mx : d.fel == "volum" ? d.v / 22.4 : d.n, ny = n * Double(k[j]) / Double(k[i])
        let volum = p.are("volum|cati litri|cati l\\b"), moli = p.are("cati moli|numarul de moli")
        return R(rezultat: volum ? "\(s(ny * 22.4)) l \(jos(y)) (c.n.)" : moli ? "\(s(ny)) moli \(jos(y))" : "\(s(ny * my)) g \(jos(y))", pasi: [scrieReactia(a, b, k), "\(jos(x)): \(d.fel == "masă" ? "\(s(d.v * 1000)) / \(s(mx)) = " : d.fel == "volum" ? "\(s(d.v)) / 22,4 = " : "")\(s(n)) \(n == 1 ? "mol" : "moli")", "\(jos(y)): \(s(ny)) moli · \(volum ? "22,4 l/mol" : "\(s(my)) g/mol") = \(s(volum ? ny * 22.4 : ny * my)) \(volum ? "l" : "g")"])
    }
    static func mase(_ p: Problema) -> R? {
        let g = gasite(p); guard let x = g.first?.0, let f = formula(x) else { return nil }; let M = masaMolara(f)
        let calc = "M(\(jos(x))) = " + f.sorted { $0.key < $1.key }.map { $0.value == 1 ? s(atomi[$0.key]!) : "\($0.value)·\(s(atomi[$0.key]!))" }.joined(separator: " + ") + " = \(s(M)) g/mol"
        if p.are("mas\\w+ mol|masa molecular") { return R(rezultat: "\(s(M)) g/mol", pasi: [calc]) }
        if p.are("moli"), let m = p.una("masă") { return R(rezultat: "\(s(m.v * 1000 / M)) \(m.v * 1000 / M == 1 ? "mol" : "moli")", pasi: [calc, "n = m / M = \(s(m.v * 1000)) / \(s(M))"]) }
        if p.are("masa|cate grame|cat cantar"), let n = p.una("cantitate") { return R(rezultat: "\(s(n.n * M)) g", pasi: [calc, "m = n · M = \(s(n.n)) · \(s(M))"]) }
        return nil
    }
    static func ph(_ p: Problema) -> R? {
        guard p.are(#"\bph"#), let c0 = Calcul.gaseste(#"(\#(N)) ?(?:M\b|mol/l|mol/L|molar)|10\^?-(\d+) ?(?:M|mol)"#, p.brut).map({ $0[1].isEmpty ? pow(10, -Double($0[2])!) : nr($0[1]) }), c0 > 0, c0 <= 10 else { return nil }
        let k: [(String, Double)] = [("hcl", 1), ("clorhidric", 1), ("hno3", 1), ("azotic", 1), ("hbr", 1), ("h2so4", 2), ("sulfuric", 2), ("naoh", -1), ("koh", -1), ("hidroxid de sodiu", -1), ("hidroxid de potasiu", -1), ("ba(oh)2", -2), ("ca(oh)2", -2)]
        guard let x = k.first(where: { p.t.contains($0.0) }) else { return nil }
        func v(_ c: Double) -> Double { let i = (c + (c * c + 4e-14).squareRoot()) / 2, pH = -Foundation.log10(i); return x.1 > 0 ? pH : 14 - pH }
        let c = c0 * abs(x.1), nume = x.1 > 0 ? "[H⁺]" : "[HO⁻]"; var pasi = ["Se ionizează complet: \(nume) = \(Calcul.scrie(c, zecimale: 8)) mol/l", x.1 > 0 ? "pH = −lg [H⁺] = \(s(v(c), 2))" : "pOH = −lg [HO⁻], pH = 14 − pOH = \(s(v(c), 2))"]
        if let d = p.g(#"dilu\w*[^\d]*(?:de )?(\#(N)) (?:de )?ori"#).map({ nr($0[1]) }) { pasi.append("După diluare de \(s(d))\(d >= 20 ? " de" : "") ori: \(nume) = \(Calcul.scrie(c / d, zecimale: 8)) mol/l"); return R(rezultat: "pH = \(s(v(c), 2)), apoi \(s(v(c / d), 2))", pasi: pasi) }
        return R(rezultat: "pH = \(s(v(c), 2))", pasi: pasi)
    }
    static func gaze(_ p: Problema) -> R? {
        guard p.are("\\bgaz|volum|conditii normale|c\\.n"), let n = p.una("cantitate"), p.are("volum|cati litri") else { return nil }
        let cn = p.are("conditii normale|c\\.n"), T = p.una("grade").map { $0.n + 273.15 } ?? p.una("temperatură")?.n ?? 273.15, pr = p.una("presiune")?.v ?? 101325
        guard cn || p.una("grade") != nil || p.una("temperatură") != nil || p.una("presiune") != nil else { return nil }
        let V = n.n * 8.314462618 * T / pr * 1000; return R(rezultat: "≈ \(s(V, 1)) l", pasi: ["V = n·R·T / p, cu n = \(s(n.n)) mol, T = \(s(T)) K și p = \(s(pr)) Pa"] + (abs(T - 273.15) < 0.2 && abs(pr - 101325) < 1 ? ["La 0 °C și 1 atm, un mol ocupă 22,4 l."] : []))
    }

    // MARK: Biologie

    static func incrucisare(_ p: Problema) -> R? {
        let r = try! NSRegularExpression(pattern: #"(?<![A-Za-z])((?:[A-Za-z]{2}){1,4})(?![A-Za-z])"#), ns = p.brut as NSString
        let g = r.matches(in: p.brut, range: NSRange(location: 0, length: ns.length)).map { ns.substring(with: $0.range) }.filter { x in let c = Array(x); return stride(from: 0, to: c.count, by: 2).allSatisfy { c[$0].lowercased() == c[$0 + 1].lowercased() } && Set(x.lowercased()).count == c.count / 2 }
        guard g.count >= 2, p.brut.range(of: #"\#(g[0])\s*(?:x|X|×|\*|cu|si|și)\s*\#(g[1])"#, options: .regularExpression) != nil, g[0].lowercased() == g[1].lowercased(), g[0].contains(where: \.isUppercase) || g[1].contains(where: \.isUppercase), g[0].count > 2 || p.are("incruci|gen|fenotip|probab|urmas|descend|parint| x ") else { return nil }
        func perechi(_ x: String) -> [String] { let c = Array(x); return stride(from: 0, to: c.count, by: 2).map { String([c[$0], c[$0 + 1]].sorted()) } }   // majuscula întâi
        let a = perechi(g[0]), b = perechi(g[1]); let gene = zip(a, b).map { x, y -> [String: Int] in var r: [String: Int] = [:]; for i in x { for j in y { r[String([i, j].sorted()), default: 0] += 1 } }; return r }
        func fr(_ n: Int, _ d: Int) -> String { let k = max(1, Calcul.cmmdc(n, d)); return n == d ? "1 (100%)" : "\(n / k)/\(d / k) (\(s(Double(n) / Double(d) * 100, 2))%)" }
        let tot = Int(pow(4, Double(gene.count)))
        if let c = g.dropFirst(2).first(where: { $0.lowercased() == g[0].lowercased() }) {
            let t = perechi(c), pr = zip(gene, t).map { $0[$1] ?? 0 }; return R(rezultat: fr(pr.reduce(1, *), tot), pasi: ["Genele sunt independente, deci probabilitățile se înmulțesc:"] + zip(t, pr).map { "\($0): \(fr($1, 4))" })
        }
        let gt = gene.map { $0.sorted { $0.key < $1.key }.map { "\($0.key) \(fr($0.value, 4))" }.joined(separator: ", ") }
        let dom = gene.map { $0.filter { $0.key.first!.isUppercase }.values.reduce(0, +) }; var fen = [1]; for d in dom { fen = fen.flatMap { d == 4 ? [$0 * 1] : d == 0 ? [$0] : [$0 * d, $0 * (4 - d)] } }; let c = fen.reduce(0, Calcul.cmmdc)
        return R(rezultat: gene.count == 1 ? gt[0] : "Raport fenotipic \(fen.map { String($0 / max(1, c)) }.joined(separator: " : "))", pasi: gene.count == 1 ? ["Raport fenotipic: \(fen.map { String($0 / max(1, c)) }.joined(separator: " : "))"] : gt)
    }
    static func legatDeX(_ p: Problema) -> R? {
        guard p.are("hemofil|daltonis|legat\\w* de x|x-linkat"), let m = p.g(#"(?:mama|femeie|sotie)\s*(?:este |e )?(?:cu genotip )?(purtatoare|sanatoasa|bolnava|hemofilic|daltonista|normala)"#), let f = p.g(#"(?:tata|barbat|sot)\s*(?:este |e )?(sanatos|bolnav|hemofilic|daltonist|normal)"#) else { return nil }
        let mm = m[1] == "purtatoare" ? 1 : ["sanatoasa", "normala"].contains(m[1]) ? 0 : 2, ff = ["sanatos", "normal"].contains(f[1]) ? 0 : 1
        let b = mm * 50, fb = ff == 1 ? mm * 50 : 0, fp = ff == 1 ? 100 - fb : mm * 50
        return R(rezultat: "Băieți: \(b)% bolnavi. Fete: \(fb == 0 ? "niciuna bolnavă" : "\(fb)% bolnave"), \(fp)% purtătoare", pasi: ["Gena bolii este recesivă, pe cromozomul X. Băieții primesc X de la mamă, fetele câte un X de la fiecare părinte.", "Pentru fiecare copil, indiferent de sex, riscul de a fi bolnav este \(s(Double(b + fb) / 2))%."])
    }
    static let codoni: [String: String] = {
        let n = ["Phe", "Phe", "Leu", "Leu", "Ser", "Ser", "Ser", "Ser", "Tyr", "Tyr", "STOP", "STOP", "Cys", "Cys", "STOP", "Trp", "Leu", "Leu", "Leu", "Leu", "Pro", "Pro", "Pro", "Pro", "His", "His", "Gln", "Gln", "Arg", "Arg", "Arg", "Arg", "Ile", "Ile", "Ile", "Met", "Thr", "Thr", "Thr", "Thr", "Asn", "Asn", "Lys", "Lys", "Ser", "Ser", "Arg", "Arg", "Val", "Val", "Val", "Val", "Ala", "Ala", "Ala", "Ala", "Asp", "Asp", "Glu", "Glu", "Gly", "Gly", "Gly", "Gly"]
        let b = Array("UCAG"); var r: [String: String] = [:]; for i in 0..<64 { r[String([b[i / 16], b[i / 4 % 4], b[i % 4]])] = n[i] }; return r
    }()
    static func adn(_ p: Problema) -> R? {
        guard p.are(#"\badn|\barn"#), let g = Calcul.gaseste(#"([35])?['’′]?\s*-?\s*\b([ACGTU]{3,})\b"#, p.brut.replacingOccurrences(of: "([ACGTU]{3})[ -](?=[ACGTU]{3})", with: "$1", options: .regularExpression)) else { return nil }
        let x = g[2]; guard !(x == "ADN" || x == "ARN") else { return nil }
        let mesager = x.contains("U") || p.are(#"arn ?m\w*\s*:?\s*[35]?['’]?-? ?[acgu]{3}"#) && !x.contains("T"), cod = p.are("codificatoare|codanta|netranscris|sens\\b")
        let pereche: [Character: Character] = ["A": "U", "T": "A", "C": "G", "G": "C"]
        var m = mesager ? x : cod ? x.replacingOccurrences(of: "T", with: "U") : String(x.map { pereche[$0]! })
        if !mesager, !cod, g[1] == "5" { m = String(m.reversed()) } else if (mesager || cod), g[1] == "3" { m = String(m.reversed()) }
        let c = Array(m); let aa = stride(from: 0, to: c.count - 2, by: 3).map { codoni[String(c[$0..<($0 + 3)])]! }
        return R(rezultat: "\(mesager ? "" : "ARNm 5′-\(m)-3′; ")\(aa.joined(separator: "-"))", pasi: [mesager ? "Se citește în triplete, de la 5′ la 3′." : cod ? "Catena codificatoare are aceeași secvență ca ARNm, cu U în loc de T." : "ARNm este complementar și antiparalel cu catena matriță: A-U, T-A, C-G, G-C.", "Codoni: " + stride(from: 0, to: c.count - 2, by: 3).map { String(c[$0..<($0 + 3)]) }.joined(separator: " ")])
    }

    // MARK: Informatică și numărare

    static func complement(_ p: Problema) -> R? {
        guard p.are(#"complement\w* (?:fata de|la|de) (?:2|doi)"#), let g = p.g(#"(?<![\d\w])(-?\d+)\b(?! ?bit)"#), let v = Int(g[1]) else { return nil }
        let b = p.g(#"(\d+) ?(?:de )?bi[tț]"#).flatMap { Int($0[1]) } ?? 8; guard (2...62).contains(b), v >= -(1 << (b - 1)), v < 1 << (b - 1) else { return R(rezultat: "Nu încape", pasi: ["Pe \(b) biți se pot scrie numere între −\(1 << (min(b, 62) - 1)) și \((1 << (min(b, 62) - 1)) - 1)."]) }
        func w(_ x: Int) -> String { let s = String(x, radix: 2); return String(repeating: "0", count: b - s.count) + s }
        if v >= 0 { return R(rezultat: w(v), pasi: ["Un număr pozitiv se scrie în binar, completat cu 0 până la \(b) biți."]) }
        let r = (1 << b) + v; return R(rezultat: w(r), pasi: ["\(-v) în binar: \(w(-v))", "Biții inversați: \(w((1 << b) - 1 + v))", "Plus 1: \(w(r))"])
    }
    static func numarare(_ p: Problema) -> R? {
        // grafuri și arbori cu n noduri numerotate
        if p.are("nodur|varfur"), p.are("cati|cate"), p.m.count == 1, let n = p.m.first?.n, n >= 1, n <= 30, n == n.rounded(), !p.are("grad|binar|frunz|componente|regulat|izolat") {
            let k = Int(n)
            if p.are("arbor"), p.are("etichetat|diferit|distinct|exista|formeaza|numerotat"), !p.are("muchi"), k >= 2 { return R(rezultat: Calcul.scrie(pow(n, n - 2)), pasi: ["Formula lui Cayley, pentru noduri numerotate: n^(n − 2)", "\(k)^\(k - 2) = \(Calcul.scrie(pow(n, n - 2)))"]) }
            if p.are("muchi"), p.are("arbor") { return R(rezultat: "\(k - 1)", pasi: ["Un arbore cu n noduri are n − 1 muchii."]) }
            if p.are("muchi"), p.are("graf\\w* complet") { return R(rezultat: "\(k * (k - 1) / 2)", pasi: ["n(n − 1)/2 = \(k) · \(k - 1) / 2"]) }
            if p.are("grafuri neorientate"), k <= 11 { let e = k * (k - 1) / 2; return R(rezultat: Calcul.scrie(pow(2, Double(e))), pasi: ["Muchii posibile: \(k) · \(k - 1) / 2 = \(e)", "Fiecare muchie există sau nu: 2^\(e)"]) }
        }
        if p.are("cautar\\w+ binar"), p.are("comparat|pasi|cate|cat"), let n = p.m.map(\.n).max(), n >= 1 { let k = Int(floor(log2(n))) + 1; return R(rezultat: "Cel mult \(k)", pasi: ["⌊log₂ n⌋ + 1 = ⌊\(s(log2(n), 2))⌋ + 1 = \(k)", "La fiecare pas rămâne cel mult jumătate din elemente."]) }
        if let g = p.g(#"cate numere(?: naturale)?(?: pare| impare)?(?: sunt)?(?: exista)?(?: au)?(?: de)?(?: exact)? (\d+|doua|trei|patru|cinci|sase) cifre"#), !p.are("pare|impare|divizib|suma|formate"), let k = Int(g[1]) ?? ["doua": 2, "trei": 3, "patru": 4, "cinci": 5, "sase": 6][g[1]], k >= 1, k <= 15 {
            if p.are("distinct|diferite") { guard k <= 10 else { return R(rezultat: "0", pasi: ["Există doar 10 cifre."]) }; let f = [9] + (0..<(k - 1)).map { 9 - $0 }; return R(rezultat: Calcul.scrie(Double(f.reduce(1, *))), pasi: ["Prima cifră nu poate fi 0: 9 variante. Apoi câte una mai puțin.", f.map(String.init).joined(separator: " · ") + " = \(Calcul.scrie(Double(f.reduce(1, *))))"]) }
            if p.are("palindrom") { let e = (k + 1) / 2 - 1; return R(rezultat: Calcul.scrie(9 * pow(10, Double(e))), pasi: ["Se aleg doar primele \(e + 1) cifre: 9 · 10\(Calcul.sus(e))"]) }
            if p.are(#"cifre\W*$"#) { return R(rezultat: Calcul.scrie(9 * pow(10, Double(k - 1))), pasi: ["9 · 10\(Calcul.sus(k - 1))"]) }
        }
        if p.are("zar"), let g = p.g(#"(exact|cel putin|cel mult|mai mare (?:decat|ca)|mai mica (?:decat|ca)|egala cu|minimum|maximum|de)? ?(\d+)\W*$"#), p.are("suma"), let t = Int(g[2]) {
            let n = p.g(#"(\d+|doua|trei|patru|cinci) (?:de )?zaruri"#).flatMap { cuvantNumar($0[1]) }.map(Int.init) ?? 2; guard (1...8).contains(n) else { return nil }
            var d = [0: 1]; for _ in 0..<n { var e: [Int: Int] = [:]; for (k, v) in d { for f in 1...6 { e[k + f, default: 0] += v } }; d = e }
            let bun: (Int) -> Bool = switch g[1] { case "cel putin", "minimum": { $0 >= t }; case "cel mult", "maximum": { $0 <= t }; case let x where x.hasPrefix("mai mare"): { $0 > t }; case let x where x.hasPrefix("mai mica"): { $0 < t }; default: { $0 == t } }
            let f = d.filter { bun($0.key) }.values.reduce(0, +), tot = d.values.reduce(0, +), k = max(1, Calcul.cmmdc(f, tot))
            return R(rezultat: "\(f / k)/\(tot / k) ≈ \(s(Double(f) / Double(tot) * 100, 2))%", pasi: ["Cazuri favorabile: " + d.filter { bun($0.key) }.sorted { $0.key < $1.key }.prefix(6).map { "suma \($0.key) în \($0.value)" }.joined(separator: ", "), "\(f) din \(tot) cazuri posibile"])
        }
        if let g = p.g(#"(\d+) (?:de )?(?:monede|aruncari|ori)\b"#), p.are("moned|banul"), let n = Int(g[1]), n <= 40, let h = p.g(#"(exact|cel putin|cel mult)? ?(\d+) (?:de )?(?:steme|stema|ban|capete)"#), let k = Int(h[2]), k <= n {
            func c(_ k: Int) -> Double { (0..<k).reduce(1) { $0 * Double(n - $1) / Double($1 + 1) }.rounded() }
            let f = (h[1] == "cel putin" ? Array(k...n) : h[1] == "cel mult" ? Array(0...k) : [k]).reduce(0) { $0 + c($1) }, t = pow(2, Double(n)); return R(rezultat: "\(s(f / t * 100, 2))%", pasi: ["\(Calcul.scrie(f)) din 2\(Calcul.sus(n)) = \(Calcul.scrie(t)) cazuri"])
        }
        if let g = p.g(#"cate anagrame (?:are|ale|se pot forma din|pentru)\W*(?:cuvantul(?:ui)?|literele cuvantului)?\W*([a-z]{2,18})\W*$"#) {
            func f(_ n: Int) -> Double { (1...max(1, n)).reduce(1.0) { $0 * Double($1) } }
            let l = Dictionary(grouping: g[1], by: { $0 }).mapValues(\.count).filter { $0.value > 1 }, r = l.reduce(f(g[1].count)) { $0 / f($1.value) }; return R(rezultat: Calcul.scrie(r), pasi: ["\(g[1].count)!" + (l.isEmpty ? "" : " / (" + l.sorted { $0.key < $1.key }.map { "\($0.value)!" }.joined(separator: "·") + ")") + " = \(Calcul.scrie(r)), cu tot cu cuvântul însuși"])
        }
        if let g = p.g(#"in cate (?:moduri|feluri) (?:se pot|pot) (?:fi )?(?:aseza|aranja|ordona|asezat|sta|aranjat)\w* (\d+)"#), let n = Int(g[1]), n <= 20 { let r = (1...max(1, n)).reduce(1.0) { $0 * Double($1) }; return p.are("cerc|masa rotunda") ? R(rezultat: Calcul.scrie(r / Double(n)), pasi: ["La masa rotundă: (n − 1)! = \(n - 1)!"]) : R(rezultat: Calcul.scrie(r), pasi: ["Permutări: P = \(n)! = \(Calcul.scrie(r))"]) }
        return nil
    }

    // MARK: Regula de trei

    static func regulaDeTrei(_ p: Problema) -> R? {
        guard p.m.count == 3, p.are(#"\bcat|\bcati|\bcate|\?"#), !p.are(#"%|la suta|dobanda|viteza medie|probabil"#), p.t.contains(where: \.isLetter) else { return nil }
        let a = p.m[0], b = p.m[1], c = p.m[2]
        func fel(_ x: Marime) -> String { x.fel.isEmpty ? Text.radacina(x.simbol) : x.fel }
        func ok(_ x: Marime, _ y: Marime) -> Bool { !fel(x).isEmpty && fel(x) == fel(y) }
        let gol = c.simbol.isEmpty || c.fel.isEmpty && !ok(c, a) && !ok(c, b)
        guard !ok(a, b), p.toate("grade").count < 2, !(p.are(#"\bde la\b.*\bla\b"#) && p.m.contains { $0.fel == "viteză" }) else { return nil }
        let (x, y): (Marime, Marime)
        if ok(c, a) || gol && c.simbol.isEmpty && p.are(#"(?:pentru|la|cu|fac|au|costa|platesc|iau|pe|cumpar|vin) \#(Int(c.n))\W*$"#) { (x, y) = (a, b) } else if ok(c, b) { (x, y) = (b, a) } else { return nil }
        guard x.v > 0, y.v > 0, c.v > 0 else { return nil }
        let oameni = p.are(#"\b(?:oameni|persoane|prieteni|elevi|tarani|mesteri|angajati|frati|colegi|baieti)\b"#) && p.are(#"\b(?:sapa|termina|fac|face|construi\w*|zugrav\w*|vopsesc|culeg|munc\w*|lucr\w*|ridica|monteaza|curata|repara|descarca|gata)\b"#) && !p.are("consum|mananc|bea|beau")
        let invers = (p.are("muncitor|robinet|pomp|zugrav|utilaj|excavat|tractoa|instalat") || oameni) && y.fel == "timp" || x.fel == "viteză" && y.fel == "timp" || p.are("(?:hrana|provizii|mancare) (?:pentru|ajung)") && y.fel == "timp"
        let cv = c.simbol.isEmpty ? c.n : c.v, xv = c.simbol.isEmpty ? x.n : x.v, r = invers ? y.n * xv / cv : y.n * cv / xv
        let u = y.simbol, rot = y.fel == "bani" ? bani(r, u) : "\(s(r)) \(u)"
        return R(rezultat: rot, pasi: [invers ? "Invers proporțional: mai mult înseamnă mai puțin timp." : "Direct proporțional (regula de trei simplă).", "\(s(y.n)) · \(s(invers ? xv : cv)) / \(s(invers ? cv : xv)) = \(s(r)) \(u)"])
    }
}
