import Foundation

/// Probleme în care ordinea pașilor sau o a doua condiție schimbă rezultatul: bani primiți și cheltuiți, vârste legate între ele, gaze, culori amestecate.
extension Liceu {
    static func conditii(_ x: Text1) -> R? {
        let reguli: [(Text1) -> R?] = [bipatrata, baniPeRand, varste, gaz, dinVolum, noteCuMedie, zarCuConditii, culori, cumparaturi, unghiuriLegate, siruri]
        for f in reguli { if let r = f(x) { return r } }; return nil
    }

    /// ax⁴ + bx² + c = 0, exact, cu t = x².
    static func bipatrata(_ x: Text1) -> R? {
        let t = x.t.replacingOccurrences(of: " ", with: "")
        guard let g = Calcul.gaseste(#"(?<![\d)x^*/+-])(-?\d*)x\^4([+-]\d*)x\^2([+-]\d+)=0(?!\d)"#, t), !t.contains("m") || !x.are(#"\bm\b"#) else { return nil }
        func k(_ s: String) -> Double { s.isEmpty || s == "+" ? 1 : s == "-" ? -1 : nr(s.replacingOccurrences(of: "+", with: "")) }
        let a = k(g[1]), b = k(g[2]), c = k(g[3]), d = b * b - 4 * a * c; guard a != 0 else { return nil }
        let t12 = d < 0 ? [] : Array(Set([(-b - d.squareRoot()) / (2 * a), (-b + d.squareRoot()) / (2 * a)])).sorted(), bune = t12.filter { $0 > -1e-12 }
        var r: [Double] = []; for v in bune { let q = max(0, v).squareRoot(); r += q < 1e-9 ? [0] : [-q, q] }; r.sort()
        let pas = ["t = x², deci \(f(a))t² \(b < 0 ? "−" : "+") \(f(abs(b)))t \(c < 0 ? "−" : "+") \(f(abs(c))) = 0", d < 0 ? "Δ = \(f(d)) < 0: t nu există" : "t = " + t12.map { f($0) }.joined(separator: " sau t = ") + (bune.count < t12.count ? "; t negativ nu se poate, pentru că t = x⁴/x² = x²" : "")]
        if x.are(#"\bcate (?:solutii|radacini)"#) { let n = r.count; return R(rezultat: n == 0 ? "Nicio soluție reală" : n == 1 ? "O soluție reală" : "\(n) soluții reale", pasi: pas + (n > 0 ? ["x = " + r.map { f($0) }.joined(separator: ", ")] : [])) }
        guard !x.are("suma|produs|parametr") else { return nil }
        return R(rezultat: r.isEmpty ? "Fără soluții reale" : r.enumerated().map { "x\(["₁", "₂", "₃", "₄"][$0.offset]) = \(f($0.element))" }.joined(separator: ", "), pasi: pas)
    }

    /// „am 200 lei, primesc 50, apoi cheltui 120”, „costă 140, scade cu 15%, apoi cu 10 lei”: pașii, în ordinea din text.
    static func baniPeRand(_ x: Text1) -> R? {
        let MINUS = #"cheltui\w*|dau|dat|platesc|platit|pierd\w*|cumpar\w*|imprumut pe|donez|scot|scos|scad\w*|ieftin\w*|redu\w*"#, PLUS = #"primesc|primit|gasesc|gasit|castig\w*|adaug\w*|depun|incasez|mi se da|imi da\w*|scump\w*|cresc|creste|crescut|major\w*"#
        guard let g = x.g(#"^\W*(?:(?:eu )?(?:am|aveam|am avut)|[a-z ]{0,40}?\b(?:costa|costau|e|era|este|de)) ?(\#(N)) (?:de )?(lei|euro|dolari)\b(.+?)(?:\b(?:cat|cati bani|cati lei|ce suma)\b[^\d]*)?$"#), x.are(#"\b(?:cat|cati|ce suma)\b"#), g[3].range(of: #"\d"#, options: .regularExpression) != nil else { return nil }
        let coada = x.t.components(separatedBy: g[3]).last ?? ""; let am = x.are(#"^\W*(?:eu )?(?:am|aveam)\b"#)
        guard coada.range(of: am ? #"\b(?:am|raman\w*|ramas|aveam)\b"# : #"\b(?:costa|ajunge|pret\w*|platesc|e|este|acum)\b"#, options: .regularExpression) != nil, !x.are(#"\bpe (?:zi|luna|saptamana|an)\b|fiecare|\brate?\b|dobanda|tva|jumatate|sfert|treime|bucat|\bdin (?:suma|total|bani)|inainte|initial|economis|profit|\bkg\b|litr|ofert|gratis|dintr"#) else { return nil }
        let num = try! NSRegularExpression(pattern: #"(\#(N)) ?(%|la suta)?(?: ?(?:de )?(lei|euro|dolari)| ([a-z]+))?"#), ns = g[3] as NSString
        var v = nr(g[1]), de = 0, semn = 0.0, pas: [String] = [], felurile: Set<Double> = [], procente = 0
        for m in num.matches(in: g[3], range: NSRange(location: 0, length: ns.length)) {
            let inainte = ns.substring(with: NSRange(location: de, length: m.range.location - de)), a = Probleme.toateGrupurile("\\b(?:(\(MINUS))|(\(PLUS)))\\b", inainte).last
            if let a { semn = a[1].isEmpty ? 1 : -1 } else if pas.isEmpty || inainte.range(of: #"\b(?:si|apoi|inca|pe|,)|,"#, options: .regularExpression) == nil { return nil }
            func gr(_ i: Int) -> String { m.range(at: i).location == NSNotFound ? "" : ns.substring(with: m.range(at: i)) }
            guard semn != 0, gr(4).isEmpty || ["pe", "si", "iar", "apoi", "la", "cu", "cat", "dupa", "din", "in", "pentru", "de"].contains(gr(4)) else { return nil }
            let n = nr(gr(1)), q = !gr(2).isEmpty; if q { procente += 1 }; felurile.insert(semn); let d = q ? v * n / 100 : n, nou = v + semn * d
            pas.append("\(s(v)) \(semn < 0 ? "−" : "+") \(q ? "\(s(n))%" : s(n)) = \(s(nou))"); v = nou; de = m.range.location + m.range.length
        }
        // două procente cheltuite: din toată suma sau din rest? nu se ghicește
        guard !pas.isEmpty, felurile.count > 1 || procente == 1 && pas.count > 1 || !am && pas.count > 1, !(am && procente > 1) else { return nil }
        let u = x.p.una("bani")?.simbol ?? "lei"; return R(rezultat: v < 0 ? "Nu ajung: lipsesc \(Probleme.bani(-v, u))" : Probleme.bani(v, u), pasi: pas)
    }

    /// „Ana e cu 4 ani mai mare decât Dan, Dan are 10 ani”; „peste 3 ani vor avea împreună 41”.
    static func varste(_ x: Text1) -> R? {
        guard x.are(#"\bani mai (?:mare|mic)"#), x.are(#"\bcati ani|\bce varst"#) else { return nil }
        let F = ["fratele", "sora", "mama", "tata", "tatal", "varul", "verisoara", "prietenul", "prietena", "colegul", "colega", "bunicul", "bunica"]
        func nume(_ w: String) -> String { ["mine", "eu", "am", "sunt"].contains(w) ? "eu" : w }
        var d: [(String, String, Double)] = []
        for g in x.toate(#"\b(?:(?!iar\b|si\b|dar\b|care\b)([a-z]+)(?: mea| meu| sa| sau)? (?:(?:e|este|era) )?|(sunt) )cu (\d+) (?:de )?ani mai (mare|mic|mica) (?:decat|ca) ([a-z]+)"#) { let a = g[1].isEmpty ? "eu" : g[1]; d.append((nume(a), nume(g[5]), nr(g[3]) * (g[4] == "mare" ? 1 : -1))) }
        guard !d.isEmpty, d.count == x.toate(#"\bani mai (?:mare|mic)"#).count, d.allSatisfy({ $0.0 != $0.1 }) else { return nil }
        var poz: [String: Double] = [d[0].1: 0], schimb = true
        while schimb { schimb = false; for (a, b, k) in d { if let p = poz[b], poz[a] == nil { poz[a] = p + k; schimb = true } else if let p = poz[a], poz[b] == nil { poz[b] = p - k; schimb = true } } }
        guard d.allSatisfy({ poz[$0.0] != nil && poz[$0.1] != nil && abs(poz[$0.0]! - poz[$0.1]! - $0.2) < 1e-9 }) else { return nil }
        var baza: Double?, pas: [String] = []
        let peste = x.g(#"\b(peste|acum) (\d+) (?:de )?ani\b"#).map { (nr($0[2]) * ($0[1] == "peste" ? 1 : -1)) } ?? 0
        if let g = x.g(#"\b(?:([a-z]+)(?: mea| meu)? are|(am)) (\d+) (?:de )?ani\b(?! mai)"#), peste == 0 { let w = g[1].isEmpty ? "eu" : g[1]; guard let p = poz[w] else { return nil }; baza = nr(g[3]) - p }
        else if let g = x.g(#"\b(?:impreuna|in total|suma (?:varstelor|anilor))\b[^\d?]*(\d+)(?: (?:de )?ani)?"#) { let n = Double(poz.count); baza = (nr(g[1]) - poz.values.reduce(0, +)) / n - peste; pas.append("Suma: \(g[1])" + (peste == 0 ? "" : ", \(peste > 0 ? "peste" : "acum") \(s(abs(peste))) ani, deci azi \(s(nr(g[1]) - n * peste))")) }
        guard let baza else { return nil }; let v = poz.mapValues { $0 + baza }; guard v.values.allSatisfy({ $0 >= 0 }) else { return nil }
        // toate numerele din text trebuie să fi fost folosite
        guard x.toate(#"\b\d+\b"#).count == d.count + 1 + (peste == 0 ? 0 : 1) else { return nil }
        func scris(_ w: String) -> String { w == "eu" ? "tu" : F.contains(w) ? w : x.brut.split(whereSeparator: { !$0.isLetter }).map(String.init).first { Text.faraDiacritice($0).lowercased() == w } ?? w }
        pas += v.sorted { $0.value > $1.value }.map { "\(scris($0.key)): \(s($0.value)) ani" }
        let intreb = x.t.components(separatedBy: CharacterSet(charactersIn: ".?!,;")).last { $0.range(of: #"\bcati ani|\bce varst"#, options: .regularExpression) != nil } ?? ""
        if intreb.range(of: "impreuna|in total", options: .regularExpression) != nil { return intreb.contains { $0.isNumber } ? nil : R(rezultat: "\(s(v.values.reduce(0, +))) ani", pasi: pas) }
        if let w = v.keys.first(where: { $0 != "eu" && intreb.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }) ?? (intreb.range(of: #"\bcati ani am\b|\bce varsta am\b|\bam eu\b"#, options: .regularExpression) != nil && v["eu"] != nil ? "eu" : nil) { return R(rezultat: "\(s(v[w]!)) ani", pasi: pas) }
        return R(rezultat: v.sorted { $0.value > $1.value }.map { "\(scris($0.key)) \(s($0.value))" }.joined(separator: ", ") + " ani", pasi: pas)
    }

    /// Legile gazelor: temperatura se ia întotdeauna în kelvini.
    static func gaz(_ x: Text1) -> R? {
        let T = x.p.m.filter { ["grade", "temperatură"].contains($0.fel) }; guard x.are(#"\bgaz|\baer\b|balon|butelie|anvelop|cauciuc|presiune constanta|volum constant"#), T.count == 2, !x.are("dilat|densit|moli") else { return nil }
        func k(_ m: Probleme.Marime) -> Double { m.simbol.contains("K") ? m.n : m.simbol.contains("F") ? (m.n - 32) / 1.8 + 273.15 : m.n + 273 }; guard k(T[0]) > 0, k(T[1]) > 0 else { return nil }
        guard let g = x.g(#"(\#(N)) ?(l|ml|m\^3|m3|cm\^3|dm\^3|litri|atm|bar|bari|pa|kpa)\b"#), x.toate(#"(\#(N)) ?(l|ml|m\^3|m3|cm\^3|dm\^3|litri|atm|bar|bari|pa|kpa)\b"#).count == 1 else { return nil }
        let pres = ["atm", "bar", "bari", "pa", "kpa"].contains(g[2]); guard pres ? !x.are("presiune constanta|ce volum") : !x.are("volum constant|ce presiune") else { return nil }
        let r = nr(g[1]) * k(T[1]) / k(T[0]), u = ["litri": "l", "m^3": "m³", "m3": "m³", "cm^3": "cm³", "dm^3": "dm³", "pa": "Pa", "kpa": "kPa", "bari": "bar"][g[2]] ?? g[2], L = pres ? "p" : "V"
        return R(rezultat: "\(s(r, 2)) \(u)", pasi: ["În kelvini: \(s(T[0].n)) \(T[0].simbol) = \(s(k(T[0]))) K, \(s(T[1].n)) \(T[1].simbol) = \(s(k(T[1]))) K", "\(L)₂ = \(L)₁ · T₂ / T₁ = \(g[1]) · \(s(k(T[1]))) / \(s(k(T[0]))) = \(s(r, 2)) \(u)"])
    }

    /// Se dă volumul și se cere raza sau înălțimea.
    static func dinVolum(_ x: Text1) -> R? {
        if x.are(#"\bsuma (?:tuturor )?muchi"#), let g = x.g(#"\bcub\w* (?:are |cu |de )*(?:latura|muchia) (?:de |este |e )?(\#(N)) ?(cm|m|dm|mm)?"#) { let l = nr(g[1]); return R(rezultat: "\(s(12 * l))\(g[2].isEmpty ? "" : " " + g[2])", pasi: ["12 muchii · \(s(l)) = \(s(12 * l))"]) }
        guard x.are(#"\b(?:raza|inaltime\w*|diametru\w*)\b"#), let c = x.are(#"\b(?:sfer|ming|bil[ae]\b|glob)"#) ? "sfer" : ["cilindr", "con"].first(where: { x.are("\\b\($0)") }), let g = x.g(#"\bvolumul (?:de |este |e |= ?|egal cu )*(\d+(?:[.,]\d+)?)? ?\*?(π|pi)? ?(cm|m|dm|mm)?"#), !(g[1].isEmpty && g[2].isEmpty) else { return nil }
        let pi = !g[2].isEmpty, V = g[1].isEmpty ? 1 : nr(g[1]), K = pi ? V : V / .pi, u = g[3].isEmpty ? "" : " " + g[3]   // V = K·π
        func cer(_ m: String) -> Bool { x.are(#"\b(?:ce|care (?:e|este)|cat (?:e|este)|afla|calculeaza|determina) (?:\w+ )?(?:\#(m))"#) }
        func scr(_ v: Double) -> String { let z = (v * 1e9).rounded() / 1e9; return (z == z.rounded() ? s(z) : val(z)) + u }
        func dat(_ m: String) -> Double? { x.g("\\b(?:\(m)) (?:de |este |e |= ?|egala cu )*(\(N))").map { nr($0[1]) } }
        let Vs = pi ? "\(g[1])π" : g[1]
        if c == "sfer" { guard cer("raza|diametru\\w*") else { return nil }; let r = cbrt(3 * K / 4), d = cer("diametru\\w*"); return R(rezultat: scr(d ? 2 * r : r), pasi: ["V = 4πr³/3 = \(Vs), deci r³ = 3V / 4π = \(s(3 * K / 4))", "r = \(scr(r))"]) }
        let k: Double = c == "con" ? 3 : 1, fo = c == "con" ? "πr²h/3" : "πr²h"
        if cer("raza|diametru\\w*"), let h = dat("inaltimea|inaltime"), h > 0 { let r = (k * K / h).squareRoot(), d = cer("diametru\\w*"); return R(rezultat: scr(d ? 2 * r : r), pasi: ["V = \(fo) = \(Vs)", "r² = \(s(k * K / h)), r = \(scr(r))"]) }
        if cer("inaltime\\w*"), let r = dat("raza"), r > 0 { let h = k * K / (r * r); return R(rezultat: scr(h), pasi: ["V = \(fo) = \(Vs)", "h = \(k == 3 ? "3V" : "V") / πr² = \(s(h))"]) }
        return nil
    }

    /// „După 3 note am media 6. Cât trebuie să iau ca să urc la 7?”
    static func noteCuMedie(_ x: Text1) -> R? {
        guard x.are(#"\b(?:ce nota|cat (?:trebuie|imi trebuie|sa iau)|nota (?:imi )?(?:trebuie|necesara))"#), x.are(#"\bmedi[ae]\b"#), let n = x.g(#"\b(\#(Probleme.NL)) (?:de )?note\b"#) else { return nil }
        guard let m = x.g(#"\bmedi[ae]\b(?: mea)?(?: (?:la|a|din|pe|dupa) \#(Probleme.NL) (?:de )?note)?(?: (?:e|este|de|acum|actuala|mea|=))* ?(\#(N))"#) else { return nil }
        let k = Probleme.nl(n[1]), M = nr(m[1]), toate = x.toate(#"(?<![\d,.])\#(N)(?![\d])"#).map { nr($0[0]) }; var rest = toate; if let i = rest.firstIndex(of: M) { rest.remove(at: i) }; if let i = rest.firstIndex(of: k) { rest.remove(at: i) }
        guard rest.count == 1, let t = rest.first, t <= 10, M <= 10, t >= 1, k >= 1, k < 40, !x.are("teza|ponder|doua note noi|urmatoarele (?:doua|2)") else { return nil }
        let v = (k + 1) * t - k * M; return R(rezultat: v > 10 + 1e-9 ? "Nu ajunge o singură notă" : v <= 1 ? "Orice notă" : abs(v - v.rounded()) < 1e-9 ? "Nota \(s(v.rounded()))" : "Cel puțin \(s(v)), adică nota \(s(ceil(v)))", pasi: ["Acum: \(s(k)) · \(s(M)) = \(s(k * M)) puncte", "Trebuie: \(s(k + 1)) · \(s(t)) = \(s((k + 1) * t))", "Nota: \(s((k + 1) * t)) − \(s(k * M)) = \(s(v))"])
    }

    /// Un zar cu două condiții: „mai mare ca 2 și par”, „par sau mai mare ca 4”.
    static func zarCuConditii(_ x: Text1) -> R? {
        guard x.are("probabilit|sans"), x.are(#"\b(?:un|1) zar\b|\bzarul\b"#), !x.are("suma|zaruri|moned|ori\\b"), let i = x.t.range(of: #"\b(?:numar|cada|iasa|obtin|apara|pice|fie)\b"#, options: .regularExpression) else { return nil }
        let c = String(x.t[i.lowerBound...]); var l: [(Set<Int>, String)] = []
        for g in Probleme.toateGrupurile(#"\b(?:(mai (?:mare|mic)) (?:de|ca|decat) ([1-6])|(impar)|(par)|(prim)|divizibil cu ([2-6])|multiplu (?:de|al lui) ([2-6]))\b"#, c) {
            let T = Set(1...6); if !g[1].isEmpty { let k = Int(g[2])!; l.append((T.filter { g[1].hasSuffix("mare") ? $0 > k : $0 < k }, "\(g[1].hasSuffix("mare") ? "mai mare" : "mai mic") ca \(k)")) } else if !g[3].isEmpty { l.append(([1, 3, 5], "impar")) } else if !g[4].isEmpty { l.append(([2, 4, 6], "par")) } else if !g[5].isEmpty { l.append(([2, 3, 5], "prim")) } else { let k = Int(g[6] + g[7])!; l.append((T.filter { $0 % k == 0 }, "divizibil cu \(k)")) }
        }
        guard l.count == 2, !c.contains(" nu ") else { return nil }; let sau = c.range(of: #"\bsau\b"#, options: .regularExpression) != nil, si = c.range(of: #"\b(?:si|dar)\b"#, options: .regularExpression) != nil; guard sau != si else { return nil }
        let b = sau ? l[0].0.union(l[1].0) : l[0].0.intersection(l[1].0); return R(rezultat: b.isEmpty ? "0, imposibil" : "\(fractie(b.count, 6)) ≈ \(s(Double(b.count) / 6 * 100, 2))%", pasi: ["\(l[0].1) \(sau ? "sau" : "și") \(l[1].1): \(b.sorted().map(String.init).joined(separator: ", "))", "\(b.count) din 6"])
    }

    /// Două bile: una roșie și una albă, culori diferite, aceeași culoare.
    static func culori(_ x: Text1) -> R? {
        guard x.are("probabilit|sans"), x.are(#"\bbil[ae]|creio|jeto|sosete|cuburi|bomboan|cartonas"#) else { return nil }
        let B = x.toate(#"\b(\d+) (?:de )?(?:bile |creioane |jetoane |sosete |cuburi |bomboane |cartonase )?(ros|alb|negr|neagr|verz|verd|galb|albastr|port|mov|gri)\w*"#).map { (nr($0[1]), $0[2] == "verz" ? "verd" : $0[2] == "neagr" ? "negr" : $0[2]) }; guard B.count >= 2, Set(B.map(\.1)).count == B.count, x.are(#"\b(?:scot|extrag|iau|trag)\w* (?:doua|2|\#(Probleme.NL))\b"#), x.g(#"\b(?:scot|extrag|iau|trag)\w* (\#(Probleme.NL))\b"#).map({ Probleme.nl($0[1]) }) == 2 else { return nil }
        let inapoi = x.are(#"cu (?:inapoiere|repunere|returnare|intoarcere)|pun inapoi|punand|la loc"#) && !x.are("fara (?:inapoiere|repunere|returnare|intoarcere)"), T = B.reduce(0) { $0 + $1.0 }, tot = inapoi ? T * T : T * (T - 1)
        let dupa = x.t.components(separatedBy: CharacterSet(charactersIn: ".?!")).last { $0.range(of: "probabilit|sans", options: .regularExpression) != nil } ?? ""
        func una(_ c: String) -> Bool { dupa.range(of: #"\b(?:o|una|1)(?: bila)? (?:sa fie )?\#(c)"#, options: .regularExpression) != nil || c == "negr" && dupa.range(of: #"\b(?:o|una)(?: bila)? (?:sa fie )?neagr"#, options: .regularExpression) != nil }
        var fav = 0.0, ce = ""; let cer = B.filter { una($0.1) }
        if x.are("culori diferite|de culoare diferita") { for i in B.indices { for j in B.indices where i != j { fav += B[i].0 * B[j].0 } }; ce = "Culori diferite" }
        else if x.are("aceeasi culoare|culori identice") { fav = B.reduce(0) { $0 + $1.0 * (inapoi ? $1.0 : $1.0 - 1) }; ce = "Aceeași culoare" }
        else if cer.count == 2, dupa.range(of: #"\bsi\b"#, options: .regularExpression) != nil { fav = 2 * cer[0].0 * cer[1].0; ce = "2 · \(s(cer[0].0)) · \(s(cer[1].0)), pentru că ordinea poate fi oricare" } else { return nil }
        return R(rezultat: "\(fractie(Int(fav), Int(tot))) ≈ \(s(fav / tot * 100, 2))%", pasi: ["Cazuri favorabile, în ordine: \(s(fav)) (\(ce))", "Cazuri posibile: \(s(T)) · \(s(inapoi ? T : T - 1)) = \(s(tot))"])
    }

    static func cumparaturi(_ x: Text1) -> R? {
        let p = x.p, u = p.una("bani")?.simbol ?? "lei", L = Probleme.NL; func c(_ v: Double) -> String { Probleme.bani(v, u) }
        // „al doilea cu 50% reducere”
        if x.are(#"\bal? doilea\b|\ba doua\b"#), x.are("reducere|redus|discount|ieftin|jumatate"), let b = p.una("bani"), p.toate("bani").count == 1, !x.are("al treilea|a treia") {
            let q = p.una("procent")?.n ?? (x.are("jumatate") ? 50 : 0); guard q > 0, p.toate("procent").count <= 1 else { return nil }; let n = x.g(#"\b(?:pe|pentru|cumpar|iau|costa) (\#(L))\b(?! ?(?:lei|%))[^\d]*$"#).map { Probleme.nl($0[1]) } ?? (x.are("amandou|ambele|impreuna|in total") ? 2 : 0); guard n >= 2, n.truncatingRemainder(dividingBy: 2) == 0 else { return nil }
            let doi = b.v * (1 - q / 100), r = n / 2 * (b.v + doi); return R(rezultat: c(r), pasi: ["Al doilea: \(s(b.v)) − \(s(q))% = \(c(doi))", "\(s(b.v)) + \(s(doi)) = \(c(b.v + doi))" + (n > 2 ? "; de \(s(n / 2)) ori = \(c(r))" : "")])
        }
        // „de la 10 bilete ai 20% reducere; cât costă 12?”
        if let g = x.g(#"\b(?:de la|peste|pentru minimum|la minimum|la cel putin) (\#(L)) (?:de )?[a-z]+,? (?:in sus )?[^.?\d]*(\#(N)) ?(?:%|la suta)"#), let b = p.una("bani"), p.toate("bani").count == 1, p.toate("procent").count == 1, let h = x.g(#"\bcat (?:costa|platesc|dau)\w*(?: pe| pentru)? (\#(L))\b"#) {
            let pr = Probleme.nl(g[1]), n = Probleme.nl(h[1]), are = g[0].hasPrefix("peste") ? n > pr : n >= pr, q = nr(g[2]), t = n * b.v; return R(rezultat: c(are ? t * (1 - q / 100) : t), pasi: ["\(s(n)) · \(s(b.v)) = \(c(t))", are ? "\(s(n)) bucăți primesc reducerea: \(s(t)) − \(s(q))% = \(c(t * (1 - q / 100)))" : "Sub \(s(pr)) bucăți nu se aplică reducerea de \(s(q))%"])
        }
        // credit: cât dau în plus
        if x.are(#"\bin plus\b|dobanda totala|peste suma|mai mult decat am luat"#), x.are("credit|imprumut"), p.toate("bani").count == 2, p.toate("procent").isEmpty, let g = x.g(#"(\#(N)) (?:de )?(?:lei|euro) (?:pe|in fiecare|/) ?luna"#), let t = x.g(#"\b(?:timp de|in|pe|pentru) (\#(L)) (?:de )?(ani|luni)\b"#) {
            let r = nr(g[1]), n = Probleme.nl(t[1]) * (t[2] == "ani" ? 12 : 1); guard let C = p.toate("bani").first(where: { $0.n != r }) else { return nil }; return R(rezultat: c(n * r - C.v), pasi: ["\(s(n)) luni · \(s(r)) = \(c(n * r))", "\(s(n * r)) − \(s(C.v)) = \(c(n * r - C.v))"])
        }
        return nil
    }

    /// „cu 20° mai mare decât complementul lui”, „de 3 ori mai mare decât suplementul”.
    static func unghiuriLegate(_ x: Text1) -> R? {
        guard let h = x.g(#"\b(suplement|complement)"#) else { return nil }; let t: Double = h[1] == "suplement" ? 180 : 90
        if let g = x.g(#"\bcu (\#(N)) ?(?:°|de grade|grade)? ?mai (mare|mic) (?:decat|ca) (?:suplement|complement)"#) { let d = nr(g[1]), a = (t + (g[2] == "mare" ? d : -d)) / 2; guard a > 0, a < t else { return nil }; return R(rezultat: "\(s(a))°", pasi: ["x + (x \(g[2] == "mare" ? "−" : "+") \(s(d))) = \(s(t))", "x = \(s(a))°, celălalt are \(s(t - a))°"]) }
        if let g = x.g(#"\bde (\#(Probleme.NL)) ori mai (mare|mic) (?:decat|ca) (?:suplement|complement)"#) { let k = Probleme.nl(g[1]), m = t / (k + 1), a = g[2] == "mare" ? t - m : m; return R(rezultat: "\(s(a))°", pasi: ["Părți: \(s(k)) + 1 = \(s(k + 1)); o parte = \(s(t)) / \(s(k + 1)) = \(s(m))°"]) }
        return nil
    }

    /// „al câtelea termen al progresiei 5, 9, 13 este 101?”
    static func siruri(_ x: Text1) -> R? {
        if x.are(#"\bal cat[ea]lea\b"#), let g = x.g(#"(-?\d+) ?, ?(-?\d+) ?, ?(-?\d+)\b[^\d]*(-?\d+)\W*$"#) { let v = g.dropFirst().map(nr), r = v[1] - v[0]; guard r != 0, v[2] - v[1] == r else { return nil }; let n = (v[3] - v[0]) / r + 1; return R(rezultat: n == n.rounded() && n > 0 ? "Al \(s(n))-lea" : "Nu este termen al șirului", pasi: ["Rația: \(s(r))", "n = (\(s(v[3])) − \(s(v[0]))) / \(s(r)) + 1 = \(s(n))"]) }
        if let g = x.g(#"^\W*limita (?:la|spre|catre) (-|minus |plus |\+)?infinit (?:din|pentru|a functiei|a lui|de la|lui) ?(?:f\(x\) ?= ?)?(.+?)\W*$"#) { let e = g[2] + (g[2].filter { $0 == "(" }.count > g[2].filter { $0 == ")" }.count ? ")" : ""); return Calcul.rezolva("limita când x tinde la \(g[1].hasPrefix("-") || g[1].hasPrefix("minus") ? "-" : "")infinit din \(e)") }
        return nil
    }
}
