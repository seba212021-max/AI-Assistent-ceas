import Foundation

/// Probleme din viața de zi cu zi, cu mai mulți pași: bani, timp, amestecuri, rapoarte, vârste.
/// Fiecare regulă recunoaște un tip de problemă, nu o anumită întrebare; dacă lipsește o mărime, întoarce nil.
extension Probleme {
    static let numerale: [String: Double] = ["un": 1, "o": 1, "unu": 1, "una": 1, "unul": 1, "doi": 2, "doua": 2, "trei": 3, "patru": 4, "cinci": 5, "sase": 6, "sapte": 7, "opt": 8, "noua": 9, "zece": 10, "unsprezece": 11, "doisprezece": 12, "douasprezece": 12, "cincisprezece": 15, "douazeci": 20, "treizeci": 30]
    /// Un număr scris cu cifre sau cu litere.
    static let NL = #"(?:\d{1,3}(?:[. ]\d{3})+(?:,\d+)?(?!\d)|\d+(?:[.,]\d+)?|\b(?:unul|una|unu|un|o|doi|doua|trei|patru|cinci|sase|sapte|opt|noua|zece|douasprezece|doisprezece)\b)"#
    static func nl(_ s: String) -> Double { numerale[s] ?? nr(s) }
    static let L = #"(?:lei|leu|ron|euro|eur|€|dolari|usd|\$)"#
    static let PE = #"(?:pe|/|la fiecare|la|fiecare)\s*"#
    static func toateGrupurile(_ m: String, _ s: String) -> [[String]] {
        guard let r = try? NSRegularExpression(pattern: m) else { return [] }
        return r.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { x in (0..<x.numberOfRanges).map { Range(x.range(at: $0), in: s).map { String(s[$0]) } ?? "" } }
    }
    static func zileText(_ n: Double) -> String { n == 1 ? "o zi" : "\(s(n))\(n >= 20 ? " de" : "") zile" }
    static func moneda(_ p: Problema) -> String { p.una("bani")?.simbol ?? "lei" }
    static let saptamana = ["luni", "marti", "miercuri", "joi", "vineri", "sambata", "duminica"], saptamanaRo = ["luni", "marți", "miercuri", "joi", "vineri", "sâmbătă", "duminică"]

    static func cotidian(_ p: Problema) -> R? {
        for f in [ziuaPeste, varste, bazin, placi, abonamente, avans, doza, buget, tinta, procenteIntre, amestec, vitezaMedie, intalnire, impreunaTimp, factura, cos, oferta, brutNet, raport, sumaDiferenta, ritm, autonomie, gard, repetat,
                  extrageri, medieNoua, perechi, aranjari, melc, comparaPreturi, arii, ajungeLa, schimbValutar] { if let r = f(p) { return r } }
        return nil
    }

    // MARK: Timp

