import Foundation

/// Tipuri de exerciții din programa de gimnaziu și liceu, plus poarta care oprește un rezultat de alt fel decât cel cerut.
/// Fiecare regulă descrie un tip de problemă și cere toate datele; altfel întoarce nil.
enum Liceu {
    typealias R = RezultatCalcul
    static let N = Probleme.N, NL = Probleme.NL, F = #"-?\d+(?:[.,]\d+)?(?: ?/ ?\d+)?"#
    static func s(_ d: Double, _ z: Int? = nil) -> String { Probleme.s(d, z) }
    static func nr(_ x: String) -> Double { Probleme.nr(x) }
    /// „1/27”, „-2,5”
    static func fr(_ x: String) -> Double { let k = x.replacingOccurrences(of: " ", with: "").split(separator: "/").map { nr(String($0)) }; return k.count == 2 ? k[0] / k[1] : k.first ?? .nan }
    static func val(_ d: Double) -> String { Analiza.exact(d).map { x in x.contains("√") || x.contains("π") || x.contains("/") ? "\(x) ≈ \(s(d))" : x } ?? s(d) }
    static func cmmdc(_ a: Int, _ b: Int) -> Int { b == 0 ? abs(a) : cmmdc(b, a % b) }
    static func fractie(_ a: Int, _ b: Int) -> String { let d = max(1, cmmdc(a, b)); return b / d == 1 ? "\(a / d)" : "\(a / d)/\(b / d)" }
    static func comb(_ n: Int, _ k: Int) -> Double { k < 0 || k > n ? 0 : (0..<k).reduce(1.0) { $0 * Double(n - $1) / Double($1 + 1) } }

    struct Text1 {
        let brut: String, t: String, p: Probleme.Problema
        init(_ q: String) {
            p = Probleme.Problema(q); brut = p.brut
            t = Probleme.schimba(p.t.replacingOccurrences(of: "–", with: "-").replacingOccurrences(of: "→", with: "->"), #"\b(doi|doua|trei|patru|cinci|sase|sapte|opt|noua|zece)\b(?= [a-z])"#) { g in Probleme.numerale[g[1]].map { String(Int($0)) } }
        }
        func g(_ r: String) -> [String]? { Calcul.gaseste(r, t) }
        func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        func toate(_ r: String) -> [[String]] { Probleme.toateGrupurile(r, t) }
    }

