import Foundation

/// Relații între mărimi spuse în cuvinte („cu 4 mai mică”, „de 6 ori mai în vârstă”, „din 12 în 12 minute”) și operații scrise cu litere („5x minus 3 egal 2x plus 9”).
extension Probleme {
    static let relatii: [(Problema) -> R?] = [rateSimple, schimbareProcent, ajunsLa, catePeLoc, dinInterval, laOra, fiecareAre, deOriVarsta, sumaCuRaport, laturiLegate, carti, energiePotentiala, notaDinPuncte, progresieCuCapat, aveamSiApoi, bucatiLaPret]
    private static func toateN(_ s: String) -> [Double] { toateGrupurile(#"(?<![\d.,])(\#(N))"#, s).map { nr($0[1]) } }

    /// „5x minus 3 egal 2x plus 9”, „x pătrat plus 3x”: semnele scrise cu litere, doar lângă cifre sau lângă x.
    static func semneInCuvinte(_ q: String) -> String {
        var t = q; let A = #"(?i)(?<=[\d)]|\b[xynabc]|\d[xynabc]|\^\d)"#, B = #"(?=-?(?:\d|[xynabc]\b|\(|radical|sin|cos|ln|log))"#
        // „sinus de x”, „cosinus 2x”
        t = t.replacingOccurrences(of: #"(?i)\be la (?:puterea )?(-?\d*x)\b"#, with: "e^($1)", options: .regularExpression).replacingOccurrences(of: #"(?i)e\^\(x\)"#, with: "e^x", options: .regularExpression)
        for (a, b) in [("sinus", "sin"), ("cosinus", "cos"), ("tangent[ăa]", "tg")] { t = t.replacingOccurrences(of: #"(?i)\b"# + a + #"(?: de| din)? (?=\d*x\b|\()"#, with: b + " ", options: .regularExpression) }
        // „x la a treia”, „2 la puterea a zecea”
        for (i, n) in ["doua", "treia", "patra", "cincea", "[sș]asea", "[sș]aptea", "opta", "noua", "zecea"].enumerated() { t = t.replacingOccurrences(of: #"(?i)\b(\d+|\d*[xynabc]) la (?:puterea )?a "# + n + #"(?![\p{L}])"#, with: "$1^\(i + 2)", options: .regularExpression) }
        for (a, b) in [(#"(?i)\b(\d*[xynabc]) (?:la )?p[ăa]trat\b"#, "$1^2"), (#"(?i)\b(\d*[xynabc]) (?:la )?cub\b"#, "$1^3"), (#"(?i)\b(\d*[xynabc]) la (?:puterea )?(?:a )?(\d+)(?:[- ]a)?\b(?! ?(?:lei|km|ore))"#, "$1^$2"),
                       (#"(?i)\b(\d+) la (?:puterea )?a (\d+)(?:[- ]a)?\b"#, "$1^$2"),
                       (A + " egal(?: cu)? " + B, " = "), (A + " minus " + B, " - "), (A + " plus " + B, " + "), (A + " (?:ori|înmulțit cu|inmultit cu) " + B, " * "), (A + " (?:supra|împărțit la|impartit la) " + B + #"(?!\d+ din\b)"#, " / ")] { t = t.replacingOccurrences(of: a, with: b, options: .regularExpression) }
        return t
    }
    /// Regulile din `viata`, înaintea celor de la școală; doar dacă folosesc toate numerele.
    static func viataIntai(_ q: String) -> R? {
        guard q.contains(where: \.isNumber) else { return nil }
        let p = Problema(q), n = Problema(normal(p.t), brut: p.brut); guard let r = viata(n), nefolosite(q, r).isEmpty, !Liceu.nepotrivit(q, r) else { return nil }; return r
    }

    /// „am 7 caiete și mai cumpăr 6, câte am?”, „scot 300 din cont și aveam 1250, cât mai am?”: ce aveam, apoi ce vine și ce pleacă.
    static func aveamSiApoi(_ p: Problema) -> R? {
        let t = p.t; guard !p.are(#"%|la suta|procent|fiecare|\b(?:a|de|cu|cu cate) cate \d|\bcate \d|pe zi|pe luna|pe an|\bori\b|jumatate|sfert|treime|impart|\brate?\b|dobanda|gratis|\bani\b|\bkm\b|ore\b|probabil|=|\brest\b|diferent|mai (?:mult|putin|mare|mic)|bilet|grup"#),
                          Calcul.gaseste(#"\bcat(?:e|i|a)?\b (?:[a-z]+ )?(?:(?:imi|mi|ii|i|mai|o sa|acum|ne) )*(?:am|are|avem|raman\w*|a ramas|au ramas|mi-au ramas|mi-a ramas|sunt)(?: (?:acum|in total|total|la final|eu|in cont|pe card|in tot))*\W*$"#, t) != nil else { return nil }
        let re = try! NSRegularExpression(pattern: #"(?<![\d.,])(\#(N))(?: ?(?:de )?([a-z]{2,}))?"#), ns = t as NSString, M = re.matches(in: t, range: NSRange(location: 0, length: ns.length))
        guard (2...5).contains(M.count) else { return nil }
        let INIT = #"\b(?:am|aveam|are|avea|avem|erau|sunt)(?: avut| deja| pe card| in cont)?\s*$"#, banesc = p.una("bani") != nil || p.are(#"\b(?:cont|card|bani|portofel)\b"#)
        let PLUS = banesc ? #"primesc|primit|primeste|castig\w*|gasesc|gasit|depun|depus|incasez|incasat|adaug\w*|pun|imi da\w*"# : #"primesc|primit|primeste|castig\w*|gasesc|gasit|cumpar\w*|iau|luat|adaug\w*|culeg|cules|pun|imi da\w*|vin|au venit|aduc|adus"#
        let MINUS = #"scot|scos|scoate|cheltui\w*|dau|dat|platesc|platit|pierd\w*|mananc\w*|mancat|vand|vandut|donez|donat|arunc\w*|sparg|spart|pleaca|au plecat|rup|rupt|consum\w*|folosesc|folosit"#
        var baza: (Double, String)?, op: [(Double, Double)] = [], de = 0, semn = 0.0; let gol: Set<String> = ["si", "cat", "cate", "cati", "din", "de", "la", "mai", "apoi", "iar", "dar", "pe", "in", "acum", "dupa", "inca", "am", "are", "aveam", "lei", "ron", "euro", "dolari", "bani"]
        for m in M {
            let inainte = ns.substring(with: NSRange(location: de, length: m.range.location - de)), n = nr(ns.substring(with: m.range(at: 1))), w = m.range(at: 2).location == NSNotFound ? "" : ns.substring(with: m.range(at: 2)), cuv = gol.contains(w) ? "" : w
            de = m.range.location + m.range.length
            if inainte.range(of: INIT, options: .regularExpression) != nil { guard baza == nil else { return nil }; baza = (n, cuv); continue }
            guard inainte.range(of: #"\b(?:la|a|cu|x|cate|pentru)\s*$"#, options: .regularExpression) == nil else { return nil }
            if let v = toateGrupurile("\\b(?:(\(MINUS))|(\(PLUS)))\\b", inainte).last { semn = v[1].isEmpty ? 1 : -1 } else if op.isEmpty { return nil }
            if !cuv.isEmpty, let b = baza, !b.1.isEmpty, Text.radacina(b.1) != Text.radacina(cuv) { return nil }
            op.append((semn, n))
        }
        guard let b = baza, !op.isEmpty else { return nil }; let r = op.reduce(b.0) { $0 + $1.0 * $1.1 }; guard r >= 0 else { return nil }
        return R(rezultat: banesc ? bani(r, moneda(p)) : "\(s(r)) \(b.1)".trimmingCharacters(in: .whitespaces), pasi: [s(b.0) + op.map { " \($0.0 < 0 ? "−" : "+") \(s($0.1))" }.joined() + " = \(s(r))"])
    }
    /// „4 prăjituri a câte 9 lei, cât fac?”
    static func bucatiLaPret(_ p: Problema) -> R? {
        guard toateN(p.t).count == 2, let g = p.g(#"^\W*(?:(?:am |vreau |iau |cumpar |platesc |au |am luat |am cumparat )+)?(\#(N)) (?:de )?([a-z]{3,}(?: [a-z]+)?) (?:a cate|a|la|de cate|cu) (\#(N)) ?(?:de )?(?:lei|ron|euro)(?: (?:bucata|fiecare|una|unul|biletul))?,?\W*(?:cat|cati bani) (?:fac|face|dau|platesc|costa|e|este|ma costa|am de (?:dat|platit)|vine|vin)(?: (?:in total|total|toate|tot|pe toate))*\W*$"#) else { return nil }
        guard ["kg", "km", "ore", "zile", "ani", "luni", "grame", "litri", "rate"].allSatisfy({ !g[2].hasPrefix($0) }) else { return nil }
        let n = nr(g[1]), c = nr(g[3]), u = moneda(p); return R(rezultat: bani(n * c, u), pasi: ["\(s(n)) · \(s(c)) = \(bani(n * c, u))"])
    }
    /// „1800 în 12 rate egale fără dobândă, cât vine pe lună”
    static func rateSimple(_ p: Problema) -> R? {
        guard let g = p.g(#"(\#(N)) (?:de )?(?:rate|transe)\b"#), !p.are(#"\d ?(?:%|la suta)|\brate\b[^.?]* (?:a|de|a cate) \d|avans"#), p.are(#"\b(?:cat|ce rata|care e rata|cati)\b"#), toateN(p.t).count == 2 else { return nil }
        let k = nr(g[1]), v = toateN(p.t).first { $0 != k } ?? k; guard k > 0, v > k else { return nil }; let u = moneda(p)
        return R(rezultat: "\(bani(v / k, u)) pe lună", pasi: ["\(s(v)) / \(s(k)) rate = \(bani(v / k, u))"])
    }
    /// „aveam 80 kg și am pierdut 15%. cât am acum?”
    static func schimbareProcent(_ p: Problema) -> R? {
        guard p.toate("procent").count == 1, let c = p.una("procent"), toateN(p.t).count == 2, p.una("bani") == nil, p.are(#"\b(?:cat|cata|cati|cate)\b[^?]*\b(?:acum|ramas|raman|mai (?:am|are|sunt|e)|dupa|ajuns)\b"#), p.are(#"\b(?:aveam|avea|era|erau|are|am|de la|de|costa|la)\b"#) else { return nil }
        let jos = p.are(#"\b(?:pierdut|pierd|pierde|scazut|scade|slabit|slabesc|micsorat|redus|evaporat|plecat|consumat|stricat|mancat|folosit|varsat|scurs|ieftinit|ieftineste)\b"#), sus = p.are(#"\b(?:crescut|creste|castigat|ingrasat|marit|adaugat|venit|scumpit|scumpeste)\b"#); guard jos != sus, !p.are(#"\bdin care\b|probabil|solutie|concentrat"#) else { return nil }
        guard let x = p.m.first(where: { $0.fel != "procent" }) else { return nil }
        let r = x.n * (jos ? 1 - c.v : 1 + c.v), u = x.fel.isEmpty ? x.simbol : x.simbol; return R(rezultat: "\(s(r)) \(u)".trimmingCharacters(in: .whitespaces), pasi: ["\(s(c.n))% din \(s(x.n)) = \(s(x.n * c.v))", "\(s(x.n)) \(jos ? "−" : "+") \(s(x.n * c.v)) = \(s(r))"])
    }
    /// „un pulover de 160 a ajuns la 120. cât la sută e reducerea?”
    static func ajunsLa(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cat la suta|ce procent|cate procente|cu cat %|cat %|procentual)"#), !p.are(#"\d ?(?:%|la suta)"#), toateN(p.t).count == 2,
              let g = p.g(#"(\#(N)) ?(?:de )?[a-z€$]{0,10}? ?(?:si )?(?:a |am |au )?(?:ajuns|scazut|crescut|urcat|coborat|ieftinit|scumpit|trecut|devenit|marit|e acum|este acum|acum (?:e|este|costa)|costa acum|sunt acum) ?(?:la |pana la )?(\#(N))"#) ?? p.g(#"\bde la (\#(N)) ?[a-z€$%]{0,10} la (\#(N))"#) else { return nil }
        let a = nr(g[1]), b = nr(g[2]); guard a > 0, a != b else { return nil }; let d = b - a
        return R(rezultat: "\(s(abs(d) / a * 100, 2))% \(d < 0 ? "scădere" : "creștere")", pasi: ["Diferența: \(s(max(a, b))) − \(s(min(a, b))) = \(s(abs(d)))", "\(s(abs(d))) / \(s(a)) · 100 = \(s(abs(d) / a * 100, 2))%, față de valoarea de la început"])
    }
    /// „144 de invitați, mesele au 8 locuri. câte mese trebuie?”: se rotunjește în sus.
    static func catePeLoc(_ p: Problema) -> R? {
        guard p.are(#"\bcat[ei] [a-z]+(?: [a-z]+)? (?:imi |ne |ii |le )?(?:trebuie|trebuiesc|sunt necesare|sunt nevoie|comand|folosesc|folosim|cumpar|inchiriez|iau|umplu|fac)|\bde cat[ei] [a-z]+ (?:am|avem|e|este|au|are) nevoie"#), toateN(p.t).count == 2, !p.are(#"%|la suta|\bcm\b|\bm\b|\bmp\b|metri|muncitor|zile\b|pe zi|\bore\b|km|lei|euro|litri|gram|\bkg\b"#) else { return nil }
        guard let g = p.g(#"\b(?:au|are|intra|incap|incape|de|cu|tin|duce|ia|pot sta|stau|contine|contin|are loc de|cate|fiecare are|pune|punem|pun)(?: cate)? (\#(N)) ?(?:de )?(?:locuri|persoane|scaune|bucati|oameni|elevi|copii|[a-z]+)?(?: (?:pe|in|la|intr-o|intr-un|fiecare)\b| fiecare|[.,?]| si\b|$)"#) else { return nil }
        let v = toateN(p.t), m = nr(g[1]); guard let n = v.first(where: { $0 != m }), n > m, m > 1, n == n.rounded(), m == m.rounded() else { return nil }
        let x = ceil(n / m); return R(rezultat: s(x), pasi: ["\(s(n)) / \(s(m)) = \(s(n / m, 2))"] + (n / m == x ? [] : ["Se rotunjește în sus: \(s(x)), altfel nu încap toți"]))
    }
    /// „vine din 12 în 12 minute, câte vin într-o oră?”
    static func dinInterval(_ p: Problema) -> R? {
        guard let g = p.g(#"\bdin (\#(N)) in (\#(N)) (?:de )?(secunde|minute|ore|zile)\b"#) ?? p.g(#"\bla fiecare (\#(N))() (?:de )?(secunde|minute|ore|zile)\b"#), g[2].isEmpty || g[1] == g[2], p.are(#"\b(?:cate|cati|de cate ori)\b"#) else { return nil }
        guard let d = Calcul.gaseste(#"\b(?:intr-|in |timp de |pe )(?:(un|o|\#(N)) )?(?:de )?(minut|minute|ora|ore|zi|zile|saptamana|luna)\b"#, p.t.replacingOccurrences(of: g[0], with: " ")) else { return nil }
        let sec: [String: Double] = ["secunde": 1, "minut": 60, "minute": 60, "ora": 3600, "ore": 3600, "zi": 86400, "zile": 86400, "saptamana": 604800, "luna": 2_592_000], T = (d[1].isEmpty || d[1] == "un" || d[1] == "o" ? 1 : nr(d[1])) * sec[d[2]]!, t = nr(g[1]) * sec[g[3]]!
        guard t > 0, T > t else { return nil }; let r = floor(T / t + 1e-9); return R(rezultat: p.are("de cate ori") ? "De \(s(r)) ori" : s(r), pasi: ["\(d[1].isEmpty ? "O" : d[1].capitalized) \(d[2]) = \(s(T / sec[g[3]]!)) \(g[3])", "\(s(T / sec[g[3]]!)) / \(g[1]) = \(s(T / t, 2))"])
    }
    /// „cu 90 la oră, în cât timp fac 225 km?”
    static func laOra(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(?:cu|merg cu|mergem cu|de) (\#(N)) (?:(?:de )?(?:km|kilometri) )?(?:la|pe) ora\b"#), !p.are(#"\blei\b|litri|euro"#) else { return nil }; let v = nr(g[1]); guard v > 0 else { return nil }
        let d = p.toate("lungime").filter { $0.n != v || p.toate("lungime").count == 1 }, t = p.toate("timp")
        if p.are(#"\b(?:in cat|cat timp|cat fac pana|cat dureaza|cate ore|cate minute|cand ajung)"#), d.count == 1, toateN(p.t).count == 2 { let x = d[0].v / 1000 / v; return R(rezultat: durata(x * 3600), pasi: ["t = d / v = \(s(d[0].v / 1000)) / \(s(v)) = \(s(x)) h"]) }
        if p.are(#"\b(?:ce distanta|cat (?:parcurg|merg|fac|de departe)|cati (?:km|kilometri))\b"#), t.count == 1, toateN(p.t).count == 2 { let x = v * t[0].v / 3600; return R(rezultat: "\(s(x)) km", pasi: ["d = v · t = \(s(v)) · \(s(t[0].v / 3600)) h = \(s(x)) km"]) }
        return nil
    }
    /// „am 2 frați și fiecare are 3 copii. câți nepoți am?”
    static func fiecareAre(_ p: Problema) -> R? {
        guard p.are(#"\b(?:cati|cate)\b"#), let g = p.g(#"(?<![\d.,])(\#(NL)) (?:de )?([a-z]+)[a-z ]{0,20},? ?(?:si |iar )?(?:fiecare|in fiecare|pe fiecare)(?: [a-z]+)? (?:are|sunt|au|avem|am|contine|cu|a|pune|sta|stau|incap)(?: cate)? (\#(NL)) (?:de )?([a-z]+)"#), p.toate("bani").isEmpty, !p.are(#"%|la suta|raman|rest|ramas|ori mai|in plus"#) else { return nil }
        let cifre = [g[1], g[3]].filter { $0.first!.isNumber }.count; guard toateN(p.t).count == cifre else { return nil }
        // se cere totalul, nu câte lucruri din fiecare
        guard !p.are(#"\b(?:cati|cate) [a-z]+ (?:are|primeste|ia|revin|ii revin) fiecare"#) else { return nil }
        let r = nl(g[1]) * nl(g[3]); return R(rezultat: s(r), pasi: ["\(s(nl(g[1]))) \(g[2]) · \(s(nl(g[3]))) \(g[4]) = \(s(r))"])
    }
    /// „bunica are 72 de ani și e de 6 ori mai în vârstă ca mine”
    static func deOriVarsta(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(?:are|am|avea) (\#(N)) (?:de )?ani\b"#), let k = p.g(#"\bde (\#(NL)) ori mai (in varsta|mare|batran|mic|tanar|batrana|mica|tanara)\b(.*)$"#), p.are(#"\bcati ani\b|\bce varsta"#), toateN(p.t).count == (k[1].first!.isNumber ? 2 : 1), !p.are(#"\b(?:peste|acum) \#(NL) (?:de )?ani|impreuna|total"#) else { return nil }
        let v = nr(g[1]), q = nl(k[1]), mare = !["mic", "tanar", "mica", "tanara"].contains(k[2]), t = p.t as NSString, a = t.range(of: g[0]).location, b = t.range(of: k[0]).location
        // cine are vârsta dată e și cel comparat? „are 72 și e de 6 ori mai în vârstă ca mine” → împart; „am 12, tata e de 3 ori mai mare” → înmulțesc
        let acelasi = t.substring(with: NSRange(location: a + (g[0] as NSString).length, length: max(0, b - a - (g[0] as NSString).length))).range(of: #"^\W*(?:si |, ?|fiind |adica )*(?:e |este |era )?$"#, options: .regularExpression) != nil
        guard b > a else { return nil }; let r = acelasi == mare ? v / q : v * q
        return R(rezultat: "\(s(r)) ani", pasi: ["\(s(v)) \(acelasi == mare ? "/" : "·") \(s(q)) = \(s(r))"])
    }
    /// „suma a două numere e 30 și unul e dublul celuilalt”
    static func sumaCuRaport(_ p: Problema) -> R? {
        guard p.are(#"\bdoua numere\b"#), let g = p.g(#"\b(suma|diferenta)\b[^\d]*?(\#(N))"#), let k = p.g(#"\b(?:dublul|triplul|(?:de )?(\#(NL)) ori (?:mai mare|cat))\b"#), toateN(p.t).count == (k[1].first?.isNumber == true ? 2 : 1), !p.are(#"\bcat si|rest"#) else { return nil }
        let q = k[0].contains("dublul") ? 2 : k[0].contains("triplul") ? 3 : nl(k[1]), S = nr(g[2]), m = g[1] == "suma" ? S / (q + 1) : S / (q - 1); guard q > 1 else { return nil }
        return R(rezultat: "\(s(m)) și \(s(m * q))", pasi: [g[1] == "suma" ? "Cel mic e o parte, cel mare \(s(q)) părți: \(s(q + 1)) părți = \(s(S))" : "Diferența e de \(s(q - 1)) \(q == 2 ? "parte" : "părți") = \(s(S))", "O parte: \(s(m)); cel mare: \(s(m * q))"])
    }
    /// „lungimea 12 și lățimea cu 4 mai mică”, „lățimea jumătate din lungime”
    static func laturiLegate(_ p: Problema) -> R? {
        guard p.are(#"dreptunghi(?!c)|teren|gradin|curte|camera"#), p.are(#"\b(?:aria|arie|perimetr\w*|suprafata|diagonal\w*)\b"#), let g = p.g(#"\b(lungime\w*|latime\w*)\b[^\d,.]*?(\#(N)) ?(cm|m|dm|mm|km|metri)?\b"#) else { return nil }
        let v = nr(g[2]); var alta: Double?, pas = ""
        if let k = p.g(#"\b(?:lungime\w*|latime\w*)\b(?: [a-z]+){0,3}? cu (\#(N)) ?(?:cm|m|dm|mm|km|metri)? mai (mica|mare|scurta|lunga)"#) { let d = nr(k[1]), jos = k[2] == "mica" || k[2] == "scurta"; alta = jos ? v - d : v + d; pas = "\(s(v)) \(jos ? "−" : "+") \(s(d)) = \(s(alta!))" }
        else if let k = p.g(#"\bde (\#(NL)) ori mai (mica|mare|scurta|lunga)"#) { let jos = k[2] == "mica" || k[2] == "scurta", q = nl(k[1]); alta = jos ? v / q : v * q; pas = "\(s(v)) \(jos ? "/" : "·") \(s(q)) = \(s(alta!))" }
        else if p.are(#"\bjumatate din"#) { alta = g[1].hasPrefix("lun") ? v / 2 : v * 2; pas = "Cealaltă latură: \(s(alta!))" } else if p.are(#"\bdublul\b"#) { alta = g[1].hasPrefix("lun") && p.are("lungimea (?:e |este )?dublul") ? v / 2 : v * 2; pas = "Cealaltă latură: \(s(alta!))" }
        guard let b = alta, b > 0, toateN(p.t).count <= 2, g[0].range(of: #" cu \d"#, options: .regularExpression) == nil else { return nil }
        let u = g[3] == "metri" ? "m" : g[3], ar = p.are(#"\b(?:aria|arie|suprafata)\b"#), dg = p.are("diagonal"), x = ar ? v * b : dg ? (v * v + b * b).squareRoot() : 2 * (v + b)
        return R(rezultat: "\(s(x)) \(ar && !u.isEmpty ? u + "²" : u)".trimmingCharacters(in: .whitespaces), pasi: [pas, ar ? "A = \(s(v)) · \(s(b)) = \(s(x))" : dg ? "d = √(\(s(v))² + \(s(b))²) = \(s(x))" : "P = 2 · (\(s(v)) + \(s(b))) = \(s(x))"])
    }
    /// „probabilitatea să trag un as dintr-un pachet de 52 de cărți”
    static func carti(_ p: Problema) -> R? {
        guard p.are(#"\b(?:pachet\w*|carti|carte)\b"#), p.are(#"\bsans|probabilit"#), p.are(#"\btrag\b|\bextrag|\bscot\b|\biau\b|\bsa (?:iasa|pice)|extragem|alegem"#), !p.are(#"\b(?:doua|trei|patru|2|3|4|5) (?:carti|asi|dame|popi)|cel putin|succesiv|pe rand|apoi|\bsau\b|fara"#), let N0 = p.g(#"\b(52|32|24) (?:de )?carti"#).map({ Int(nr($0[1])) }) ?? (p.are("pachet de carti") ? 52 : nil) else { return nil }
        let culoare = N0 / 4, rang = 4, r: (Int, String)
        if p.are(#"\b(?:as|asul|rege|popa|dama|regina|valet|juvete|sapte|opt|noua|zece|sase|cinci|7|8|9|10)(?:ul|a)? de (?:trefla|inima|inimi|cupa|caro|romb|pica|negru|frunza)"#) { r = (1, "o singură carte este așa") }
        else if p.are(#"\b(?:figura|figuri)\b"#) { r = (12, "12 figuri: 4 valeți, 4 dame, 4 popi") }
        else if p.are(#"\b(?:as|asi|rege|popa|dama|regina|valet|juvete)\b"#) { r = (rang, "4 cărți de felul acesta, câte una de fiecare culoare") }
        else if p.are(#"\b(?:trefla|inima|inimi|cupa|cupe|caro|romb|pica|frunza)\b"#) { r = (culoare, "\(culoare) cărți din fiecare semn") }
        else if p.are(#"\b(?:rosie|neagra|rosu|negru)\b"#) { r = (N0 / 2, "jumătate sunt roșii, jumătate negre") } else { return nil }
        func c(_ a: Int, _ b: Int) -> Int { b == 0 ? a : c(b, a % b) }; let d = c(r.0, N0)
        return R(rezultat: "\(r.0 / d)/\(N0 / d) ≈ \(s(Double(r.0) / Double(N0) * 100, 2))%", pasi: ["Cazuri bune: \(r.1)", "Cazuri posibile: \(N0)"])
    }
    static func energiePotentiala(_ p: Problema) -> R? {
        guard p.are(#"\benergi"#), p.are(#"inaltim|ridicat|de sus|etaj|deasupra"#), !p.are("cinetic|vitez|resort|arunc|foton"), p.toate("masă").count == 1, p.toate("lungime").count == 1, let m = p.una("masă"), let h = p.una("lungime") else { return nil }
        let kg = m.v / dupaNume["kg"]!.3, E = kg * p.grav.0 * h.v; return R(rezultat: "\(s(E, 1)) J", pasi: ["Energie potențială: E = m · g · h, \(p.grav.1)", "\(s(kg)) · \(s(p.grav.0)) · \(s(h.v)) = \(s(E, 1)) J"])
    }
    /// „65 de puncte din 90 și 10 din oficiu”
    static func notaDinPuncte(_ p: Problema) -> R? {
        guard p.are(#"\bnota\b|\bmedia\b"#), p.are("punct"), p.are("oficiu"), let g = p.g(#"(\#(N)) (?:de )?puncte"#) else { return nil }
        let of = p.g(#"(\#(N)) (?:de )?(?:puncte )?(?:din )?oficiu"#).map { nr($0[1]) } ?? 10, a = nr(g[1]), v = toateN(p.t); guard a <= 90, of == 10 || of == 1, v.count <= 3, v.allSatisfy({ [a, of, 90, 100].contains($0) }) else { return nil }
        return R(rezultat: "Nota \(s((a + of) / (of == 10 ? 10 : 1)))", pasi: ["\(s(a)) + \(s(of)) din oficiu = \(s(a + of)) puncte\(v.contains(90) ? " din \(s(90 + of))" : "")", "\(s(a + of)) / 10 = \(s((a + of) / 10))"])
    }
    /// „3, 7, 11, ..., 99: câți termeni are? cât e suma?”
    static func progresieCuCapat(_ p: Problema) -> R? {
        guard let g = p.g(#"(?<![\d.,])(-?\d+) ?[,;+] ?(-?\d+) ?[,;+] ?(-?\d+) ?[,;+]? ?(?:\.{2,}|…|si tot asa) ?[,;+]? ?(?:pana la )?(-?\d+)\b"#) else { return nil }
        let a = nr(g[1]), b = nr(g[2]), c = nr(g[3]), z = nr(g[4]), d = b - a; guard d != 0, c - b == d, (z - a) / d > 1 else { return nil }
        let n = (z - a) / d + 1; guard n == n.rounded() else { return R(rezultat: "\(s(z)) nu e termen al progresiei", pasi: ["Rația: \(s(d)); (\(s(z)) − \(s(a))) / \(s(d)) = \(s((z - a) / d, 2)), nu e număr întreg"]) }
        let pas = ["Rația: \(s(d))", "n = (\(s(z)) − \(s(a))) / \(s(d)) + 1 = \(s(n)) termeni"], S = n * (a + z) / 2
        if p.are(#"\bsuma\b|\bcat (?:e|este|face|fac)\b"#) || g[0].contains("+") { return R(rezultat: s(S), pasi: pas + ["S = \(s(n)) · (\(s(a)) + \(s(z))) / 2 = \(s(S))"]) }
        return p.are(#"\bcati termeni|\bcate numere|\bcati sunt"#) ? R(rezultat: s(n), pasi: pas) : nil
    }
}