    static func ziuaPeste(_ p: Problema) -> R? {
        guard p.are(#"\bce zi\b"#), let g = p.g(#"(?:azi|astazi|acum)(?: e| este)?(?: o zi de)? (luni|marti|miercuri|joi|vineri|sambata|duminica)"#) ?? p.g(#"\b(?:e|este|era|cade|pica) (?:intr-o (?:zi de )?|o )?(luni|marti|miercuri|joi|vineri|sambata|duminica)"#), let i = saptamana.firstIndex(of: g[1]) else { return nil }
        guard let k = p.g(#"(peste|dupa|acum|in urma cu) (\#(N)) (?:de )?(zile|saptamani|zi|saptamana)"#), let n = Int(k[2].replacingOccurrences(of: ".", with: "").replacingOccurrences(of: " ", with: "")) else { return nil }
        let z = k[3].hasPrefix("sapt") ? n * 7 : n, inapoi = ["acum", "in urma cu"].contains(k[1]), j = (((inapoi ? i - z : i + z) % 7) + 7) % 7
        return R(rezultat: saptamanaRo[j].capitalized, pasi: ["\(z) = 7 · \(z / 7) + \(z % 7), deci contează doar restul \(z % 7)", "\(saptamanaRo[i]) \(inapoi ? "−" : "+") \(z % 7) \(z % 7 == 1 ? "zi" : "zile") = \(saptamanaRo[j])"])
    }
    static func ritm(_ p: Problema) -> R? {
        guard p.are(#"\britm|\bpace\b|(?:minute|timp) pe (?:km|kilometru)|min/km"#), let d = p.una("lungime"), let t = p.una("timp"), d.v > 0 else { return nil }
        let x = (t.v / (d.v / 1000)).rounded(), m = Int(x) / 60, sec = Int(x) % 60
        return R(rezultat: "\(m):" + String(format: "%02d", sec) + " min/km", pasi: ["\(durata(t.v)) / \(s(d.v / 1000)) km = \(m) min\(sec > 0 ? " \(sec) s" : "") pe km", "Viteza medie: \(s(d.v / t.v * 3.6, 1)) km/h"])
    }
    /// Viteza medie pe mai multe bucăți de drum: distanța totală împărțită la timpul total.
    static func vitezaMedie(_ p: Problema) -> R? {
        guard p.are(#"vitez\w+ medi"#) else { return nil }
        let v = p.toate("viteză"), d = p.toate("lungime"), t = p.toate("timp")
        if v.count >= 2, d.count == v.count || d.count <= 1 && t.isEmpty && (d.isEmpty || p.are("jumatate|dus|intors|intoarce")) {
            let dist = d.count == v.count ? d.map(\.v) : v.map { _ in 1.0 }, timpi = zip(dist, v).map { $0 / $1.v }, m = dist.reduce(0, +) / timpi.reduce(0, +)
            guard d.count == v.count || p.are("jumatate|dus|intors|intoarce|aceeasi distanta") else { return nil }
            let pas = d.count == v.count ? ["Distanța: \(s(dist.reduce(0, +) / 1000)) km. Timpul: " + zip(d, v).map { "\(s($0.v / 1000))/\(s($1.v * 3.6))" }.joined(separator: " + ") + " = \(s(timpi.reduce(0, +) / 3600)) h"] : ["Distanțe egale: v = 2·v₁·v₂ / (v₁ + v₂)"]
            return R(rezultat: "\(s(m * 3.6)) km/h", pasi: pas + ["Viteza medie = distanța totală / timpul total, nu media vitezelor."])
        }
        if v.count >= 2, t.count == v.count {
            let dist = zip(v, t).map { $0.v * $1.v }.reduce(0, +), timp = t.reduce(0) { $0 + $1.v }
            return R(rezultat: "\(s(dist / timp * 3.6)) km/h", pasi: ["Distanța: " + zip(v, t).map { "\(s($0.v * 3.6)) · \(s($1.v / 3600))" }.joined(separator: " + ") + " = \(s(dist / 1000)) km", "\(s(dist / 1000)) km / \(s(timp / 3600)) h"])
        }
        if d.count >= 1, t.count >= 1, v.isEmpty { let a = d.reduce(0) { $0 + $1.v }, b = t.reduce(0) { $0 + $1.v }; return R(rezultat: "\(s(a / b * 3.6)) km/h", pasi: ["v = d / t = \(s(a / 1000)) km / \(s(b / 3600)) h"]) }
        return nil
    }
    static func intalnire(_ p: Problema) -> R? {
        let v = p.toate("viteză"); guard v.count == 2, let d = p.una("lungime"), p.are(#"intaln|ajunge din urma|prinde|unul spre|una spre"#) else { return nil }
        let urma = p.are("din urma|prinde|acelasi sens"), r = urma ? abs(v[0].v - v[1].v) : v[0].v + v[1].v; guard r > 0 else { return nil }
        let t = d.v / r; return R(rezultat: "După \(durata(t))", pasi: ["Se \(urma ? "apropie cu diferența" : "apropie cu suma") vitezelor: \(s(r * 3.6)) km/h", "\(s(d.v / 1000)) km / \(s(r * 3.6)) km/h = \(durata(t))"])
    }
    /// Doi care fac împreună aceeași treabă: se adună cât face fiecare într-o unitate de timp.
    static func impreunaTimp(_ p: Problema) -> R? {
        var t = p.toate("timp")
        // „unul în 20 de minute, altul în 30”: unitatea se spune o singură dată
        if t.count == 1, let g = p.g(#"\b(?:al doilea|a doua|altul|alta|celalalt|cealalta|unul|una)\D{0,24}\b(?:in|de) (\#(N))(?! ?[a-z%])"#) { t.append(Marime(n: nr(g[1]), fel: "timp", simbol: t[0].simbol, factor: t[0].factor, loc: 0, cuvant: "")) }
        guard t.count >= 2, t.count <= 3, p.are(#"impreuna|amandoi|amandoua|ambele|toate (?:trei|deschise)|deodata|in acelasi timp|simultan"#), p.are(#"\bcat|\bcand|\bcate"#), p.toate("viteză").isEmpty, p.una("bani") == nil, !p.are(#"\bani mai|\bvarst|\bcati ani\b"#) else { return nil }
        let scurge = p.are(#"goles|evacu|scurg|se pierde"#), a = t.map(\.v), rata = scurge && a.count == 2 ? 1 / a[0] - 1 / a[1] : a.reduce(0) { $0 + 1 / $1 }
        let u = t[0]; guard rata > 0 else { return R(rezultat: "Nu se umple niciodată", pasi: ["Se scurge cel puțin la fel de repede cum se umple."]) }
        let x = 1 / rata, semn = scurge && a.count == 2 ? " − " : " + "
        return R(rezultat: x < 86400 ? durata(x) : "\(s(x / u.factor, 2)) \(u.simbol)", pasi: ["Într-o unitate de timp: " + t.map { "1/\(s($0.v / u.factor))" }.joined(separator: semn) + " din lucrare", "1 / (" + t.map { "1/\(s($0.v / u.factor))" }.joined(separator: semn) + ") = \(s(x / u.factor, 2)) \(u.simbol)"])
    }
    static func melc(_ p: Problema) -> R? {
        guard p.are(#"\burca\b|catara"#), p.are(#"aluneca|coboara|cade inapoi"#) else { return nil }
        let l = p.toate("lungime"); guard l.count == 3, let g = p.g(#"(?:urca\w*|catara)\D*(\#(N))"#), let c = p.g(#"(?:aluneca|coboara|cade inapoi)\D*(\#(N))"#) else { return nil }
        let u = l.first { $0.n == nr(g[1]) }!, a = l.first { $0.n == nr(c[1]) && $0.loc != u.loc } ?? l[1]; guard let h = l.first(where: { $0.loc != u.loc && $0.loc != a.loc }) else { return nil }
        if u.v >= h.v { return R(rezultat: "Într-o zi", pasi: ["Urcă \(s(u.n)) \(u.simbol) chiar în prima zi."]) }
        guard u.v > a.v else { return R(rezultat: "Nu ajunge niciodată", pasi: ["Noaptea pierde cel puțin cât a urcat."]) }
        let z = ceil((h.v - u.v) / (u.v - a.v) - 1e-9) + 1
        return R(rezultat: "În \(zileText(z))", pasi: ["Într-o zi cu noapte cu tot urcă \(s(u.n)) − \(s(a.n)) = \(s(u.n - a.n)) \(u.simbol)", "După \(s(z - 1)) zile și nopți e la \(s((z - 1) * (u.v - a.v) / u.factor)) \(u.simbol); a doua zi urcă \(s(u.n)) și ajunge sus, fără să mai alunece."])
    }

    // MARK: Bani

    static let cheltuieli = #"chiri|mancar|factur|cheltui|transport|utilitat|\brat[ae]\b|platesc|\bdau\b|intretiner|abonament|haine|cumpar|mancat|gradinit"#
    static func buget(_ p: Problema) -> R? {
        // „salariul 4200, chirie 1500”: fără „lei”, sumele mari de lângă cheltuieli sunt tot bani
        let b = p.m.filter { $0.fel == "bani" || $0.fel.isEmpty && $0.n >= 50 }; guard b.count >= 2, p.are(#"salari|venit|castig|buget|primesc|\bam\b|bursa|pensie|alocati"#), p.are(cheltuieli), p.are(#"\bcat\b.*(?:raman|rest|econom|pun|strang|pot|mai am)|raman\w*|ce rest"#), !p.are(#"/kwh|/l\b|adaos|\brate (?:egale )?(?:a|de)\b"#) else { return nil }
        // salariul e suma de lângă „salariu”, altfel prima
        let i = b.firstIndex { x in p.g(#"(?:salari\w*|venit\w*|buget\w*|castig\w*|primesc|bursa)\D{0,20}(\#(N))"#).map { nr($0[1]) == x.n } ?? false } ?? 0
        let u = moneda(p), alte = b.indices.filter { $0 != i }.map { b[$0] }, rest = b[i].v - alte.reduce(0) { $0 + $1.v }
        var pasi = ["\(s(b[i].v)) − " + alte.map { s($0.v) }.joined(separator: " − ") + " = \(bani(rest, u))"], r = rest
        guard rest >= 0 else { return R(rezultat: "Lipsesc \(bani(-rest, u))", pasi: pasi) }
        func fractie(_ f: Double, _ n: String) { r *= f; pasi.append("\(n) din \(bani(r / f)) = \(bani(r, u))") }
        if p.are("jumatate") { fractie(0.5, "Jumătate") } else if p.are("un sfert") { fractie(0.25, "Un sfert") } else if p.are("o treime") { fractie(1.0 / 3, "O treime") } else if p.are("doua treimi") { fractie(2.0 / 3, "Două treimi") } else if let c = p.una("procent") { fractie(c.v, "\(s(c.n))%") }
        // „în 6 luni” sau „într-un an” înmulțesc; „pe zi” împarte
        if let g = p.g(#"(?:in|timp de|dupa) (\#(NL)) (?:de )?luni\b"#) { r *= nl(g[1]); pasi.append("În \(s(nl(g[1]))) luni: \(bani(r, u))") }
        else if p.are("intr-un an|pe an\\b|un an intreg|timp de un an") { r *= 12; pasi.append("Într-un an: · 12 = \(bani(r, u))") }
        else if p.are("pe zi|zilnic") { let z = p.m.first { $0.simbol == "zile" }?.n ?? 30; r /= z; pasi.append("Pe zi: / \(s(z)) = \(bani(r, u))") }
        return R(rezultat: bani(r, u), pasi: pasi)
    }
    /// „Vreau să strâng 3000 în 8 luni și am deja 600”; „pun 200 pe lună, în cât timp strâng 1500”.
    static func tinta(_ p: Problema) -> R? {
        guard p.are(#"strang|economis|adun\b|ajung la|pun (?:deoparte|pe)|imi trebuie|am nevoie de"#), !p.are(cheltuieli) else { return nil }
        let b = p.toate("bani"); guard let u = b.first?.simbol else { return nil }
        let am = p.g(#"(?:am (?:deja|strans|acum)|deja (?:am )?|pornesc de la|strans deja)\s*(\#(N))"#).map { nr($0[1]) } ?? 0
        let per = #"(?:pe|/|in fiecare|la fiecare|fiecare) ?(luna|saptamana|zi)|(lunar|saptamanal|zilnic)"#
        func perioada(_ x: String) -> String { x.hasPrefix("lun") ? "luni" : x.hasPrefix("sapt") ? "săptămâni" : "zile" }
        if let g = p.g(#"(\#(N)) ?\#(L) (?:\#(per))"#), let tel = b.first(where: { $0.n != nr(g[1]) && $0.n != am }), p.are(#"in cat|cat timp|cate (?:luni|saptamani|zile)|cand"#) {
            let r = nr(g[1]), x = ceil((tel.v - am) / r - 1e-9), e = perioada(g[2] + g[3]); guard x > 0 else { return nil }
            return R(rezultat: "\(s(x)) \(e)", pasi: [am > 0 ? "Mai lipsesc \(s(tel.v)) − \(s(am)) = \(bani(tel.v - am, u))" : "\(s(tel.v)) / \(s(r)) = \(s(tel.v / r, 2))", "Rotunjit în sus: \(s(x)) \(e)"])
        }
        guard p.g(#"(\#(N)) ?\#(L) (?:\#(per))"#) == nil, p.are(#"\bcat\b|\bcati\b"#), let g = p.g(#"(?:in|timp de|peste) (\#(NL)) (?:de )?(luni|saptamani|zile|ani|an|luna)\b"#), let tel = b.first(where: { $0.n != am }), b.count <= 2, p.are(#"strang|adun|economisesc (?:\#(N))|ajung la|trebuie|nevoie"#), p.are(#"pe luna|lunar|pe saptamana|saptamanal|pe zi|zilnic|cat (?:pun|trebuie|sa pun)"#) else { return nil }
        var n = nl(g[2 - 1]); let f = g[2]; if f.hasPrefix("an") { n *= 12 }
        let r = (tel.v - am) / n, e = f.hasPrefix("sapt") ? "săptămână" : f.hasPrefix("zi") ? "zi" : "lună"; guard r > 0 else { return nil }
        return R(rezultat: "\(bani(r, u)) pe \(e)", pasi: (am > 0 ? ["Mai lipsesc \(s(tel.v)) − \(s(am)) = \(bani(tel.v - am, u))"] : []) + ["\(s(tel.v - am)) / \(s(n)) = \(bani(r, u))"])
    }
    /// Lista de cumpărături: cantitate × preț, adunate, apoi reducerea, voucherul, livrarea sau restul.
    static func cos(_ p: Problema) -> R? {
        guard p.are(#"\bcat\b|\bce rest\b|\bcati\b|total"#), !p.are(#"\brate\b|avans|pe zi|pe luna|pe an|pe saptamana|dobanda|tva|/kwh|viteza|3 la pret"#) else { return nil }
        let a = toateGrupurile(#"(?<![\d.,])(\#(NL)) (?:de )?((?:[a-z]+ ){0,3}?)(?:a cate|a|la|cu|de cate|x|costa|cu cate|de) (\#(N)) ?(?:de )?(\#(L))"#, p.t).filter { nl($0[1]) > 0 && !$0[2].contains("lei") }
        guard !a.isEmpty else { return nil }
        let u = moneda(p); var tot = 0.0, pasi: [String] = [], folosite: [Double] = []
        let l = a.map { g -> String in let x = nl(g[1]) * nr(g[3]); tot += x; folosite.append(nr(g[3])); return nl(g[1]) == 1 ? s(x) : "\(s(nl(g[1]))) · \(s(nr(g[3])))" }
        let c = p.toate("procent"), alte = p.toate("bani").filter { x in !folosite.contains(x.n) }
        // un singur produs cu procente (reduceri succesive, prețul inițial) are regula lui
        guard c.count <= 1, !p.are("initial|la inceput|inainte de"), a.count > 1 || !alte.isEmpty || !c.isEmpty && nl(a[0][1]) > 1 else { return nil }
        pasi.append(l.joined(separator: " + ") + " = \(bani(tot, u))")
        if let x = c.first { let j = semn(p, x, dupa: 0) ?? -1, n = tot * (1 + j * x.v); pasi.append("\(s(tot)) \(j < 0 ? "−" : "+") \(s(x.n))% = \(bani(n, u))"); tot = n }
        for x in alte {
            let ctx = String((p.t as NSString).substring(to: x.loc).suffix(34)), dupa = String((p.t as NSString).substring(from: x.loc).prefix(34))
            if ctx.range(of: #"voucher|cupon|reducere|minus|discount"#, options: .regularExpression) != nil || dupa.range(of: "reducere|voucher|cupon", options: .regularExpression) != nil { tot -= x.v; pasi.append("− \(s(x.v)) = \(bani(tot, u))") }
            else if ctx.range(of: #"livrar|transport|taxa|ambalaj|plus"#, options: .regularExpression) != nil { tot += x.v; pasi.append("+ \(s(x.v)) = \(bani(tot, u))") }
            else if ctx.range(of: #"platesc cu|dau|bancnota|am |hartie de"#, options: .regularExpression) != nil, p.are("rest|raman") { let r = x.v - tot; pasi.append("\(s(x.v)) − \(s(tot)) = \(bani(r, u))"); return R(rezultat: r >= 0 ? "Rest \(bani(r, u))" : "Lipsesc \(bani(-r, u))", pasi: pasi) }
            else { return nil }
        }
        if p.are("fiecare (?:da|plateste)|de persoana|impartim|impartit"), let n = persoane(p), n > 1 { pasi.append("\(s(tot)) / \(s(n)) = \(bani(tot / n, u))"); tot /= n }
        return R(rezultat: bani(tot, u), pasi: pasi)
    }
    /// „3 la preț de 2”, „2+1 gratis”.
    static func oferta(_ p: Problema) -> R? {
        guard p.are("cat"), let g = p.g(#"(\#(NL)) (?:produse )?la pret(?:ul)? de (\#(NL))|(\d+) ?\+ ?(\d+) gratis"#), let pret = p.una("bani") else { return nil }
        let iei = g[3].isEmpty ? nl(g[1]) : nr(g[3]) + nr(g[4]), platesti = g[3].isEmpty ? nl(g[2]) : nr(g[3]); guard iei > platesti, platesti > 0 else { return nil }
        guard let n = p.m.first(where: { $0.fel.isEmpty && ![iei, platesti].contains($0.n) })?.n ?? p.m.filter({ $0.fel.isEmpty }).last.map(\.n) else { return nil }
        let grupe = floor(n / iei), rest = n - grupe * iei, k = grupe * platesti + rest
        return R(rezultat: bani(k * pret.v, pret.simbol), pasi: ["\(s(n)) = \(s(grupe)) · \(s(iei))\(rest > 0 ? " + \(s(rest))" : ""), deci plătești \(s(k)) bucăți", "\(s(k)) · \(s(pret.v)) = \(bani(k * pret.v, pret.simbol))"])
    }
    static func factura(_ p: Problema) -> R? {
        guard p.are(#"factur|\bcat\b"#), let q = p.m.first(where: { ["energie", "volum", "lungime"].contains($0.fel) || ["minute", "minut", "convorbiri", "mesaje", "porti"].contains($0.cuvant) }), !p.are("viteza|dobanda|vopse|consum(?:a|ul)? (?:de )?\(N) ?l") else { return nil }
        guard let f = p.g(#"(?:abonament\w*|taxa(?: fixa)?|tarif\w* fix|pornire\w*|fix|taxa de pornire)\D{0,22}(\#(N)) ?(?:de )?\#(L)|(\#(N)) ?\#(L) (?:abonament|taxa|pornirea|fix)"#) else { return nil }
        let fix = nr(f[1] + f[2]), b = p.toate("bani") + p.toate("lei/kWh") + p.toate("lei/l"); guard let u = b.first(where: { $0.n != fix }) else { return nil }
        let x = q.n * u.v, r = x + fix; return R(rezultat: bani(r), pasi: ["Consumul: \(s(q.n)) · \(s(u.v)) = \(bani(x))", "Plus partea fixă: \(s(x)) + \(s(fix)) = \(bani(r))"])
    }
    static func abonamente(_ p: Problema) -> R? {
        guard let l = p.g(#"(\#(N)) ?\#(L) ?(?:pe|/|la) ?luna|(\#(N)) ?\#(L) lunar"#), let a = p.g(#"(\#(N)) ?\#(L) ?(?:pe|/|la|cel) ?(?:an\b|anual)"#), p.are(#"econom|merita|ieftin|avantaj|diferenta|castig"#) else { return nil }
        let x = nr(l[1] + l[2]) * 12, y = nr(a[1]), u = moneda(p), d = x - y
        return R(rezultat: d >= 0 ? "\(bani(d, u)) economisiți pe an" : "Anual e mai scump cu \(bani(-d, u))", pasi: ["Lunar, într-un an: 12 · \(s(x / 12)) = \(bani(x, u))", "\(s(x)) − \(s(y)) = \(bani(d, u)), adică \(s(d / x * 100, 1))%"])
    }
    static func avans(_ p: Problema) -> R? {
        guard p.are("avans|aconto"), let g = p.g(#"(\#(NL)) (?:de )?(?:rate|luni)\b"#), let pret = p.toate("bani").max(by: { $0.v < $1.v }) else { return nil }
        let n = nl(g[1]), c = p.una("procent"), av = c.map { pret.v * $0.v } ?? p.toate("bani").first { $0.loc != pret.loc }?.v; guard let av, n > 0, av < pret.v else { return nil }
        let r = pret.v - av; return R(rezultat: "\(bani(r / n, pret.simbol)) pe lună", pasi: ["Avansul: \(bani(av, pret.simbol))\(c.map { " (\(s($0.n))%)" } ?? "")", "Restul: \(s(pret.v)) − \(s(av)) = \(bani(r, pret.simbol))", "\(s(r)) / \(s(n)) = \(bani(r / n, pret.simbol))"])
    }
    static func brutNet(_ p: Problema) -> R? {
        guard p.are(#"\bbrut\b|\bnet\b|retin|se opresc"#), let b = p.una("bani"), !p.toate("procent").isEmpty else { return nil }
        let c = p.toate("procent").reduce(0) { $0 + $1.v }; guard c < 1 else { return nil }
        if p.are(#"(?:cat|ce)\b.*\bbrut|brutul"#), !p.are(#"brut\w* (?:e|este|de|al meu e) ?\d|\d ?lei brut"#) { let x = b.v / (1 - c); return R(rezultat: "\(bani(x, b.simbol)) brut", pasi: ["brut = net / (1 − \(s(c))) = \(s(b.v)) / \(s(1 - c))"]) }
        return R(rezultat: "\(bani(b.v * (1 - c), b.simbol)) net", pasi: ["Reținerile: \(s(c * 100))% din \(s(b.v)) = \(bani(b.v * c, b.simbol))", "\(s(b.v)) − \(s(b.v * c)) = \(bani(b.v * (1 - c), b.simbol))"])
    }
    /// „De la 80 la 100”, „cumpăr cu 45 și vând cu 60”: cu cât la sută s-a schimbat.
    static func procenteIntre(_ p: Problema) -> R? {
        guard p.are(#"procent|la suta|%|adaos|profit|pierdere"#), p.toate("procent").isEmpty else { return nil }
        let v = #"(\#(N))(?: ?(?:de )?[a-z€$%/²]+){0,3}?"#
        let g = p.g(#"(?:de la|din) \#(v) (?:la|in|pana la) (\#(N))"#) ?? p.g(#"(?:costa|cumpar\w*|platit|luat|era|a fost|pretul initial|valora)\D{0,20}(\#(N))\D{1,40}?(?:vand\w*|vandut|acum|costa|redus la|scumpit la|ajuns la|este|e)\D{0,14}(\#(N))"#) ?? p.g(#"\b\#(v) (?:la|→|->) (\#(N)) ?\#(L)"#)
        guard let g, p.m.count <= 3 else { return nil }
        let a = nr(g[1]), b = nr(g[2]); guard a > 0, a != b else { return nil }; let r = (b - a) / a * 100
        let negustor = p.are("vand|vandut|adaos|profit")
        return R(rezultat: "\(s(abs(r), 2))% \(negustor ? (r > 0 ? "adaos" : "pierdere") : r > 0 ? "creștere" : "scădere")", pasi: ["Diferența: \(s(b)) − \(s(a)) = \(s(b - a))", "\(s(abs(b - a))) / \(s(a)) · 100 = \(s(abs(r), 2))%, raportat la valoarea de la început"] + (negustor && r > 0 ? ["Raportat la prețul de vânzare ar fi \(s((b - a) / b * 100, 2))%."] : []))
    }
    /// O sumă care se repetă: „50 de lei pe săptămână timp de un an”.
    static func repetat(_ p: Problema) -> R? {
        guard p.are(#"\bcat\b|\bcati\b|\bcate\b"#), !p.are(#"econom\w+ daca|dobanda|viteza|la suta|%|\brest"#) else { return nil }
        let per = #"(zi|saptamana|luna|an|zilnic|saptamanal|lunar|anual)\b"#
        // cantitate pe perioadă și, eventual, prețul bucății
        guard let g = p.g(#"(\#(NL)) (?:de )?((?:[a-z]+ ){0,3}?)(?:pe |/ ?|la |in fiecare |intr-o |a cate )?\#(per)"#) ?? p.g(#"in fiecare (zi|saptamana|luna|an)\D{0,24}(\#(N))( ?)"#).map({ [$0[0], $0[2], $0[3], $0[1]] }), nl(g[1]) > 0 else { return nil }
        guard !numerale.keys.contains(g[1]) || g[1] != "o" && g[1] != "un" || !g[2].isEmpty else { return nil }
        let din = g[3].prefix(2) == "zi" ? "zi" : g[3].prefix(2) == "sa" ? "săptămână" : g[3].prefix(2) == "lu" ? "lună" : "an"
        var dupa = String(p.t[(p.t.range(of: g[0]) ?? p.t.startIndex..<p.t.startIndex).upperBound...])
        dupa = dupa.replacingOccurrences(of: #"\d+ (?:de )?zile (?:pe|/|in fiecare|dintr-o|lucratoare pe) ?(?:luna|saptamana)"#, with: "", options: .regularExpression)
        guard let tel = Calcul.gaseste(#"\b(intr-un an|intr-o luna|intr-o saptamana|pe an\b|pe luna\b|anual|lunar|pe saptamana|(?:in|timp de|dupa|pentru) (\#(NL)) (?:de )?(ani|an|luni|luna|saptamani|saptamana|zile))"#, dupa) ?? Calcul.gaseste(#"\b(?:in |timp de )?((\#(NL)) (?:de )?(ani|luni|saptamani|zile))\b(?! pe)"#, dupa) ?? Calcul.gaseste(#"(intr-un an|intr-o luna|(?:in|timp de) (\#(NL)) (?:de )?(ani|an|luni|saptamani|zile))\b"#, p.t) else { return nil }
        let lucrate = p.g(#"(\#(N)) (?:de )?zile (?:pe|/|in fiecare|dintr-o|lucratoare pe) ?(luna|saptamana)"#)
        let felul = tel.count > 3 && !tel[3].isEmpty ? tel[3] : tel[1].contains("an") ? "an" : tel[1].contains("lun") ? "luna" : "saptamana", cate = tel.count > 2 && !tel[2].isEmpty ? nl(tel[2]) : 1
        let catre = felul.hasPrefix("an") ? "an" : felul.hasPrefix("lun") ? "lună" : felul.hasPrefix("sap") ? "săptămână" : "zi"
        var f: Double, exp: String
        switch (din, catre) {
        case ("zi", "an"): if let l = lucrate { f = nr(l[1]) * (l[2] == "luna" ? 12 : 52); exp = "\(l[1]) zile · \(l[2] == "luna" ? "12 luni" : "52 de săptămâni")" } else { f = 365; exp = "365 de zile" }
        case ("zi", "lună"): if let l = lucrate, l[2] == "luna" { f = nr(l[1]); exp = "\(l[1]) zile" } else { f = 30; exp = "30 de zile" }
        case ("zi", "săptămână"): f = lucrate.map { nr($0[1]) } ?? 7; exp = "\(s(f)) zile"
        case ("săptămână", "an"): f = 52; exp = "52 de săptămâni"
        case ("lună", "an"): f = 12; exp = "12 luni"
        case ("săptămână", "lună"): f = 52.0 / 12; exp = "≈ 4,33 săptămâni"
        case let (a, b) where a == b: f = 1; exp = ""
        default: return nil
        }
        let q = nl(g[1]), b = p.toate("bani"), inBani = g[2].range(of: L, options: .regularExpression) != nil || b.contains { $0.n == q && b.count == 1 }
        guard inBani || b.count == 1 else {   // fără bani: „8 pahare pe zi, câte într-o lună”
            guard b.isEmpty, cate * f > 1, !g[2].isEmpty, p.m.allSatisfy({ $0.fel.isEmpty || $0.fel == "timp" || $0.n == q }) else { return nil }
            let r = q * f * cate; return R(rezultat: "\(s(r)) \(g[2].trimmingCharacters(in: .whitespaces))", pasi: ["\(s(q))" + (exp.isEmpty ? "" : " · \(exp)") + (cate == 1 ? "" : " · \(s(cate))") + " = \(s(r))"])
        }
        let u = moneda(p), o = inBani ? q : q * b[0].v, r = o * f * cate; guard f * cate > 1 else { return nil }
        return R(rezultat: bani(r, u), pasi: (inBani ? [] : ["Pe \(din): \(s(q)) · \(s(b[0].v)) = \(bani(o, u))"]) + ["\(s(o))" + (exp.isEmpty ? "" : " · \(exp)") + (cate == 1 ? "" : " · \(s(cate))") + " = \(bani(r, u))"])
    }
    static func schimbValutar(_ p: Problema) -> R? {
        guard p.are("curs|schimb"), let c = p.g(#"curs\w*\D{0,18}(\#(N))"#).map({ nr($0[1]) }), c > 0, let b = p.toate("bani").first(where: { $0.n != c }) else { return nil }
        let spreLei = b.simbol != "lei", r = spreLei ? b.v * c : b.v / c, u = spreLei ? "lei" : p.are("dolar|usd|\\$") ? "$" : "€"
        return R(rezultat: bani(r, u), pasi: ["\(s(b.v)) \(spreLei ? "·" : "/") \(s(c)) = \(bani(r, u))"])
    }
    /// „500 g la 8 lei sau 1,2 kg la 17 lei”: prețul aceleiași cantități.
    static func comparaPreturi(_ p: Problema) -> R? {
        guard p.are(#"mai (?:ieftin|avantaj|bun|scump)|merita|conveni"#) else { return nil }
        let q = p.m.filter { ["masă", "volum"].contains($0.fel) }, b = p.toate("bani"); guard q.count == 2, b.count == 2, q[0].fel == q[1].fel else { return nil }
        let u = q[0].fel == "masă" ? "kg" : "l", x = zip(b, q).map { $0.v / $1.v }; if abs(x[0] - x[1]) < 1e-9 { return R(rezultat: "Costă la fel", pasi: ["Amândouă: \(bani(x[0], b[0].simbol)) pe \(u)"]) }
        let i = x[0] < x[1] ? 0 : 1; return R(rezultat: "Mai ieftin: \(s(q[i].n)) \(q[i].simbol) la \(bani(b[i].v, b[i].simbol))", pasi: (0..<2).map { "\(s(q[$0].n)) \(q[$0].simbol): \(s(b[$0].v)) / \(s(q[$0].v)) = \(bani(x[$0], b[$0].simbol)) pe \(u)" })
    }

    // MARK: Casă și sănătate

    static func dim(_ p: Problema) -> (Double, Double, Double?)? {
        let u = #" ?(?:m|metri|cm|dm|mm)?"#
        guard let g = p.g(#"(\#(N))\#(u) ?(?:x|pe|\*|ori|/|×) ?(\#(N))\#(u)(?: ?(?:x|pe|\*|ori|×) ?(\#(N)))?"#) else { return nil }
        let cm = p.are(#"\d ?cm\b(?!\^|2)"#) && !p.are(#"\d ?m\b(?!\^)"#), dm = p.are(#"\d ?dm\b(?!\^)"#)
        let k: Double = cm ? 0.01 : dm ? 0.1 : 1
        return (nr(g[1]) * k, nr(g[2]) * k, g[3].isEmpty ? nil : nr(g[3]) * k)
    }
    static func bazin(_ p: Problema) -> R? {
        guard p.are(#"litri|incap|volum|capacitate|metri cubi|\bm\^3"#), p.are(#"bazin|acvariu|rezervor|piscin|cutie|butoi|cada|lada|vas\b|container|galeata|canistra|groap|sant|turn"#) else { return nil }
        let u = #" ?(?:m|metri|cm|dm)?"#, inalt = p.g(#"(?:adanc\w*|inalt\w*)(?: (?:de|e|este|apei))* (\#(N))|(\#(N))\#(u) (?:adancime|inaltime|adanc|inalt)"#).map { nr($0[1] + $0[2]) }
        let scari: [String: Double] = ["cm": 0.01, "dm": 0.1, "mm": 0.001], k: Double = p.una("lungime").flatMap { scari[$0.simbol] } ?? 1
        let V: Double, pas: String
        if p.are("raza|diametr"), let d = p.g(#"(raza|diametr\w*)(?: de| e| este)* (\#(N))"#), let h = inalt { let r = nr(d[2]) * k / (d[1] == "raza" ? 1 : 2); V = .pi * r * r * h * k; pas = "V = π · r² · h = \(s(V)) m³" }
        else if let g = p.g(#"(\#(N))\#(u) ?(?:x|pe|\*|×) ?(\#(N))\#(u)(?: ?(?:x|pe|\*|×) ?(\#(N)))?"#), let h = g[3].isEmpty ? inalt : nr(g[3]) { let a = nr(g[1]) * k, b = nr(g[2]) * k; V = a * b * h * k; pas = "V = \(s(nr(g[1]) * k)) · \(s(nr(g[2]) * k)) · \(s(h * k)) = \(s(V)) m³" }
        else if p.toate("lungime").count == 3 { let l = p.toate("lungime"); V = l.reduce(1) { $0 * $1.v }; pas = "V = " + l.map { s($0.v) }.joined(separator: " · ") + " = \(s(V)) m³" } else { return nil }
        let litri = V * 1000; if p.are(#"metri cubi|\bm\^3"#), !p.are("litri") { return R(rezultat: "\(s(V)) m³", pasi: [pas]) }
        return R(rezultat: "\(s(litri)) l", pasi: [pas, "1 m³ = 1000 l, deci \(s(litri)) l"])
    }
    /// Plăci, parchet, vopsea, semințe: suprafața împărțită la cât acoperă o bucată, rotunjit în sus unde se cumpără întregi.
    static func placi(_ p: Problema) -> R? {
        guard p.are(#"parchet|gresie|faianta|placi|covor|cutii|gazon|tapet|rola|role|vopse|lavabil|zugrav|\bsaci"#), let d = dim(p) else { return nil }
        let pereti = p.g(#"(\#(NL)) pereti"#).map { nl($0[1]) } ?? 1, strat = p.g(#"(\#(NL)) (?:strat|straturi|maini|mana)\b"#).map { nl($0[1]) } ?? 1
        guard d.2 == nil, !(p.are("vopse|lavabil|zugrav") && pereti == 1 && p.are("inalt")) else { return nil }
        let arii = p.toate("arie").filter { $0.v > 0 }; guard let ac = arii.last else { return nil }
        var arie = d.0 * d.1 * pereti; var pasi = ["Suprafața: \(pereti == 1 ? "" : "\(s(pereti)) · ")\(s(d.0)) · \(s(d.1)) = \(s(arie)) m²"]
        if strat > 1 { arie *= strat; pasi.append("\(s(strat)) straturi: \(s(arie)) m²") }
        if let c = p.una("procent") { arie *= 1 + c.v; pasi.append("Cu \(s(c.n))% în plus: \(s(arie)) m²") }
        let x = arie / ac.v, lichid = p.are("vopse|lavabil|litri|litru")
        pasi.append("\(s(arie)) / \(s(ac.v)) = \(s(x, 2))")
        guard !lichid else { return R(rezultat: "\(s(x, 2)) l", pasi: pasi) }
        let n = ceil(x - 1e-9), nume = p.g(#"cat[ei]a? ([a-z]+)"#)?[1] ?? "bucăți"
        return R(rezultat: "\(s(n)) \(nume)", pasi: pasi + ["Se cumpără întregi, deci se rotunjește în sus."])
    }
    static func gard(_ p: Problema) -> R? {
        guard p.are(#"\bgard|bordur|plint|ramar|\bsarma|\bimprejmu|perimetr|dantela|gresie|gazon|teren|parchet|mocheta"#), let d = dim(p), d.2 == nil, let b = p.una("bani") else { return nil }
        let arie = p.are(#"(?:pe|/|la|un) ?(?:metru(?:l)? patrat|mp\b|m\^?2)|metrul patrat|patrat"#), x = arie ? d.0 * d.1 : 2 * (d.0 + d.1), poarta = p.g(#"poart\w+(?: de)? (\#(N))"#).map { nr($0[1]) } ?? 0, y = x - poarta
        return R(rezultat: bani(y * b.v, b.simbol), pasi: [arie ? "Aria: \(s(d.0)) · \(s(d.1)) = \(s(x)) m²" : "Perimetrul: 2 · (\(s(d.0)) + \(s(d.1))) = \(s(x)) m"] + (poarta > 0 ? ["Fără poartă: \(s(y)) m"] : []) + ["\(s(y)) · \(s(b.v)) = \(bani(y * b.v, b.simbol))"])
    }
    /// Cât ține un flacon sau o cutie.
    static func doza(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(NL)) ?(ml|mg|g|pastil\w*|tablet\w*|capsul\w*|comprimat\w*|picatur\w*|linguri\w*|plic\w*|pliculete)?[^.?]{0,24}?(?:de (\#(NL)) ori pe zi|la fiecare (\#(N)) (?:de )?ore|pe zi|zilnic|dimineata si seara)"#), p.are(#"cate zile|cat (?:timp )?(?:ajunge|tine|dureaza)|pentru cat|in cate zile"#), p.are(#"flacon|cutie|cutia|sticl|foli|sirop|pastil|tablet|capsul|plic|pachet|sac"#) else { return nil }
        let una = nl(g[1]), ori = !g[3].isEmpty ? nl(g[3]) : !g[4].isEmpty ? 24 / nr(g[4]) : g[0].contains("dimineata si seara") ? 2 : 1; guard una > 0, ori > 0 else { return nil }
        guard let tot = p.m.filter({ !["timp", "bani"].contains($0.fel) && $0.n > una && $0.simbol != "ori" }).max(by: { $0.v < $1.v }) else { return nil }
        let fel = p.m.first { $0.n == una && $0.fel == tot.fel }, cant = fel != nil && !tot.fel.isEmpty ? tot.v / fel!.factor : tot.n, zi = una * ori, z = cant / zi
        return R(rezultat: "\(zileText(floor(z + 1e-9)))", pasi: ["Pe zi: \(s(una)) · \(s(ori)) = \(s(zi))", "\(s(cant)) / \(s(zi)) = \(s(z, 2)) zile", "Doza și durata tratamentului le stabilește medicul."])
    }
    static func autonomie(_ p: Problema) -> R? {
        guard let c = p.una("consum"), p.are(#"cati km|cati kilometri|cat (?:pot )?merg|autonomi|cu un plin|ce distanta"#), let l = p.toate("volum").first(where: { $0.simbol == "l" && $0.n != c.n }) ?? p.toate("volum").first else { return nil }
        let x = l.v / c.n * 100; return R(rezultat: "≈ \(s(x, 0)) km", pasi: ["\(s(l.v)) / \(s(c.n)) · 100 = \(s(x, 1)) km"])
    }

    // MARK: Numere legate între ele

    /// Numele din „dintre fete și băieți”, „fete și băieți”.
    static func numePereche(_ p: Problema) -> (String, String)? {
        guard let g = Calcul.gaseste(#"(?:dintre |raportul |numarul de )?([a-z]{3,}) (?:si|:|la) ([a-z]{3,})"#, p.t.replacingOccurrences(of: #".*(?:raport\w* (?:dintre|intre) |raport\w* )"#, with: "", options: .regularExpression)) else { return nil }
        return Text.goale.contains(g[1]) || Text.goale.contains(g[2]) ? nil : (g[1], g[2])
    }
    static func raport(_ p: Problema) -> R? {
        guard p.are(#"raport\w*|proportional cu|proportia|parti (?:de|egale)?"#) || p.are(#"impart\w*"#), let g = p.g(#"(\d+) ?(?::|la|/) ?(\d+)(?: ?(?::|la|/) ?(\d+))?(?! ?(?:cm|km|m\b))"#) ?? p.g(#"(?:proportional cu|raport(?:ul)?(?: de)?|parti) (\d+)(?:,| si) ?(\d+)(?:(?:,| si) ?(\d+))?"#), !p.are("hart|scar|impartit") else { return nil }
        let r = [g[1], g[2], g[3]].filter { !$0.isEmpty }.map(nr); guard let tot = p.m.first(where: { x in !r.contains(x.n) && x.fel != "procent" }), r.reduce(0, +) > 0 else { return nil }
        guard p.m.filter({ x in !r.contains(x.n) }).count == 1 else { return nil }
        let u = tot.fel == "bani" ? tot.simbol : "", k = tot.n / r.reduce(0, +), v = r.map { $0 * k }; func w(_ x: Double) -> String { u.isEmpty ? s(x) : bani(x, u) }
        let n = r.count == 2 ? numePereche(p) : nil
        let rez = n.map { "\($0.0): \(w(v[0])), \($0.1): \(w(v[1]))" } ?? v.map(w).joined(separator: " și ")
        return R(rezultat: rez, pasi: ["Părți în total: \(r.map { s($0) }.joined(separator: " + ")) = \(s(r.reduce(0, +)))", "O parte: \(s(tot.n)) / \(s(r.reduce(0, +))) = \(s(k))"])
    }
    static func sumaDiferenta(_ p: Problema) -> R? {
        // „suma e S, diferența e D”
        if let a = p.g(#"suma\D{0,40}?(\#(N))"#), let b = p.g(#"diferenta\D{0,40}?(\#(N))"#), !p.are("procent|dobanda|progresi") { let x = nr(a[1]), y = nr(b[1]); guard p.m.count <= 3 else { return nil }
            return R(rezultat: "\(s((x + y) / 2)) și \(s((x - y) / 2))", pasi: ["Cel mare: (\(s(x)) + \(s(y))) / 2 = \(s((x + y) / 2))", "Cel mic: \(s(x)) − \(s((x + y) / 2)) = \(s((x - y) / 2))"]) }
        // „28 de elevi, cu 4 mai multe fete decât băieți”
        guard let g = p.g(#"cu (\#(NL)) (?:de )?(?:\#(L) )?mai (mult|multe|multi|putin|putine|putini|mare|mic)(?: ([a-z]+))? (?:decat|ca|fata de) ([a-z]+)"#), let tot = p.m.first(where: { $0.n != nl(g[1]) }), p.m.count <= 2, p.are(#"\bsunt\b|total|impreuna|suma|\bau\b|\bam\b"#) else { return nil }
        let d = nl(g[1]), sus = !g[2].hasPrefix("putin") && g[2] != "mic", x = (tot.n + (sus ? d : -d)) / 2, y = tot.n - x; guard y >= 0 else { return nil }
        let u = tot.fel == "bani" ? { bani($0, tot.simbol) } : { s($0) }
        let nume = g[3].isEmpty ? ("primul", "al doilea") : (g[3], g[4])
        return R(rezultat: "\(nume.0): \(u(x)), \(nume.1): \(u(y))", pasi: ["(\(s(tot.n)) \(sus ? "+" : "−") \(s(d))) / 2 = \(s(x))", "\(s(tot.n)) − \(s(x)) = \(s(y))"])
    }
    static func varste(_ p: Problema) -> R? {
        guard p.are(#"varst|\bani\b"#), p.are(#"peste cati ani|acum cati ani|in cati ani|cu cati ani in urma"#), let g = p.g(#"de (\#(NL)) ori|(dubl\w*|tripl\w*)"#) else { return nil }
        let k = g[1].isEmpty ? (g[2].hasPrefix("d") ? 2 : 3) : nl(g[1]), v = p.m.filter { $0.n != k || $0.simbol == "ani" }.map(\.n).filter { $0 < 130 }; guard v.count == 2, k > 1 else { return nil }
        let a = max(v[0], v[1]), b = min(v[0], v[1]), x = (a - k * b) / (k - 1)
        return R(rezultat: x == 0 ? "Chiar acum" : x > 0 ? "Peste \(s(x)) ani" : "Asta a fost acum \(s(-x)) ani", pasi: ["\(s(a)) + x = \(s(k)) · (\(s(b)) + x)", "x = (\(s(a)) − \(s(k)) · \(s(b))) / (\(s(k)) − 1) = \(s(x))", "Verificare: \(s(a + x)) = \(s(k)) · \(s(b + x))"])
    }
    /// Se amestecă două cantități cu concentrații sau temperaturi diferite.
    static func amestec(_ p: Problema) -> R? {
        guard p.are(#"amestec|adaug|torn|combin|pun peste"#) else { return nil }
        let q = p.m.filter { ["volum", "masă"].contains($0.fel) }
        if q.count == 2, q[0].fel == q[1].fel, let t = Optional(p.m.filter { ["grade", "unghi", "temperatură"].contains($0.fel) }), t.count == 2 {
            let r = (q[0].v * t[0].n + q[1].v * t[1].n) / (q[0].v + q[1].v); return R(rezultat: "\(s(r, 1)) °C", pasi: ["t = (m₁·t₁ + m₂·t₂) / (m₁ + m₂), fără pierderi de căldură", "(\(s(q[0].n)) · \(s(t[0].n)) + \(s(q[1].n)) · \(s(t[1].n))) / \(s((q[0].v + q[1].v) / q[0].factor)) = \(s(r, 1))"])
        }
        var c = p.toate("procent").map(\.n); if c.count == 1, q.count == 2, p.are(#"\bapa\b|\bapei\b"#) { c.append(0) }
        guard q.count == 2, q[0].fel == q[1].fel, c.count == 2, p.are("concentrat|ce procent|cat la suta|%|la suta") else { return nil }
        // apa curată nu are concentrație: dacă e scrisă prima, ordinea se inversează
        if c[1] == 0, p.toate("procent").count == 1, let a = p.g(#"(\#(N)) ?(?:l|litri|g|grame|kg|ml) (?:de )?apa"#), nr(a[1]) == q[0].n { c.reverse() }
        let r = (q[0].v * c[0] + q[1].v * c[1]) / (q[0].v + q[1].v)
        return R(rezultat: "\(s(r, 2))%", pasi: ["Substanța: \(s(q[0].n)) · \(s(c[0]))% + \(s(q[1].v / q[0].factor)) · \(s(c[1]))% = \(s((q[0].v * c[0] + q[1].v * c[1]) / 100 / q[0].factor)) \(q[0].simbol)", "Împărțită la \(s((q[0].v + q[1].v) / q[0].factor)) \(q[0].simbol) = \(s(r, 2))%"])
    }
    static func ajungeLa(_ p: Problema) -> R? {
        guard p.are(#"in cat(?:i|e)? ?(?:ani|luni|zile|ore|timp|saptamani|minute)?|dupa cat|peste cat"#), let g = p.g(#"(\#(N)) ?(cm|m|kg|g|km|l|litri|metri|grade)? ?(?:pe|/|in fiecare|la fiecare) ?(an|luna|zi|saptamana|ora|minut)\b"#) else { return nil }
        guard let r = p.m.first(where: { $0.n == nr(g[1]) }) else { return nil }
        let alte = p.m.filter { $0.loc != r.loc && $0.fel == r.fel }; guard alte.count == 2, r.v > 0 else { return nil }
        let x = abs(alte[1].v - alte[0].v) / r.v, e = ["an": "ani", "luna": "luni", "zi": "zile", "saptamana": "săptămâni", "ora": "ore", "minut": "minute"][g[3]]!
        return R(rezultat: "\(s(x, 2)) \(e)", pasi: ["Diferența: \(s(max(alte[0].v, alte[1].v) / alte[0].factor)) − \(s(min(alte[0].v, alte[1].v) / alte[0].factor)) \(alte[0].simbol) = \(s(abs(alte[1].v - alte[0].v) / r.factor)) \(r.simbol)", "\(s(abs(alte[1].v - alte[0].v) / r.factor)) / \(s(r.n)) = \(s(x, 2))"])
    }
    static func medieNoua(_ p: Problema) -> R? {
        guard let g = p.g(#"medi[ae]\D{0,12}(\#(N))[^\d]{0,12}(?:din|la|pe|cu|dupa) (\#(NL)) (?:de )?(?:note|teste|calificative)"#) ?? p.g(#"(\#(NL)) (?:de )?note\D{0,20}medi[ae]\D{0,6}(\#(N))"#).map({ [$0[0], $0[2], $0[1]] }) else { return nil }
        let m = nr(g[1]), n = nl(g[2])
        if let t = p.g(#"ce nota\D*(\#(N))"#).map({ nr($0[1]) }) ?? p.g(#"(?:sa am|ajung la|media|medie de|sa creasca la)\D{0,14}(\#(N))\W*$"#).map({ nr($0[1]) }), t != m, p.are("ce nota|cat trebuie") {
            let x = t * (n + 1) - m * n; return R(rezultat: x > 10 ? "Nu ajunge o singură notă" : "Nota \(s(max(1, x)))", pasi: ["\(s(n + 1)) · \(s(t)) − \(s(n)) · \(s(m)) = \(s(x))"])
        }
        guard let x = p.g(#"(?:iau|primesc|adaug|inca|mai iau|si iau|obtin)\D{0,16}(\#(NL))(?: de (\d+))?"#) else { return nil }
        let nota = x[2].isEmpty ? nl(x[1]) : nr(x[2]), cate = x[2].isEmpty ? 1 : nl(x[1]), r = (m * n + nota * cate) / (n + cate); guard nota >= 1, nota <= 10 else { return nil }
        return R(rezultat: s(r, 2), pasi: ["Suma notelor: \(s(m)) · \(s(n)) = \(s(m * n))", "(\(s(m * n)) + \(s(nota * cate))) / \(s(n + cate)) = \(s(r, 2))"])
    }

    // MARK: Numărare și șanse

    static func comb(_ n: Double, _ k: Double) -> Double { k > n ? 0 : stride(from: 0, to: k, by: 1).reduce(1.0) { $0 * (n - $1) / ($1 + 1) }.rounded() }
    static func aranj(_ n: Double, _ k: Double) -> Double { stride(from: 0, to: k, by: 1).reduce(1.0) { $0 * (n - $1) } }
    static func perechi(_ p: Problema) -> R? {
        guard p.are(#"fiecare cu fiecare|toti intre ei|unii cu altii|cu toti ceilalti|fiecare (?:joaca|echipa joaca|da mana|saluta|ciocneste)\D*(?:fiecare|celelalte|ceilalti|celorlalti)|strangeri de mana"#), let n = p.m.first?.n, n >= 2 else { return nil }
        let doua = p.are("tur-retur|tur retur|tur si retur|de doua ori|acasa si in deplasare"), r = comb(n, 2) * (doua ? 2 : 1)
        return R(rezultat: Calcul.scrie(r), pasi: ["\(s(n)) · \(s(n - 1)) / 2 = \(s(comb(n, 2))) perechi"] + (doua ? ["Tur și retur: · 2 = \(s(r))"] : []))
    }
    static func aranjari(_ p: Problema) -> R? {
        guard p.are(#"\bcate\b|in cate (?:moduri|feluri)|cate feluri"#) else { return nil }
        let repet = p.are("se pot repeta|cu repetitie|se poate repeta|repetate"), dif = p.are("diferite|distincte|fara repetitie|nu se repeta")
        if let g = p.g(#"\bpin\w*\D{0,14}(\#(NL)) (?:de )?cifre|cod\w*\D{0,10}(\#(NL)) (?:de )?cifre|parol\w*\D{0,10}(\#(NL)) (?:de )?cifre"#) { let k = nl(g[1] + g[2] + g[3]), r = dif ? aranj(10, k) : pow(10, k); return R(rezultat: Calcul.scrie(r), pasi: [dif ? "Cifre diferite: 10 · 9 · 8…, \(s(k)) factori" : "10\(Calcul.sus(Int(k))), câte 10 variante la fiecare cifră"]) }
        if p.are(#"cod\w*|parol\w*|cuvint\w*|siruri|numere"#), let g = p.g(#"(?:de|din|cu) (\#(NL)) (?:de )?(?:litere|cifre|simboluri|caractere)"#), let m = p.g(#"(?:din|cu|folosind) (?:cele )?(\d+) (?:de )?(?:litere|cifre|simboluri|caractere)\D*$"#) ?? p.g(#"din (?:cele )?(\d+)"#), nr(m[1]) != nl(g[1]) || repet {
            let k = nl(g[1]), n = nr(m[1]), r = dif && !repet ? aranj(n, k) : pow(n, k); return R(rezultat: Calcul.scrie(r), pasi: [dif && !repet ? "Diferite, ordinea contează: " + stride(from: 0, to: min(k, 6), by: 1).map { s(n - $0) }.joined(separator: " · ") : "Se pot repeta: \(s(n))\(Calcul.sus(Int(k)))"])
        }
        // „comitet de 3 din 12 elevi”, „primele 3 locuri între 8 concurenți”
        if let g = p.g(#"(?:echip\w*|comitet\w*|grup\w*|delegati\w*|comisi\w*|alege\w*|aleg|extrag\w*|selectez|bilete)\D{0,20}(\#(NL)) (?:[a-z]+ ){0,2}(?:din|dintre|dintr-un grup de|dintr-o clasa de|dintr-un total de)\D{0,12}(\d+)"#) { let k = nl(g[1]), n = nr(g[2]); guard n >= k, n <= 1000, k <= 60 else { return nil }; return R(rezultat: Calcul.scrie(comb(n, k)), pasi: ["Ordinea nu contează: C(\(s(n)), \(s(k))) = \(Calcul.scrie(comb(n, k)))"]) }
        if p.are("locuri|podium|medali|premi\\w+ (?:i|1)"), let g = p.g(#"(?:primele )?(\#(NL)) (?:locuri|premii|medalii|trepte)"#), let n = p.m.map(\.n).max(), n > nl(g[1]), !p.are("teatru|sala|rand") { let r = aranj(n, nl(g[1])); return R(rezultat: Calcul.scrie(r), pasi: ["Ordinea contează: A(\(s(n)), \(s(nl(g[1])))) = \(Calcul.scrie(r))"]) }
        // tricouri și pantaloni
        if p.are("tinut|combin|meniu|variante"), !p.are("combinari"), p.m.count >= 2, p.m.count <= 4, p.m.allSatisfy({ $0.fel.isEmpty && !$0.simbol.isEmpty }) { let r = p.m.reduce(1) { $0 * $1.n }; return R(rezultat: Calcul.scrie(r), pasi: [p.m.map { s($0.n) }.joined(separator: " · ") + " = \(Calcul.scrie(r)) (regula produsului)"]) }
        return nil
    }
    /// Bile din urnă, cărți, becuri: șansa ca toate extragerile să fie de același fel.
    static func extrageri(_ p: Problema) -> R? {
        guard p.are(#"probabilitat|\bsans[ae]|cat de probabil"#), p.are(#"\bbil[ae]|creio|sosete|bomboan|becuri|jeton|cartonas|caramel|elevi|fise|cuburi|bilet"#) else { return nil }
        let e = toateGrupurile(#"(\d+) (?:de )?(?:(?:bile|creioane|sosete|bomboane|becuri|jetoane|cartonase|caramele|fise|cuburi|bilete|elevi) )?(?:sunt )?([a-z]{3,})"#, p.t).filter { !["din", "bile", "care", "ori"].contains($0[2]) }; guard e.count >= 2 else { return nil }
        let tot = e.reduce(0) { $0 + nr($1[1]) }, coada = p.t.components(separatedBy: CharacterSet(charactersIn: ".?!")).filter { $0.range(of: "sans|probabil", options: .regularExpression) != nil }.last ?? p.t
        let radacini = e.map { Text.radacina($0[2]) }, cerute = Text.cuvinte(coada).map(Text.radacina)
        guard let i = radacini.indices.last(where: { x in cerute.contains { $0.prefix(4) == radacini[x].prefix(4) } && (Calcul.gaseste("\(e[x][1]) (?:de )?(?:[a-z]+ )?\(e[x][2])", coada) == nil || cerute.filter { $0.prefix(4) == radacini[x].prefix(4) }.count > 1) }) ?? radacini.indices.first(where: { x in cerute.contains { $0.prefix(4) == radacini[x].prefix(4) } }) else { return nil }
        // „una roșie și una albă”: două culori deodată nu sunt o singură culoare
        let curata = coada.replacingOccurrences(of: #"\d+ (?:de )?(?:[a-z]+ )?[a-z]{3,}"#, with: " ", options: .regularExpression), cc = Set(Text.cuvinte(curata).map { String(Text.radacina($0).prefix(4)) }); guard Set(radacini.map { String($0.prefix(4)) }).filter(cc.contains).count < 2, !p.are("culori diferite") else { return nil }
        let k = Calcul.gaseste(#"\b(doua|doi|trei|patru|2|3|4) (?:bile )?(?:\w+ )?"#, coada).map { nl($0[1]) } ?? 1, n = nr(e[i][1]), inapoi = p.are(#"cu (?:inapoiere|repunere|returnare)|pun inapoi|punand(?:-o)? inapoi|o pun la loc"#) && !p.are(#"fara (?:inapoiere|repunere|returnare|sa)"#)
        var a = 1.0, b = 1.0, l: [String] = []; for j in stride(from: 0, to: k, by: 1) { let d = inapoi ? 0 : j; a *= n - d; b *= tot - d; l.append("\(s(n - d))/\(s(tot - d))") }
        guard a >= 0, b > 0, b < 1e15 else { return nil }; let c = Double(max(1, Calcul.cmmdc(Int(a), Int(b))))
        return R(rezultat: a == 0 ? "0" : "\(s(a / c))/\(s(b / c)) ≈ \(s(a / b * 100, 2))%", pasi: ["În total: \(s(tot))", l.joined(separator: " · ") + (k > 1 ? (inapoi ? " (cu punere înapoi)" : " (fără punere înapoi)") : "")])
    }
    /// „2 pizza de 30 cm sau una de 45 cm”: se compară ariile.
    static func arii(_ p: Problema) -> R? {
        guard p.are(#"pizza|cerc|rotund|tort|diametr"#), p.are(#"mai (?:mare|mult|multa)|suprafata|aceeasi"#), p.una("bani") == nil else { return nil }
        let g = toateGrupurile(#"(?:(\#(NL)) (?:de )?(?:[a-z]+ )?)?(?:de|cu diametrul de) (\#(N)) ?cm"#, p.t); guard g.count == 2 else { return nil }
        let x = g.map { (n: $0[1].isEmpty ? 1 : nl($0[1]), d: nr($0[2])) }, a = x.map { $0.n * .pi * $0.d * $0.d / 4 }, i = a[0] > a[1] ? 0 : 1
        if abs(a[0] - a[1]) < 1e-9 { return R(rezultat: "Au aceeași arie", pasi: ["\(s(a[0], 0)) cm²"]) }
        return R(rezultat: x[i].n == 1 ? "Una de \(s(x[i].d)) cm" : "\(s(x[i].n)) de \(s(x[i].d)) cm", pasi: (0..<2).map { "\(s(x[$0].n)) de \(s(x[$0].d)) cm: \(x[$0].n == 1 ? "" : "\(s(x[$0].n)) · ")π · \(s(x[$0].d / 2))² ≈ \(s(a[$0], 0)) cm²" } + ["Aria crește cu pătratul diametrului."])
    }
}