    static func rezolva(_ q: String) -> R? {
        guard q.count < 400, q.contains(where: \.isNumber) || Text.faraDiacritice(q).lowercased().range(of: #"poligon|triunghi|patrulater|gon\b|numere consecutive|ieri|alaltaieri|poimaine|jumatat|jumate|treim|\bzar|\bmonede?\b|presiunea|cuvant|electron|cifre|atomi|kilowat|an bisect|intr-un an|are un an|masa molar|procentul de"#, options: .regularExpression) != nil else { return nil }
        var t = q; for (i, c) in "⁰¹²³⁴⁵⁶⁷⁸⁹".enumerated() { t = t.replacingOccurrences(of: String(c), with: "^\(i)") }; t = t.replacingOccurrences(of: #"(\^\d+)\^(\d)"#, with: "$1$2", options: .regularExpression)
        let x = Text1(t)
        for f in [conditii, capcane, algebra3, geometrie3, liceu3, fizica3, functii2, numarare, algebra, numere, functii, geometrie2, geometrie, probabilitati, fizica2, fizica, chimie2, chimie, cuvinte, cuvinte2] { if let r = f(x) { return r } }
        return nil
    }

    // MARK: Algebră

    static func algebra(_ x: Text1) -> R? {
        // „logaritm în baza 3 din 1/27”
        if let g = x.g(#"\blog(?:aritm(?:ul)?)? ?(?:in baza|de baza|_)? ?(\d+(?:[.,]\d+)?|1/\d+) (?:din|de|al lui) \(?(\d+/\d+|\d+[.,]\d+)\)?\W*$"#) {
            let b = fr(g[1]), a = fr(g[2]); guard b > 0, b != 1, a > 0 else { return nil }; let v = Foundation.log(a) / Foundation.log(b); let r = (v * 1e9).rounded() / 1e9
            return R(rezultat: val(r), pasi: ["\(g[1])^(\(s(r))) = \(g[2])"])
        }
        // „suma 1 + 1/2 + 1/3”: doar o expresie
        if let g = x.g(#"^\W*(?:cat (?:e|este) |calculeaza )?suma (?:lui )?([\d(√][-+*/().,\d ]*[+][-+*/().,\d ]*\d\)?)\W*$"#), !g[1].contains("..") { return Calcul.rezolva(g[1]) }
        // ecuații trigonometrice de bază
        if let g = x.g(#"(?<![\dx*·+-] )(?<![\dx*·+-])(\d+ ?[*·]? ?)?\b(sin|cos|tg|tan)\(? ?(?:(\d+) ?[*·]? ?)?x\)? ?= ?(-?)(?:(\d+(?:[.,]\d+)?)(?: ?/ ?(\d+))?|(?:radical(?: din)?|√|sqrt) ?\(?(\d)\)?(?: ?/ ?(\d))?)(?! ?[*x+])"#) {
            let c0 = g[1].isEmpty ? 1 : nr(g[1].trimmingCharacters(in: CharacterSet(charactersIn: " *·"))), ori = Double(g[3]) ?? 1, g = [g[0], g[2], "x"] + g.dropFirst(4)
            let u = g[4].isEmpty ? (nr(g[6]).squareRoot() / (g[7].isEmpty ? 1 : nr(g[7]))) : nr(g[4]) / (g[5].isEmpty ? 1 : nr(g[5])), a = (g[3] == "-" ? -u : u) / c0
            if g[1] == "sin" || g[1] == "cos", abs(a) > 1 { return R(rezultat: "Nu are soluții reale", pasi: ["\(g[1]) x este mereu între −1 și 1."]) }
            let b = g[1] == "sin" ? asin(a) : g[1] == "cos" ? acos(a) : atan(a); guard let e = Analiza.exact(b) ?? (b == 0 ? "0" : nil) else { return nil }
            if ori > 1 {   // sin 2x = a: se rezolvă pentru 2x, apoi se împarte
                func im(_ v: Double) -> String { Analiza.exact(v / ori) ?? s(v / ori) }; func per(_ k: Double) -> String { let v = k / ori; return v == 1 ? "kπ" : (Analiza.exact(v * .pi) ?? s(v * .pi)).replacingOccurrences(of: "π", with: "kπ") }
                let sol = g[1] == "sin" ? (abs(abs(a) - 1) < 1e-12 ? ["x = \(im(b)) + \(per(2))"] : ["x = \(im(b)) + \(per(2))", "x = \(im(.pi - b)) + \(per(2))"]) : g[1] == "cos" ? (b == 0 ? ["x = \(per(2))"] : ["x = ±\(im(b)) + \(per(2))"]) : ["x = \(im(b)) + \(per(1))"]
                return R(rezultat: sol.joined(separator: " sau ") + ", k întreg", pasi: ["Întâi pentru \(s(ori))x: \(g[1]) \(s(ori))x = \(f(a)), o soluție este \(e)", "Apoi se împarte la \(s(ori))."])
            }
            let doi = 2 * Double.pi, toate: [Double] = g[1] == "sin" ? [b, .pi - b] : g[1] == "cos" ? [b, -b] : [b, b + .pi]
            if x.are(#"\[ ?0 ?[,;] ?2 ?(?:\*|·)? ?(?:pi|π) ?[\])]|\[ ?0 ?[,;] ?360"#) {
                let sol = Set(toate.map { y -> Double in var z = y.truncatingRemainder(dividingBy: doi); if z < -1e-12 { z += doi }; return (z * 1e9).rounded() / 1e9 }).sorted()
                return R(rezultat: sol.map { "x = " + (Analiza.exact($0) ?? s($0)) }.joined(separator: " și "), pasi: ["O soluție: x = \(e)", g[1] == "sin" ? "sin(π − x) = sin x" : g[1] == "cos" ? "cos(−x) = cos x" : "tangenta are perioada π"])
            }
            return R(rezultat: g[1] == "sin" ? (a == 0 ? "x = kπ, k întreg" : abs(a) == 1 ? "x = \(e) + 2kπ, k întreg" : "x = (−1)ᵏ·(\(e)) + kπ, k întreg") : g[1] == "cos" ? "x = ±\(e) + 2kπ, k întreg" : "x = \(e) + kπ, k întreg", pasi: ["O soluție: x = \(e)", "Între 0 și 2π se iau doar valorile lui k care dau unghiuri în interval."])
        }
        // „100 împărțit la 1/2”: fracția e un singur număr
        if let g = x.g(#"^(?:cat (?:e|este|face|fac) )?(\#(F)) (?:impartit|împărțit|supra) (?:la )?(\d+) ?/ ?(\d+)\W*$"#) { let v = fr(g[1]) * nr(g[3]) / nr(g[2]); return R(rezultat: val(v), pasi: ["Împărțirea la o fracție e înmulțire cu inversa ei: \(g[1]) · \(g[3])/\(g[2]) = \(s(v))"]) }
        // părți din părți: „3/4 din 2/3 din 60”, „jumătate din jumătate din 100”
        let P = #"(?:\d+/\d+|\d+(?:[.,]\d+)? ?%|(?:o |un )?(?:jumatate|jumate|treime|sfert|cincime|zecime)|\d (?:treimi|sferturi|cincimi|zecimi))"#
        if let g = x.g(#"((?:\#(P) din ){2,})(\#(N)) ?([a-z€]*)\W*$"#) {
            var v = nr(g[2]), pasi: [String] = []
            for q in Probleme.toateGrupurile("(\(P)) din ", g[1]).reversed() { let z = parte(q[1]); let v0 = v; v *= z; pasi.append("\(q[1]) din \(s(v0)) = \(s(v))") }
            return R(rezultat: s(v) + (g[3].isEmpty ? "" : " " + g[3]), pasi: pasi)
        }
        // puterile lui i
        if let g = x.g(#"(?:^|\s)i ?\^ ?\(?(\d+)\)?\W*$"#), let n = Int(g[1]) { return R(rezultat: ["1", "i", "−1", "−i"][n % 4], pasi: ["Puterile lui i se repetă din 4 în 4: i, −1, −i, 1.", "\(n) = 4 · \(n / 4) + \(n % 4)"]) }
        // discriminantul cu parametru: x² − mx + 9 = 0, soluție dublă
        if x.are("dubla|egale|unica|o singura solutie|discriminant(?:ul)? (?:nul|zero|0)|confundate"), let g = x.g(#"(\d*)x\^2 ?([+-]) ?(\d*)m\*?x ?([+-]) ?(\d+) ?= ?0"#) {
            let a = g[1].isEmpty ? 1 : nr(g[1]), k = g[3].isEmpty ? 1 : nr(g[3]), c = (g[4] == "-" ? -1 : 1) * nr(g[5]), d = 4 * a * c / (k * k); let ec = "Δ = \(k == 1 ? "" : s(k * k))m² − \(s(4 * a * c)) = 0"
            return d < 0 ? R(rezultat: "Pentru niciun m real", pasi: [ec]) : R(rezultat: d == 0 ? "m = 0" : "m = ±\(Analiza.exact(d.squareRoot()) ?? s(d.squareRoot()))", pasi: ["Soluție dublă înseamnă Δ = 0.", ec])
        }
        // partea întreagă și partea fracționară
        if let g = x.g(#"\bpartea (intreaga|fractionara) (?:din|a lui|a numarului|pentru) ?(\#(F))"#) { let v = fr(g[2]), i = floor(v); return g[1] == "intreaga" ? R(rezultat: s(i).replacingOccurrences(of: "-", with: "−"), pasi: ["Cel mai mare întreg care nu depășește numărul: \(s(i)) ≤ \(s(v)) < \(s(i + 1))"]) : R(rezultat: s(v - i), pasi: ["\(s(v)) − (\(s(i))) = \(s(v - i))"]) }
        // fracții periodice
        if let g = x.g(#"(\d+)[.,](\d*)\((\d+)\)"#), let i = Int(g[1]), let per = Int(g[3]), g[2].count + g[3].count < 10 {
            let a = Int(g[2]) ?? 0, z = Int(pow(10, Double(g[2].count))), n = Int(pow(10, Double(g[3].count))) - 1, sus = (i * z + a) * n + per, jos = z * n
            return R(rezultat: fractie(sus, jos), pasi: ["\(g[1]),\(g[2])(\(g[3])) = \(sus)/\(jos)", "La numitor: \(g[3].count == 1 ? "un 9" : "\(g[3].count) de 9") pentru perioadă\(g[2].isEmpty ? "" : ", apoi câte un 0 pentru cifrele neperiodice")."])
        }
        // suma primilor n termeni ai unei progresii date prin primii ei termeni
        if let g = x.g(#"suma primi?(?:lor|i) (\d+) (?:de )?(?:termeni|numere)[^\d-]*(-?\d+(?:[.,]\d+)?) ?[,;] ?(-?\d+(?:[.,]\d+)?) ?[,;] ?(-?\d+(?:[.,]\d+)?)"#), let n = Int(g[1]), n > 0, n < 1000 {
            let a = nr(g[2]), b = nr(g[3]), c = nr(g[4])
            if abs(b - a - (c - b)) < 1e-9 { let r = b - a, u = a + Double(n - 1) * r; return R(rezultat: s(Double(n) * (a + u) / 2), pasi: ["Progresie aritmetică, r = \(s(r)); a\(n) = \(s(u))", "S = n(a₁ + aₙ)/2 = \(n) · (\(s(a)) + \(s(u))) / 2"]) }
            if a != 0, b != 0, abs(b / a - c / b) < 1e-9 { let r = b / a, v = r == 1 ? a * Double(n) : a * (pow(r, Double(n)) - 1) / (r - 1); return R(rezultat: s(v), pasi: ["Progresie geometrică, q = \(s(r))", "S = b₁(qⁿ − 1)/(q − 1) = \(s(a)) · (\(s(r))^\(n) − 1) / \(s(r - 1))"]) }
        }
        // sume cu „…”: se vede tipul progresiei din primii termeni, iar capătul e ultimul scris
        if let g = x.g(#"(\d+(?:/\d+)?) ?\+ ?(\d+(?:/\d+)?) ?\+ ?(?:(\d+(?:/\d+)?) ?\+ ?)?(?:\.{2,}|…) ?\+ ?(\d+(?:/\d+)?)(?! ?[\^+])"#) {
            let a = fr(g[1]), b = fr(g[2]), c = g[3].isEmpty ? Double.nan : fr(g[3]), u = fr(g[4])
            if !g[3].isEmpty, abs(b / a - c / b) < 1e-9, b != a {
                let r = b / a, n = (Foundation.log(u / a) / Foundation.log(r)).rounded() + 1; guard n > 2, n < 200, abs(a * pow(r, n - 1) - u) < 1e-9 * max(1, u) else { return nil }
                let v = a * (pow(r, n) - 1) / (r - 1)
                if r < 1, g[4].hasPrefix("1/"), let d = Int(g[4].dropFirst(2)), d < 1_000_000_000 { let sus = (v * Double(d)).rounded(); if abs(sus / Double(d) - v) < 1e-12 { return R(rezultat: "\(fractie(Int(sus), d)) ≈ \(s(v))", pasi: ["Progresie geometrică cu rația \(fractieDin(r)) și \(Int(n)) termeni", "S = b₁(1 − qⁿ)/(1 − q)"]) } }
                return R(rezultat: s(v), pasi: ["Progresie geometrică cu rația \(fractieDin(r)) și \(Int(n)) termeni", "S = b₁(qⁿ − 1)/(q − 1)"])
            }
            if g[3].isEmpty || abs(b - a - (c - b)) < 1e-9, b > a, u > b { let r = b - a, n = (u - a) / r + 1; guard abs(n - n.rounded()) < 1e-9 else { return nil }; return R(rezultat: s(n * (a + u) / 2), pasi: ["Progresie aritmetică cu rația \(s(r)) și \(s(n)) termeni", "S = n(a₁ + aₙ)/2 = \(s(n)) · (\(s(a)) + \(s(u))) / 2"]) }
        }
        return nil
    }
    static func fractieDin(_ d: Double) -> String { for n in 1...50 { let k = d * Double(n); if abs(k - k.rounded()) < 1e-9 { return fractie(Int(k.rounded()), n) } }; return s(d) }
    static func parte(_ x: String) -> Double {
        if x.contains("/") { return fr(x) }; if x.hasSuffix("%") { return nr(x.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)) / 100 }
        let k = Double(x.split(separator: " ").first.map(String.init) ?? "") ?? 1
        return k * (x.contains("jum") ? 0.5 : x.contains("trei") ? 1 / 3.0 : x.contains("sfert") ? 0.25 : x.contains("cinc") ? 0.2 : 0.1)
    }

    // MARK: Numere

    static func numere(_ x: Text1) -> R? {
        // „for i in range(2, 10, 3): print(i)”
        if let g = x.g(#"\bfor ([a-z]\w*) in range\( ?(-?\d+) ?(?:, ?(-?\d+) ?)?(?:, ?(-?\d+) ?)?\) ?: ?print\( ?\1 ?(?:(\*\*|[*+-]) ?(\d+) ?)?\)\W*$"#), let a = Int(g[2]) {
            let jos = g[3].isEmpty ? 0 : a, sus = Int(g[3]) ?? a, pas = Int(g[4]) ?? 1; guard pas != 0 else { return nil }; let v = Array(stride(from: jos, to: sus, by: pas).prefix(60)), k = Int(g[6]) ?? 0
            func f(_ i: Int) -> Double { switch g[5] { case "*": Double(i * k); case "**": pow(Double(i), Double(k)); case "+": Double(i + k); case "-": Double(i - k); default: Double(i) } }
            return R(rezultat: v.isEmpty ? "Nu afișează nimic" : v.map { s(f($0)) }.joined(separator: ", "), pasi: ["range(\(jos), \(sus), \(pas)) merge de la \(jos) din \(pas) în \(pas) și se oprește înainte de \(sus).", "print pune fiecare valoare pe un rând nou."])
        }
        if x.are(#"zerouri"#), let g = x.g(#"(\d+) ?!"#) ?? x.g(#"(\d+) factorial"#), let n = Int(g[1]) { var k = 0, p = 5; while p <= n { k += n / p; p *= 5 }; return R(rezultat: "\(k) zerouri", pasi: ["Fiecare factor 5 dă un zero: " + sequence(first: 5) { $0 * 5 <= n ? $0 * 5 : nil }.prefix { $0 <= n }.map { "[\(n)/\($0)] = \(n / $0)" }.joined(separator: ", ")]) }
        if x.are("suma|adunate"), let g = x.g(#"\b(\d+) numere (?:naturale |intregi )?(pare |impare )?consecutive( pare| impare)?\b[^\d]*(\d+)"#), let k = Int(g[1]), let t = Int(g[4]), k > 1, k < 50 {
            let pas = g[2].isEmpty && g[3].isEmpty ? 1 : 2, rest = t - pas * k * (k - 1) / 2; guard rest % k == 0, pas == 1 || (rest / k) % 2 == ((g[2] + g[3]).contains("impare") ? 1 : 0) || rest < 0 else { return R(rezultat: "Nu există astfel de numere", pasi: ["Suma a \(k) numere consecutive \(pas == 2 ? (g[2] + g[3]).trimmingCharacters(in: .whitespaces) + " " : "")nu poate fi \(t)."]) }
            let a = rest / k; return R(rezultat: (0..<k).map { String(a + pas * $0) }.joined(separator: ", "), pasi: ["Primul e x: \(k)x + \(pas * k * (k - 1) / 2) = \(t)", "x = \(a)"])
        }
        // „un număr adunat cu dublul lui dă 51”
        if let g = x.g(#"\bnumar(?:ul)? (?:se aduna|adunat|plus|impreuna|si) (?:cu )?(dublul|triplul|jumatatea|sfertul|treimea|patratul) (?:lui|sau)[^\d]*?(\#(N))"#) {
            let t = nr(g[2]); if g[1] == "patratul" { let d = (1 + 4 * t).squareRoot(); return R(rezultat: "\(s((d - 1) / 2)) sau \(s((-d - 1) / 2))", pasi: ["x² + x = \(s(t))"]) }
            let k = ["dublul": 2.0, "triplul": 3, "jumatatea": 0.5, "sfertul": 0.25, "treimea": 1 / 3.0][g[1]]!; return R(rezultat: s(t / (1 + k)), pasi: ["x + \(g[1]) lui = \(s(t))", "x · \(fractieDin(1 + k)) = \(s(t)), deci x = \(s(t / (1 + k)))"])
        }
        // din baza a în baza b
        if let g = x.g(#"\bdin baza (\d+) in baza (\d+)[^\da-f]*(?:numarul |pe )?([\da-f]+)\W*$"#) ?? x.g(#"([\da-f]+) din baza (\d+) in baza (\d+)"#).map({ [$0[0], $0[2], $0[3], $0[1]] }), let a = Int(g[1]), let b = Int(g[2]), (2...16).contains(a), (2...16).contains(b), let v = Int(g[3], radix: a) { return R(rezultat: String(v, radix: b).uppercased(), pasi: ["\(g[3].uppercased()) din baza \(a) = \(v) în baza 10", "\(v) în baza \(b) = \(String(v, radix: b).uppercased())"]) }
        // numere de n cifre cu o proprietate
        if let g = x.g(#"\bcate numere (?:naturale )?(pare |impare )?(?:naturale )?(?:de|cu) (\d+) cifre( distincte| diferite)?( pare| impare)?(?=[^,]*$)"#), let n = Int(g[2]), n >= 1, n <= 7, !x.are("suma|divizib|multipl|folosind|formate|cifrele|incep|termin|prim") {
            let fel = (g[1] + g[4]).trimmingCharacters(in: .whitespaces), dist = !g[3].isEmpty, jos = n == 1 ? 0 : Int(pow(10, Double(n - 1)))
            var k = 0; for v in jos..<Int(pow(10, Double(n))) { if fel == "pare", v % 2 != 0 { continue }; if fel == "impare", v % 2 == 0 { continue }; if dist { var m = 0, y = v, bun = true; repeat { let c = 1 << (y % 10); if m & c != 0 { bun = false; break }; m |= c; y /= 10 } while y > 0; if !bun { continue } }; k += 1 }
            return R(rezultat: s(Double(k)), pasi: ["Numărate toate numerele\(fel.isEmpty ? "" : " " + fel) de \(n) \(n == 1 ? "cifră" : "cifre")\(dist ? " cu cifre distincte" : ""), prima cifră nenulă."])
        }
        // anagrame: „câte cuvinte se pot face din literele cuvântului MATE”
        if x.are(#"\bcate (?:cuvinte|anagrame|siruri|aranjari)"#), x.are("liter|anagram"), let g = Calcul.gaseste(#"(?i)\bcuv[âa]ntul(?:ui)?\s+[„"«']?(\p{L}{2,12})[”"»']?"#, x.brut) ?? Calcul.gaseste(#"\b(\p{Lu}{2,12})\b"#, x.brut) {
            let w = Array(g[1].lowercased()), n = w.count; if let k = x.g(#"de (\d+) litere"#).flatMap({ Int($0[1]) }), k != n { return nil }
            let rep = Dictionary(grouping: w) { $0 }.values.map(\.count).filter { $0 > 1 }; func f(_ k: Int) -> Double { (1...max(1, k)).reduce(1.0) { $0 * Double($1) } }
            return R(rezultat: s(f(n) / rep.reduce(1.0) { $0 * f($1) }), pasi: ["\(n) litere: \(n)! = \(s(f(n)))"] + (rep.isEmpty ? [] : ["Literele repetate se împart: \(rep.map { "\($0)!" }.joined(separator: " · "))"]))
        }
        return nil
    }

    // MARK: Funcții

    static func functii(_ x: Text1) -> R? {
        func expr() -> (String, Analiza.E)? {
            guard let g = x.g(#"(?:f ?\(x\) ?= ?|y ?= ?|(?:functi(?:a|ei)|lui) )((?:[-+*/^().,\dx ]|sin|cos|ln|e\^|√)*x(?:[-+*/^().,\dx ]|sin|cos|ln|e\^|√)*)"#) else { return nil }
            var e = g[1].trimmingCharacters(in: CharacterSet(charactersIn: " .,")); while e.filter({ $0 == "(" }).count < e.filter({ $0 == ")" }).count, e.hasSuffix(")") { e.removeLast() }
            return Analiza.citeste(e, "x").map { (e, $0.0) }
        }
        // puncte de extrem
        if !x.are("domeni|imagin"), x.are(#"\bextrem|\bmaxim(?:ul|e|ele)?\b|\bminim(?:ul|e|ele)?\b"#), x.are(#"functi|f ?\(x\)|y ?="#), !x.are(#"\[ ?-?\d|interval"#), let (e, f) = expr() {
            let d = Analiza.deriv(f), r = Analiza.radacini { d.val($0) }; guard f.val(0.3).isFinite || f.val(3).isFinite else { return nil }
            var l: [String] = []; for a in r where f.val(a).isFinite { let st = d.val(a - 1e-4), dr = d.val(a + 1e-4); guard st.isFinite, dr.isFinite else { continue }; if st > 0, dr < 0 { l.append("maxim local în x = \(Analiza.exact(a) ?? s(a)), f = \(Analiza.exact(f.val(a)) ?? s(f.val(a)))") } else if st < 0, dr > 0 { l.append("minim local în x = \(Analiza.exact(a) ?? s(a)), f = \(Analiza.exact(f.val(a)) ?? s(f.val(a)))") } }
            return R(rezultat: l.isEmpty ? "Nu are puncte de extrem" : l.joined(separator: "; "), pasi: ["f(x) = \(Calcul.frumos(e))", "f′(x) = \(Analiza.scrie(d))", "Se rezolvă f′(x) = 0 și se urmărește semnul derivatei."])
        }
        // asimptotele unei funcții raționale
        if x.are("asimptot"), let g = x.g(#"\(?((?:\d*x\^2|\d*x)?(?: ?[+-] ?\d*x(?!\^))?(?: ?[+-] ?\d+)?|\d+)\)? ?/ ?\(((?:\d*x\^2|\d*x)(?: ?[+-] ?\d*x(?!\^))?(?: ?[+-] ?\d+)?)\)"#), let a = coef(g[1]), let b = coef(g[2]) {
            func p(_ k: [Double], _ v: Double) -> Double { (k[0] * v + k[1]) * v + k[2] }
            let rad: [Double] = b[0] != 0 ? { let d = b[1] * b[1] - 4 * b[0] * b[2]; return d < 0 ? [] : Array(Set([(-b[1] - d.squareRoot()) / (2 * b[0]), (-b[1] + d.squareRoot()) / (2 * b[0])])).sorted() }() : b[1] != 0 ? [-b[2] / b[1]] : []
            let ga = a[0] != 0 ? 2 : a[1] != 0 ? 1 : 0, gb = b[0] != 0 ? 2 : 1; var l = rad.filter { abs(p(a, $0)) > 1e-9 }.map { "x = \(fractieDin($0)) (verticală)" }
            if ga <= gb { l.append("y = \(ga < gb ? "0" : fractieDin(gb == 2 ? a[0] / b[0] : a[1] / b[1])) (orizontală)") } else { let m = a[0] / b[1], n = (a[1] - m * b[2]) / b[1]; l.append("y = \(m == 1 ? "" : m == -1 ? "−" : fractieDin(m))x\(n == 0 ? "" : n > 0 ? " + " + fractieDin(n) : " − " + fractieDin(-n)) (oblică)") }
            return R(rezultat: l.joined(separator: "; "), pasi: ["Verticală: numitorul \(Calcul.frumos(g[2])) este zero.", ga <= gb ? "Spre ∞ se compară gradele: \(ga) și \(gb)." : "Gradul de sus e cu 1 mai mare, deci există asimptotă oblică: m = lim f(x)/x, n = lim (f(x) − mx)."])
        }
        // centrul și raza cercului din ecuația generală
        if x.are("cerc"), !x.are("ecuatia cercului cu centrul"), let g = x.g(#"x\^2 ?\+ ?y\^2 ?(?:([+-]) ?(\d+(?:[.,]\d+)?)x)? ?(?:([+-]) ?(\d+(?:[.,]\d+)?)y)? ?(?:([+-]) ?(\d+(?:[.,]\d+)?))? ?= ?(-?\d+(?:[.,]\d+)?)"#) {
            func v(_ i: Int) -> Double { g[i + 1].isEmpty ? 0 : (g[i] == "-" ? -1 : 1) * nr(g[i + 1]) }
            let a = -v(1) / 2, b = -v(3) / 2, r2 = a * a + b * b - v(5) + nr(g[7]); guard r2 > 0 else { return R(rezultat: "Nu este un cerc", pasi: ["r² = \(s(r2)), care nu este pozitiv."]) }
            return R(rezultat: "centrul (\(s(a)); \(s(b))), raza \(val(r2.squareRoot()))", pasi: ["Se formează pătratele: (x − \(s(a)))² + (y − \(s(b)))² = \(s(r2))", "r = √\(s(r2))"])
        }
        // unghiul și produsul scalar al doi vectori
        if x.are("vector"), let g = x.g(#"\( ?(-?\d+(?:[.,]\d+)?) ?[,;] ?(-?\d+(?:[.,]\d+)?) ?\)[^(]*\( ?(-?\d+(?:[.,]\d+)?) ?[,;] ?(-?\d+(?:[.,]\d+)?) ?\)"#) {
            let v = (1...4).map { nr(g[$0]) }, ps = v[0] * v[2] + v[1] * v[3], a = hypot(v[0], v[1]), b = hypot(v[2], v[3]); guard a > 0, b > 0 else { return nil }
            if x.are("produs(?:ul)? scalar") { return R(rezultat: s(ps), pasi: ["\(g[1])·\(g[3]) + \(g[2])·\(g[4]) = \(s(ps))"]) }
            if x.are("unghi") { let u = acos(max(-1, min(1, ps / (a * b)))) * 180 / .pi; return R(rezultat: "\(abs(u - u.rounded()) < 1e-6 ? "" : "≈ ")\(s(u, 2))°", pasi: ["cos α = u·v / (|u|·|v|) = \(s(ps)) / (\(Analiza.exact(a) ?? s(a)) · \(Analiza.exact(b) ?? s(b))) = \(Analiza.exact(ps / (a * b)) ?? s(ps / (a * b)))"]) }
        }
        return nil
    }
    /// Coeficienții lui ax² + bx + c.
    static func coef(_ e: String) -> [Double]? {
        guard let f = Analiza.citeste(e, "x")?.0 else { return nil }; let c = f.val(0), p = f.val(1), m = f.val(-1); guard c.isFinite, p.isFinite, m.isFinite else { return nil }
        let a = (p + m) / 2 - c, b = (p - m) / 2; return abs(f.val(3) - (9 * a + 3 * b + c)) < 1e-9 ? [a, b, c] : nil
    }

    // MARK: Geometrie

    static let poligoane = ["triunghi": 3, "patrulater": 4, "pentagon": 5, "hexagon": 6, "heptagon": 7, "octogon": 8, "nonagon": 9, "eneagon": 9, "decagon": 10, "dodecagon": 12]
    static func geometrie(_ x: Text1) -> R? {
        let n = poligoane.first { x.are("\\b\($0.key)") }?.value ?? x.g(#"poligon\w* (?:convex |regulat )*cu (\d+) (?:de )?laturi"#).flatMap { Int($0[1]) }
        if let n, n > 2, n < 1000 {
            if x.are(#"\bcate diagonale|numarul (?:de )?diagonale"#) { return R(rezultat: "\(n * (n - 3) / 2) diagonale", pasi: ["n(n − 3)/2 = \(n) · \(n - 3) / 2"]) }
            if x.are(#"suma (?:masurilor )?unghiurilor|cat fac unghiurile"#), !x.are("exterior") { return R(rezultat: "\((n - 2) * 180)°", pasi: ["(n − 2) · 180° = \(n - 2) · 180°"]) }
            if x.are("regulat"), x.are(#"unghi"#), !x.are("centr|exterior") { return R(rezultat: "\(s(Double((n - 2) * 180) / Double(n)))°", pasi: ["(n − 2) · 180° / n = \(n - 2) · 180° / \(n)"]) }
        }
        // con: raza și generatoarea
        if x.are(#"\bcon(?:ul|ului)?\b"#), let r = x.g(#"\braz[ae]\w* (?:de |este |e )?(\#(N))"#).map({ nr($0[1]) }), let g = x.g(#"\bgeneratoare\w* (?:de |este |e )?(\#(N))"#).map({ nr($0[1]) }), g > r {
            let h = (g * g - r * r).squareRoot(), u = x.p.una("lungime")?.simbol ?? ""
            if x.are("volum") { let k = r * r * h / 3; return R(rezultat: cuPi(k, u.isEmpty ? "" : " \(u)³"), pasi: ["h = √(g² − r²) = √(\(s(g * g)) − \(s(r * r))) = \(Analiza.exact(h) ?? s(h))", "V = πr²h/3"]) }
            if x.are("inaltime") { return R(rezultat: val(h) + (u.isEmpty ? "" : " " + u), pasi: ["h = √(g² − r²) = √(\(s(g * g)) − \(s(r * r)))"]) }
        }
        // sferă dată prin arie
        if x.are("sfer"), x.are("volum|raza"), let g = x.g(#"\bari[ae]\w* (?:de |este |e )?(\#(N)) ?(?:\*|·)? ?(pi|π)?"#) { let a = nr(g[1]) * (g[2].isEmpty ? .pi : 1) / (g[2].isEmpty ? .pi : 1), r = (g[2].isEmpty ? a / (4 * .pi) : a / 4).squareRoot(); return x.are("volum") ? R(rezultat: cuPi(4 * r * r * r / 3, ""), pasi: ["4πr² = \(g[1])\(g[2].isEmpty ? "" : "π"), deci r = \(s(r))", "V = 4πr³/3"]) : R(rezultat: val(r), pasi: ["4πr² = \(g[1])\(g[2].isEmpty ? "" : "π")"]) }
        // romb cu diagonale
        if x.are(#"\bromb"#), let g = x.g(#"diagonale\w* (?:de |sunt |egale cu )?(\#(N)) ?(?:cm|m)? ?(?:si|,) ?(?:de )?(\#(N)) ?(cm|m)?"#), x.are("perimetr|latur") { let a = nr(g[1]), b = nr(g[2]), l = hypot(a / 2, b / 2), u = g[3].isEmpty ? "" : " " + g[3]; return x.are("perimetr") ? R(rezultat: val(4 * l) + u, pasi: ["l = √((\(s(a))/2)² + (\(s(b))/2)²) = \(val(l))", "P = 4l"]) : R(rezultat: val(l) + u, pasi: ["l = √((\(s(a))/2)² + (\(s(b))/2)²)"]) }
        // teorema cosinusului: două laturi și unghiul dintre ele
        if x.are("triunghi"), x.are("a treia|a 3-a|latur"), let g = x.g(#"laturi\w* (?:de |egale cu )?(\#(N)) ?(?:cm|m)? ?(?:si|,) ?(?:de )?(\#(N)) ?(cm|m)?\b.*?unghi\w* [^\d]{0,30}(\d+(?:[.,]\d+)?) ?(?:°|de grade|grade)"#) {
            let a = nr(g[1]), b = nr(g[2]), u = nr(g[4]) * .pi / 180
            if x.are(#"\bari[ae]\b"#) { let v = a * b * sin(u) / 2; return R(rezultat: val(v), pasi: ["A = a·b·sin C / 2"]) }
            let c2 = a * a + b * b - 2 * a * b * cos(u), c = c2.squareRoot(); return R(rezultat: val(c) + (g[3].isEmpty ? "" : " " + g[3]), pasi: ["Teorema cosinusului: c² = a² + b² − 2ab·cos C", "c² = \(s(a * a)) + \(s(b * b)) − 2·\(s(a))·\(s(b))·\(s((cos(u) * 1e9).rounded() / 1e9)) = \(s((c2 * 1e9).rounded() / 1e9))"])
        }
        // unghiul dintre acele ceasului
        if x.are(#"\bacele|\blimbile"#), x.are("ceas"), let g = x.g(#"\b(\d{1,2})[:.](\d{2})\b"#) ?? x.g(#"\bora (\d{1,2})\b"#).map({ $0 + ["0"] }), let h = Int(g[1]), let m = Int(g[2]) { let u = abs(30 * Double(h % 12) - 5.5 * Double(m)), v = min(u, 360 - u); return R(rezultat: "\(s(v))°", pasi: ["Orarul: \(h % 12) · 30° + \(m) · 0,5° = \(s(30 * Double(h % 12) + 0.5 * Double(m)))°", "Minutarul: \(m) · 6° = \(m * 6)°"]) }
        // câte cuburi încap într-o cutie
        if x.are(#"\bcate (?:cub|cutii mici)"#), let g = x.g(#"(\#(N)) ?(?:cm)? ?(?:x|pe|\*|×) ?(\#(N)) ?(?:cm)? ?(?:x|pe|\*|×) ?(\#(N))"#), let l = x.g(#"(?:latur\w*|muchi\w*) (?:de |egala cu |este )?(\#(N))"#).map({ nr($0[1]) }), l > 0 { let k = (1...3).map { floor(nr(g[$0]) / l + 1e-9) }; return R(rezultat: "\(s(k[0] * k[1] * k[2])) de cuburi", pasi: ["Pe laturi, cu muchia de \(s(l)), încap: \((1...3).map { "\(g[$0])/\(s(l))" }.joined(separator: ", ")), adică \(k.map { s($0) }.joined(separator: " · "))"]) }
        return nil
    }
    static func cuPi(_ k: Double, _ u: String) -> String { if let e = Analiza.exact(k * .pi) { return "\(e)\(u) ≈ \(s(k * .pi))\(u)" }; return "≈ \(s(k * .pi))\(u)" }

    // MARK: Probabilități

    static func probabilitati(_ x: Text1) -> R? {
        if x.are("probabilitat|sansa|sanse") {
            // n încercări la fel: monede, copii, zaruri
            var n: Int?, p = 0.0, d = 1.0, ce = ""
            if let g = x.g(#"\b(\d+) (?:copii|monede)\b"#) ?? x.g(#"moned\w* de (\d+) ori"#) { n = Int(g[1]); d = 2; p = 1; ce = "1/2" }
            else if x.are(#"\bzar"#), let g = x.g(#"\b(\d+) zaruri\b"#) ?? x.g(#"zar\w* de (\d+) ori"#), !x.are("suma|dubla|aceeasi|diferit") { n = Int(g[1]); d = 6; p = 1; ce = "1/6"; if x.are(#"\bpar\b|\bimpar\b"#) { p = 3; ce = "1/2" } else if !x.are(#"\b(?:iasa|cada|pice|obtin|un|de|apara) (?:un |exact )?[1-6]\b"#) { return nil } }
            if let n, n > 0, n < 31 {
                let tot = pow(d, Double(n)), nu = pow(d - p, Double(n))
                func rez(_ sus: Double, _ pas: [String]) -> R { R(rezultat: "\(tot < 1e15 ? fractie(Int(sus), Int(tot)) + " ≈ " : "")\(s(sus / tot * 100, 2))%", pasi: pas) }
                if x.are(#"\bmacar\b|cel putin (?:o|un|1)\b"#) { return rez(tot - nu, ["Contrar: niciodată, cu probabilitatea \(fractie(Int(d - p), Int(d)))^\(n)", "1 − \(s(nu / tot))"]) }
                if let g = x.g(#"\bexact (\d+|o |un )"#) ?? x.g(#"\b(\d+) (?:sa fie |din ei |dintre ei )?(?:fete|baieti|steme|pajuri|capete)"#), let k = g[1].hasPrefix("o") || g[1].hasPrefix("u") ? 1 : Int(g[1]), k <= n { return rez(comb(n, k) * pow(p, Double(k)) * pow(d - p, Double(n - k)), ["C(\(n), \(k)) · (\(ce))^\(k) · (\(fractie(Int(d - p), Int(d))))^\(n - k)", "Combinări: \(s(comb(n, k)))"]) }
                if x.are(#"\bto(?:ti|ate)\b|de fiecare data|ambele|amandou"#) { return rez(pow(p, Double(n)), ["(\(ce))^\(n)"]) }
            }
            // un număr de la a la b, divizibil / par / prim
            if let g = x.g(#"\b(?:de la|intre) (\d+) (?:la|si|pana la) (\d+)\b"#), let a = Int(g[1]), let b = Int(g[2]), b > a, b < 1_000_000 {
                var f: ((Int) -> Bool)?, nume = ""
                if let k = x.g(#"(?:divizibil cu|multiplu (?:de|al lui)) (\d+)"#).flatMap({ Int($0[1]) }), k > 0 { f = { $0 % k == 0 }; nume = "divizibile cu \(k)" } else if x.are(#"\bprim\b"#) { f = { v in v > 1 && !stride(from: 2, through: Int(Double(v).squareRoot()), by: 1).contains { v % $0 == 0 } }; nume = "prime" } else if x.are(#"\bimpar\b"#) { f = { $0 % 2 != 0 }; nume = "impare" } else if x.are(#"\bpar\b"#) { f = { $0 % 2 == 0 }; nume = "pare" } else if x.are("patrat perfect") { f = { let r = Int(Double($0).squareRoot().rounded()); return r * r == $0 }; nume = "pătrate perfecte" }
                if let f { let k = (a...b).filter(f).count; return R(rezultat: "\(fractie(k, b - a + 1)) = \(s(Double(k) / Double(b - a + 1) * 100, 2))%", pasi: ["Numere \(nume): \(k)", "Numere în total: \(b - a + 1)"]) }
            }
        }
        // două mulțimi care se suprapun
        if let g = x.g(#"\bdin (\d+)(?: de)? (?:elevi|persoane|oameni|studenti|angajati|turisti|copii)\b[^\d]*(\d+)[^\d]+(\d+)[^\d]+(\d+)[^\d]*\b(?:amandoua|ambele|si una si alta)\b"#), let t = Int(g[1]), let a = Int(g[2]), let b = Int(g[3]), let ab = Int(g[4]) {
            let cel = a + b - ab; let pas = ["Cel puțin una: \(a) + \(b) − \(ab) = \(cel)"]; guard ab <= min(a, b), cel <= t else { return nil }
            if x.are(#"niciun|nici unul"#) { return R(rezultat: "\(t - cel)", pasi: pas + ["Niciuna: \(t) − \(cel) = \(t - cel)"]) }
            if x.are("cel putin|macar") { return R(rezultat: "\(cel)", pasi: pas) }
            if x.are(#"\bdoar una|exact una|numai una"#) { return R(rezultat: "\(cel - ab)", pasi: pas + ["Doar una: \(cel) − \(ab) = \(cel - ab)"]) }
        }
        return nil
    }

    // MARK: Fizică

    static func fizica(_ x: Text1) -> R? {
        let p = x.p, g0 = p.grav
        // forța rezultantă cu frecare dată în newtoni
        if x.are("acceleratie"), x.are("frec|rezistent"), let m = p.una("masă"), p.toate("forță").count == 2 { let f = p.toate("forță"), a = max(f[0].v, f[1].v), b = min(f[0].v, f[1].v), kg = m.simbol == "g" ? m.n / 1000 : m.simbol == "t" ? m.n * 1000 : m.n; return R(rezultat: "a = \(s((a - b) / kg)) m/s²", pasi: ["Rezultanta: \(s(a)) − \(s(b)) = \(s(a - b)) N", "a = F/m = \(s(a - b)) / \(s(kg))"]) }
        // frecvența unei unde din lungimea de undă
        if x.are("frecvent"), let g = x.g(#"(\#(N)) ?(nm|nanometri|µm|um|μm|mm|cm|m)\b"#), x.are(#"lumin|unda radio|unde radio|electromagnetic|laser|micround|radiati"#) { let k = ["nm": 1e-9, "nanometri": 1e-9, "µm": 1e-6, "μm": 1e-6, "um": 1e-6, "mm": 1e-3, "cm": 1e-2, "m": 1][g[2]]!, f = 3e8 / (nr(g[1]) * k); return R(rezultat: "≈ \(stiint(f)) Hz", pasi: ["ν = c/λ = 3·10⁸ / (\(g[1]) \(g[2]))"]) }
        // resort: F = k·x
        if x.are("resort|arc"), x.are("constanta (?:elastica|de elasticitate|resortului|arcului)"), let f = p.una("forță"), let l = p.una("lungime") { let m = l.n * l.factor; return R(rezultat: "k = \(s(f.v / m)) N/m", pasi: ["k = F/x = \(s(f.v)) / \(s(m)) m"]) }
        // n rezistoare egale, în paralel sau în serie
        if let g = x.g(#"\b(\d+) (?:rezisto\w+|rezistente|becuri)(?: identice| egale)? (?:de|cu|a cate) (?:rezistenta (?:de )?)?(\#(N)) ?(ohmi|ohm|ω|Ω)"#), x.are("paralel|serie"), !x.are("paralel.*serie|serie.*paralel") { let n = nr(g[1]), r = nr(g[2]), par = x.are("paralel"); return R(rezultat: "\(s(par ? r / n : r * n)) Ω", pasi: [par ? "Rezistoare egale în paralel: R/n = \(s(r)) / \(s(n))" : "Rezistoare egale în serie: n·R = \(s(n)) · \(s(r))"]) }
        // Coulomb
        if x.are("sarcin"), x.are("forta"), let d = p.una("lungime") {
            let q = x.toate(#"(\#(N)) ?(µc|μc|uc|microcoulomb\w*|nc|mc)\b"#).map { nr($0[1]) * ($0[2].hasPrefix("n") ? 1e-9 : $0[2] == "mc" ? 1e-3 : 1e-6) }, r = d.n * d.factor
            if q.count == 2, r > 0 { let f = 9e9 * q[0] * q[1] / (r * r); return R(rezultat: "\(s(f)) N", pasi: ["F = k·q₁·q₂/r², k = 9·10⁹ N·m²/C²", "r = \(s(r)) m"]) }
        }
        // condensator
        if x.are("condensator"), let g = x.g(#"(\#(N)) ?(µf|μf|uf|microfara\w*|nf|pf|mf)\b"#), let u = p.una("tensiune") { let c = nr(g[1]) * (g[2].hasPrefix("n") ? 1e-9 : g[2].hasPrefix("p") ? 1e-12 : g[2] == "mf" ? 1e-3 : 1e-6); if x.are("energi") { return R(rezultat: "\(s(c * u.v * u.v / 2)) J", pasi: ["W = C·U²/2 = \(g[1]) \(g[2].hasPrefix("n") ? "nF" : g[2].hasPrefix("p") ? "pF" : "µF") · (\(s(u.v)))² / 2"]) }; if x.are("sarcin") { return R(rezultat: "\(s(c * u.v * 1000)) mC", pasi: ["Q = C·U"]) } }
        // transformator
        if x.are("transformator"), x.are("spire"), let u = p.una("tensiune"), x.are("ce tensiune|tensiunea (?:din|in|la) secundar") { let a = x.g(#"(\d+) (?:de )?(?:spire )?(?:in|la|pe) (?:infasurarea )?primar"#) ?? x.g(#"primar\w*[^\d,]{0,20}(\d+)"#), b = x.g(#"(\d+) (?:de )?(?:spire )?(?:in|la|pe) (?:infasurarea )?secundar"#) ?? x.g(#"secundar\w*[^\d,]{0,20}(\d+) (?:de )?spire"#); if let a, let b { let v = u.v * nr(b[1]) / nr(a[1]); return R(rezultat: "\(s(v)) V", pasi: ["U₂/U₁ = N₂/N₁", "U₂ = \(s(u.v)) · \(b[1]) / \(a[1])"]) } }
        // lentilă subțire
        if x.are("lentil"), x.are("imagine"), let f = x.g(#"(?:focal[ae]\w*|\bf\b) (?:de |este |e |= ?)?(\#(N)) ?(cm|m)\b"#), let o = x.g(#"\b(?:obiect\w*|asezat|la) (?:e |este |se afla |sta |asezat )?(?:la )?(?:o distanta de )?(\#(N)) ?(cm|m)\b(?! ?focal)"#), nr(o[1]) != nr(f[1]) || x.are("divergent") {
            let ff = nr(f[1]) * (x.are("divergent") ? -1 : 1), d = nr(o[1]), i = ff * d / (d - ff); return R(rezultat: "la \(s(abs(i), 2)) \(o[2]) de lentilă, imagine \(i > 0 ? "reală, răsturnată" : "virtuală, dreaptă")", pasi: ["1/f = 1/d + 1/d′ → d′ = f·d/(d − f)", "d′ = \(s(ff)) · \(s(d)) / (\(s(d)) − \(s(ff)))", "Mărirea: \(s(abs(i / d), 2))"]) }
        // aruncare orizontală
        if x.are("orizontal"), x.are(#"arunc|lans"#), let v = p.una("viteză"), let h = p.una("lungime"), x.are("distanta|cat de departe") { let t = (2 * h.v / g0.0).squareRoot(), vv = v.n * (v.simbol == "km/h" ? 1 / 3.6 : 1); return R(rezultat: "\(s(vv * t, 2)) m", pasi: ["Timpul de cădere: t = √(2h/g) = \(s(t, 3)) s (\(g0.1))", "d = v·t = \(s(vv)) · \(s(t, 3))"]) }
        // fierbător: m·c·ΔT = P·t
        if x.are("incalz|fierb"), x.are("cat timp|cat dureaza"), let w = p.una("putere"), let m = p.una("masă") ?? p.una("volum"), let g = x.g(#"de la (\d+)[^\d]*(?:la|pana la) (\d+)"#) { let c = x.g(#"\bc ?= ?(\d+)"#).map { nr($0[1]) } ?? 4185, kg = m.fel == "volum" ? m.n * (m.simbol == "ml" ? 0.001 : 1) : m.simbol == "g" ? m.n / 1000 : m.n, q = kg * c * (nr(g[2]) - nr(g[1])), r = x.g(#"randament\w* (?:de |este )?(\d+)"#).map { nr($0[1]) / 100 } ?? 1, t = q / (w.v * r); return R(rezultat: "\(s(t, 1)) s (\(Probleme.durata(t)))", pasi: ["Q = m·c·ΔT = \(s(kg)) · \(s(c)) · \(s(nr(g[2]) - nr(g[1]))) = \(s(q)) J", "t = Q/P = \(s(q)) / \(s(w.v))\(r < 1 ? " / \(s(r))" : "")"]) }
        // trenul care trece un pod
        if x.are(#"\btren"#), x.are(#"\bpod\w*|\btunel"#), let t = p.una("timp"), p.toate("lungime").count == 2, x.are("viteza") { let l = p.toate("lungime").reduce(0) { $0 + $1.v }, v = l / t.v; return R(rezultat: x.are("km/h") ? "\(s(v * 3.6)) km/h" : "\(s(v)) m/s", pasi: ["Trenul parcurge podul și propria lungime: \(p.toate("lungime").map { s($0.n) }.joined(separator: " + ")) = \(s(l)) m", "v = \(s(l)) / \(s(t.v)) = \(s(v)) m/s = \(s(v * 3.6)) km/h"]) }
        // vânt sau curent: aceeași distanță în cele două sensuri
        if x.are(#"\bvant|\brau(?:l|lui)?\b|\bcurent|\bapei\b|\baval\b"#), !x.are("amper|volt|ohm"), x.are("inapoi|contra|impotriv|in amonte|la intoarcere|se intoarce|intors") {
            var v1: Double?, v2: Double?, pasi: [String] = []
            if let d = p.una("lungime"), d.simbol == "km" { let t = p.toate("timp"); if t.count == 2 { v1 = d.n / (t[0].v / 3600); v2 = d.n / (t[1].v / 3600); pasi = ["\(s(d.n)) / \(s(t[0].v / 3600)) = \(s(v1!)) km/h și \(s(d.n)) / \(s(t[1].v / 3600)) = \(s(v2!)) km/h"] } } else if p.toate("viteză").count == 2 { (v1, v2) = (p.toate("viteză")[0].n, p.toate("viteză")[1].n) }
            if let v1, let v2 { let cu = max(v1, v2), contra = min(v1, v2), curent = x.are(#"viteza (?:are |e |este |a )?(?:vantul|raul|curentul)|viteza (?:vantului|raului|curentului|apei)"#), pu = p.toate("viteză").first?.simbol ?? "km/h"; return R(rezultat: "\(s(curent ? (cu - contra) / 2 : (cu + contra) / 2)) \(pu)", pasi: pasi + [curent ? "Vântul sau apa: (\(s(cu)) − \(s(contra))) / 2" : "Fără vânt sau curent: (\(s(cu)) + \(s(contra))) / 2"]) }
        }
        // două mobile: se apropie sau se depărtează
        if p.toate("viteză").count == 1 || p.toate("viteză").count == 2, let g = x.g(#"\bcu (\#(N)) (?:km/h )?si (\#(N)) ?km/h"#) {
            let v = nr(g[1]) + nr(g[2])
            if x.are("opus|sensuri contrare|se departeaza"), x.are("ce distanta|la ce distanta|cati km"), let t = p.una("timp") { return R(rezultat: "\(s(v * t.v / 3600)) km", pasi: ["Se depărtează cu \(g[1]) + \(g[2]) = \(s(v)) km/h", "\(s(v)) · \(s(t.v / 3600)) h"]) }
            if x.are(#"una spre alta|unul spre altul|una spre cealalta|unul spre celalalt|se intaln"#), x.are("cat timp|cand|cate ore"), let d = p.una("lungime") { return R(rezultat: Probleme.durata(d.v / 1000 / v * 3600), pasi: ["Se apropie cu \(g[1]) + \(g[2]) = \(s(v)) km/h", "\(s(d.v / 1000)) / \(s(v)) = \(s(d.v / 1000 / v)) h"]) }
        }
        // km/h și m/s adunate
        if let g = x.g(#"(\#(N)) ?(km/h|m/s) (plus|minus|\+|-) (\#(N)) ?(km/h|m/s)(?: in (km/h|m/s))?"#), g[2] != g[5] || !g[6].isEmpty { func ms(_ a: String, _ u: String) -> Double { nr(a) / (u == "km/h" ? 3.6 : 1) }; let v = ms(g[1], g[2]) + (["plus", "+"].contains(g[3]) ? 1 : -1) * ms(g[4], g[5]), u = g[6].isEmpty ? "m/s" : g[6]; return R(rezultat: "\(s(u == "m/s" ? v : v * 3.6)) \(u)", pasi: ["\(g[1]) \(g[2]) = \(s(ms(g[1], g[2]))) m/s; \(g[4]) \(g[5]) = \(s(ms(g[4], g[5]))) m/s"]) }
        // legile gazelor, fără numere
        if x.are(#"\bgaz"#), let g = x.g(#"(presiunea|volumul|temperatura)(?: absoluta)?(?: unui gaz| gazului)? (?:se |creste |scade )?(?:de )?(dubleaza|tripleaza|injumatateste|\d+ ori)|(dublez|triplez|injumatatesc) (presiunea|volumul|temperatura)"#), let c = x.g(#"\b(temperatura|presiune|volum)a? constant"#) {
            let ce = g[1].isEmpty ? g[4] : g[1], cum = g[2].isEmpty ? g[3] : g[2], altul = ["presiunea", "volumul", "temperatura"].first { $0.prefix(5) != ce.prefix(5) && $0.prefix(5) != c[1].prefix(5) }; guard let altul, ce.prefix(5) != c[1].prefix(5) else { return nil }
            let inv = c[1].hasPrefix("temp"), sus = !cum.hasPrefix("injum"), k = cum.hasPrefix("tripl") ? "de 3 ori" : "de 2 ori", creste = inv ? !sus : sus, lege = inv ? "p·V este constant (Boyle-Mariotte)" : c[1].hasPrefix("pres") ? "V/T este constant (Gay-Lussac)" : "p/T este constant (Charles)"
            return R(rezultat: "\(altul.prefix(1).uppercased() + altul.dropFirst()) \(k == "de 2 ori" ? (creste ? "se dublează" : "se înjumătățește") : (creste ? "crește " : "scade ") + k)", pasi: ["La \(c[1].hasPrefix("temp") ? "temperatură constantă" : c[1].hasPrefix("pres") ? "presiune constantă" : "volum constant"), \(lege)."])
        }
        return nil
    }
    static func stiint(_ d: Double) -> String { guard d > 0 else { return s(d) }; let e = Int(floor(log10(d))), m = d / pow(10, Double(e)); return "\(s(m, 2))·10" + String(e).map { ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻"][String($0)] ?? "" }.joined() }

    // MARK: Chimie

    static func chimie(_ x: Text1) -> R? {
        let f = Probleme.gasite(x.p); guard let (sub, _) = f.first, let el = Probleme.formula(sub) else { return ioni(x) }
        let M = Probleme.masaMolara(el)
        // „câți atomi / câte molecule sunt în 32 g de O2”
        if x.are(#"\bcat[ie] (?:atomi|molecule)\b"#), let m = x.p.una("masă"), m.simbol == "g", M > 0 { let n = m.n / M, k = x.are("atomi") ? Double(el.values.reduce(0, +)) : 1; return R(rezultat: "≈ \(stiint(n * 6.022e23 * k)) \(x.are("atomi") ? "atomi" : "molecule")", pasi: ["n = \(s(m.n)) / \(s(M)) = \(s(n)) mol", "N = n · 6,022·10²³\(k > 1 ? " · \(s(k)) atomi în moleculă" : "")"]) }
        // „câte grame de apă se formează din 4 g de hidrogen”: tot elementul ajunge în produs
        if x.are("se formeaza|se obtin|rezulta"), !x.are("reactie|→|->|randament"), f.count == 2, let m = x.p.una("masă"), x.t.range(of: #"\b(?:din|prin arderea a) \d"#, options: .regularExpression) != nil {
            let a = f.compactMap { Probleme.formula($0.0) }, i = a.firstIndex { $0.count == 1 }, j = a.firstIndex { $0.count == 2 && $0["O"] != nil }
            if let i, let j, let e = a[i].keys.first, e != "O", let k = a[j][e] { let Me = Probleme.masaMolara([e: 1]), Mp = Probleme.masaMolara(a[j]), v = m.n / (Me * Double(k)) * Mp; return R(rezultat: "\(s(v)) \(m.simbol) \(Probleme.jos(f[j].0))", pasi: ["În M = \(s(Mp)) g/mol de \(Probleme.jos(f[j].0)) sunt \(s(Me * Double(k))) g de \(e)", "\(s(m.n)) / \(s(Me * Double(k))) · \(s(Mp)) = \(s(v)) \(m.simbol)"]) }
        }
        // masa de substanță dintr-o soluție molară
        if x.are("ce masa|cate grame|cat(?:a|e)? "), f.count == 1, M > 0, let g = x.g(#"(\#(N)) ?(ml|l|litri|litru)\b"#), let c = Calcul.gaseste(#"(\d+(?:[.,]\d+)?) ?(?:M\b|mol/l|molar)"#, x.brut) { let v = nr(g[1]) * (g[2] == "ml" ? 0.001 : 1), n = v * nr(c[1]); return R(rezultat: "\(s(n * M)) g \(Probleme.jos(sub))", pasi: ["n = c·V = \(c[1]) · \(s(v)) = \(s(n)) mol", "m = n·M = \(s(n)) · \(s(M))"]) }
        return ioni(x)
    }
    /// „Câți electroni are ionul Ca2+?”
    static func ioni(_ x: Text1) -> R? {
        guard x.are("electron"), let g = Calcul.gaseste(#"\b([A-Z][a-z]?)(\d?)([+-])(?!\w)"#, x.brut), let i = Probleme.elemente.firstIndex(where: { $0.0 == g[1] }) else { return nil }
        let z = i + 1, k = (Int(g[2]) ?? 1) * (g[3] == "+" ? 1 : -1); return R(rezultat: "\(z - k) electroni", pasi: ["\(g[1]) are Z = \(z), deci \(z) electroni ca atom.", k > 0 ? "Ionul pozitiv a cedat \(k)." : "Ionul negativ a primit \(-k)."])
    }

    // MARK: Probleme cu text

    static func cuvinte(_ x: Text1) -> R? {
        let p = x.p, u = p.una("bani")?.simbol ?? ""
        func c(_ v: Double) -> String { u.isEmpty ? s(v) : Probleme.bani(v, u) }
        // invers proporțional
        if x.are("invers proportional"), let g = x.g(#"invers proportional(?:e)? cu (?:numerele )?([\d.,]+(?: ?(?:,|si|;) ?[\d.,]+)+)"#) {
            let k = Probleme.toateGrupurile(#"\d+(?:[.,]\d+)?(?!\d)"#, g[1].replacingOccurrences(of: ", ", with: " ; ")).map { nr($0[0]) }, rest = x.t.replacingOccurrences(of: g[1], with: " "); guard k.count > 1, !k.contains(0), let t = Probleme.Problema(rest).m.filter({ $0.fel == "bani" || $0.fel.isEmpty || $0.fel == "masă" }).map(\.n).max() else { return nil }
            let S = k.reduce(0) { $0 + 1 / $1 }; return R(rezultat: k.map { c(t / $0 / S) }.joined(separator: ", "), pasi: ["Părțile sunt invers proporționale: \(k.map { "k/\(s($0))" }.joined(separator: " + ")) = \(s(t))", "k = \(s(t / S))"])
        }
        // „a X și b Y costă T, un X costă p; cât costă un Y?”
        if let g = x.g(#"\b(\d+(?:[.,]\d+)?) (?:kg de |l de |bilete (?:pentru |de )?)?([a-z]+)\w*(?: [a-z]+)? si (?:cu )?(\d+(?:[.,]\d+)?) (?:kg de |l de |bilete (?:pentru |de )?)?(?:pentru )?([a-z]+)[a-z ]*? (?:costa|fac|valoreaza|au costat|e|este) (\#(N)) ?(?:de )?(?:lei|euro|ron)"#),
           let h = Calcul.gaseste(#"\b(?:un|o|unul|una|1|kilogramul|kg|litrul|biletul)(?: kg| kilogram| l| litru| bilet)?(?: de| pentru)? ?([a-z]*)(?: [a-z]+)? (?:costa|e|este|a costat) (\#(N)) ?(?:de )?(?:lei|euro|ron)"#, x.t.replacingOccurrences(of: g[0], with: " ; ")) {
            let r = { (w: String) in String(Text.radacina(w).prefix(4)) }, A = nr(g[1]), B = nr(g[3]), T = nr(g[5]), pr = nr(h[2]), prim = r(h[1]) == r(g[2]); guard prim || r(h[1]) == r(g[4]), A > 0, B > 0 else { return nil }
            let (na, nb) = prim ? (A, B) : (B, A), v = (T - na * pr) / nb; guard v >= 0 else { return nil }
            return R(rezultat: c(v), pasi: ["\(s(na)) · \(s(pr)) = \(c(na * pr))", "\(s(T)) − \(s(na * pr)) = \(c(T - na * pr))", "\(s(T - na * pr)) / \(s(nb)) = \(c(v))"])
        }
        // prețul de dinainte
        if let q = p.una("procent"), p.toate("procent").count == 1, p.toate("bani").count == 1, let b = p.una("bani"), x.are(#"\b(?:care|cat|ce pret)\b[^.?]*\b(?:era|initial|inainte|avea|fusese)\b"#), let g = x.g(#"\b(dupa|cu) (?:o |un )?(reducer\w*|ieftinir\w*|scumpir\w*|majorar\w*|crester\w*|marir\w*|scader\w*)|\b(s-a (?:scumpit|ieftinit|redus|marit)|a crescut|a scazut)"#) {
            let sc = (g[2] + g[3]).range(of: "reduc|ieftin|scad|scaz|redus", options: .regularExpression) != nil, k = sc ? 1 - q.v : 1 + q.v; guard k > 0 else { return nil }
            return R(rezultat: c(b.v / k), pasi: ["\(s(b.v)) reprezintă \(s(k * 100))% din prețul de dinainte", "\(s(b.v)) / \(s(k)) = \(c(b.v / k))"])
        }
        // „renunț la una”: cât se economisește
        if x.are(#"\b(?:renunt|reduc|las)\b"#), x.are("economis"), let g = x.g(#"(\d+) ([a-z]+) pe zi (?:la|a|de) (\#(N)) ?(?:lei|euro)"#), let h = x.g(#"\brenunt (?:la )?(una|unul|\d+|jumatate|toate|tot)"#), let z = x.g(#"(\d+) (?:de )?zile"#).map({ nr($0[1]) }) ?? (x.are(#"pe an|un an"#) ? 365 : x.are(#"saptaman"#) ? 7 : x.are(#"\blun"#) ? 30 : nil) { let n = nr(g[1]), k = h[1].hasPrefix("un") ? 1 : h[1].hasPrefix("jum") ? n / 2 : h[1].hasPrefix("tot") ? n : nr(h[1]), pr = nr(g[3]); return R(rezultat: c(k * pr * z), pasi: ["Pe zi: \(s(k)) · \(s(pr)) = \(c(k * pr))", "\(s(k * pr)) · \(s(z)) zile = \(c(k * pr * z))"]) }
        // nota împărțită inegal: unul dă o sumă fixă, ceilalți restul
        if let n = x.g(#"\b(\d+) (?:prieteni|persoane|colegi|oameni|frati)"#).map({ nr($0[1]) }), let h = x.g(#"\b(?:unul|una)(?: dintre ei)? (?:plateste|da|pune|contribuie|a dat|a platit) (?:doar |numai |cu )?(\#(N))"#).map({ nr($0[1]) }), x.are("ceilalti|restul|celelalte"), n > 1, let t = p.toate("bani").first(where: { $0.n != h }) { let q = p.una("procent"), tot = t.v * (1 + (q?.v ?? 0)), v = (tot - h) / (n - 1); return R(rezultat: "\(c(v)) fiecare", pasi: (q == nil ? [] : ["Cu \(s(q!.n))%: \(s(t.v)) · \(s(1 + q!.v)) = \(c(tot))"]) + ["\(s(tot)) − \(s(h)) = \(c(tot - h))", "\(s(tot - h)) / \(s(n - 1)) = \(c(v))"]) }
        // cheltuieli pe fracții: „o treime pe haine și un sfert din rest pe cărți”
        let P = #"(?:\d+/\d+|(?:o |un )(?:jumatate|treime|sfert|cincime|zecime)|jumatate|\d (?:treimi|sferturi|cincimi|zecimi))"#
        if x.are(#"cat (?:mai am|imi (?:mai )?ramane|a (?:mai )?ramas|mai are|ii ramane|au ramas)|cati (?:lei|bani) (?:mai|imi)"#), p.m.filter({ $0.fel == "bani" }).count == 1, let b = p.una("bani") {
            let l = x.toate(#"(\#(P))( din rest| din ce (?:a |i-a |mi-a )?ramas| din ce (?:imi |ii )?ramane)?"#); if l.count >= 1, l.count <= 4 { var r = b.v, pasi: [String] = []; for (i, y) in l.enumerated() { let baza = i > 0 && !y[2].isEmpty ? r : b.v, v = parte(y[1]) * baza; r -= v; pasi.append("\(y[1]) din \(s(baza)) = \(c(v)); rămân \(c(r))") }; return r < 0 ? nil : R(rezultat: c(r), pasi: pasi) }
        }
        // „o treime luni și restul de 80 de pagini marți”: întregul
        if let g = x.g(#"(\#(P)) (?:din|de)\b.*\brest(?:ul)? de (\#(N))"#) ?? x.g(#"(\#(P)) (?:din|de)\b.*\b(?:au ramas|i-au ramas|mi-au ramas|raman) (\#(N))"#), x.toate(P).count == 1, x.are(#"\bcat(?:e|i|a)?\b"#) { let f = parte(g[1]), v = nr(g[2]) / (1 - f); return R(rezultat: s(v), pasi: ["Restul este \(fractieDin(1 - f)) din tot = \(g[2])", "\(g[2]) : \(fractieDin(1 - f)) = \(s(v))"]) }
        // „costă împreună 11, una cu 10 mai mult decât cealaltă”
        if let g = x.g(#"\bcu (\#(N)) ?(?:de )?(?:lei|euro|ron|ani|kg|cm)? ?mai (?:mult|scump|mare|greu)\w* (?:decat|ca) (?:un |o )?([a-z]+)"#), p.m.filter({ $0.n != nr(g[1]) }).count == 1, x.are(#"\bcat (?:costa|are|cantareste|e|este)\b[^.?]*\W*$"#), let t = p.m.first(where: { $0.n != nr(g[1]) }), x.are(#"\b(?:cu|si|impreuna)\b"#), t.n > nr(g[1]), t.loc < (x.t as NSString).range(of: g[0]).location {
            let d = nr(g[1]), mic = (t.n - d) / 2, ult = x.t.components(separatedBy: CharacterSet(charactersIn: ".?!")).last { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? "", cereMic = ult.contains(String(Text.radacina(g[2]).prefix(4)))
            return R(rezultat: c(cereMic ? mic : mic + d), pasi: ["Cel mic: x, cel mare: x + \(s(d))", "2x + \(s(d)) = \(s(t.n)), deci x = \(s(mic))"])
        }
        // media fără un număr
        if let g = x.g(#"\bmedia (?:a|celor|primelor) (\d+) (?:de )?(?:numere|note)[^\d]*(\#(N)).*?\b(?:scot|elimin|scoatem|se scoate|scoatem|adaug|mai pun)\w*[^\d]*\bmedia[^\d]*(\#(N))"#) { let n = nr(g[1]), a = nr(g[2]), b = nr(g[3]), plus = x.are("adaug|mai pun"), v = plus ? (n + 1) * b - n * a : n * a - (n - 1) * b; return R(rezultat: s(v), pasi: ["Suma la început: \(s(n)) · \(s(a)) = \(s(n * a))", "Suma la sfârșit: \(s(plus ? n + 1 : n - 1)) · \(s(b)) = \(s((plus ? n + 1 : n - 1) * b))"]) }
        // monede de două feluri
        if let g = x.g(#"\b(\d+) (?:de )?(?:monede|bancnote|bilete) (?:de|a cate) (\#(N)) (?:de )?(bani|lei) si (?:de )?(\#(N)) (?:de )?(bani|lei)[^\d]*(\#(N)) (?:de )?(lei|bani)"#) {
            let k = { (a: String) in a == "bani" ? 0.01 : 1.0 }, n = nr(g[1]), a = nr(g[2]) * k(g[3]), b = nr(g[4]) * k(g[5]), t = nr(g[6]) * k(g[7]); guard a != b else { return nil }; let y = (t - n * a) / (b - a); guard y >= 0, y <= n, abs(y - y.rounded()) < 1e-6 else { return R(rezultat: "Nu se potrivește", pasi: ["Niciun număr întreg de monede nu dă totalul din enunț."]) }
            return R(rezultat: "\(s(n - y)) de \(g[2]) \(g[3]) și \(s(y)) de \(g[4]) \(g[5])", pasi: ["x monede de \(g[2]) \(g[3]) și y de \(g[4]) \(g[5]): x + y = \(s(n)); \(s(a))x + \(s(b))y = \(s(t))"])
        }
        // vârste: „de 4 ori vârsta fiului; peste 20 de ani dublul”
        if x.are(#"\bvarst"#), let g = x.g(#"\bde (\d+) ori varsta (?:fiului|fiicei|copilului|lui|ei)"#), let h = x.g(#"\bpeste (\d+) (?:de )?ani\b.*?\b(dublul|triplul|de (\d+) ori)"#) { let a = nr(g[1]), d = nr(h[1]), b = h[2] == "dublul" ? 2 : h[2] == "triplul" ? 3 : nr(h[3]), f = d * (b - 1) / (a - b); guard f > 0 else { return nil }; return R(rezultat: "\(s(f)) și \(s(a * f)) de ani", pasi: ["Copilul are x, părintele \(s(a))x", "\(s(a))x + \(s(d)) = \(s(b))(x + \(s(d))), deci x = \(s(f))"]) }
        // evaporare: cantitatea de substanță rămâne
        if x.are("evapor|se adauga apa|adaug apa|cata apa"), p.toate("procent").count == 2, let m = p.una("masă") ?? p.una("volum") { let a = p.toate("procent")[0].v, b = p.toate("procent")[1].v; guard a > 0, b > 0 else { return nil }; let v = m.n * a / b, d = abs(m.n - v); return R(rezultat: "\(s(d)) \(m.simbol) de apă \(b > a ? "se evaporă" : "se adaugă")", pasi: ["Substanța rămâne aceeași: \(s(m.n)) · \(s(a * 100))% = \(s(m.n * a)) \(m.simbol)", "Soluția nouă: \(s(m.n * a)) / \(s(b)) = \(s(v)) \(m.simbol)"]) }
        // doi muncitori împreună, unul singur: celălalt
        if x.are("singur"), let g = x.g(#"\b(?:2|impreuna)\b.*?\bin (\#(N)) (zile|ore)\b.*?\bsingur\b[^\d]{0,12}(?:in )?(\#(N)) (?:zile|ore)\b.*\b(?:al doilea|celalalt|a doua|cealalta)"#) { let a = nr(g[1]), b = nr(g[3]); guard b > a else { return nil }; return R(rezultat: "\(s(a * b / (b - a))) \(g[2])", pasi: ["Partea celuilalt pe \(g[2] == "ore" ? "oră" : "zi"): 1/\(s(a)) − 1/\(s(b)) = \(fractieDin(1 / a - 1 / b))"]) }
        // cota celor rămași: „din 250, 15 au lipsit, ce procent a fost prezent”
        if let g = x.g(#"\bdin (\d+) (?:de )?[a-z]+,? (\d+) (?:au |sunt |erau |a )?(lips\w*|absent\w*|picat|cazut)[^\d]*(?:ce procent|cat la suta|cate procente)[^\d]*(prezent|promovat|trecut|reusit)"#) { let t = nr(g[1]), a = nr(g[2]); return R(rezultat: "\(s((t - a) / t * 100, 2))%", pasi: ["\(g[1]) − \(g[2]) = \(s(t - a))", "\(s(t - a)) / \(g[1]) · 100"]) }
        // o mărime care crește sau scade cu un procent
        if p.toate("procent").count == 1, let q = p.una("procent"), p.m.count == 2, let m = p.m.first(where: { ["masă", "lungime", "volum"].contains($0.fel) }), let g = x.g(#"\b(cresc|creste|a crescut|se mareste|ma ingras|scad|scade|a scazut|slabesc|se micsoreaza) (?:cu )?\d"#), x.are(#"\bce |\bcat"#) { let k = g[1].hasPrefix("sc") || g[1] == "a scazut" || g[1] == "slabesc" || g[1].contains("micsor") ? 1 - q.v : 1 + q.v; return R(rezultat: "\(s(m.n * k)) \(m.simbol)", pasi: ["\(s(m.n)) · \(s(k)) = \(s(m.n * k)) \(m.simbol)"]) }
        // „dacă ieri a fost joi, ce zi va fi peste 3 zile?”
        let Z = Probleme.saptamana.joined(separator: "|"), D = ["alaltaieri": -2, "ieri": -1, "azi": 0, "astazi": 0, "maine": 1, "poimaine": 2]
        if x.are("ce zi"), let g = x.g(#"\b(alaltaieri|ieri|azi|astazi|maine|poimaine) (?:a fost |e |este |va fi |era )?(\#(Z))\b"#), let i = Probleme.saptamana.firstIndex(of: g[2]) {
            let rest = x.t.replacingOccurrences(of: g[0], with: " "); var k: Int?, sp = "atunci"; if let h = Calcul.gaseste(#"\b(peste|acum) (\d+) (?:de )?(zile|saptaman\w*)"#, rest) { k = (h[1] == "peste" ? 1 : -1) * (Int(h[2]) ?? 0) * (h[3] == "zile" ? 1 : 7); sp = h[0] } else if let h = Calcul.gaseste(#"\b(alaltaieri|ieri|azi|astazi|maine|poimaine)\b"#, rest) { k = D[h[1]] }
            if let k { let azi = i - D[g[1]]!; return R(rezultat: Probleme.saptamanaRo[((azi + k) % 7 + 7) % 7].capitalized, pasi: ["Azi este \(Probleme.saptamanaRo[(azi % 7 + 7) % 7]); se numără de azi: \(sp)."]) }
        }
        // ceasul care bate orele
        if x.are(#"\bbat"#), x.are("ora exacta|orele|fiecare ora"), x.are(#"de cate ori|cate batai"#), x.are(#"1 la 12|\bzi\b|24"#), x.are("ceas|pendul|orologi|clopot"), !x.are("inima|pulsul") { return R(rezultat: "156 de bătăi", pasi: ["De la 1 la 12: 12 · 13 / 2 = 78", "De două ori pe zi: 2 · 78"]) }
        return nil
    }

    // MARK: Poarta

    static let UNIT: [(String, String)] = [("viteză", #"km/h|m/s(?!²)"#), ("timp", #"\b(?:h|min|s|ore|ora|oră|minute|minut|secunde|zile|zi|ani|an|luni|lună|săptămâni|săptămână)\b|\d:\d\d"#), ("lungime", #"\d ?(?:km|m|cm|mm|dm)\b(?!/|²|³)"#), ("arie", "m²|hectar|\\bha\\b"), ("volum", #"m³|\d ?(?:l|ml)\b"#), ("masă", #"\d ?(?:kg|g|mg|t|tone)\b(?!/|·)"#), ("energie", #"\d ?(?:J|kJ|eV|kWh|cal|kcal)\b"#), ("putere", #"\d ?(?:W|kW|CP)\b"#), ("frecvență", #"Hz\b"#), ("tensiune", #"\d ?(?:V|kV)\b"#), ("rezistență", "Ω"), ("accelerație", "m/s²"), ("forță", #"\d ?(?:N|kN)\b"#), ("bani", #"\blei\b|€|\$"#), ("temperatură", #"°C|°F|\d ?K\b"#), ("procent", "%"), ("curent", #"\d ?(?:A|mA)\b"#), ("sarcină", #"\d ?(?:C|µC|μC)\b"#)]
    static let CERUT: [(String, String)] = [("viteză", #"\b(?:ce|cu ce|care (?:e|este)|afla|calculeaza) viteza\b|\bviteza (?:medie|vantului|raului|apei)\b"#), ("timp", #"\b(?:in cat timp|cat timp|cat dureaza|cate (?:ore|minute|zile|secunde|saptamani|luni)|in cate (?:ore|zile|minute))\b"#), ("lungime", #"\b(?:la ce|ce) distanta\b|\bcati (?:km|kilometri|metri)\b(?! ?(?:patrati|cubi|\^|/))"#), ("volum", #"\b(?:ce|care (?:e|este)) volum\w*|\bvolumul (?:lui|ei|sau)\b|\bcati litri\b"#), ("masă", #"\bce masa\b|\bcate (?:grame|kg|kilograme)\b|\bcat cantareste\b"#), ("energie", #"\bce energie\b|\blucrul? mecanic\b(?! (?:de|face))|\bcata energie\b"#), ("putere", #"\bce putere\b"#), ("frecvență", #"\bce frecventa\b"#), ("tensiune", #"\bce tensiune\b"#), ("rezistență", #"\bce rezistenta\b"#), ("accelerație", #"\bce acceleratie\b"#), ("forță", #"\bce forta\b"#), ("temperatură", #"\bce temperatura\b"#), ("curent", #"\bce (?:curent|intensitate)\b"#), ("sarcină", #"\bce sarcina\b"#), ("lungime", #"\b(?:ce|cat (?:e|este)|care (?:e|este)) (?:raza|inaltimea|latura|diametrul|inaltime|diametru)\b"#), ("procent", #"\bce procent\b|\bcat la suta\b|\bcate procente\b"#), ("bani", #"\bcat (?:costa|platesc|plateste|economis\w*)\b|\bcati (?:lei|bani|euro)\b"#)]
    /// Rezultatul e de alt fel decât ce s-a cerut („ce viteză?” → „36 km”) sau sare peste o condiție scrisă („invers proporțional”, „renunț la una”).
    static func nepotrivit(_ q: String, _ r: R) -> Bool {
        let t = Text.faraDiacritice(q).lowercased(); func are(_ m: String, _ s: String? = nil) -> Bool { (s ?? t).range(of: m, options: .regularExpression) != nil }
        let rez = r.rezultat.replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " "), pasi = r.pasi.joined(separator: " ")
        let cerut = CERUT.filter { are($0.1) }.map(\.0), dat = UNIT.filter { rez.range(of: $0.1, options: .regularExpression) != nil }.map(\.0)
        if !cerut.isEmpty, !dat.isEmpty, Set(cerut).isDisjoint(with: dat), rez.count < 60, !(dat == ["masă"] && cerut.contains("volum")) { return true }
        // „câte cubulețe încap?”: un număr de lucruri nu are unitate de măsură
        if let g = Calcul.gaseste(#"\bcat[ei] ([a-z]{4,})"#, t), !["ore", "minute", "zile", "secunde", "saptamani", "luni", "grame", "kilograme", "kilometri", "metri", "litri", "calorii", "procente", "grade", "euro", "bani", "dolari", "centimetri", "secole", "tone", "hectare", "kilowati", "pastile", "tablete", "cutii", "decenii"].contains(g[1]), Probleme.dupaNume[g[1]] == nil, are(#"^\W*≈? ?\d[\d .,]* ?(?:l|ml|kg|g|km|m|cm|m²|m³|lei|J|W|km/h|m/s)$"#, rez) { return true }
        if nuCereNumar(t) || conditieSarita(t, pasi) { return true }
        if are(#"invers(?:e)? proportional"#), !are("invers|1/|/x", pasi) { return true }
        if are(#"\b(?:pretul (?:initial|de dinainte|vechi)|cat costa inainte|pret(?:ul)? (?:avea|era)|era pretul)\b"#), are("reduc|ieftin|scump|major"), !are("/|inainte|initial|100%", Text.faraDiacritice(pasi).lowercased()) { return true }
        if are(#"\brenunt"#), are("economis"), !are("(?i)renun|pe zi: |/", Text.faraDiacritice(pasi)) { return true }
        if are(#"\b(?:ceilalti|celelalte)\b"#), are("(?:unul|una) (?:da|plateste|pune)"), !are("[−-]|o parte", pasi) { return true }
        if are("frecare"), are("acceleratie"), !are("[−-]|μ|frec", pasi) { return true }
        // o schimbare în doi timpi („apoi se ieftinește”) cere cel puțin doi pași
        if Probleme.toateGrupurile(#"\d ?(?:%|la suta)"#, t).count >= 2, are(#"\b(?:apoi|dupa aceea|ulterior|pe urma)\b"#), r.pasi.count < 2, !are("·.*·", pasi) { return true }
        return false
    }
}
