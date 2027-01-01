import Foundation

/// Probleme spuse cu vorbele de fiecare zi: cine întreabă nu zice „preț inițial” sau „probabilitate”, ci „cât era înainte” și „ce șanse am”.
/// Fiecare regulă cere toate mărimile de care are nevoie; altfel întoarce nil și urmează celelalte.
extension Probleme {
    static func viata(_ p: Problema) -> R? {
        let reguli: [(Problema) -> R?] = [restul, avansul, ramasDin, lungimeDrum, culcare, portie, pusculita, laKilogram, nastere, scazut, inainteDeReducere, suprafataInPlus, picioare, ritmPeDistanta, combinatii, monede, numarulGandit, patratul, umbra, peAltaPlaneta, dozaLaLitru, dublulVarstei, impartireCuRest, deCateOri, libere, cercul, dreptunghic, inUnitatea]
        for f in reguli + relatii { if let r = f(p) { return r } }; return nil
    }
    private static let CAT = #"\b(?:cat|cati|cate|cata|ce|care)\b"#
    private static func toateN(_ s: String) -> [Double] { toateGrupurile(#"(?<![\d.,])(\#(N))"#, s).map { nr($0[1]) } }
    private static let partile: [(String, Double, String)] = [("jumatate|jumate", 0.5, "1/2"), ("doua treimi", 2.0 / 3, "2/3"), ("o treime|treime", 1.0 / 3, "1/3"), ("trei sferturi", 0.75, "3/4"), ("un sfert|sfert", 0.25, "1/4"), ("doua cincimi", 0.4, "2/5"), ("trei cincimi", 0.6, "3/5"), ("o cincime", 0.2, "1/5"), ("o zecime", 0.1, "1/10")]
    private static let FR = #"(\d+ ?/ ?\d+|\#(N) ?(?:%|la suta)|jumatate|jumate|doua treimi|o treime|trei sferturi|un sfert|doua cincimi|trei cincimi|o cincime|o zecime)"#
    private static func parte(_ s: String) -> (Double, String)? {
        if let g = Calcul.gaseste(#"^(\d+) ?/ ?(\d+)$"#, s), nr(g[2]) > 0 { return (nr(g[1]) / nr(g[2]), "\(g[1])/\(g[2])") }
        if let g = Calcul.gaseste(#"^(\#(N)) ?(?:%|la suta)$"#, s) { return (nr(g[1]) / 100, "\(g[1])%") }
        return partile.first { s.range(of: "^(?:\($0.0))$", options: .regularExpression) != nil }.map { ($0.1, $0.2) }
    }

    // MARK: Bani

    /// „am luat 3 pâini la 4 lei și un lapte de 7 lei și am dat 50, cât primesc înapoi”
    static func restul(_ p: Problema) -> R? {
        guard p.are(#"\brest(?:ul)?\b|inapoi|imi da|mai raman|imi raman|cat raman"#), p.are(CAT), !p.are(#"%|la suta|/kwh|pe (?:zi|luna|an|saptamana)|jumatat|sfert|reduce|dobanda|sticl\w* inapoi|grade|km\b"#) else { return nil }
        guard let g = p.g(#"\b(?:(?:am )?(?:dat|dau|platit|platesc|plateste|da)(?: cu)?|cu)(?: o)?(?: (?:bancnota|hartie))?(?: de)? (\#(N))(?: ?(?:de )?\#(L))?(?! ?[a-z]* ?(?:a|la|de) \d)"#) ?? p.g(#"\b(?:bancnota|hartie) de (\#(N))"#) ?? p.g(#"\b(?:am|aveam|cu) (\#(N)) ?(?:de )?\#(L)"#) else { return nil }
        let D = nr(g[1]), L1 = toateGrupurile(#"(?<![\d.,])(\#(NL)) (?:de )?((?:[a-z]+ ){1,4}?)(?:a cate|a|la|cu|de cate|x|costa|cu cate|de) (\#(N))(?: ?(?:de )?\#(L))?( bucata| fiecare| una| unul)?\b"#, p.t).filter { !["dat", "lei", "am", "hartie", "bancnota"].contains(where: $0[2].split(separator: " ").map(String.init).contains) }
        guard !L1.isEmpty else { return nil }
        let tot = L1.reduce(0) { $0 + nl($1[1]) * nr($1[3]) }
        // toate numerele din enunț trebuie să fie ori bancnota, ori în lista de cumpărături
        let folosite = L1.reduce(0) { $0 + 1 + ($1[1].first!.isNumber ? 1 : 0) } + 1; guard toateN(p.t).count == folosite else { return nil }
        let u = moneda(p), lista = L1.map { nl($0[1]) == 1 ? $0[3] : "\(s(nl($0[1]))) · \($0[3])" }.joined(separator: " + ")
        return R(rezultat: D >= tot ? bani(D - tot, u) : "Nu ajung: mai trebuie \(bani(tot - D, u))", pasi: ["Cumpărăturile: \(lista) = \(bani(tot, u))", "\(s(D)) − \(s(tot)) = \(bani(D - tot, u))"])
    }
    static func avansul(_ p: Problema) -> R? {
        guard p.are(#"\bavans"#), p.are(#"raman|rest|mai (?:am|dau|trebuie|platesc|ai)"#), let c = p.toate("procent").first, p.toate("procent").count == 1, !p.are(#"\brate|\bluni\b"#) else { return nil }
        let n = p.m.filter { $0.fel == "bani" || $0.fel.isEmpty }; guard n.count == 1, toateN(p.t).count == 2 else { return nil }
        let u = moneda(p), a = n[0].n * c.v; return R(rezultat: bani(n[0].n - a, u), pasi: ["Avansul: \(s(c.n))% din \(s(n[0].n)) = \(bani(a, u))", "\(s(n[0].n)) − \(s(a)) = \(bani(n[0].n - a, u))"])
    }
    /// „mi-au rămas 120 de lei după ce am cheltuit 3/5 din bani”: ce a rămas e restul fracției.
    static func ramasDin(_ p: Problema) -> R? {
        guard p.are(#"\bra(?:mas|man)\w*|\bmai (?:am|are|avea|aveam)\b"#), p.are(#"la inceput|initial|inainte|avea(?:m|u)?\b.*\?|\bavusese\w*|in total|\btot(?:al)?\b"#), let g = p.g(#"\b(?:cheltui\w*|dat|dau|pierdut|mancat|citit|folosit|vandut|parcurs|consumat|baut|platit|taiat)\b(?: [a-z]+){0,2}? \#(FR)"#), let (f, t) = parte(g[1]), f > 0, f < 1 else { return nil }
        guard let r = p.g(#"\b(?:ramas\w*|raman|mai (?:am|are|avea|aveam))\b(?: [a-z]+){0,3}? (\#(N)) ?(?:de )?([a-z]+|%)?"#) ?? p.g(#"(\#(N)) (?:de )?([a-z]+) (?:mi-au |i-au |ne-au |au )?(?:mai )?ramas"#), r[2] != "%" else { return nil }
        guard toateN(p.t.replacingOccurrences(of: g[1], with: "")).count == 1 else { return nil }
        let R0 = nr(r[1]), x = R0 / (1 - f), u = r[2].range(of: "^\(L)$", options: .regularExpression) != nil ? moneda(p) : r[2]
        return R(rezultat: p.una("bani") != nil ? bani(x, u) : "\(s(x)) \(u)", pasi: ["S-a dus \(t), deci au rămas \(t.hasSuffix("%") ? "\(s(100 - f * 100))%" : fractie(1 - f)) = \(s(R0))", "Totul: \(s(R0)) / \(t.hasSuffix("%") ? s(1 - f) : "(\(fractie(1 - f)))") = \(s(x))"])
    }
    private static func fractie(_ x: Double) -> String { for q in 2...60 { let a = x * Double(q); if abs(a - a.rounded()) < 1e-9 { return "\(Int(a.rounded()))/\(q)" } }; return s(x) }
    /// „am 1500 și pun deoparte 200 pe lună, cât am peste un an?”
    static func pusculita(_ p: Problema) -> R? {
        guard p.are(#"\b(?:pun|pune|punem|strang|strange|strangem|economis\w*|adaug\w*|depun\w*)\b"#), !p.are(#"%|la suta|dobanda|\brat|salari|chiri|cheltui"#), p.are(#"\bcat\b|\bcati\b|\bce suma"#) else { return nil }
        guard let g = p.g(#"\b(?:pun|pune|punem|strang|strange|strangem|economis\w*|adaug\w*|depun\w*)\b(?: [a-z]+){0,3}? (\#(N)) ?(?:de )?(?:\#(L) )?(?:pe|in fiecare|la fiecare|fiecare) (zi|saptamana|luna)"#) ?? p.g(#"(\#(N)) ?(?:de )?(?:\#(L) )?(?:pe|in fiecare|la fiecare|fiecare) (zi|saptamana|luna)"#) else { return nil }
        guard let d = p.g(#"\b(?:dupa|peste|in|timp de|intr-) ?(un an|o luna|o saptamana|\#(NL) (?:de )?(?:ani|luni|saptamani|zile)|jumatate de an)\b"#) else { return nil }
        let t = d[1], k = Calcul.gaseste(#"^(\#(NL)) (?:de )?(ani|an|luni|luna|saptamani|saptamana|zile|zi)$"#, t)
        let n0 = t == "jumatate de an" ? 0.5 : k.map { nl($0[1]) } ?? 1, e = t == "jumatate de an" ? "an" : k?[2] ?? "an"
        let peAn: [String: Double] = ["zi": 365, "saptamana": 52, "luna": 12], c: Double
        switch (g[2], e.prefix(3)) {
        case (let u, "an"), (let u, "ani"): c = n0 * peAn[u]!
        case ("luna", "lun"), ("saptamana", "sap"), ("zi", "zil"), ("zi", "zi"): c = n0
        case ("zi", "sap"): c = n0 * 7
        case ("zi", "lun"): c = n0 * 30
        case ("saptamana", "lun"): c = n0 * 52 / 12
        default: return nil
        }
        let r = nr(g[1]), st = p.g(#"\b(?:am (?:deja |acum |strans )?|deja |pornesc (?:de la|cu) |aveam )(\#(N))\b"#).map { nr($0[1]) }.flatMap { $0 == r ? nil : $0 } ?? {
            // „pușculița cu 320”: singurul număr rămas e suma de la început
            var n = toateN(p.t); for x in [r, t.first!.isNumber ? n0 : -1] { if let i = n.firstIndex(of: x) { n.remove(at: i) } }; return n.count == 1 ? n[0] : 0
        }(), u = moneda(p)
        let cifre = toateN(p.t).count; guard cifre == 1 + (st > 0 ? 1 : 0) + (t.first!.isNumber ? 1 : 0), !p.are(#"\bvreau sa (?:strang|ajung|cumpar)"#) else { return nil }
        let nume = g[2] == "luna" ? "luni" : g[2] == "zi" ? "zile" : "săptămâni"
        return R(rezultat: bani(st + r * c, u), pasi: ["\(s(c, 1)) \(nume) · \(s(r)) = \(bani(r * c, u))"] + (st > 0 ? ["Plus ce aveai: \(s(st)) + \(s(r * c)) = \(bani(st + r * c, u))"] : []))
    }
    /// „cât mă costă 750 g de carne la 32 lei kilogramul?”
    static func laKilogram(_ p: Problema) -> R? {
        guard p.are(#"\bcat\b|\bce (?:factura|suma|total)|\bcati (?:lei|bani)"#), !p.are(#"%|la suta|\brest\b|inapoi|dat|densit"#), let g = p.g(#"(?<![\d.,])(\#(N)) ?(\#(L))(?: (?:pe |la )?| ?/ ?)(kilogramul?|kilul?|kg|litrul?|l|metrul?|m|suta de grame|100 ?g|kwh|kilowatul|kilowattul)\b"#) else { return nil }
        let b = g[3]; guard b != "l" && b != "m" || p.are("/ ?\(b)\\b|(?:pe|la) \(b)\\b") else { return nil }
        if b == "kwh" || b.hasPrefix("kilow") {
            guard !p.are(#"\b(?:pe|intr-o|intr-un|in|fiecare) (?:zi|luna|an|ora|saptamana)\b|zilnic|lunar"#), let q = p.g(#"(\#(N)) ?(?:de )?(?:kwh|kilowati|kilowatti)\b(?! ?(?:lei|ul))"#), q[1] != g[1], toateN(p.t).count == 2 else { return nil }
            return R(rezultat: bani(nr(q[1]) * nr(g[1]), "lei"), pasi: ["\(q[1]) kWh · \(g[1]) lei = \(bani(nr(q[1]) * nr(g[1]), "lei"))"])
        }
        let fel = b.hasPrefix("k") || b.hasPrefix("suta") || b.hasPrefix("100") ? "masă" : b.hasPrefix("l") ? "volum" : "lungime", baza = b.hasPrefix("suta") || b.hasPrefix("100") ? 0.1 : 1.0
        let q = p.toate(fel).filter { !(baza == 0.1 && $0.n == 100) }; guard q.count == 1, toateN(p.t).count == 2 + (b.hasPrefix("100") ? 1 : 0) else { return nil }
        let ref = fel == "volum" ? dupaNume["l"]!.3 : fel == "masă" ? dupaNume["kg"]!.3 : dupaNume["m"]!.3, cant = q[0].v / ref, u = g[2].hasPrefix("l") || g[2] == "ron" ? "lei" : moneda(p), e = fel == "masă" ? "kg" : fel == "volum" ? "l" : "m"
        return R(rezultat: bani(cant / baza * nr(g[1]), u), pasi: ["\(s(q[0].n)) \(q[0].simbol) = \(s(cant)) \(e)", "\(s(cant / baza)) · \(s(nr(g[1]))) = \(bani(cant / baza * nr(g[1]), u))"])
    }
    /// „am plătit 340 pe ceva redus cu 15%. cât era înainte?”
    static func inainteDeReducere(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cat|ce pret)\b.*\b(?:inainte|initial|la inceput|intreg|normal|fara reducere|erau?|costau?|aveau?)|\bpret(?:ul)? (?:intreg|initial|normal|vechi)"#), p.toate("procent").count == 1, let c = p.una("procent") else { return nil }
        let jos = p.are(#"redu[sc]|reducer|ieftin|discount|scazut"#), sus = p.are(#"scump|crescut|major|marit"#); guard jos != sus else { return nil }
        // „cât costă acum?”, „cât plătesc după reducere?” cer prețul nou, nu pe cel dinainte
        if p.are(#"\b(?:cat|ce pret)\b[^?]*\b(?:costa|e|este|are|platesc|ajunge|vine) (?:acum|dupa|la final|cu reducere)\b[^?\d]*$"#), !p.are(#"\b(?:inainte|initial|la inceput|intreg|normal|fara reducere)\b"#) { return nil }
        let n = p.m.filter { $0.fel == "bani" || $0.fel.isEmpty }; guard n.count == 1, toateN(p.t).count == 2 else { return nil }
        guard p.are(#"\b(?:am (?:platit|dat|luat)|acum|dupa (?:o )?(?:reducere|scumpire|ce)|a ajuns|costa acum|redus[ae]?|scumpit[ae]?)\b"#), !p.are(#"\b(?:costa|era|avea) (?:initial |inainte )?\#(N)[^?]*\bcat (?:costa|e|este) (?:acum|dupa)"#) else { return nil }
        let f = jos ? 1 - c.v : 1 + c.v; guard f > 0 else { return nil }; let u = moneda(p)
        return R(rezultat: bani(n[0].n / f, u), pasi: ["\(s(n[0].n)) înseamnă \(s(f * 100))% din prețul de dinainte", "\(s(n[0].n)) / \(s(f)) = \(bani(n[0].n / f, u))"])
    }

    // MARK: Cantități

    /// „mașina consumă 6,5 la sută. câți litri îmi trebuie pentru 300 km?”
    static func lungimeDrum(_ p: Problema) -> R? {
        guard p.are(#"consum|\bia\b|\barde\b|\bbea\b|mananca|masina"#), !p.are(#"\bdus\b|intors|intoarc|zilnic|pe (?:zi|luna|an|saptamana)|in fiecare"#), let c = p.g(#"(\#(N)) ?(?:de )?(?:l |litri )?(?:la|/|pe) ?(?:suta|100)(?: (?:de )?km)?\b"#) else { return nil }
        let d = p.toate("lungime").filter { $0.v != 100_000 || p.toate("lungime").count == 1 }; guard d.count == 1, p.are(#"\bcati litri|\bcat(?:a)? (?:benzina|motorina|combustibil|consum)|\bce cantitate|\blitri imi|\bcat ma costa|\bcat costa|\bcat dau"#) else { return nil }
        let l = d[0].v / 100_000 * nr(c[1]), pas = ["\(s(d[0].v / 1000)) km = \(s(d[0].v / 100_000)) · 100 km", "\(s(d[0].v / 100_000)) · \(c[1]) = \(s(l)) l"]
        if p.are(#"\bcost|\bcat dau\b|\bbani\b"#) {
            guard let b = p.g(#"(\#(N)) ?(?:de )?\#(L)"#).map({ nr($0[1]) }) else { return nil }
            return R(rezultat: bani(l * b, moneda(p)), pasi: pas + ["\(s(l)) · \(s(b)) = \(bani(l * b, moneda(p)))"])
        }
        return p.una("bani") == nil ? R(rezultat: "\(s(l)) l", pasi: pas) : nil
    }
    /// „o pizza are 8 felii și am mâncat 3. cât la sută a rămas?”
    static func portie(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cat la suta|ce procent|cate procente|cat %|ce fractie|ce parte)\b"#), p.are(#"\b(?:ram[aâ]\w*|mai (?:am|are|e|sunt))\b"#), !p.are(#"\d ?%|\bdin care\b"#) else { return nil }
        guard let g = p.g(#"\b(?:are|avea|aveam|avut|am|erau|sunt|din|cu) (\#(N)) (?:de )?([a-z]+)"#), let c = p.g(#"\b(?:mancat|citit|folosit|dat|pierdut|consumat|cheltuit|vandut|baut|luat|parcurs|rezolvat|scos)(?: [a-z]+)? (\#(N))\b"#) else { return nil }
        let a = nr(g[1]), b = nr(c[1]), v = toateN(p.t); guard a > b, v.count == 2, g[1] != c[1] else { return nil }
        let r = (a - b) / a; if p.are("fractie|ce parte") { return R(rezultat: fractie(r), pasi: ["Au rămas \(s(a)) − \(s(b)) = \(s(a - b)) din \(s(a))"]) }
        return R(rezultat: "\(s(r * 100, 2))%", pasi: ["Au rămas \(s(a)) − \(s(b)) = \(s(a - b)) din \(s(a))", "\(s(a - b)) / \(s(a)) · 100 = \(s(r * 100, 2))%"])
    }
    /// „telefonul avea 80% baterie și acum are 35”: diferența dintre două procente.
    static func scazut(_ p: Problema) -> R? {
        guard p.are(#"\bcat\b.*\b(?:consumat|scazut|dus|pierdut|folosit|crescut|incarcat)\b"#), !p.toate("procent").isEmpty, p.una("bani") == nil, let g = p.g(#"\b(?:avea|era|aveam|de la) (?:la )?(\#(N)) ?(?:%|la suta)?[^\d]*\b(?:acum|are|am|e|este|la) (?:la |doar |numai )?(\#(N)) ?(?:%|la suta|procente)?(?! ?[a-z]*ori)"#), toateN(p.t).count == 2 else { return nil }
        let a = nr(g[1]), b = nr(g[2]), d = abs(a - b); return R(rezultat: "\(s(d))%", pasi: ["\(s(max(a, b))) − \(s(min(a, b))) = \(s(d)) puncte procentuale"])
    }
    /// „câți metri pătrați de parchet iau pentru 4 pe 5 metri, cu 10% în plus?”
    static func suprafataInPlus(_ p: Problema) -> R? {
        guard p.are(#"metri patrati|\bm\^?2\b|suprafata|\bmp\b"#), p.are(#"in plus|rezerva|pierder|pentru taieturi|deseuri"#), p.toate("procent").count == 1, let c = p.una("procent"), !p.are("minus|fereastr|\\busa\\b|pereti|lei|euro|placi|cutii|pachet"),
              let g = p.g(#"(?<![\d.,])(\#(N)) ?(?:m|metri|cm)? ?(?:pe|x|/|cu|si) ?(\#(N)) ?(metri|m|cm)?\b"#), toateN(p.t).count == 3 else { return nil }
        let k = g[3] == "cm" ? 0.01 : 1.0, A = nr(g[1]) * nr(g[2]) * k * k, t = A * (1 + c.v)
        return R(rezultat: "\(s(t)) m²", pasi: ["Suprafața: \(g[1]) · \(g[2]) = \(s(A)) m²", "Cu \(s(c.n))% în plus: \(s(A)) · \(s(1 + c.v)) = \(s(t)) m²"])
    }
    static func picioare(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cm|centimetri|metri|m)\b"#), let g = p.g(#"(\d+) ?(?:ft|feet|foot|picioare|')(?: ?(?:si )?(\#(N)) ?(?:in|inch|inci|inchi|toli|\"|''))?"#), !p.are(#"\b(?:animal|pasar|paianjen|insect|sunt|masa|scaun)"#) else { return nil }
        let f = nr(g[1]), i = g[2].isEmpty ? 0 : nr(g[2]), v = (f * 12 + i) * 2.54, m = p.are(#"\b(?:metri|m)\b"#) && !p.are("cm|centimetri")
        return R(rezultat: m ? "\(s(v / 100)) m" : "\(s(v)) cm", pasi: ["Un picior = 12 inci = 30,48 cm; un inci = 2,54 cm", "\(s(f)) · 30,48\(i > 0 ? " + \(s(i)) · 2,54" : "") = \(s(v)) cm"])
    }
    /// „9 g la litru” înmulțit cu litrii.
    static func dozaLaLitru(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) ?(g|grame|mg|ml|linguri|lingurite|pastile|picaturi) (?:de [a-z]+ )?(?:la|pe|/) ?(?:fiecare |un |1 )?(?:litru|l)\b"#), !p.are(#"densit|moli|molar|\blei\b|presiun"#), p.are(#"\b(?:cat|cata|cati|cate)\b"#) else { return nil }
        let l = p.toate("volum").filter { $0.cuvant.hasPrefix("l") || $0.cuvant.hasPrefix("m") }; guard l.count == 1, toateN(p.t).count == 2 else { return nil }
        let v = l[0].v / dupaNume["l"]!.3, r = nr(g[1]) * v; return R(rezultat: "\(s(r)) \(g[2].hasPrefix("grame") ? "g" : g[2])", pasi: ["\(s(v)) l · \(g[1]) \(g[2]) la litru = \(s(r))"])
    }
    /// „am 50 de bomboane și 8 copii. câte primește fiecare și câte rămân?”
    static func impartireCuRest(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cate|cati)\b.*\bfiecare\b|\bfiecare\b.*\b(?:cate|cati)\b|\bcate (?:revin|primes)"#), p.are(#"raman|rest|in plus|neimpart"#), p.toate("bani").isEmpty, !p.are("%|la suta|fiecare are|cate \\d") else { return nil }
        let v = toateN(p.t); guard v.count == 2, v.allSatisfy({ $0 == $0.rounded() && $0 > 0 }) else { return nil }
        let a = Int(v.max()!), b = Int(v.min()!); guard a > b else { return nil }
        return R(rezultat: "\(a / b) fiecare, rămân \(a % b)", pasi: ["\(a) = \(b) · \(a / b) + \(a % b)"])
    }
    /// „12 vagoane cu 64 de locuri, 500 sunt ocupate, câte sunt libere?”
    static func libere(_ p: Problema) -> R? {
        guard p.are(#"\b(?:liber|neocupat|goale|mai incap|disponibil|nevandut|raman|mai sunt)\w*"#), p.are(#"ocupat|vandut|plin|luate|rezervat"#), !p.are(#"%|la suta|fiecare zi|\bora\b"#),
              let g = p.g(#"(?<![\d.,])(\#(NL)) (?:de )?([a-z]+) (?:cu|a|a cate|de|avand|, fiecare cu|fiecare cu|si fiecare are)(?: cate)? (\#(N)) (?:de )?(?:locuri|scaune|bilete|camere|paturi|[a-z]+)"#) else { return nil }
        var n = toateN(p.t); guard n.count == (g[1].first!.isNumber ? 3 : 2) else { return nil }
        for x in [g[1].first!.isNumber ? nl(g[1]) : -1, nr(g[3])] { if let i = n.firstIndex(of: x) { n.remove(at: i) } }; guard n.count == 1 else { return nil }
        let t = nl(g[1]) * nr(g[3]), r = t - n[0]; guard r >= 0 else { return nil }
        return R(rezultat: s(r), pasi: ["În total: \(s(nl(g[1]))) · \(g[3]) = \(s(t))", "\(s(t)) − \(s(n[0])) = \(s(r))"])
    }
    /// „raza unui cerc e 7. cât e lungimea lui?”
    static func cercul(_ p: Problema) -> R? {
        guard p.are(#"\bcerc"#), toateN(p.t).count == 1, !p.are("sector|arc|inscris|circumscris|trapez|patrat|triunghi|sfer|con|cilin"), let g = p.g(#"\b(raz\w+|diametr\w+|lungim\w+|ari[ae]\w*|circumferint\w+)\b[^\d?]*(\#(N)) ?(cm|mm|dm|km|m)?(?:\^2)?\b(.*)$"#), let c = Calcul.gaseste(#"\b(raz|diametr|lungim|ari[ae]|circumf|perimetr)"#, g[4]) else { return nil }
        let v = nr(g[2]), d = String(g[1].prefix(3)), r = d == "raz" ? v : d == "dia" ? v / 2 : d == "ari" ? (v / .pi).squareRoot() : v / (2 * .pi), u = g[3], la = String(c[1].prefix(3)); guard la != d else { return nil }
        let pas = d == "raz" ? [] : ["r = \(s(r))\(u.isEmpty ? "" : " " + u)"]
        switch la {
        case "raz": return R(rezultat: "\(s(r)) \(u)".trimmingCharacters(in: .whitespaces), pasi: [d == "ari" ? "A = πr², deci r = √(A/π)" : d == "dia" ? "r = d / 2" : "L = 2πr, deci r = L / (2π)"])
        case "dia": return R(rezultat: "\(s(2 * r)) \(u)".trimmingCharacters(in: .whitespaces), pasi: pas + ["d = 2r"])
        case "ari": return R(rezultat: "\(s(r * r))π ≈ \(s(.pi * r * r, 2)) \(u.isEmpty ? "" : u + "²")".trimmingCharacters(in: .whitespaces), pasi: pas + ["A = πr² = π · \(s(r))²"])
        default: return R(rezultat: "\(s(2 * r))π ≈ \(s(2 * .pi * r, 2)) \(u)".trimmingCharacters(in: .whitespaces), pasi: pas + ["L = 2πr = 2π · \(s(r))"])
        }
    }
    /// „triunghi dreptunghic cu catetele 6 și 8. cât e a treia latură?”
    static func dreptunghic(_ p: Problema) -> R? {
        guard p.are(#"dreptunghic|\bcatet|ipotenuz"#), p.are(#"a treia latura|latura (?:cealalta|care lipseste|mare)|cealalta (?:cateta|latura)|latura ramasa"#), toateN(p.t).count == 2 else { return nil }
        let v = toateN(p.t), u = p.una("lungime")?.simbol ?? ""
        if let g = p.g(#"ipotenuz\w*\b[^\d?]*(\#(N))"#) { let c = nr(g[1]), a = v[0] == c ? v[1] : v[0]; guard c > a else { return nil }; let b = (c * c - a * a).squareRoot(); return R(rezultat: "\(s(b)) \(u)".trimmingCharacters(in: .whitespaces), pasi: ["b² = \(s(c))² − \(s(a))² = \(s(b * b))", "b = \(s(b))"]) }
        guard p.are("catete") else { return nil }; let c = (v[0] * v[0] + v[1] * v[1]).squareRoot()
        return R(rezultat: "\(s(c)) \(u)".trimmingCharacters(in: .whitespaces), pasi: ["Ipotenuza² = \(s(v[0]))² + \(s(v[1]))² = \(s(c * c))", "Ipotenuza = \(s(c))"])
    }
    /// „merge cu 72 km/h. cât e asta în metri pe secundă?”
    static func inUnitatea(_ p: Problema) -> R? {
        guard toateN(p.t).count == 1, let x = p.m.first, !x.fel.isEmpty, x.fel != "timp", let g = p.g(#"\bcat (?:e|este|face|inseamna|vine|vin|ar fi|fac|sunt)(?: asta| el| ea| ei| acesta| aceasta)? (?:in|exprimat in) ([a-z/^0-9 ]+?)\W*$"#) else { return nil }
        let nume = g[1].replacingOccurrences(of: "metri pe secunda", with: "m/s").replacingOccurrences(of: "kilometri pe ora", with: "km/h"); guard let u = dupaNume[nume], u.1 == x.fel, u.2 != x.simbol else { return nil }
        let r = x.v / u.3; return R(rezultat: "\(s(r)) \(u.2)", pasi: ["\(s(x.n)) \(x.simbol) = \(s(r)) \(u.2)"])
    }
    static func deCateOri(_ p: Problema) -> R? {
        guard p.are(#"\bde cate ori (?:e|este|sunt|a|au|incape|intra|se cuprinde)\b"#), toateN(p.t).count == 2, !p.are(#"%|la suta"#) else { return nil }
        let v = p.m.count == 2 ? p.m.map(\.v) : toateN(p.t), f = Set(p.m.map(\.fel)); guard f.count == 1, v.count == 2, v.min()! > 0 else { return nil }
        let r = v.max()! / v.min()!; return R(rezultat: "De \(s(r)) ori", pasi: ["\(s(v.max()! / p.m[1].factor)) / \(s(v.min()! / p.m[1].factor)) = \(s(r))"])
    }

    // MARK: Timp și vârste

    /// „mă trezesc la 6:30 și vreau să dorm 8 ore. la ce oră mă culc?”
    static func culcare(_ p: Problema) -> R? {
        guard p.are(#"\b(?:culc|adorm|ma bag in pat|ma pun in pat|merg la culcare)\b"#), p.are(#"\b(?:la ce ora|cand|ce ora)\b"#), let t = p.g(#"\b(?:trezesc|scol|trezi|scoala|suna alarma|alarma)\b[^\d]*(\d{1,2})(?:[:.](\d{2}))?\b(?! ?ore)"#), let d = p.toate("timp").filter({ $0.fel == "timp" && $0.factor >= 60 && $0.factor <= 3600 }).first else { return nil }
        let a = nr(t[1]) * 60 + (t[2].isEmpty ? 0 : nr(t[2])), r = a - d.v / 60; return R(rezultat: "La \(ora(r).0)", pasi: ["\(ora(a).0) − \(durata(d.v)) = \(ora(r).0)\(r < 0 ? ", cu o zi înainte" : "")"])
    }
    static func nastere(_ p: Problema) -> R? {
        guard p.are(#"\b(?:in|ce) (?:ce )?an\w*\b.*\bnascut|\bnascut\b.*\bce an"#), let g = p.g(#"\b(?:am|are|are varsta de|implinesc|implineste) (\d{1,3}) (?:de )?ani\b"#) else { return nil }
        let y = p.g(#"\b((?:19|20)\d\d)\b"#).map { nr($0[1]) } ?? Double(Calendar(identifier: .gregorian).component(.year, from: Date())), v = nr(g[1]), r = y - v; guard toateN(p.t).count <= 2 else { return nil }
        return R(rezultat: "În \(Int(r)) sau \(Int(r) - 1)", pasi: ["\(Int(y)) − \(Int(v)) = \(Int(r)), dacă ziua de naștere a trecut deja anul acesta; altfel \(Int(r) - 1)"])
    }
    /// „tata are 40 și fiul 12. peste câți ani va avea dublul vârstei?”
    static func dublulVarstei(_ p: Problema) -> R? {
        guard p.are(#"\b(?:peste|dupa|in) cati ani\b|\bcand va"#), let k = p.g(#"\b(dublul|triplul|de (\#(NL)) ori|de doua ori|de trei ori)\b"#) else { return nil }
        let v = p.m.filter { $0.cuvant == "ani" || $0.fel.isEmpty }.map(\.n).filter { $0 > 0 && $0 < 130 && $0 != (k[2].isEmpty ? -1 : nr(k[2])) }; guard v.count == 2 else { return nil }
        let q = k[1] == "dublul" ? 2 : k[1] == "triplul" ? 3 : nl(k[2].isEmpty ? (k[1].contains("doua") ? "doua" : "trei") : k[2]), a = v.max()!, b = v.min()!; guard q > 1 else { return nil }
        let x = (a - q * b) / (q - 1); guard x == x.rounded() else { return nil }
        let pas = ["\(s(a)) + x = \(s(q)) · (\(s(b)) + x)", "x = (\(s(a)) − \(s(q)) · \(s(b))) / \(s(q - 1)) = \(s(x))"]
        return R(rezultat: x > 0 ? "Peste \(s(x)) ani" : x == 0 ? "Chiar acum" : "A fost acum \(s(-x)) ani", pasi: pas)
    }
    /// „fac 5 min 20 s pe km. cât fac 10 km?”
    static func ritmPeDistanta(_ p: Problema) -> R? {
        guard let g = p.g(#"(\d+)(?: ?(?:min|minute|m)|[:])? ?(?:si )?(\d{1,2})?(?: ?(?:s|sec|secunde|min))? ?(?:pe|la|/) ?(?:un |fiecare )?(?:km|kilometru)\b"#), !p.are(#"\britm|\bpace\b|litri|lei|consum"#), p.are(#"\b(?:cat|in cat|ce timp)\b"#) else { return nil }
        let d = p.toate("lungime"); guard d.count == 1, d[0].v > 0, toateN(p.t.replacingOccurrences(of: ":", with: " ")).count == (g[2].isEmpty ? 2 : 3) else { return nil }
        let sec = (nr(g[1]) * 60 + (g[2].isEmpty ? 0 : nr(g[2]))), t = sec * d[0].v / 1000, i = Int(t.rounded())
        return R(rezultat: i < 3600 ? "\(i / 60) min\(i % 60 > 0 ? " \(i % 60) s" : "")" : durata(t), pasi: ["\(s(d[0].v / 1000)) km · \(Int(sec) / 60) min \(Int(sec) % 60) s = \(s(t)) s", "Adică \(i / 60):" + String(format: "%02d", i % 60)])
    }

    // MARK: Numere

    static func combinatii(_ p: Problema) -> R? {
        guard p.are(#"\bin cate (?:feluri|moduri)|\bcate (?:tinute|combinatii|variante|meniuri|perechi|posibilitati|costume|outfit\w*)"#), p.are(#"imbrac|tinut|combin|meniu|aleg|outfit|asorta|costum|variant"#), !p.are(#"\b(?:dintre|din(?! care)) \#(N)|combinari|cifre|\bcod|fara|aceeasi|echip"#) else { return nil }
        let L = toateGrupurile(#"(?<![\d.,])(\d+) (?:perechi de |feluri de |tipuri de )?([a-z]{3,})"#, p.t); guard L.count >= 2, L.count <= 5, L.count == toateN(p.t).count, Set(L.map { $0[2] }).count == L.count else { return nil }
        let r = L.reduce(1) { $0 * nr($1[1]) }; return R(rezultat: s(r), pasi: ["Fiecare alegere se combină cu toate celelalte:", L.map { "\($0[1])" }.joined(separator: " · ") + " = \(s(r))"])
    }
    /// „dau cu banul de 3 ori. ce șanse sunt să iasă numai stema?”
    static func monede(_ p: Problema) -> R? {
        guard p.are(#"\bbanul\b|\bmoned"#), p.are(#"\bsans|probabilit"#), let g = p.g(#"\bde (\#(NL)) ori\b"#) ?? p.g(#"\b(\#(NL)) (?:de )?monede\b"#), p.are(#"\b(?:numai|doar|de fiecare data|toate|mereu|tot timpul|la fel|aceeasi)\b"#), !p.are(#"exact|cel putin|macar|cel mult"#) else { return nil }
        let n = Int(nl(g[1])); guard (1...20).contains(n) else { return nil }; let fel = p.are(#"\b(?:la fel|aceeasi)\b"#), q = Double(1 << n) / (fel ? 2 : 1)
        return R(rezultat: "1/\(s(q)) ≈ \(s(100 / q, 2))%", pasi: ["La fiecare aruncare șansa e 1/2, iar aruncările nu se influențează", "(1/2)^\(n) = 1/\(1 << n)" + (fel ? ", de două ori, pentru că poate ieși și stema, și banul" : "")])
    }
    /// „un număr înmulțit cu 3 și adunat cu 7 dă 40. ce număr e?”: pașii se fac înapoi.
    static func numarulGandit(_ p: Problema) -> R? {
        guard p.are(#"\b(?:un|ma gandesc la un|unui) numar|\bnumarul\b|\bce numar|\bla ce numar"#), let f = p.g(#"\b(?:da|obtin|rezulta|iese|e|este|face|ajung la|se obtine|obtinem|egal cu|am|primesc) (-?\#(N))(?! ?(?:%|[a-z]*ori))[^\d]*$"#) else { return nil }
        let pasi = toateGrupurile(#"\b(inmultit|il inmultesc|inmultesc|inmultim|ori|impartit|il impart|impart|impartim|adunat|adun|ii adun|adunam|adaug|ii adaug|plus|marit|scazut|scad|ii scad|scadem|minus|micsorat|dublul|dublat|(?:il )?dublez|triplul|triplat|(?:il )?triplez)\b(?: (?:la|cu|prin|din el|rezultatul|apoi))* ?(-?\#(N))?"#, p.t.components(separatedBy: f[0]).first ?? "")
        guard !pasi.isEmpty, !p.are(#"consecutiv|doua numere|cifre|%|la suta"#) else { return nil }
        var v = nr(f[1]), ec = "x", inv: [String] = [], folosite = 1
        var op: [(String, Double)] = []
        for a in pasi {
            let w = a[1]; if w.hasPrefix("dubl") || w.contains("dublez") { op.append(("·", 2)); continue }; if w.hasPrefix("tripl") || w.contains("triplez") { op.append(("·", 3)); continue }
            guard !a[2].isEmpty else { return nil }; folosite += 1
            op.append((w.contains("inmult") || w == "ori" ? "·" : w.contains("impart") ? "/" : w.contains("scad") || w.contains("scaz") || w == "minus" || w.hasPrefix("micso") ? "−" : "+", nr(a[2])))
        }
        guard folosite == toateN(p.t).count else { return nil }
        for (i, o) in op.enumerated() { ec = (o.0 == "·" || o.0 == "/") && i > 0 && ["+", "−"].contains(op[i - 1].0) ? "(\(ec)) \(o.0) \(s(o.1))" : "\(ec) \(o.0) \(s(o.1))" }
        for o in op.reversed() { let a = v; switch o.0 { case "·": guard o.1 != 0 else { return nil }; v /= o.1; inv.append("\(s(a)) / \(s(o.1)) = \(s(v))"); case "/": v *= o.1; inv.append("\(s(a)) · \(s(o.1)) = \(s(v))"); case "+": v -= o.1; inv.append("\(s(a)) − \(s(o.1)) = \(s(v))"); default: v += o.1; inv.append("\(s(a)) + \(s(o.1)) = \(s(v))") } }
        return R(rezultat: s(v), pasi: ["\(ec) = \(f[1])", "Înapoi, pas cu pas: " + inv.joined(separator: "; ")])
    }
    static func patratul(_ p: Problema) -> R? {
        guard p.are(#"\bpatrat(?:ul|ului)?\b"#), !p.are(#"la patrat|metri patrati|numar"#), let g = p.g(#"\b(perimetr\w*|ari[ae]\w*|diagonal\w*|latur\w*)\b[^\d?]*(\#(N)) ?(cm|m|mm|dm|km)?(?:\^2)?\b(.*)$"#), toateN(p.t.replacingOccurrences(of: "^2", with: "")).count == 1, let c = Calcul.gaseste(#"\b(perimetr|ari[ae]|diagonal|latur)"#, g[4]) else { return nil }
        let v = nr(g[2]), din = String(g[1].prefix(3)), l = din == "per" ? v / 4 : din == "ari" ? v.squareRoot() : din == "dia" ? v / 2.0.squareRoot() : v, u = g[3], la = String(c[1].prefix(3)); guard la != din, !(din == "dia" && la == "ari") else { return nil }
        let r = la == "per" ? 4 * l : la == "ari" ? l * l : la == "dia" ? l * 2.0.squareRoot() : l, num = ["per": "P = 4l", "ari": "A = l²", "dia": "d = l√2", "lat": "l"]
        return R(rezultat: "\(s(r)) \(la == "ari" ? (u.isEmpty ? "" : u + "²") : u)".trimmingCharacters(in: .whitespaces), pasi: (din == "lat" ? [] : ["\(num[din]!) = \(s(v)), deci l = \(s(l))"]) + (la == "lat" ? [] : ["\(num[la]!) = \(s(r))"]))
    }
    /// Umbrele la aceeași oră: triunghiuri asemenea.
    static func umbra(_ p: Problema) -> R? {
        guard p.are(#"\bumbr"#), p.are(#"inalt|cat (?:de )?(?:are|masoara)"#) else { return nil }
        let l = p.toate("lungime"); guard l.count == 3, toateN(p.t).count == 3 else { return nil }
        // obiectul cunoscut are două lungimi alăturate (înălțimea și umbra lui), celălalt doar umbra
        func eUmbra(_ i: Int) -> Bool { let a = i == 0 ? 0 : l[i - 1].loc, b = (p.t as NSString).substring(with: NSRange(location: a, length: l[i].loc - a)), d = (p.t as NSString).substring(from: l[i].loc).prefix(18); return b.contains("umbr") || d.range(of: #"^\S+ ?\S* (?:de )?umbr"#, options: .regularExpression) != nil }
        let u = l.indices.filter(eUmbra), h = l.indices.filter { !u.contains($0) }; guard u.count == 2, h.count == 1 else { return nil }
        let perechea = u.min { abs($0 - h[0]) == abs($1 - h[0]) ? $0 > $1 : abs($0 - h[0]) < abs($1 - h[0]) }!, cel = u.first { $0 != perechea }!, x = l[h[0]].v * l[cel].v / l[perechea].v
        return R(rezultat: "\(s(x)) m", pasi: ["La aceeași oră, înălțimea și umbra au același raport", "\(s(l[h[0]].v)) / \(s(l[perechea].v)) = x / \(s(l[cel].v)), deci x = \(s(x)) m"])
    }
    /// „cât cântărește un om de 70 kg pe Lună?”
    static func peAltaPlaneta(_ p: Problema) -> R? {
        let g: [(String, String, Double)] = [("luna", "Lună", 1.62), ("marte", "Marte", 3.71), ("jupiter", "Jupiter", 24.8), ("venus", "Venus", 8.87), ("mercur", "Mercur", 3.7), ("saturn", "Saturn", 10.4)]
        guard p.are(#"cantar|greutat"#), !p.are("densit"), p.litera("g") == nil, p.toate("masă").count == 1, let m = p.una("masă"), let x = g.first(where: { p.are("\\bpe (?:planeta )?\($0.0)\\b") }), toateN(p.t).count == 1 else { return nil }
        let kg = m.v / dupaNume["kg"]!.3, G = kg * x.2; return R(rezultat: "\(s(G, 0)) N, cât \(s(G / 9.81, 1)) kg pe Pământ", pasi: ["Masa rămâne \(s(kg)) kg oriunde; greutatea se schimbă: G = m · g", "Pe \(x.1) g ≈ \(s(x.2)) m/s²: \(s(kg)) · \(s(x.2)) = \(s(G, 1)) N", "Un cântar de pe Pământ ar arăta acolo \(s(G / 9.81, 1)) kg"])
    }
}
