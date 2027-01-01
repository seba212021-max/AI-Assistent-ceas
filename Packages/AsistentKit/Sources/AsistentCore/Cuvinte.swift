import Foundation

private extension String { var withSapt: Double { hasPrefix("sapt") ? 7 : 1 } }

/// Probleme cu doi-trei pași, spuse cu vorbe: ore lucrate, împărțiri, comisioane, drumuri cu pauze, suprafețe, rețete.
/// Fiecare regulă descrie un fel de problemă. Dacă nu folosește toate numerele din enunț, `nefolosite` oprește răspunsul.
extension Probleme {
    static func schimba(_ t: String, _ m: String, _ f: ([String]) -> String?) -> String {
        guard let re = try? NSRegularExpression(pattern: m) else { return t }
        var r = "", i = t.startIndex
        for x in re.matches(in: t, range: NSRange(t.startIndex..., in: t)) {
            guard let z = Range(x.range, in: t), let nou = f((0..<x.numberOfRanges).map { Range(x.range(at: $0), in: t).map { String(t[$0]) } ?? "" }) else { continue }
            r += t[i..<z.lowerBound] + nou; i = z.upperBound
        }
        return r + t[i...]
    }
    static let parti: [String: Double] = ["jumatate": 0.5, "jumate": 0.5, "sfert": 0.25, "un sfert": 0.25, "trei sferturi": 0.75, "3 sferturi": 0.75, "o treime": 1 / 3.0, "doua treimi": 2 / 3.0]
    static let MASURA = #"(?:ore|minute|minut|secunde|zile|saptamani|luni|ani|km|kilometri|metri|m|kg|kilograme|kile|grame|litri|l|lei|euro|bucati|persoane)"#
    /// „o oră și jumătate” → „1,5 ora”, „trei sferturi de oră” → „0,75 ora”, „doi litri” → „2 litri”.
    static func normal(_ t: String) -> String {
        func z(_ x: Double) -> String { let r = (x * 1000).rounded() / 1000; return (r == r.rounded() ? String(Int(r)) : String(r)).replacingOccurrences(of: ".", with: ",") }
        var t = schimba(t, #"(?<![\d.,])(\#(NL)) ((?:de )?[a-z]{2,12}) (?:si )?(jumatate|jumate|un sfert|trei sferturi)\b(?! d(?:e|in))"#) { g in z(nl(g[1]) + parti[g[3]]!) + " " + g[2] }
        t = schimba(t, #"\b(?:o )?(jumatate|jumate|trei sferturi|un sfert|sfert) de (ora|kilogram|kil|kg|litru|km|kilometru|metru)\b"#) { g in z(parti[g[1]]!) + " " + g[2] }
        t = schimba(t, #"\b(o|un) (ora|minut|litru|kilogram|kil)(?= (?:si )?\d)"#) { g in "1 " + g[2] }
        return schimba(t, #"\b(doi|doua|trei|patru|cinci|sase|sapte|opt|noua|zece|doisprezece|douasprezece)(?= (?:de )?\#(MASURA)\b)"#) { g in numerale[g[1]].map(z) }
    }

    static func cuvinte(_ p: Problema) -> R? {
        if let r = Calcul.rezolva(p.t), p.t.contains(","), p.t.range(of: #"^cat|^calcul|^transform"#, options: .regularExpression) != nil { return r }
        for f in [comanda, repetari, impreuna, restProcent, incap, consumDus, valoarea, ecuatia, suma1n, procentDin, inProcente, rateEgale, peZiCuPret, pastile, minuteInOre, inParalel, inchInvers, temperaturi, invers, economia, diagonala, bucata, pretul, ohm, fractiuni, zileInLuna, munca, retineri, imparte, ritmFix, calatorie, laSuta, oraCuDurate, contor, energieZile, suprafete, cutie, pahare, masaIdeala, scalare, amestecParti, reteta,
                  simplifica, serie, termenul, valoarea, cuCifrele, extrase, incalzire, inSerie, peLocuitor, deflator, logaritm, molara, straturi, kilometriMile, rest, parteDin, valuta, unitar, peUnitate, inDurata, cheltuieli, anNastere, nota4, masaApei, arieVopsea] { if let r = f(p) { return r } }
        return nil
    }
    static func rez(_ v: Double, _ u: String) -> String { u == "lei" || u == "€" || u == "$" ? bani(v, u) : s(v) + (u.isEmpty ? "" : " " + u) }
    /// Banii din enunț care nu sunt un preț pe oră, pe zi sau pe bucată.
    static func sume(_ p: Problema) -> [Marime] { p.toate("bani") }

    // MARK: Temperatură

    static func temperaturi(_ p: Problema) -> R? {
        let sc = [("celsius", "C"), ("fahrenh?[ea]i?[tdh]+", "F"), ("kelvin", "K")]
        guard let tinta = sc.first(where: { p.are($0.0) }) else { return nil }
        let ce = p.g(#"(-?\#(N)) ?(?:de )?(?:grade?|°)? ?(celsius|fahrenh?[ea]i?[tdh]+|kelvin|c|f|k)\b"#), simplu = p.g(#"(-?\#(N))(?! ?%)"#)
        func lit(_ x: String) -> String { x.hasPrefix("c") ? "C" : x.hasPrefix("f") ? "F" : "K" }
        var v: Double, din: String, in_: String, inainte: [String] = []
        if let ce { v = nr(ce[1].replacingOccurrences(of: "-", with: "")) * (ce[1].hasPrefix("-") ? -1 : 1); din = lit(ce[2]); in_ = sc.first { p.are($0.0) && $0.1 != din }?.1 ?? (din == "C" ? "F" : "C") }
        else if let simplu { v = nr(simplu[1].replacingOccurrences(of: "-", with: "")) * (simplu[1].hasPrefix("-") ? -1 : 1); in_ = tinta.1; din = in_ == "C" ? "F" : "C" }
        else if p.are(#"\bapa\b"#), let g = p.g(#"\b(fierbe|ingheata)"#) { v = g[1] == "fierbe" ? 100 : 0; din = "C"; in_ = tinta.1; inainte = ["Apa \(g[1] == "fierbe" ? "fierbe la 100" : "îngheață la 0") °C, la presiune normală."] }
        else { return nil }
        guard p.are(#"\bcat\b|\bcate\b|inseamna|transform|\bin\b|\bla\b|=|echival"#), din != in_ else { return nil }
        let c = din == "C" ? v : din == "F" ? (v - 32) / 1.8 : v - 273.15, r = in_ == "C" ? c : in_ == "F" ? c * 1.8 + 32 : c + 273.15
        func u(_ x: String) -> String { x == "K" ? "K" : "°" + x }
        let pas = din == "C" && in_ == "F" ? "°F = °C · 1,8 + 32 = \(s(v)) · 1,8 + 32" : din == "F" && in_ == "C" ? "°C = (°F − 32) / 1,8 = (\(s(v)) − 32) / 1,8" : "0 °C = 273,15 K = 32 °F; \(s(v)) \(u(din))"
        return R(rezultat: "\(s(r, 2)) \(u(in_))", pasi: inainte + [pas])
    }

    // MARK: Bani

    static let CASTIG = #"(?:pe|/|de|la|fiecare|cu)?\s*"#
    /// Ore pe zi · zile · săptămâni · tarif, apoi sporuri și rețineri.
    static func munca(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) ?(?:de )?(lei|ron|euro|€|dolari) ?(?:pe |/ ?|la )?(ora|h|zi|ziua)\b"#) ?? p.g(#"\b(ora|ziua) (?:e |este |se |ma |mi )?(?:o |se )?(?:plateste|platita|plata)?(?: cu| la| de)? ?(\#(N)) ?(?:de )?(lei|ron|euro|€|dolari)"#).map({ [$0[0], $0[2], $0[3], $0[1]] }),
              p.are(#"lucr|munc|\bore\b|program|tura|ture|angaj|salari|platit|castig|\bjob"#), !p.are("kwh|parcare|inchir|costa") else { return nil }
        let tarif = nr(g[1]), peZi = g[3].hasPrefix("zi"), u = p.una("bani")?.simbol ?? "lei"
        var f: [Double] = [], nume: [String] = []
        if !peZi { guard let o = p.g(#"(\#(N)) (?:de )?(?:ore|ora|h)\b"#) else { return nil }; f.append(nr(o[1])); nume.append("ore") }
        if let z = p.g(#"(\#(N)) (?:de )?zile"#) { f.append(nr(z[1])); nume.append("zile") }
        if let w = p.g(#"(\#(N)) (?:de )?saptamani"#) { f.append(nr(w[1])); nume.append("săptămâni") }
        guard !f.isEmpty else { return nil }
        var v = f.reduce(tarif, *), pasi = [(f.map { s($0) } + [s(tarif)]).joined(separator: " · ") + " = \(bani(v, u))"]
        guard ajusteaza(p, &v, &pasi, u, sume: p.toate("bani").filter { $0.n != tarif }) else { return nil }
        return R(rezultat: bani(v, u), pasi: pasi)
    }
    /// Procentele din enunț, fiecare cu semnul lui, apoi sumele fixe. „25% și 10%, apoi 10% din ce rămâne”: primele două se iau din aceeași bază.
    static func ajusteaza(_ p: Problema, _ v: inout Double, _ pasi: inout [String], _ u: String, sume: [Marime] = []) -> Bool {
        let ns = p.t as NSString, c = p.toate("procent"); var i = 0
        while i < c.count {
            guard let z = sens(p, c[i]) else { return false }
            var grup = [c[i]]
            while i + 1 < c.count, sens(p, c[i + 1]) == z, z < 0, ns.substring(with: NSRange(location: c[i].loc, length: c[i + 1].loc - c[i].loc)).range(of: #"\bapoi\b|ce ramane|\brest|\binca\b|\bdupa\b"#, options: .regularExpression) == nil { i += 1; grup.append(c[i]) }
            let k = grup.reduce(0) { $0 + $1.v }, d = v * k, nou = v + z * d
            pasi.append("\(grup.map { s($0.n) + "%" }.joined(separator: " + ")) din \(s(v)) = \(bani(d, u)); \(s(v)) \(z > 0 ? "+" : "−") \(s(d)) = \(bani(nou, u))"); v = nou; i += 1
        }
        for x in sume { guard let z = sens(p, x) else { return false }; let nou = v + z * x.v; pasi.append("\(s(v)) \(z > 0 ? "+" : "−") \(s(x.n)) = \(bani(nou, u))"); v = nou }
        return true
    }
    /// +1 dacă suma crește, −1 dacă scade. Un comision scade ce primești, dar crește ce plătești.
    static func sens(_ p: Problema, _ x: Marime) -> Double? {
        let ns = p.t as NSString, a = max(0, x.loc - 34)
        let ant = p.m.last { $0.loc < x.loc }.map { $0.loc + 2 } ?? 0
        var st = ns.substring(with: NSRange(location: max(a, ant), length: x.loc - max(a, ant))), dr = String(ns.substring(from: x.loc).prefix(36))
        if let r = dr.range(of: #"[;.?!]\s|, | si (?=\D*\d)"#, options: .regularExpression) { dr = String(dr[..<r.lowerBound]) }
        if let r = st.range(of: #"[.;?!]\s"#, options: [.regularExpression, .backwards]) { st = String(st[r.upperBound...]) }
        let plus = #"bonus|\bspor|\bprima\b|mares|mari(?:t|re)|majora|scump|cres[ct]|bacsis|adaos|dobanda|in plus|castig|\btva\b"#, minus = #"reduc|redus|ieftin|scad|scaz|discount|cheltui|pierd|retin|opresc|opreste|impozit|\bcass?\b|contributi|minus|\bdau\b|platesc|economis|pun deoparte|donez"#
        let taxa = #"comision|\btaxa|\btaxe|\bia\b|\biau\b|opreste|percepe|retine"#
        for t in [dr, st] {
            if t.range(of: plus, options: .regularExpression) != nil, t.range(of: taxa, options: .regularExpression) == nil { return 1 }
            if t.range(of: taxa, options: .regularExpression) != nil { return p.are(#"\bplates|pleaca|costa|trebuie (?:sa|in|in total)|\bdau\b|scoate|se iau|consum"#) ? 1 : -1 }
            if t.range(of: minus, options: .regularExpression) != nil { return -1 }
        }
        if x.fel == "bani", p.are(taxa) { return p.are(#"\bplates|pleaca|costa|\bdau\b|se iau"#) ? 1 : -1 }
        // „cheltui 35% pe haine și 80 lei pe mâncare”: al doilea are același sens ca primul
        if let i = p.m.lastIndex(where: { $0.loc < x.loc }), i > 0, ["bani", "procent"].contains(p.m[i].fel) { let y = p.m[i], intre = ns.substring(with: NSRange(location: y.loc, length: x.loc - y.loc)); if intre.range(of: #"[.;?!] |\bapoi\b"#, options: .regularExpression) == nil, intre.range(of: #"\bsi\b|,"#, options: .regularExpression) != nil { return sens(p, y) } }
        return nil
    }
    /// Un salariu, o vânzare sau o retragere din care se ia ori la care se adaugă un procent.
    static func retineri(_ p: Problema) -> R? {
        let c = p.toate("procent"), b = p.toate("bani")
        guard !c.isEmpty, let x = b.first, x.loc < c[0].loc, p.are(#"\bbrut|\bia\b|\bpercepe|\bretrag|comision|\btaxa|retin|opres|mares|marit|marire|bonus|\bspor|\bprima\b|cheltui|donez|pun deoparte|economises"#), !p.are(#"initial|inainte|dobanda|depozit|\brate\b|tva|suntem|persoane|fiecare|bacsis|ora\b|elasticit|inflat"#) else { return nil }
        if p.are(#"(?:cat|ce)\b.*\bbrut|brutul"#), !p.are(#"brut\w* (?:e|este|de|al meu e)? ?\d|\d ?(?:de )?lei brut"#) { return nil }
        var v = x.v, pasi: [String] = []
        guard ajusteaza(p, &v, &pasi, x.simbol, sume: Array(b.dropFirst())) else { return nil }
        return R(rezultat: bani(v, x.simbol), pasi: pasi)
    }
    /// Mai multe cheltuieli, un bacșiș, o sumă adăugată, toate împărțite la câți sunt.
    static func imparte(_ p: Problema) -> R? {
        guard p.are(#"\b(?:fiecare|fiecaruia|fiecarei|de persoana|de om|pe cap|impart\w*|revine)\b"#), !p.are(#"raport|proportional|\brate\b|km|pe ora|\bparti\b"#) else { return nil }
        let b = p.toate("bani").filter { $0.simbol != "" }; guard let x = b.first else { return nil }
        guard let g = p.g(#"\b(?:suntem|sunt|eram|fiind|la|intre|cu) (?:in )?(\#(NL)) ?(?:persoane|oameni|prieteni|colegi|insi|copii|elevi|frati|colege|prietene|amici|studenti|,|\.|\?|$|si\b|cat\b)"#) ?? p.g(#"\b(\#(NL)) (?:de )?(?:persoane|oameni|prieteni|colegi|insi|copii|elevi|frati|colege|prietene|amici|studenti)"#), nl(g[1]) > 1 else { return nil }
        var n = nl(g[1]), v = b.reduce(0) { $0 + $1.v }, pasi: [String] = []
        if b.count > 1 { pasi.append(b.map { s($0.n) }.joined(separator: " + ") + " = \(bani(v, x.simbol))") }
        guard ajusteaza(p, &v, &pasi, x.simbol) else { return nil }
        if p.are(#"\bnu (?:mai )?(?:plateste|da|pune)\b|\bin afara de\b|sarbatorit\w* nu"#) { n -= 1; pasi.append("Plătesc \(s(n + 1)) − 1 = \(s(n))"); guard n > 0 else { return nil } }
        pasi.append("\(s(v)) / \(s(n)) = \(bani(v / n, x.simbol))"); return R(rezultat: "\(bani(v / n, x.simbol)) de persoană", pasi: pasi)
    }
    /// „După o reducere de 20% costă 312. Cât costa înainte?”
    static func invers(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cat|ce|care)\b.*\b(?:inainte|initial\w*|la inceput|original\w*|la origine)\b"#), p.toate("procent").count == 1, p.toate("bani").count == 1, let c = p.una("procent"), let b = p.una("bani") else { return nil }
        let plus = p.are(#"scump|mares|marit|mari[rt]|crest|crescut|majora|\btva\b|adaos"#), minus = p.are(#"reduc|redus|ieftin|scaz|discount|scad"#); guard plus != minus, p.are(#"(?:dupa|acum|cu reducere|a ajuns|costa|platit|este|e|primesc)\b"#), !p.are(#"\bdaca (?:initial|la inceput|inainte)|\binitial (?:costa|era|de|e) \d"#) else { return nil }
        let k = plus ? 1 + c.v : 1 - c.v; guard k > 0 else { return nil }
        return R(rezultat: bani(b.v / k, b.simbol), pasi: ["Prețul de acum e \(s(k * 100))% din cel dinainte (100% \(plus ? "+" : "−") \(s(c.n))%).", "\(s(b.v)) / \(s(k)) = \(bani(b.v / k, b.simbol))"])
    }
    static func economia(_ p: Problema) -> R? {
        guard p.are(#"\bcat(?:i bani)? (?:economis\w+|castig fata)|\bcu cat (?:e|este|a devenit|devine|s-a)? ?(?:mai )?(?:ieftin|scump|redus)|\bcat (?:e|este) (?:reducerea|discountul|scumpirea)"#), p.toate("procent").count == 1, p.toate("bani").count == 1, let c = p.una("procent"), let b = p.una("bani"), p.are("reduc|redus|ieftin|discount|scump|mares|marit"), !p.are("inainte|initial|dupa reducere") else { return nil }
        return R(rezultat: bani(b.v * c.v, b.simbol), pasi: ["\(s(c.n))% din \(s(b.v)) = \(bani(b.v * c.v, b.simbol))"])
    }
    static func diagonala(_ p: Problema) -> R? {
        guard p.are(#"\bdiagonal"#), p.are("dreptunghi|patrat|ecran|televizor|teren|camer"), !p.are("cub|paralelipiped|romb") else { return nil }
        let l = p.toate("lungime"), n = l.isEmpty ? p.m.filter { $0.fel.isEmpty } : l; guard n.count == 2 || n.count == 1 && p.are("patrat"), !p.are(#"diagonala (?:de|e|este|are|egala cu) \d"#) else { return nil }
        let a = n[0], b = n.count == 2 ? n[1] : n[0]; guard a.factor == b.factor else { return nil }; let x = (a.n * a.n + b.n * b.n).squareRoot()
        return R(rezultat: "\(x == x.rounded() ? "" : "≈ ")\(s(x, 2)) \(a.simbol)", pasi: ["d² = \(s(a.n))² + \(s(b.n))² = \(s(x * x)) (teorema lui Pitagora)", "d = √\(s(x * x)) \(x == x.rounded() ? "=" : "≈") \(s(x, 2))"])
    }
    /// „Câte grame înseamnă 2,5 căni dacă o cană are 130 g?”: de câte ori, atât.
    static func bucata(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(?:un|o|fiecare|1) ([a-z]{3,}) (?:are|costa|cantareste|contine|e|este|face|inseamna|cuprinde|de|=) (?:cam |circa )?(\#(N)) ?(?:de )?([a-z³²]+)"#), p.are(#"\bcat\b|\bcati\b|\bcate\b"#) else { return nil }
        let rad = Text.radacina(g[1]); guard let q = toateGrupurile(#"(\#(N)) (?:de )?([a-z]{3,})"#, p.t).first(where: { Text.radacina($0[2]) == rad || $0[2].prefix(3) == g[1].prefix(3) && $0[2].count < 7 }), p.m.count <= 3, nr(q[1]) != nr(g[2]), p.toate("procent").isEmpty else { return nil }
        guard p.m.allSatisfy({ $0.n == nr(q[1]) || $0.n == nr(g[2]) || $0.n == 1 }) else { return nil }
        let v = nr(q[1]) * nr(g[2]); let u = dupaNume[g[3]]?.2 ?? g[3]
        return R(rezultat: rez(v, u), pasi: ["\(s(nr(q[1]))) · \(s(nr(g[2]))) = \(rez(v, u))"])
    }
    /// „3 kg de mere la 4,5 lei kilogramul”.
    static func pretul(_ p: Problema) -> R? {
        guard p.are(#"\bcat\b|\bcost|\bplatesc|\bdau\b"#), let g = p.g(#"(\#(N)) ?(?:de )?(kg|kilograme|l|litri|m|metri|bucati|buc|oua|bilete|paini|sticle|caiete|cutii|pachete|pungi)\b(?: (?:de )?[a-z]+)?,? (?:la|a|cu|costa|cate) (\#(N)) ?(?:de )?(lei|ron|euro|€)(?: (?:pe |/ ?|un |o )?(?:kg|kilogram\w*|litru\w*|l|metru\w*|bucata|buc|una|unul|bilet\w*|fiecare))"#), p.m.count <= 2, p.toate("procent").isEmpty else { return nil }
        let v = nr(g[1]) * nr(g[3]), u = p.una("bani")?.simbol ?? "lei"; return R(rezultat: bani(v, u), pasi: ["\(s(nr(g[1]))) · \(s(nr(g[3]))) = \(bani(v, u))"])
    }
    /// Puterea dintr-un rezistor, când se cere puterea și nu curentul.
    static func ohm(_ p: Problema) -> R? {
        guard p.are(#"\bputere\w*"#), !p.are(#"\bputeri\b|\bintensitat|\bce curent|cat curent|serie|paralel"#), p.toate("putere").isEmpty else { return nil }
        if let u = p.una("tensiune"), let r = p.una("rezistență") { let x = u.v * u.v / r.v; return R(rezultat: "P = \(s(x)) W", pasi: ["P = U² / R = \(s(u.v))² / \(s(r.v)) = \(s(x)) W"]) }
        if let i = p.una("curent") ?? p.una("intensitate"), let r = p.una("rezistență") { let x = i.v * i.v * r.v; return R(rezultat: "P = \(s(x)) W", pasi: ["P = I² · R = \(s(i.v))² · \(s(r.v)) = \(s(x)) W"]) }
        return nil
    }
    /// „jumătate din trei sferturi”, „o treime din jumătate”.
    static func fractiuni(_ p: Problema) -> R? {
        let k: [String: (Int, Int)] = ["jumatate": (1, 2), "o jumatate": (1, 2), "un sfert": (1, 4), "sfert": (1, 4), "trei sferturi": (3, 4), "3 sferturi": (3, 4), "o treime": (1, 3), "doua treimi": (2, 3), "o cincime": (1, 5), "o patrime": (1, 4)]
        let F = "(" + k.keys.sorted { $0.count > $1.count }.joined(separator: "|") + #"|\d+/\d+)"#
        guard let g = p.g(#"\b\#(F) (?:din|de|dintr-) ?(?:o |un )?\#(F)\W*$"#) else { return nil }
        func f(_ x: String) -> (Int, Int)? { if let y = k[x] { return y }; let z = x.split(separator: "/").compactMap { Int($0) }; return z.count == 2 && z[1] != 0 ? (z[0], z[1]) : k["o " + x] ?? k["un " + x] }
        guard let a = f(g[1]), let b = f(g[2]) else { return nil }
        let x = a.0 * b.0, y = a.1 * b.1, d = Calcul.cmmdc(x, y); return R(rezultat: "\(x / d)⁄\(y / d) = \(s(Double(x) / Double(y), 4))", pasi: ["\(a.0)/\(a.1) · \(b.0)/\(b.1) = \(x)/\(y)"])
    }
    static func cifre(_ t: String) -> String { t.replacingOccurrences(of: "−", with: "-") }
    /// O ecuație oriunde în întrebare: „care sunt soluțiile ecuației x² − 7x + 12 = 0?”; suma și produsul rădăcinilor.
    static func ecuatia(_ p: Problema) -> R? {
        guard p.are(#"ecuati|solut|radacin|rezolv|\bafla\b|cat (?:e|este) x\b"#), !p.are(#"sistem|parametr|\bm\b|derivat|integral|inecuat"#), let g = p.g(#"((?:[-+]?[\d(x][-+*/^() \dx.,·]*) ?= ?-?[\d(x][-+*/^() \dx.,·]*)"#), g[1].contains("x") else { return nil }
        let e = g[1].trimmingCharacters(in: CharacterSet(charactersIn: " ,.")); guard e.range(of: #"^x ?= ?-?[\d.,]+$"#, options: .regularExpression) == nil else { return nil }
        if let v = p.g(#"\b(suma|produsul)(?: tuturor)? (?:solutiilor|radacinilor)"#) {
            let k = e.split(separator: "=").map { Calcul.expresie(String($0)) }; guard k.count == 2, let (a, _) = Analiza.citeste("(" + k[0] + ")-(" + k[1] + ")") else { return nil }
            let c = a.val(0), y = a.val(1), z = a.val(-1), A = (y + z) / 2 - c, B = (y - z) / 2; guard abs(A) > 1e-9, abs(a.val(2) - (4 * A + 2 * B + c)) < 1e-6, B * B - 4 * A * c >= 0 else { return nil }
            return v[1] == "suma" ? R(rezultat: s(-B / A), pasi: ["Relațiile lui Viète: x₁ + x₂ = −b/a = \(s(-B)) / \(s(A))"]) : R(rezultat: s(c / A), pasi: ["Relațiile lui Viète: x₁ · x₂ = c/a = \(s(c)) / \(s(A))"])
        }
        return Calcul.rezolva("rezolva " + e)
    }
    static func suma1n(_ p: Problema) -> R? {
        guard let g = p.g(#"\bsuma (?:primelor |tuturor )?(\d+)? ?(?:de )?(?:numere(?:lor)?|nr) (naturale|pare|impare)(?: nenule| consecutive)?(?: (?:de la|pana la|mai mici (?:sau egale )?(?:cu|decat)) (\d+)(?: (?:la|pana la) (\d+))?)?\W*$"#) else { return nil }
        if !g[1].isEmpty, g[3].isEmpty, let n = Int(g[1]), n < 1_000_000 {
            return g[2] == "naturale" ? (p.are("nenule") ? R(rezultat: s(Double(n * (n + 1) / 2)), pasi: ["1 + 2 + … + \(n) = n(n + 1)/2 = \(n) · \(n + 1) / 2"]) : R(rezultat: "\(s(Double(n * (n - 1) / 2))) dacă începem cu 0, \(s(Double(n * (n + 1) / 2))) dacă începem cu 1", pasi: ["1 + 2 + … + n = n(n + 1)/2"])) : g[2] == "pare" ? R(rezultat: s(Double(n * (n + 1))), pasi: ["2 + 4 + … + \(2 * n) = n(n + 1) = \(n) · \(n + 1)"]) : R(rezultat: s(Double(n * n)), pasi: ["1 + 3 + … + \(2 * n - 1) = n² = \(n)²"])
        }
        guard g[1].isEmpty, let x = Int(g[3]), !p.are("mai mici") else { return nil }
        var a = g[4].isEmpty ? 1 : x, b = g[4].isEmpty ? x : Int(g[4])!; guard a <= b, b < 1_000_000_000 else { return nil }
        let pas = g[2] == "naturale" ? 1 : 2; if pas == 2 { let r = g[2] == "pare" ? 0 : 1; if a % 2 != r { a += 1 }; if b % 2 != r { b -= 1 }; guard a <= b else { return nil } }
        let n = (b - a) / pas + 1; return R(rezultat: s(Double((a + b) * n / 2)), pasi: ["Sunt \(s(Double(n))) termeni, de la \(a) la \(b).", "S = (\(a) + \(b)) · \(n) / 2"])
    }
    /// „cat vine 15 la suta din 240”: procentul dintr-un număr, cu orice verb în față.
    static func procentDin(_ p: Problema) -> R? {
        guard p.m.count == 2, let g = p.g(#"^(?:cat|cati|cate|care)\b(?: (?:vine|ar veni|iese|da|inseamna|reprezinta|e|este|fac|face|sunt|ar fi|i))? (?:lei (?:sunt|inseamna) )?(\#(N)) ?(?:%|la suta) (?:din|de) (\#(N))( ?(?:de )?[a-z€]+)?\W*$"#) else { return nil }
        let v = nr(g[1]) * nr(g[2]) / 100; return R(rezultat: rez(v, p.una("bani")?.simbol ?? g[3].trimmingCharacters(in: .whitespaces)), pasi: ["\(s(nr(g[1]))) / 100 · \(s(nr(g[2]))) = \(s(v))"])
    }
    static func inProcente(_ p: Problema) -> R? {
        if let g = p.g(#"(\d+) ?/ ?(\d+) (?:in|ca|la) (?:procent|procente|suta)\b|\bcat la suta (?:e|este|inseamna|reprezinta|sunt) (\d+)/(\d+)|\bce procent (?:e|este|inseamna|reprezinta) (\d+)/(\d+)"#) { let a = nr(g[1] + g[3] + g[5]), b = nr(g[2] + g[4] + g[6]); guard b != 0 else { return nil }; return R(rezultat: "\(s(a / b * 100, 2))%", pasi: ["\(s(a)) : \(s(b)) = \(s(a / b, 4))", "\(s(a / b, 4)) · 100 = \(s(a / b * 100, 2))%"]) }
        if let g = p.g(#"(0[.,]\d+) (?:in|ca) procent"#) { let a = nr(g[1]); return R(rezultat: "\(s(a * 100))%", pasi: ["\(s(a)) · 100"]) }
        if let g = p.g(#"\bce procent\w* (?:e|este|inseamna|reprezinta|sunt|din) (\#(N)) (?:din|sunt|reprezinta|e|este) (\#(N))|\bcat la suta (?:e|este|inseamna|reprezinta|sunt|din) (\#(N)) (?:din|sunt|reprezinta|e|este) (\#(N))"#) {
            var a = nr(g[1] + g[3]), b = nr(g[2] + g[4]); if p.are(#"(?:procent\w*|suta) din \d"#) { (a, b) = (b, a) }; guard b != 0 else { return nil }
            return R(rezultat: "\(s(a / b * 100, 2))%", pasi: ["\(s(a)) / \(s(b)) · 100 = \(s(a / b * 100, 2))%"])
        }
        return nil
    }
    static func rateEgale(_ p: Problema) -> R? {
        guard let g = p.g(#"\bin (\#(NL)) (?:de )?(?:rate|luni)\b"#), p.are(#"\brat[ae]\b"#), let b = p.una("bani"), p.toate("bani").count == 1, p.toate("procent").allSatisfy({ $0.n == 0 }), !p.are("avans|aconto") else { return nil }
        let n = nl(g[1]); guard n > 1 else { return nil }; return R(rezultat: "\(bani(b.v / n, b.simbol)) pe lună", pasi: ["\(s(b.v)) / \(s(n)) = \(bani(b.v / n, b.simbol))"])
    }
    /// „0,8 kWh pe zi, cât mă costă pe lună la 1,2 lei”: consumul pe perioadă, înmulțit cu prețul.
    static func peZiCuPret(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) ?(?:de )?(kwh|l|litri|kg|m3|m\^3|pachete?|cafele|bilete) (?:pe|/|in fiecare) ?(zi|saptamana|luna)\b"#), let c = p.g(#"\b(?:pe|intr-o|intr-un|in|pentru) (?:(\#(NL)) (?:de )?)?(saptamana|saptamani|luna|luni|an|ani|zile)\b(?!.*\b(?:pe|intr-o|intr-un|in) (?:saptamana|luna|an)\b)"#), let pr = p.una("lei/kWh")?.n ?? p.una("bani")?.v, p.toate("procent").isEmpty else { return nil }
        let per = g[3], tp = perioada(c[2]), n = c[1].isEmpty ? 1 : nl(c[1]); guard tp != per else { return nil }
        let k = per == "luna" && tp == "an" ? 12 : per == "saptamana" && tp == "an" ? 52 : zileIn[tp]! / zileIn[per]!, q = nr(g[1]) * k * n
        return R(rezultat: bani(q * pr), pasi: ["\(s(nr(g[1]))) · \(s(k * n)) = \(s(q)) \(g[2] == "kwh" ? "kWh" : g[2])\(tp == "luna" ? " (30 de zile)" : "")", "\(s(q)) · \(s(pr)) = \(bani(q * pr))"])
    }
    static func pastile(_ p: Problema) -> R? {
        guard p.are(#"\bcat[ei]\b"#), let g = p.g(#"\b(?:cate )?(\#(NL)) (pastil\w*|tablet\w*|capsul\w*|comprimat\w*|doz\w*|lingurit\w*|pic\w*) [^.?]{0,20}?(?:la (?:fiecare )?(\#(N)) (?:de )?ore|de (\#(NL)) ori pe zi|pe zi)"#), let z = p.g(#"\b(?:in|timp de|pentru|dupa)\s(\#(NL)) (?:de )?(zile|zi|saptamani|saptamana)\b|\b(?:intr-)(o) (saptamana)\b"#) else { return nil }
        let ori = !g[3].isEmpty ? 24 / nr(g[3]) : !g[4].isEmpty ? nl(g[4]) : 1, zile = nl(z[1] + z[3]) * (z[2] + z[4]).withSapt, v = nl(g[1]) * ori * zile; guard v > 0 else { return nil }
        return R(rezultat: s(v), pasi: (g[3].isEmpty ? [] : ["24 h / \(s(nr(g[3]))) h = \(s(ori)) pe zi"]) + ["\(s(nl(g[1]) * ori)) pe zi · \(s(zile)) zile = \(s(v))"])
    }
    static func minuteInOre(_ p: Problema) -> R? {
        guard p.toate("timp").count == 1, let t = p.una("timp"), t.factor < 86400, p.m.count == 1, !p.are(#"\b(?:pe|in fiecare|intr-o|in|intr-un) ?(?:zi|noapte|saptamana|luna|an|seara)\b"#), p.are(#"\b(?:in|cate) (?:ore|minute|secunde|ore si minute)\b"#), p.are(#"cat|insemn|inseamn|transform|\bfac\b|\bsunt\b"#) else { return nil }
        if p.are(#"\b(?:in|cate) minute\b"#) { return t.simbol == "min" ? nil : R(rezultat: "\(s(t.v / 60)) min", pasi: ["\(s(t.n)) · \(s(t.factor / 60)) = \(s(t.v / 60))"]) }
        if p.are(#"\b(?:in|cate) secunde\b"#) { return R(rezultat: "\(s(t.v)) s", pasi: ["\(s(t.n)) · \(s(t.factor)) = \(s(t.v))"]) }
        return t.v < 3600 ? nil : R(rezultat: durata(t.v), pasi: ["\(s(t.n)) \(t.simbol) = \(s(t.v / 3600, 2)) h", "1 oră = 60 de minute"])
    }
    static func inParalel(_ p: Problema) -> R? {
        guard p.are("paralel"), p.are("rezisten|rezistor|ohm"), !p.are(#"\bserie\b"#), p.toate("tensiune").isEmpty, let g = p.g(#"(\#(N)(?:(?:, ?| si )\#(N))+) ?(?:de )?(?:ohmi|ω|ohm)"#) else { return nil }
        let v = toateGrupurile(N, g[1]).map { nr($0[0]) }; guard v.count >= 2, v.allSatisfy({ $0 > 0 }) else { return nil }; let y = v.reduce(0) { $0 + 1 / $1 }
        return R(rezultat: "\(s(1 / y, 3)) Ω", pasi: ["În paralel: 1/R = " + v.map { "1/" + s($0) }.joined(separator: " + ") + " = \(s(y, 4))", "R = 1 / \(s(y, 4)) = \(s(1 / y, 3)) Ω"])
    }
    /// „un inch câți cm are?”
    static func inchInvers(_ p: Problema) -> R? {
        guard let g = p.g(#"^\W*(?:si |dar )?(?:un|o|1) ([a-z]+) (?:cat[iae]?) ([a-z]+) (?:are|au|sunt|are in el|inseamna|face)\W*$"#) else { return nil }
        let a = "cat inseamna 1 " + g[1] + " in " + g[2], b = "cati " + g[2] + " are 1 " + g[1]
        return Calcul.rezolva(a) ?? kilometriMile(Problema(b))
    }
    /// „Mihai are 45, iar Ana cu 18 mai mult. Cât au împreună?”, „de 3 ori mai mult”
    static func impreuna(_ p: Problema) -> R? {
        guard p.are(#"\bimpreuna\b|\bin total\b|\bla un loc\b|\bamandoi\b"#), let g = p.g(#"\b(?:(cu) (\#(N)) ?(?:de )?[a-z€]* ?|(de) (\#(NL)) ori )mai (mult|putin|mare|mic)[aei]*\b"#), p.m.count == 2 || !g[3].isEmpty && p.m.count >= 1 else { return nil }
        let d = g[1].isEmpty ? nl(g[4]) : nr(g[2]); guard let a = p.m.first(where: { $0.n != d }) ?? (p.m.count == 2 ? p.m[0] : nil) else { return nil }
        let plus = g[5] == "mult" || g[5] == "mare", b = g[1].isEmpty ? (plus ? a.n * d : a.n / d) : (plus ? a.n + d : a.n - d); guard b >= 0 else { return nil }
        let u = a.fel == "bani" ? a.simbol : a.simbol.isEmpty ? "" : a.simbol
        return R(rezultat: rez(a.n + b, u), pasi: ["Al doilea: \(s(a.n)) \(g[1].isEmpty ? (plus ? "·" : "/") : (plus ? "+" : "−")) \(s(d)) = \(s(b))", "\(s(a.n)) + \(s(b)) = \(rez(a.n + b, u))"])
    }
    /// „28 de elevi, 12 băieți, ce procent sunt fete?”: partea care n-a fost dată.
    static func restProcent(_ p: Problema) -> R? {
        guard p.toate("procent").isEmpty, p.m.count == 2, let q = p.g(#"\b(?:ce procent\w*|cat la suta|cate procente)\b (.*?)\W*$"#), p.m.allSatisfy({ $0.fel.isEmpty }) else { return nil }
        let t = max(p.m[0].n, p.m[1].n), x = min(p.m[0].n, p.m[1].n), mic = p.m[0].n == x ? p.m[0] : p.m[1]; guard t > x, x > 0 else { return nil }
        let grs = "gres|corect|pierd|castig|promov|picat|cazut|absent|prezent|trecut", jur = p.brut.isEmpty ? "" : String(p.t.dropLast(q[0].count))
        let cerut = Probleme.toateGrupurile(grs, q[1]).map { $0[0] }.first, dat = Probleme.toateGrupurile(grs, jur).map { $0[0] }.last
        let altul: Bool
        if let c = cerut, let d = dat { altul = c != d } else if !mic.cuvant.isEmpty, cerut == nil { let r = Text.radacina(mic.cuvant), w = Text.cuvinte(q[1]).filter { !Text.goale.contains($0) }.map(Text.radacina); guard !w.isEmpty else { return nil }; let tot = Text.radacina((p.m[0].n == t ? p.m[0] : p.m[1]).cuvant); altul = !w.contains(r) && !w.contains(tot) } else { return nil }
        let v = altul ? t - x : x
        return R(rezultat: "\(s(v / t * 100, 1))%", pasi: (altul ? ["\(s(t)) − \(s(x)) = \(s(v))"] : []) + ["\(s(v)) / \(s(t)) · 100 = \(s(v / t * 100, 1))%"])
    }
    /// „Câte poze de 4 MB încap pe un card de 32 GB?”
    static func incap(_ p: Problema) -> R? {
        guard p.are(#"\bincap|\bintra pe|\bpot (?:pune|salva|stoca)"#) else { return nil }
        let d = p.toate("date"); guard d.count == 2, p.m.count == 2, let mic = d.min(by: { $0.v < $1.v }), let mare = d.max(by: { $0.v < $1.v }), mic.v > 0 else { return nil }
        return R(rezultat: "≈ \(s(floor(mare.v / mic.v + 1e-9)))", pasi: ["\(s(mare.n)) \(mare.simbol) = \(s(mare.v / mic.factor)) \(mic.simbol)", "\(s(mare.v / mic.factor)) / \(s(mic.n)) = \(s(mare.v / mic.v, 1))", "În practică ceva mai puține: o parte din spațiu e a sistemului."])
    }
    /// „35 de minute de 4 ori pe săptămână”
    static func repetari(_ p: Problema) -> R? {
        guard p.toate("bani").isEmpty, let g = p.g(#"\bde (\#(NL)) ori (?:pe|in|intr-o|intr-un) (zi|saptamana|luna|an)\b"#), let t = p.toate("timp").first(where: { $0.v > 0 && $0.n != nl(g[1]) }), p.toate("timp").count == 1, p.are(#"\bcat"#), p.toate("lungime").isEmpty else { return nil }
        let k = nl(g[1]); return R(rezultat: "\(durata(k * t.v)) pe \(g[2] == "saptamana" ? "săptămână" : g[2] == "luna" ? "lună" : g[2])", pasi: ["\(s(k)) · \(s(t.n)) \(t.simbol) = \(s(k * t.n)) \(t.simbol)"])
    }
    /// Bucăți cu preț, plus livrare sau bacșiș, împărțite la persoane.
    static func comanda(_ p: Problema) -> R? {
        guard p.toate("procent").isEmpty, let g = p.g(#"\b(\#(NL)) ([a-z]{3,}) (?:a|la|de|x) (?:cate )?(\#(N)) ?(?:de )?(?:lei|ron|euro|€)"#), let om = p.g(#"\b(?:suntem|eram|vom fi|mergem) (?:in )?(\#(NL))\b|\b(?:impart\w*|imparte\w*) (?:la|intre) (\#(NL))\b|\b(\#(NL)) (?:de )?(?:persoane|prieteni|colegi|oameni)\b"#), p.are(#"\bcat"#) else { return nil }
        let n = nl(g[1]), pret = nr(g[3]), oameni = nl(om[1] + om[2] + om[3]); guard oameni > 0 else { return nil }
        let alte = p.toate("bani").filter { $0.n != pret }; guard alte.isEmpty || p.are(#"livrar|transport|bacsis|\bplus\b|ambalaj"#), p.m.count <= 3 + alte.count else { return nil }
        let t = n * pret + alte.reduce(0) { $0 + $1.n }, u = p.una("bani")!.simbol
        return R(rezultat: "\(bani(t / oameni, u)) de persoană", pasi: ["\(s(n)) · \(s(pret))\(alte.map { " + " + s($0.n) }.joined()) = \(bani(t, u))", "\(s(t)) / \(s(oameni)) = \(bani(t / oameni, u))"])
    }
    static let ALTA = #"(?:un|una|unul|unei|unui|o|fiecare|bucata|1)"#
    static func simplu(_ p: Problema) -> Bool { p.toate("procent").isEmpty && p.toate("viteză").isEmpty && !p.are(#"dobanda|\brate\b|reduc|scump|raport|probabil|medi[ae]\b|rest(?:ul)?\b"#) }
    static func rest(_ p: Problema) -> R? {
        guard p.are(#"\brest\w*\b"#), p.are(#"plat|cost|\bdau\b|cumpar"#), p.toate("procent").isEmpty else { return nil }
        let v = p.m.filter { $0.fel == "bani" || $0.fel.isEmpty }; guard v.count == 2, p.m.count == 2, p.toate("bani").count >= 1 else { return nil }
        let a = max(v[0].n, v[1].n), b = min(v[0].n, v[1].n), u = p.una("bani")!.simbol; return R(rezultat: bani(a - b, u), pasi: ["\(s(a)) − \(s(b)) = \(bani(a - b, u))"])
    }
    /// „1200 lei, adică 40% din cât îmi trebuie”: întregul, când se știe o parte.
    static func parteDin(_ p: Problema) -> R? {
        guard p.m.count == 2, let c = p.una("procent"), c.v > 0, let g = p.g(#"(\#(N)) ?(?:de )?([a-z€]*),? (?:adica|inseamna|reprezinta|care (?:e|este|inseamna|reprezinta)|sunt|e|este|ceea ce inseamna)(?: doar| numai)? (\#(N)) ?(?:%|la suta) din (?!\d)"#), p.are(#"\bcat|\btotal|\bintreg"#) else { return nil }
        let x = nr(g[1]) / c.v; let u = p.una("bani")?.simbol ?? (dupaNume[g[2]]?.2 ?? g[2]); return R(rezultat: rez(x, u), pasi: ["\(s(c.n))% din total = \(s(nr(g[1])))", "total = \(s(nr(g[1]))) / \(s(c.v)) = \(rez(x, u))"])
    }
    static func valuta(_ p: Problema) -> R? {
        guard p.toate("procent").isEmpty, p.m.count == 2 || p.m.count == 3 && p.m.contains(where: { $0.n == 1 }), let g = p.g(#"\b(?:un |1 )?(euro|dolar\w*|lir\w*|franc\w*)(?:ul)? (?:e|este|costa|face|are|=|la) (\#(N)) ?(?:de )?(?:lei|ron)"#), p.are("cat") else { return nil }
        let c = nr(g[2]); guard c > 0, let q = p.m.first(where: { $0.n != c && $0.n != 1 }) else { return nil }
        let inLei = p.are(#"cati lei|cat (?:inseamna|fac|e|este|primesc|da)\b.* in lei"#) || q.simbol != "lei" && !p.are(#"cati (?:euro|dolari|lire|franci)"#), v = inLei ? q.n * c : q.n / c, nume = g[1].hasPrefix("euro") ? "€" : g[1].hasPrefix("dol") ? "$" : g[1].hasPrefix("lir") ? "lire" : "franci"
        return R(rezultat: rez(v, inLei ? "lei" : nume), pasi: [inLei ? "\(s(q.n)) · \(s(c)) = \(bani(v))" : "\(s(q.n)) / \(s(c)) = \(s(v, 2))"])
    }
    /// „180 lei pentru 4 bilete, cât a fost unul?”, „3 kg costă 12 lei, cât costă un kg?”, „320 de pagini în 8 zile, câte pe zi?”
    static func unitar(_ p: Problema) -> R? {
        guard simplu(p), !p.are(#"consum|la suta|la 100|\d ?(?:de )?[a-z]+ (?:pe|/) ?(?:minut|ora|zi|secunda)"#), p.m.filter({ $0.n != 1 }).count == 2, p.are(#"\bcat[aei]?\b|\bcati\b"#) else { return nil }
        let v = p.m.filter { $0.n != 1 }
        // cât revine unuia
        if p.are(#"\bcat[aei]?\b[^.?]*\b(?:\#(ALTA)(?: singur[aă]?)?(?: (?:dintre ele|dintre ei|bilet|bucata|[a-z]{3,}))?|pe (?:zi|ora|minut|saptamana|luna|an|persoana|bucata|kilogram|kg|litru|metru|sedinta)|de (?:bucata|persoana|om)|fiecare)\W*$"#), v[0].fel != v[1].fel || v[0].fel.isEmpty {
            guard !p.are(#"\bcat(?:a|e|i)? (?:costa|platesc|dau|fac|iau)\b[^.?]* \d+[^.?]*\W*$"#) || p.t.range(of: #"\?.*\?"#, options: .regularExpression) != nil || p.are(#"\b(?:un|una|unul|o|fiecare)\b[^.?]*\W*$"#) else { return nil }
            let tot = v.first { $0.fel == "bani" } ?? (v[1].fel == "timp" ? v[0] : v[0].fel == "timp" ? v[1] : v[0]), n = tot.loc == v[0].loc ? v[1] : v[0]; guard n.n > 0 else { return nil }
            let ultim = p.t.range(of: #"(?<=[.?!,]) [^.?!]*\W*$"#, options: .regularExpression).map { String(p.t[$0]) } ?? p.t
            // datele nu stau în întrebare: altfel nu se știe ce se împarte la ce
            guard !ultim.contains(where: \.isNumber) || ultim == p.t else { return nil }
            let u = tot.fel == "bani" ? tot.simbol : tot.simbol.isEmpty ? "" : tot.simbol
            return R(rezultat: rez((tot.n / n.n * 1e6).rounded() / 1e6, u), pasi: ["\(s(tot.n)) / \(s(n.n)) = \(rez(tot.n / n.n, u))"])
        }
        return nil
    }
    /// Un preț pe bucată (sau „litrul e 7,2 lei”) și o altă cantitate: se înmulțește; dacă a doua cantitate e tot în bani, se împarte.
    static func peUnitate(_ p: Problema) -> R? {
        guard p.toate("viteză").isEmpty, !p.are(#"dobanda|\brate\b|raport|probabil|\brest"#) else { return nil }
        guard let g = p.g(#"\b(?:un|o|1|fiecare) ([a-z]{3,})(?: [a-z]{2,}){0,3}? (?:costa|e|este|are|cantareste|valoreaza|tine|dureaza) (\#(N)) ?(?:de )?([a-z€]+)"#)
            ?? p.g(#"\b([a-z]{3,}) (?:costa|e|este) (\#(N)) ?(?:de )?(lei|ron|euro|€) (?:pe |/ ?|un |o )?(?:kilogram\w*|kg|litr\w*|l|metr\w*|bucata)\b"#)
            ?? p.g(#"\b(litrul|kilogramul|metrul|biletul|bucata|ora|minutul) (?:[a-z]+ ){0,3}?(?:costa|e|este) (\#(N)) ?(?:de )?(lei|ron|euro|€)"#) else { return nil }
        let x = nr(g[2]), c = p.toate("procent"), alt = p.m.filter { $0.n != x && $0.fel != "procent" && $0.n != 1 }; guard x > 0, alt.count == 1, c.count <= 1, let q = alt.first else { return nil }
        let u = dupaNume[g[3]]?.2 ?? g[3]
        if q.fel == "bani", u == q.simbol || q.simbol == "lei" {
            guard c.isEmpty, p.are(#"\bcat[aei]?\b|\bcati\b"#), !p.are(#"\bcat (?:costa|platesc)\b"#) else { return nil }; let y = q.n / x; guard y >= 1, !p.are("la suta|procent|\\bacum\\b") else { return nil }; let intreg = !p.are("litr|kilogram|kg|metr|ulei|benzin|motorin")
            return R(rezultat: s(intreg ? floor(y + 1e-9) : y, 2), pasi: ["\(s(q.n)) / \(s(x)) = \(s(y, 2))"] + (intreg && y != floor(y) ? ["Se iau doar bucăți întregi; rămân \(bani(q.n - floor(y) * x, u))."] : []))
        }
        let rad = Text.radacina(g[1]); guard q.fel.isEmpty || q.fel == "timp" && ["or", "minut"].contains(where: { rad.hasPrefix($0) }) || Text.radacina(q.cuvant) == rad || ["masă", "volum", "lungime"].contains(q.fel) && p.are(#"(?:pe |/ ?|un |o |)?(?:kilogram|kg|litr|metr)"#), q.cuvant.isEmpty || Text.radacina(q.cuvant).prefix(3) == rad.prefix(3) || !q.fel.isEmpty || p.are(#"\bcat (?:costa|platesc|fac|dau)\b[^.?]*\W*$"#) else { return nil }
        guard p.are(#"\bcat\b|\bcati\b|\bcate\b"#) else { return nil }
        var v = q.n * x, pasi = ["\(s(q.n)) · \(s(x)) = \(rez(v, u))"]; if u == "lei" || u == "€" { guard ajusteaza(p, &v, &pasi, u) else { return nil } } else if !c.isEmpty { return nil }
        return R(rezultat: rez(v, u), pasi: pasi)
    }
    /// „9 calorii pe minut, 40 de minute”; „5000 mAh, consumă 400 mAh pe oră”.
    static func inDurata(_ p: Problema) -> R? {
        guard p.toate("procent").isEmpty, p.toate("viteză").isEmpty, let g = p.g(#"(\#(N)) ?(?:de )?([a-z]+)? (?:pe|/|la fiecare|in fiecare|la|intr-un|intr-o) ?(minut|ora|secunda|zi)\b"#), g[2] != "km", !p.are("kwh|lei|euro|dobanda|la suta|la 100") else { return nil }
        let r = nr(g[1]), f = ["minut": 60.0, "ora": 3600, "secunda": 1, "zi": 86400][g[3]]!, alt = p.m.filter { $0.n != r && $0.n != 1 }; guard r > 0, alt.count == 1 else { return nil }
        if alt[0].fel == "timp" { let v = r * alt[0].v / f; return R(rezultat: "\(s(v))\(g[2].isEmpty ? "" : " " + g[2])", pasi: ["\(s(alt[0].v / f)) · \(s(r)) = \(s(v))"]) }
        guard p.are(#"\bcat (?:timp|ma tine|tine|dureaza|rezista)|\bin cat|\bcate (?:ore|zile|minute)|\bdupa cat"#), alt[0].cuvant == g[2] || alt[0].simbol == g[2] || alt[0].fel.isEmpty || Text.radacina(alt[0].cuvant) == Text.radacina(g[2]) || dupaNume[g[2]]?.1 == alt[0].fel else { return nil }
        let tot = dupaNume[g[2]].map { alt[0].v / $0.3 } ?? alt[0].n, t = tot / r * f; return R(rezultat: t < 86400 * 2 ? durata(t) : "\(s(t / 86400, 1)) zile", pasi: ["\(s(tot)) / \(s(r)) = \(s(tot / r, 2)) \(g[3] == "ora" ? "h" : g[3] == "minut" ? "min" : g[3] == "zi" ? "zile" : "s")"])
    }
    /// Mai multe cheltuieli, atât: „câți bani se duc pe lună?”
    static func cheltuieli(_ p: Problema) -> R? {
        guard p.toate("procent").isEmpty, p.are(#"\b(?:cat|cati bani|cat imi)\b[^.?]*\b(?:se duc|in total|total|la un loc|cheltui\w*|platesc|costa|am dat|dau|strang|am strans|am)\b[^.?]*\W*$"#), !p.are(#"raman|rest|imi trebuie|impart|fiecare|castig|salari|economis|diferenta|gratis|oferta|la pret|cadou|\bunul (?:costa|e)|\buna (?:costa|e)|\b\d+ (?:de )?(?!lei|bani|euro|ron|si\b|iar\b|pe\b|apoi|plus|in\b|la\b|dolari|cat\b)[a-z]{3,}|mai mult|mai putin|\bpe (?:zi|ora|bucata|kg)|\d ?(?:kg|litri|buc|bilet)|\brate\b|\ba \d|\bla \d|\bcate \d"#) else { return nil }
        let v = p.m; guard v.count >= 2, v.contains(where: { $0.fel == "bani" }), v.allSatisfy({ $0.fel == "bani" || $0.fel.isEmpty }), Set(p.toate("bani").map(\.simbol)).count == 1 else { return nil }
        let t = v.reduce(0) { $0 + $1.n }, u = p.una("bani")!.simbol; return R(rezultat: bani(t, u), pasi: [v.map { s($0.n) }.joined(separator: " + ") + " = \(bani(t, u))"])
    }
    static func anNastere(_ p: Problema) -> R? {
        guard let g = p.g(#"\bnascut\w* (?:in|pe [^.?]{0,20}?) ?(?:anul )?(1[89]\d\d|20\d\d)\b.*?\b(1[89]\d\d|2[01]\d\d)\b"#) ?? p.g(#"\b(1[89]\d\d|20\d\d)\b.*\bnascut\w*.*\b(1[89]\d\d|2[01]\d\d)\b"#), p.are(#"\bcati ani|\bce varsta"#), let a = Int(g[1]), let b = Int(g[2]), b >= a else { return nil }
        return R(rezultat: "\(b - a) ani", pasi: ["\(b) − \(a) = \(b - a)", "Înainte de ziua de naștere din acel an, cu unul mai puțin."])
    }
    static func nota4(_ p: Problema) -> R? {
        guard p.are(#"\bce nota|\bcat (?:trebuie sa iau|imi trebuie)"#), let m = p.g(#"\bmedia\b[^.?\d]{0,30}(\#(N))"#) else { return nil }
        let t = nr(m[1]), n = p.m.filter { $0.fel.isEmpty && $0.n >= 1 && $0.n <= 10 && $0.n == $0.n.rounded() && $0.n != t }.map(\.n); guard n.count >= 2, t <= 10, t >= 1, !p.are(#"\b(?:la|din|cu|am) \#(NL) note"#) else { return nil }
        let x = t * Double(n.count + 1) - n.reduce(0, +); return R(rezultat: x > 10 ? "Nu ajunge o singură notă" : x <= 1 ? "Orice notă" : x == 10 ? "Nota 10" : "Cel puțin \(s(x))", pasi: ["Suma de care ai nevoie: \(s(t)) · \(n.count + 1) = \(s(t * Double(n.count + 1)))", "Ai deja: \(n.map { s($0) }.joined(separator: " + ")) = \(s(n.reduce(0, +)))", "\(s(t * Double(n.count + 1))) − \(s(n.reduce(0, +))) = \(s(x))\(x > 10 ? ", mai mult decât 10" : "")"])
    }
    static func masaApei(_ p: Problema) -> R? {
        guard p.are("cantar|greutate|\\bmasa\\b"), p.are(#"\bapa\b|\bapei\b"#), let g = p.g(#"(\#(N)) ?(cm|m|dm)? ?(?:x|pe|\*|×|si|,) ?(\#(N)) ?(cm|m|dm)? ?(?:x|pe|\*|×|si|,) ?(\#(N)) ?(cm|m|dm)"#) else { return nil }
        let k = ["cm": 0.1, "m": 10, "dm": 1.0], u = k[g[6]]!, v = nr(g[1]) * (k[g[2]] ?? u) * nr(g[3]) * (k[g[4]] ?? u) * nr(g[5]) * u
        return R(rezultat: "\(s(v)) kg", pasi: ["V = \(s(nr(g[1]))) · \(s(nr(g[3]))) · \(s(nr(g[5]))) \(g[6])³ = \(s(v)) l", "Un litru de apă are aproximativ 1 kg."])
    }
    static func arieVopsea(_ p: Problema) -> R? {
        let a = p.toate("arie"); guard a.count == 2, p.are(#"vopse|lavabil|zugrav|\blac\b"#), let ac = p.g(#"\b(?:litru|l)\b[^.\d]{0,30}(\#(N)) ?(?:de )?(?:m\^?2|mp|metri patrati)|(\#(N)) ?(?:de )?(?:m\^?2|mp|metri patrati) (?:pe|/|la|cu un) ?(?:un )?(?:litru|l)\b"#).map({ nr($0[1] + $0[2]) }), ac > 0, let x = a.first(where: { $0.n != ac }) else { return nil }
        let st = p.g(#"\b(\#(NL)) (?:de )?(?:strat|straturi|maini|mana)\b"#).map { nl($0[1]) } ?? 1
        return R(rezultat: "\(s(x.n * st / ac, 2)) l", pasi: ["\(s(x.n))\(st > 1 ? " · \(s(st)) straturi" : "") = \(s(x.n * st)) m²", "\(s(x.n * st)) / \(s(ac)) = \(s(x.n * st / ac, 2)) l"])
    }
    /// Consumul la suta de kilometri, dus-întors.
    static func consumDus(_ p: Problema) -> R? {
        guard p.are(#"dus[- ]?(?:si )?[- ]?intors"#), let g = p.g(#"(\#(N)) ?(?:de )?(?:l|litri|litru)(?: de [a-z]+)? ?(?:la|/) ?(?:suta|100)"#), let d = p.toate("lungime").first(where: { $0.simbol == "km" && $0.n != 100 }) else { return nil }
        let l = d.n * 2 * nr(g[1]) / 100; var pasi = ["Dus-întors: 2 · \(s(d.n)) = \(s(d.n * 2)) km", "\(s(d.n * 2)) / 100 · \(s(nr(g[1]))) = \(s(l)) l"]
        if let b = p.una("bani"), p.are("cost|bani|plat|lei") { pasi.append("\(s(l)) · \(s(b.v)) = \(bani(l * b.v, b.simbol))"); return R(rezultat: bani(l * b.v, b.simbol), pasi: pasi) }
        return R(rezultat: "\(s(l)) l", pasi: pasi)
    }
    static func zileInLuna(_ p: Problema) -> R? {
        guard let g = p.g(#"\bcate zile (?:are|sunt in|avea|a avut)(?: luna)? (\#(luni.joined(separator: "|")))\b"#), let i = luni.firstIndex(of: g[1]) else { return nil }
        let an = p.g(#"\b(1[5-9]\d\d|2\d\d\d)\b"#).flatMap { Int($0[1]) }, bis = an.map { $0 % 4 == 0 && $0 % 100 != 0 || $0 % 400 == 0 } ?? p.are("bisect")
        if i == 1 { return R(rezultat: bis ? "29 de zile" : an != nil || p.are("nebisect|obisnuit") ? "28 de zile" : "28 de zile, iar în anii bisecți 29", pasi: ["Anii bisecți se împart exact la 4 (cei care se termină în 00, doar dacă se împart la 400)."]) }
        return R(rezultat: "\([31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][i]) de zile", pasi: ["Lunile cu 30 de zile: aprilie, iunie, septembrie, noiembrie."])
    }
    static let zileIn: [String: Double] = ["zi": 1, "saptamana": 7, "luna": 30, "an": 365, "ora": 1 / 24.0, "minut": 1 / 1440.0]
    static func perioada(_ x: String) -> String { x.hasPrefix("zi") ? "zi" : x.hasPrefix("sapt") ? "saptamana" : x.hasPrefix("lun") ? "luna" : x.hasPrefix("an") ? "an" : x.hasPrefix("or") ? "ora" : "minut" }
    static let perioadaRo = ["zi": "zile", "saptamana": "săptămâni", "luna": "luni", "an": "ani", "ora": "ore", "minut": "minute"]
    /// „24 de pagini pe zi, în câte zile termin 408”, „3 lei pe zi, cât strâng într-un an”.
    static func ritmFix(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) ?(?:de )?([a-z%€$]+) (?:pe|/|la|in fiecare|fiecare|intr-o|intr-un) ?(zi|noapte|seara|saptamana|luna|an|ora|minut)\b(?! si \d)"#), g[2] != "km", !p.are(#"viteza|km/h|kwh|dobanda|lucrez|platit|\bkw\b|calorif|consum"#), p.toate("procent").isEmpty else { return nil }
        let r = nr(g[1]), per = ["noapte", "seara"].contains(g[3]) ? "zi" : g[3], u = p.toate("bani").first { $0.n == r }?.simbol ?? g[2]
        guard r > 0 else { return nil }
        let alte = p.m.filter { $0.n != r }
        if let c = p.g(#"\bin (?:cat timp|cate (zile|saptamani|luni|ore|minute)|cat)\b|\bcate (zile|saptamani|luni|ore) (?:imi ia|dureaza|fac|imi trebuie)|\bcand (?:termin|strang|ajung)"#), alte.count == 1, alte[0].fel == "bani" || alte[0].fel.isEmpty || ["ml", "l", "g", "kg", "km", "m"].contains(alte[0].simbol) {
            let tot = alte[0].fel.isEmpty || alte[0].fel == "bani" ? alte[0].n : { () -> Double in dupaNume[g[2]].map { alte[0].v / $0.3 } ?? alte[0].n }()
            var x = tot / r, cu = per; let cer = c[1] + c[2]; if !cer.isEmpty, perioada(cer) != per { x *= zileIn[per]! / zileIn[perioada(cer)]!; cu = perioada(cer) }
            let sus = ceil(x - 1e-9), n = perioadaRo[cu]!
            return R(rezultat: "\(s(sus)) \(sus >= 20 ? "de " : "")\(n)", pasi: ["\(s(tot)) / \(s(r)) = \(s(tot / r, 2))"] + (sus - x > 1e-6 ? ["Se rotunjește în sus: ultima parte cere încă o \(per == "zi" ? "zi" : "perioadă")."] : []))
        }
        guard p.are(#"\bcat\b|\bcati\b|\bcate\b"#), let c = p.g(#"\b(?:in|intr-|dupa|peste|timp de|pentru|pe)\s?(\#(NL)) (?:de )?(zi|zile|saptamana|saptamani|luna|luni|an|ani)\b|\b(saptamanal|lunar|anual)\b"#), alte.filter({ $0.fel != "timp" }).isEmpty else { return nil }
        let n = c[3].isEmpty ? nl(c[1]) : 1, tp = c[3].isEmpty ? perioada(c[2]) : ["saptamanal": "saptamana", "lunar": "luna", "anual": "an"][c[3]]!
        guard tp != per else { return R(rezultat: rez(r * n, u), pasi: ["\(s(r)) · \(s(n)) = \(s(r * n))"]) }
        let k = per == "luna" && tp == "an" ? 12 : per == "saptamana" && tp == "an" ? 52 : zileIn[tp]! / zileIn[per]!
        return R(rezultat: rez(r * n * k, u), pasi: ["\(s(r)) · \(n == 1 ? "" : "\(s(n)) · ")\(s(k)) = \(s(r * n * k))\(tp == "luna" && per == "zi" ? " (o lună de 30 de zile)" : "")"])
    }

    // MARK: Drum și timp

    static func ceasuri(_ p: Problema) -> [Double] { toateGrupurile(#"\b([01]?\d|2[0-3]):([0-5]\d)\b"#, p.t).map { nr($0[1]) * 60 + nr($0[2]) } }
    static func oraText(_ m: Double) -> String { let x = (Int(m.rounded()) % 1440 + 1440) % 1440; return "\(x / 60):" + String(format: "%02d", x % 60) + (m >= 1440 ? ", a doua zi" : "") }
    /// Distanță, viteză, pauze, ora plecării: ce lipsește se calculează.
    static func calatorie(_ p: Problema) -> R? {
        let d = p.toate("lungime").filter { $0.factor >= 1000 }, v = p.toate("viteză"), t = p.toate("timp"), h = ceasuri(p)
        guard !p.are("medi[ei] aritm|intalnesc|\\bajunge din urma|prinde|sens|fran"), v.count <= 1, d.count == 1 || d.isEmpty && v.count == 1 else { return nil }
        var pauze = 0.0, pasPauze: [String] = []
        for g in toateGrupurile(#"\b(\#(NL)) (?:pauz[ae]|opriri|oprire) (?:de )?(?:cate )?(\#(N)) ?(?:de )?(min\w*|ore|ora|h)"#, p.t) { let m = nr(g[2]) * (g[3].hasPrefix("min") ? 60 : 3600); pauze += nl(g[1]) * m; pasPauze.append("Pauze: \(s(nl(g[1]))) · \(durata(m)) = \(durata(nl(g[1]) * m))") }
        if let d = d.first, let v = v.first, h.count <= 1, p.are(#"\bcat\b|\bcand\b|\bce ora\b|\bcate ore\b"#), !p.are("consum|litri|motorina|benzina") {
            guard t.reduce(0, { $0 + $1.v }) <= pauze + 1 || pauze == 0 && t.isEmpty else { return nil }
            let x = d.v / v.v, tot = x + pauze; let pasi = ["t = d / v = \(s(d.v / 1000)) km / \(s(v.v * 3.6)) km/h = \(durata(x))"] + pasPauze + (pauze > 0 ? ["În total: \(durata(tot))"] : [])
            guard let st = h.first else { return R(rezultat: durata(tot), pasi: pasi) }
            let inapoi = p.are(#"trebuie sa (?:fiu|ajung)|ca sa (?:fiu|ajung)|vreau sa (?:fiu|ajung)"#), o = inapoi ? st - tot / 60 : st + tot / 60
            return R(rezultat: "\(inapoi ? "Pleci cel târziu" : "Ajungi") la \(oraText(o))", pasi: pasi + ["\(oraText(st)) \(inapoi ? "−" : "+") \(durata(tot)) = \(oraText(o))"])
        }
        if let d = d.first, v.isEmpty, h.isEmpty, pauze == 0, t.count == 1, p.are(#"\bvitez"#), !p.are("lumin|sunet|acceler") {
            let x = d.v / t[0].v; return R(rezultat: "\(s(x * 3.6, 2)) km/h", pasi: ["v = d / t = \(s(d.v / 1000)) km / \(s(t[0].v / 3600)) h = \(s(x * 3.6, 2)) km/h"])
        }
        return nil
    }
    static func laSuta(_ p: Problema) -> R? {
        guard p.are(#"la suta(?: de (?:km|kilometri))?|la 100|consum\w* (?:mediu|are)"#), p.toate("consum").isEmpty, let l = p.toate("volum").first(where: { $0.simbol == "l" }), let d = p.toate("lungime").first(where: { $0.simbol == "km" && $0.n != 100 }) ?? nil, p.toate("procent").isEmpty else { return nil }
        let x = l.n / d.n * 100; return R(rezultat: "\(s(x, 2)) l la 100 km", pasi: ["\(s(l.n)) l / \(s(d.n)) km · 100 = \(s(x, 2)) l"])
    }
    /// O oră și mai multe durate, sau doar durate care se adună.
    static func oraCuDurate(_ p: Problema) -> R? {
        let t = p.toate("timp").filter { $0.factor < 86400 }, h = ceasuri(p)
        guard !t.isEmpty, t.count == p.m.filter({ !$0.fel.isEmpty }).count, p.toate("lungime").isEmpty, !p.are(#"fus|decalaj|impreuna|amandoi|\bpe zi\b|de \w+ ori|\bpauze?\b.*cate|robinet|in cate zile"#) else { return nil }
        if p.are("ora locala|\\bdiferenta de fus|tokyo|londra|new york|paris") { return nil }
        let suma = t.reduce(0) { $0 + $1.v }, l = t.map { durata($0.v) }.joined(separator: " + ")
        if h.count == 1, p.are(#"\bcand\b|\bla ce ora\b|\bce ora\b"#) {
            let inapoi = p.are(#"trebuie sa (?:fiu|ajung|fie|plec)|ca sa (?:fiu|ajung|fie)|vreau sa (?:fiu|ajung|fie)|sa fie gata"#), o = h[0] + (inapoi ? -1 : 1) * suma / 60
            return R(rezultat: "La \(oraText(o < 0 ? o + 1440 : o))", pasi: ["\(oraText(h[0])) \(inapoi ? "−" : "+") \(t.count > 1 ? "(\(l))" : l) = \(oraText(o < 0 ? o + 1440 : o))"])
        }
        guard h.isEmpty, t.count >= 2, p.are(#"\bin total\b|\bin tot\b|\bcat (?:imi ia|dureaza|timp|stau|ma tine|tin)\b|\btoate\b|la un loc"#) else { return nil }
        return R(rezultat: durata(suma), pasi: ["\(l) = \(durata(suma))\(suma >= 3600 ? " (\(s(suma / 60)) min)" : "")"])
    }

    // MARK: Casă

    static func contor(_ p: Problema) -> R? {
        guard p.are(#"contor|index"#), p.are("cat|cost|plat"), let pret = p.una("lei/kWh")?.n ?? p.una("bani")?.v else { return nil }
        let v = p.m.filter { $0.fel != "bani" && $0.fel != "lei/kWh" && $0.n > 1 }.map(\.n); guard v.count == 2 else { return nil }
        let q = abs(v[1] - v[0]); return R(rezultat: bani(q * pret, "lei"), pasi: ["Consum: \(s(max(v[0], v[1]))) − \(s(min(v[0], v[1]))) = \(s(q))", "\(s(q)) · \(s(pret)) = \(bani(q * pret))"])
    }
    static func energieZile(_ p: Problema) -> R? {
        guard let w = p.toate("putere").first, let h = p.g(#"(\#(N)) ?(?:de )?(ore|h|ora|minute|min)\b(?: (?:pe|in fiecare|/) ?zi| zilnic)?"#), p.are("pe zi|zilnic|in fiecare zi"), p.are("kwh|consum|cost|factur|energie|plat") else { return nil }
        guard let g = p.g(#"\b(?:pe|in|intr-|pentru|timp de)\s?(\#(NL)) (?:de )?(saptamana|saptamani|luna|luni|zile|an)\b"#) else { return nil }
        let z = nl(g[1]) * zileIn[perioada(g[2])]!, buc = p.g(#"\b(\#(NL)) (?:de )?(?:becuri|calorifere|aparate|calculatoare|televizoare|ventilatoare)\b"#).map { nl($0[1]) } ?? 1, o = nr(h[1]) / (h[2].hasPrefix("m") ? 60 : 1), e = w.v / 1000 * o * z * buc
        let pas = "\(buc > 1 ? "\(s(buc)) · " : "")\(s(w.v / 1000)) kW · \(s(o)) h · \(s(z)) zile = \(s(e)) kWh"
        guard let pr = p.una("lei/kWh")?.n ?? p.una("bani")?.v else { return R(rezultat: "\(s(e)) kWh", pasi: [pas]) }
        return R(rezultat: bani(e * pr), pasi: [pas, "\(s(e)) · \(s(pr)) = \(bani(e * pr))"])
    }
    /// Perechile „a pe b”, în metri. O singură unitate, spusă la urmă, e a amândurora.
    static func dreptunghiuri(_ p: Problema) -> [(Double, Double, Int)] {
        let f = ["": 0.0, "m": 1, "metri": 1, "metru": 1, "cm": 0.01, "centimetri": 0.01, "mm": 0.001]
        return toateGrupurile(#"(\#(N)) ?(m|metri|metru|cm|centimetri|mm)? ?(?:lungime |lung\w* )?(?:x|pe|\*|×|si|ori) ?(\#(N)) ?(m|metri|metru|cm|centimetri|mm)\b(?! ?\^?2)"#, p.t).compactMap { g in
            let b = f[g[4]]!, a = g[2].isEmpty ? b : f[g[2]]!; return (nr(g[1]) * a, nr(g[3]) * b, (p.t as NSString).range(of: g[0]).location)
        }
    }
    static func suprafete(_ p: Problema) -> R? {
        guard p.are(#"vopse|zugrav|lavabil|perete|pereti|gresie|faianta|placi|parchet|gard|gardul|imprejmu|\bmp\b|metri patrati"#), p.toate("bani").count <= 1 else { return nil }
        var d = dreptunghiuri(p); guard let x = d.first else { return nil }
        // gard în jurul unui teren, cu poartă
        if p.are(#"\bmetri de gard|\bgard (?:cumpar|imi trebuie|am nevoie)|cat gard|imprejmu"#), p.toate("bani").isEmpty {
            let per = 2 * (x.0 + x.1), poarta = p.g(#"\bpoart\w+ (?:de |lata de )?(\#(N))"#).map { nr($0[1]) } ?? 0
            return R(rezultat: "\(s(per - poarta)) m", pasi: ["Perimetrul: 2 · (\(s(x.0)) + \(s(x.1))) = \(s(per)) m"] + (poarta > 0 ? ["Fără poartă: \(s(per)) − \(s(poarta)) = \(s(per - poarta)) m"] : []))
        }
        // câte plăci intră pe o suprafață
        if p.are(#"\bplaci|\bplac[ae]\b|gresie|faianta|dale"#), d.count == 2 {
            let mici = d.min { $0.0 * $0.1 < $1.0 * $1.1 }!, mari = d.max { $0.0 * $0.1 < $1.0 * $1.1 }!, a = mari.0 * mari.1, b = mici.0 * mici.1; guard b > 0, a > b * 2 else { return nil }
            var n = a / b, pasi = ["\(s(mari.0)) · \(s(mari.1)) = \(s(a)) m²", "O placă: \(s(mici.0)) · \(s(mici.1)) = \(s(b)) m²", "\(s(a)) / \(s(b)) = \(s(a / b, 2))"]
            if let c = p.una("procent") { n *= 1 + c.v; pasi.append("Cu \(s(c.n))% în plus: \(s(n, 2))") }
            return R(rezultat: "\(s(ceil(n - 1e-9))) de plăci", pasi: pasi)
        }
        guard p.are(#"vopse|zugrav|lavabil|\bmp\b|metri patrati"#), p.g(#"\d ?m? ?(?:x|pe) ?\d[\d.,]* ?m? ?(?:x|pe) ?\d"#) == nil else { return nil }
        var arie = x.0 * x.1, pasi: [String]
        if let h = p.g(#"inalt\w*(?: de| e| este)? ?(\#(N))|(\#(N)) ?m inalt"#), p.are("camer|pereti"), !p.are(#"\bgard|\bperete\b"#), nr(h[1] + h[2]) != x.0, nr(h[1] + h[2]) != x.1 { let i = nr(h[1] + h[2]); arie = 2 * (x.0 + x.1) * i; pasi = ["Pereții: 2 · (\(s(x.0)) + \(s(x.1))) · \(s(i)) = \(s(arie)) m²"] }
        else { pasi = ["\(s(x.0)) · \(s(x.1)) = \(s(arie)) m²"] }
        if let k = p.g(#"\b(\#(NL)) (?:de )?pereti\b"#).map({ nl($0[1]) }), k > 1, pasi[0].first!.isNumber { arie *= k; pasi.append("\(s(k)) pereți: \(s(arie)) m²") }
        if p.are(#"(?:ambele|amandoua|doua|2) (?:parti|fete)|si pe spate"#) { arie *= 2; pasi.append("Pe ambele părți: 2 · \(s(arie / 2)) = \(s(arie)) m²") }
        d.removeFirst()
        for g in d where p.are("fereastra|ferestre|geam|usa") { arie -= g.0 * g.1; pasi.append("Fără gol: \(s(g.0)) · \(s(g.1)) = \(s(g.0 * g.1)) m²; rămân \(s(arie)) m²") }
        let mp = p.toate("arie"), ac = p.g(#"(\#(N)) ?(?:l|litru|litri|un litru)?[^.\d]{0,26}?(?:acopera|ajunge|la|pentru|/) ?(?:cam |circa )?(\#(N)) ?(?:de )?(?:m\^?2|mp|metri patrati)"#)
        var acoperire: Double?
        if let g = p.g(#"\b(?:un|1) (?:litru|l)\b[^.\d]{0,30}(\#(N)) ?(?:de )?(?:m\^?2|mp|metri patrati)|(\#(N)) ?(?:de )?(?:m\^?2|mp|metri patrati) (?:pe|/|la|cu un|dintr-un|la un) ?(?:un )?(?:litru|l)\b"#) { acoperire = nr(g[1] + g[2]) } else if let ac, nr(ac[1]) > 0, ac[0].contains("l") { acoperire = nr(ac[2]) / nr(ac[1]) }
        for g in mp where g.n != acoperire && ac.map({ nr($0[2]) != g.n }) ?? true && p.are("fereastra|ferestre|geam|usa") { arie -= g.v; pasi.append("Fără ușă și geam: \(s(arie + g.v)) − \(s(g.v)) = \(s(arie)) m²") }
        if let st = p.g(#"\b(\#(NL)) (?:strat|straturi|maini|mana)\b"#), nl(st[1]) > 1 { arie *= nl(st[1]); pasi.append("\(s(nl(st[1]))) straturi: \(s(arie)) m²") }
        guard let acoperire, acoperire > 0 else { return p.toate("arie").count <= (p.are("usa|geam|fereastra") ? 1 : 0) ? R(rezultat: "\(s(arie)) m²", pasi: pasi) : nil }
        pasi.append("\(s(arie)) / \(s(acoperire)) m² pe litru = \(s(arie / acoperire, 2)) l"); return R(rezultat: "\(s(arie / acoperire, 2)) l", pasi: pasi)
    }
    /// Volumul unei cutii în litri, plină doar pe jumătate sau cât se spune.
    static func cutie(_ p: Problema) -> R? {
        guard p.are(#"\blitri|\blitrii"#), p.are("acvari|bazin|cutie|rezervor|cada|lada|piscina|vas\\b"), let g = p.g(#"(\#(N)) ?(cm|m|dm)? ?(?:x|pe|\*|×|si|,) ?(\#(N)) ?(cm|m|dm)? ?(?:x|pe|\*|×|si|,) ?(\#(N)) ?(cm|m|dm)"#) else { return nil }
        guard let f = p.g(#"\b(jumatate|trei sferturi|un sfert|o treime|doua treimi)\b"#).flatMap({ parti[$0[1]] }) ?? p.una("procent")?.v else { return nil }
        let k = ["cm": 0.1, "m": 10, "dm": 1.0], u = k[g[6]]!, a = nr(g[1]) * (k[g[2]] ?? u), b = nr(g[3]) * (k[g[4]] ?? u), c = nr(g[5]) * u, v = a * b * c
        return R(rezultat: "\(s(v * f)) l", pasi: ["V = \(s(a)) · \(s(b)) · \(s(c)) dm³ = \(s(v)) l", "\(s(f)) · \(s(v)) = \(s(v * f)) l"])
    }
    /// „6 pahare de 200 ml, cât mai am până la 2 litri”, „35 ml pe kilogram la 64 kg, câte pahare de 250 ml”.
    static func pahare(_ p: Problema) -> R? {
        if let g = p.g(#"(\#(NL)) (?:de )?(pahare|cani|sticle|doze|portii|cesti|pahar) (?:de |a cate |cu )(?:cate )?(\#(N)) ?(ml|l|litri|cl|g)\b"#), let u = dupaNume[g[4]], p.are(#"pana la|mai am de|imi mai trebuie|\bmai (?:trebuie|beau|am)\b"#), let t = p.m.first(where: { $0.fel == u.1 && $0.n != nr(g[3]) }) {
            let a = nl(g[1]) * nr(g[3]) * u.3, d = t.v - a, mic = dupaNume["ml"]!.3; guard d >= 0, u.1 == "volum" else { return nil }
            return R(rezultat: "\(s(d / mic)) ml", pasi: ["\(s(nl(g[1]))) · \(s(nr(g[3]))) = \(s(a / mic)) ml", "\(s(t.v / mic)) − \(s(a / mic)) = \(s(d / mic)) ml"])
        }
        guard let g = p.g(#"(\#(N)) ?(ml|mg|g|kcal|calorii) [^.\d]{0,30}?(?:pe|pentru|la) (?:fiecare )?(?:kg|kilogram|kilocorp)"#) ?? p.g(#"(\#(N)) ?(ml|mg|g) ?/ ?kg"#), let m = p.toate("masă").first(where: { $0.cuvant.hasPrefix("k") }) else { return nil }
        let x = nr(g[1]) * m.n; var pasi = ["\(s(nr(g[1]))) · \(s(m.n)) = \(s(x)) \(g[2])"]
        if let q = p.g(#"cate (pahare|cani|sticle|pastile|tablete|doze|flacoane)\D{0,12}(\#(N)) ?(ml|l|mg|g)\b"#) { let y = nr(q[2]) * (q[3] == "l" ? 1000 : 1); pasi.append("\(s(x)) / \(s(y)) = \(s(x / y, 2))"); return R(rezultat: "\(s(ceil(x / y - 1e-9))) \(q[1] == "cani" ? "căni" : q[1])", pasi: pasi + (x.truncatingRemainder(dividingBy: y) == 0 ? [] : ["Rotunjit în sus."])) }
        return R(rezultat: "\(s(x)) \(g[2])", pasi: pasi)
    }
    static func masaIdeala(_ p: Problema) -> R? {
        guard p.are(#"\bimc\b|indice\w* de masa|\bbmi\b"#), let h = p.una("lungime"), h.v > 0.5, h.v < 2.6 else { return nil }
        if p.toate("masă").isEmpty, let i = p.m.first(where: { $0.fel.isEmpty && $0.n > 10 && $0.n < 60 }) { let x = i.n * h.v * h.v; return R(rezultat: "≈ \(s(x, 1)) kg", pasi: ["masa = IMC · înălțime² = \(s(i.n)) · \(s(h.v))² = \(s(x, 2)) kg"]) }
        guard let m = p.una("masă") else { return nil }
        let i = m.v / h.v / h.v, fel = i < 18.5 ? "sub greutatea normală" : i < 25 ? "greutate normală" : i < 30 ? "supraponderal" : "obezitate"
        return R(rezultat: "IMC ≈ \(s(i, 1)), \(fel)", pasi: ["IMC = masa / înălțime² = \(s(m.v)) / \(s(h.v))² = \(s(i, 2))", "La adulți, intervalul normal este 18,5-24,9. La copii și adolescenți se folosesc tabele pe vârste."])
    }
    /// „18 bătăi în 15 secunde, cât vine pe minut”.
    static func scalare(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) (?:de )?([a-z]+)(?: [a-z]+){0,3} (?:in|la) (\#(N)) ?(?:de )?(secunde|sec|s|minute|min|ore)\b"#), !["km", "m", "lei"].contains(g[2]), let c = p.g(#"\b(?:pe|intr-un|intr-o|in|la) ?(?:un |o )?(minut|ora|zi)\b"#) else { return nil }
        let k = ["s": 1.0, "m": 60, "o": 3600], t = nr(g[3]) * k[String(g[4].prefix(1))]!, w = c[1] == "minut" ? 60.0 : c[1] == "ora" ? 3600 : 86400, x = nr(g[1]) * w / t; guard w > t else { return nil }
        return R(rezultat: "\(s(x)) pe \(c[1] == "ora" ? "oră" : c[1])", pasi: ["\(c[1] == "minut" ? "Un minut" : c[1] == "ora" ? "O oră" : "O zi") = \(s(w / t)) · \(s(nr(g[3]))) \(g[4])", "\(s(nr(g[1]))) · \(s(w / t)) = \(s(x))"])
    }
    static func amestecParti(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(NL)) parte? (?:de )?([a-z]+) (?:la|si|cu) (\#(NL)) parti (?:de )?([a-z]+)"#), let q = p.m.first(where: { ["volum", "masă"].contains($0.fel) }) else { return nil }
        let a = nl(g[1]), b = nl(g[3]), ns = p.t as NSString, dupa = String(ns.substring(from: q.loc).prefix(40)), dinA = dupa.contains(g[2].prefix(5)) || !dupa.contains(g[4].prefix(4)), k = q.n / (dinA ? a : b)
        let tot = k * (a + b), alt = dinA ? k * b : k * a, cere = p.are(#"cat[ai]?\s\#(dinA ? g[4] : g[2])"#)
        return R(rezultat: "\(s(cere ? alt : tot)) \(q.simbol)", pasi: ["O parte = \(s(q.n)) / \(s(dinA ? a : b)) = \(s(k)) \(q.simbol)", "\(g[2]): \(s(a * k)), \(g[4]): \(s(b * k)); în total \(s(tot)) \(q.simbol)"])
    }
    /// Mai multe ingrediente, de la un număr de persoane la altul.
    static func reteta(_ p: Problema) -> R? {
        let q = toateGrupurile(#"\b(\#(NL)) (?:de )?(?:persoane|portii|oameni|insi|invitati|musafiri|briose|clatite|porti[ie]|prajituri)|\bpentru (\#(N))\b(?! ?(?:g|ml|l|kg|lei))|\bsuntem (\#(NL))\b"#, p.t).map { nl($0[1] + $0[2] + $0[3]) }
        guard q.count == 2, q[0] > 0, q[0] != q[1], p.toate("bani").isEmpty else { return nil }
        let i = toateGrupurile(#"(\#(N)) ?(g|grame|ml|kg|l|litri|linguri|lingurite|cani|oua|plicuri)\b(?: (?:de )?([a-z]+))?"#, p.t).filter { nr($0[1]) > 0 }; guard !i.isEmpty else { return nil }
        let k = q[1] / q[0], scrise = p.brut.split(whereSeparator: { !$0.isLetter }).map(String.init); let l = i.map { g in "\(s(nr(g[1]) * k)) \(g[2] == "grame" ? "g" : g[2])\(i.count == 1 || ["si", "pentru", "la", "cate", "cat", ""].contains(g[3]) ? "" : " " + (scrise.first { Text.faraDiacritice($0).lowercased() == g[3] } ?? g[3]))" }
        return R(rezultat: l.joined(separator: ", "), pasi: ["De \(s(k)) ori rețeta: \(s(q[1])) / \(s(q[0]))"] + i.map { "\(s(nr($0[1]))) · \(s(k)) = \(s(nr($0[1]) * k)) \($0[2])" })
    }
    static func kilometriMile(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) ?(km|kilometri|mile|mila|kg|kilograme|livre|lbs|inch|inci|toli|cm)\b.*\b(mile|km|kilometri|livre|lbs|kg|kilograme|cm|inch|inci|toli)\b"#) ?? p.g(#"\bcat[ei] (mile|km|kilometri|livre|kg|kilograme|cm|inch|inci|toli)\b.*?(\#(N)) ?(?:de )?(km|kilometri|mile|mila|kg|kilograme|livre|lbs|inch|inci|toli|cm)\b"#).map({ [$0[0], $0[2], $0[3], $0[1]] }), p.m.count <= 1 || p.m.allSatisfy({ $0.n == nr(g[1]) }) else { return nil }
        func f(_ x: String) -> (String, Double, String) { x.hasPrefix("mil") ? ("l", 1609.344, "mile") : x.hasPrefix("km") || x.hasPrefix("kilom") ? ("l", 1000, "km") : x == "cm" ? ("l", 0.01, "cm") : ["inch", "inci", "toli"].contains(x) ? ("l", 0.0254, "inch") : x.hasPrefix("k") ? ("m", 1, "kg") : ("m", 0.45359237, "livre") }
        let a = f(g[2]), b = f(g[3]); guard a.0 == b.0, a.2 != b.2 else { return nil }; let x = nr(g[1]) * a.1 / b.1
        return R(rezultat: "≈ \(s(x, 2)) \(b.2)", pasi: ["\(s(nr(g[1]))) · \(s(a.1 / b.1, 4)) = \(s(x, 2))"])
    }

    // MARK: Matematică

    static func simplifica(_ p: Problema) -> R? {
        guard p.are("simplific|ireductibil"), let g = p.g(#"(\d+) ?/ ?(\d+)"#), let a = Int(g[1]), let b = Int(g[2]), b != 0 else { return nil }
        let d = Calcul.cmmdc(a, b); return R(rezultat: "\(a / d)⁄\(b / d)", pasi: [d == 1 ? "Fracția este deja ireductibilă." : "c.m.m.d.c.(\(a), \(b)) = \(d)", "\(a) : \(d) = \(a / d), \(b) : \(d) = \(b / d)"])
    }
    /// Suma unei serii geometrice infinite scrise prin primii termeni.
    static func serie(_ p: Problema) -> R? {
        guard p.are(#"\.\.\.|…|infinit"#), let g = p.g(#"((?:\d+(?:/\d+)?|\d+,\d+)(?: ?\+ ?(?:\d+(?:/\d+)?|\d+,\d+)){2,})"#) else { return nil }
        let t = g[1].split(separator: "+").map { x -> Double in let k = x.trimmingCharacters(in: .whitespaces).split(separator: "/").map { nr(String($0)) }; return k.count == 2 ? k[0] / k[1] : k[0] }
        guard t.count >= 3, t[0] != 0 else { return nil }; let q = t[1] / t[0]; guard zip(t, t.dropFirst()).allSatisfy({ abs($1 / $0 - q) < 1e-9 }) else { return nil }
        guard abs(q) < 1 else { return R(rezultat: "Suma este infinită", pasi: ["Rația q = \(s(q)) nu este sub 1, deci seria este divergentă."]) }
        let x = t[0] / (1 - q); return R(rezultat: s(x), pasi: ["Serie geometrică: primul termen \(s(t[0])), rația q = \(s(q, 4))", "S = b₁ / (1 − q) = \(s(t[0])) / \(s(1 - q, 4)) = \(s(x))"])
    }
    static let ordinale: [String: Int] = { var r: [String: Int] = [:]; for (i, x) in "primul,al doilea,al treilea,al patrulea,al cincilea,al saselea,al saptelea,al optulea,al noualea,al zecelea,al unsprezecelea,al doisprezecelea".split(separator: ",").enumerated() { r[String(x)] = i + 1 }; return r }()
    /// Al n-lea termen al unei progresii date prin primul termen și rație.
    static func termenul(_ p: Problema) -> R? {
        guard p.are("progresi"), !p.are(#"\bsuma\b"#), let r = p.g(#"\b(?:q|r|ratia)(?: e| este| egala cu)? ?=? ?(-?\#(N))"#), let a = p.g(#"\b(?:[ab]_?1|primul termen)(?: e| este| egal cu)? ?=? ?(-?\#(N))"#) else { return nil }
        let n = p.g(#"\bal (\d+)[- ]?lea"#).flatMap { Int($0[1]) } ?? p.g(#"\b[ab]_?(\d+)\b(?! ?=)"#).flatMap { Int($0[1]) } ?? ordinale.first { p.t.contains($0.key + " termen") }?.value; guard let n, n > 0, n < 200 else { return nil }
        func z(_ x: String) -> Double { nr(x.replacingOccurrences(of: "-", with: "")) * (x.hasPrefix("-") ? -1 : 1) }
        let geo = p.are("geometric"), v = geo ? z(a[1]) * pow(z(r[1]), Double(n - 1)) : z(a[1]) + z(r[1]) * Double(n - 1)
        return R(rezultat: s(v), pasi: [geo ? "bₙ = b₁ · qⁿ⁻¹ = \(s(z(a[1]))) · \(s(z(r[1])))^\(n - 1)" : "aₙ = a₁ + (n − 1) · r = \(s(z(a[1]))) + \(n - 1) · \(s(z(r[1])))"])
    }
    /// Valoarea unei expresii cu x când x e dat.
    static func valoarea(_ p: Problema) -> R? {
        guard let g = p.g(#"(?:cat (?:e|este|face|da)|valoarea(?: expresiei| lui| functiei)?|calculeaza|f\(x\) ?=)\s*(?:lui )?((?=[^=]*x)[-+*/^() \dx.,·]+?),? (?:pentru|in|daca|cand|la|unde|si)(?: punctul)? ?x ?(?:=|e|este) ?(-?\#(N))"#) ?? p.g(#"f\(x\) ?= ?([-+*/^() \dx.,·]*x[-+*/^() \dx.,·]*).*f\((-?\#(N))\)"#) ?? p.g(#"f\((-?\#(N))\).{0,24}?\bf\(x\) ?= ?([-+*/^() \dx.,·]*x[-+*/^() \dx.,·]*)"#).map({ [$0[0], $0[2], $0[1]] }) else { return nil }
        guard !g[1].contains("="), let (e, _) = Analiza.citeste(Calcul.expresie(g[1].trimmingCharacters(in: CharacterSet(charactersIn: " ,.")))), e.areX else { return nil }
        let x = nr(g[2].replacingOccurrences(of: "-", with: "")) * (g[2].hasPrefix("-") ? -1 : 1), v = e.val(x); guard v.isFinite else { return nil }
        return R(rezultat: s(v), pasi: ["Înlocuim x cu \(s(x)): \(Calcul.frumos(g[1].trimmingCharacters(in: .whitespaces))) = \(s(v))"])
    }
    static func cuCifrele(_ p: Problema) -> R? {
        guard p.are("numere|coduri"), let l = p.g(#"\bcifrele (\d(?:(?:, ?| si | )\d)+)"#), let g = p.g(#"\bde (\#(NL)) cifre|\bcu (\#(NL)) cifre"#), let k = Int(s(nl(g[1] + g[2]))) else { return nil }
        let c = l[1].filter(\.isNumber).map { Int(String($0))! }, n = Set(c).count, dif = p.are("diferite|distincte|fara (?:sa se )?repet"), zero = c.contains(0); guard k >= 1, k <= 9, n >= 1, !dif || k <= n else { return nil }
        var v = 1, l2: [String] = []; for i in 0..<k { let f = (dif ? n - i : n) - (zero && i == 0 ? 1 : 0) + (zero && dif && i > 0 ? 0 : 0); v *= f; l2.append("\(f)") }
        return R(rezultat: "\(v)", pasi: [(zero ? "Prima cifră nu poate fi 0. " : "") + (dif ? "Cifrele nu se repetă: " : "Cifrele se pot repeta: ") + l2.joined(separator: " · ") + " = \(v)"])
    }
    /// Câteva bile de aceeași culoare, scoase deodată sau fără întoarcere.
    static func extrase(_ p: Problema) -> R? {
        let b = toateGrupurile(#"(\#(NL)) (?:de )?(?:bile |bomboane |jetoane |sosete )?(ros\w+|alb\w+|negr\w+|verz\w*|verd\w+|albastr\w+|galben\w+|maro|gri)"#, p.t); guard b.count >= 2, p.are("probabilit|sansa|sanse"), !p.are("macar|cel putin|diferite|una (?:rosie|alba)") else { return nil }
        let dupa = String((p.t as NSString).substring(from: (p.t as NSString).range(of: b.last![0]).location + (b.last![0] as NSString).length))
        guard let k = Calcul.gaseste(#"\b(?:scot|scoatem|extrag|extragem|iau|aleg|trag|scoate)\D{0,12}(\#(NL))\b"#, dupa).map({ Int(nl($0[1])) }) ?? (dupa.contains("amandoua") || dupa.contains("ambele") ? 2 : nil), k >= 2, k <= 6 else { return nil }
        guard let c = b.last(where: { x in dupa.contains(" " + x[2].prefix(3)) }), !dupa.contains("pun la loc") || dupa.contains("fara") else { return nil }
        let a = Int(nl(c[1])), tot = b.reduce(0) { $0 + Int(nl($1[1])) }; guard k <= a else { return R(rezultat: "0", pasi: ["Sunt doar \(a), nu poți scoate \(k)."]) }
        var sus = 1, jos = 1; for i in 0..<k { sus *= a - i; jos *= tot - i }; let d = Calcul.cmmdc(sus, jos)
        return R(rezultat: "\(sus / d)⁄\(jos / d) ≈ \(s(Double(sus) / Double(jos) * 100, 2))%", pasi: ["În total: \(b.map { s(nl($0[1])) }.joined(separator: " + ")) = \(tot)", (0..<k).map { "\(a - $0)/\(tot - $0)" }.joined(separator: " · ") + " = \(sus)/\(jos)"])
    }

    // MARK: Fizică, chimie, economie, geografie

    static func incalzire(_ p: Problema) -> R? {
        guard p.are("caldur|energie"), let m = p.una("masă"), let g = p.g(#"de la (-?\#(N)) ?(?:de )?(?:°c|grade|°)?(?: celsius)? (?:la|pana la) (-?\#(N)) ?(?:de )?(?:°|grade)"#), let c = p.g(#"\bc ?= ?(\#(N))"#).map({ nr($0[1]) }) ?? (p.are(#"\bapa\b"#) ? 4180 : nil) else { return nil }
        func z(_ x: String) -> Double { nr(x.replacingOccurrences(of: "-", with: "")) * (x.hasPrefix("-") ? -1 : 1) }
        let d = z(g[2]) - z(g[1]), q = m.v * c * d; return R(rezultat: "Q = \(s(abs(q))) J (\(s(abs(q) / 1000)) kJ)", pasi: ["Δt = \(s(z(g[2]))) − \(s(z(g[1]))) = \(s(d)) °C", "Q = m · c · Δt = \(s(m.v)) · \(s(c)) · \(s(abs(d)))"] + (d < 0 ? ["Căldura este cedată."] : []))
    }
    static func inSerie(_ p: Problema) -> R? {
        guard p.are(#"\bserie\b"#), p.are("rezisten|rezistor"), !p.are("paralel"), p.toate("tensiune").isEmpty, let g = p.g(#"(\#(N)(?:(?:, ?| si )\#(N))+) ?(?:de )?(?:ohmi|ω|ohm)"#) else { return nil }
        let v = toateGrupurile(N, g[1]).map { nr($0[0]) }; guard v.count >= 2 else { return nil }
        return R(rezultat: "\(s(v.reduce(0, +))) Ω", pasi: ["În serie: R = " + v.map { s($0) }.joined(separator: " + ") + " = \(s(v.reduce(0, +))) Ω"])
    }
    static func peLocuitor(_ p: Problema) -> R? {
        guard p.are("densitat"), p.are("populat|locuitor"), let l = p.g(#"(\d[\d. ]*\d|\d+(?:,\d+)?)( de)?( milioane| mii)?(?: de)? (?:locuitori|oameni)"#), let a = p.g(#"(\d[\d. ]*\d|\d+(?:,\d+)?) ?(?:de )?(?:km\^?2|kilometri patrati)"#) else { return nil }
        let n = nr(l[1]) * (l[3].contains("mil") ? 1e6 : l[3].contains("mii") ? 1000 : 1), k = nr(a[1]); guard n.isFinite, k.isFinite, k > 0 else { return nil }
        return R(rezultat: "\(s(n / k, 2)) loc./km²", pasi: ["densitatea = locuitori / suprafață = \(s(n)) / \(s(k)) = \(s(n / k, 2))"])
    }
    static func deflator(_ p: Problema) -> R? {
        guard p.are("deflator"), p.are("pib"), let x = p.g(#"(\#(N)) ?(?:de )?(?:miliarde|milioane|mld|lei|mil)"#) else { return nil }
        let u = p.are("miliarde|mld") ? " miliarde" : p.are("milioane|mil") ? " milioane" : "", v = nr(x[1])
        guard let d = p.m.first(where: { $0.n != v && $0.n > 20 && $0.n < 1000 || $0.n != v && $0.fel.isEmpty && $0.n > 0.5 && $0.n < 5 })?.n else { return nil }; let k = d > 20 ? d / 100 : d
        let nom = p.are(#"(?:cat|care)\b[^?]*\bnominal\W*$"#); return R(rezultat: s(nom ? v * k : v / k, 2) + u, pasi: [nom ? "PIB nominal = PIB real · deflator / 100 = \(s(v)) · \(s(d)) / 100" : "PIB real = PIB nominal · 100 / deflator = \(s(v)) · 100 / \(s(d))"])
    }
    static func logaritm(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(?:ln|lg|log|logaritm\w*(?: natural| zecimal)?)(?: din| de| al lui)? ?\(?(-\#(N)|0)\)?(?![\d,.])"#) else { return nil }
        return R(rezultat: "Nu există în numerele reale", pasi: ["Logaritmul este definit doar pentru numere pozitive, iar \(g[1].replacingOccurrences(of: "-", with: "−")) nu este pozitiv."])
    }
    static let IND = ["0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄", "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"]
    /// Masa molară a unei substanțe scrise prin formulă sau nume; dacă se dă o masă, și numărul de moli.
    static func molara(_ p: Problema) -> R? {
        let masa = p.are(#"mas\w+ (?:molar|molecular)"#), moli = p.are(#"\bcati moli|\bnumarul de moli"#); guard masa || moli, p.toate("volum").isEmpty else { return nil }
        guard let x = gasite(p).first?.0 ?? (p.are(#"\bap[ae]i?\b"#) ? "H2O" : nil), let f = formula(x) else { return nil }
        let m = masaMolara(f), l = f.sorted { $0.key < $1.key }.map { "\($0.value) · \(s(atomi[$0.key]!))" }.joined(separator: " + "), fr = x.map { IND[String($0)] ?? String($0) }.joined()
        guard moli, let q = p.una("masă") else { return masa ? R(rezultat: "\(s(m)) g/mol", pasi: ["M(\(fr)) = \(l) = \(s(m)) g/mol"]) : nil }
        let n = q.v * 1000 / m; return R(rezultat: "\(s(n)) mol", pasi: ["M(\(fr)) = \(l) = \(s(m)) g/mol", "n = m / M = \(s(q.v * 1000)) / \(s(m)) = \(s(n)) mol"])
    }
    /// Electronii pe straturi, pentru primele 36 de elemente.
    static func straturi(_ p: Problema) -> R? {
        guard p.are(#"electron"#), !p.are("de ce|excepti"), p.are(#"\bstrat|configurati|repartiz|invelis"#), let i = elemente.prefix(36).firstIndex(where: { e in Set(Text.cuvinte(p.brut).map(Text.radacina)).contains(Text.radacina(Text.faraDiacritice(e.1))) }) else { return nil }
        var n = i + 1; let z = n; var st = [0, 0, 0, 0, 0], sub: [String] = []; let exp = ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"]
        for (k, l, c) in [(1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6), (4, "s", 2), (3, "d", 10), (4, "p", 6)] where n > 0 {
            var x = min(n, c); if l == "s", k == 4, z == 24 || z == 29 { x = 1 }
            n -= x; st[k - 1] += x; sub.append("\(k)\(l)" + String(x).map { exp[String($0)]! }.joined())
        }
        return R(rezultat: st.filter { $0 > 0 }.map(String.init).joined(separator: ", "), pasi: ["\(elemente[i].1.capitalized): Z = \(z), deci \(z) electroni", sub.joined(separator: " ")])
    }
}
