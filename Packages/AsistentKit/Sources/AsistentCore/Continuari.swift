import Foundation

/// Continuări care schimbă ceva precis din întrebarea dinainte: punctul, coeficientul, țara, opera despre care vorbim.
extension Dialog {
    static func calc(_ s: String) -> RezultatCalcul? { Calcul.rezolva(s) ?? Probleme.rezolva(s) }
    /// Primul număr dintr-un rezultat, scris ca să poată intra într-un calcul nou.
    static func primul(_ r: RezultatCalcul) -> String? { Calcul.gaseste(#"[-−]?\d[\d\x{202F}]*(?:,\d+)?"#, r.rezultat)?[0].replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: "−", with: "-") }

    static func urmatoarea(_ q: String, _ baza: String, vechi: [String]) -> String? {
        let t = Text.faraDiacritice(q).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")).lowercased(), b = Text.faraDiacritice(baza.replacingOccurrences(of: "²", with: "^2").replacingOccurrences(of: "³", with: "^3").replacingOccurrences(of: "⁴", with: "^4")).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!"))
        return diferenta(t, b) ?? functie(t, b) ?? coeficient(q, baza) ?? valori(t, baza) ?? bani(q, t, baza) ?? altNume(q, t, baza) ?? opera(q, t, baza, vechi)
    }

    /// „Ce e mai mare, 3/4 sau 5/7?” → „cu cât?”
    static func diferenta(_ t: String, _ b: String) -> String? {
        guard Calcul.gaseste(#"^(?:si |dar )?(?:cu cat|care (?:e|este) diferenta|ce diferenta (?:e|este)(?: intre ele)?)(?: (?:e|este) mai (?:mare|mic))?$"#, t) != nil, let g = Calcul.gaseste(#"(?i)\bmai (?:mare|mic)a?\b[^\d-]*(-?\d+(?:[.,/]\d+)?) (?:sau|ori|decat|ca|si) (-?\d+(?:[.,/]\d+)?)\W*$"#, b) else { return nil }
        func v(_ s: String) -> Double { let p = s.replacingOccurrences(of: ",", with: ".").split(separator: "/").compactMap { Double($0) }; return p.count == 2 ? p[0] / p[1] : p.first ?? 0 }
        return v(g[1]) >= v(g[2]) ? "\(g[1]) - \(g[2])" : "\(g[2]) - \(g[1])"
    }

    /// „dar f(−1)?”, „și derivata în 2?”, „dar integrala de la 0 la 2?”: aceeași funcție.
    static func functie(_ t: String, _ b: String) -> String? {
        let LEG = #"^(?:si |dar |iar |atunci )?(?:cat (?:e|este) |care (?:e|este) )?"#
        guard let e = Calcul.gaseste(#"(?i)(?:\bf ?\(x\) ?= ?|\b(?:derivata|primitiva|integrala|graficul)[^=]*?\b(?:lui|functiei|din) (?:f ?\(x\) ?= ?)?)((?:[-+*/^().,\dx√²³⁴⁵ ·]|sin|cos|tg|ln|log|e\^)+?)(?=$|\. |, | (?:in|cand|pentru|de la)\b|\. ?[A-Z])"#, b)?[1].trimmingCharacters(in: CharacterSet(charactersIn: " .,")), e.contains("x") else { return nil }
        var x: String?
        if let g = Calcul.gaseste(LEG + #"f ?\( ?(-?\d+(?:[.,]\d+)?) ?\)$"#, t) { x = "f(x)=\(e). Cât e f(\(g[1]))?" }
        else if let g = Calcul.gaseste(LEG + #"(?:derivata|f'|panta)(?: lui f| ei)? (?:in |pentru )(?:punctul )?(?:x ?= ?)?(-?\d+(?:[.,]\d+)?)$"#, t) { x = "derivata lui \(e) în x = \(g[1])" }
        else if b.contains("derivata"), let g = Calcul.gaseste(LEG + #"(?:in|pentru) (?:punctul )?(?:x ?= ?)?(-?\d+(?:[.,]\d+)?)$"#, t) { x = "derivata lui \(e) în x = \(g[1])" }
        else if Calcul.gaseste(LEG + #"derivata(?: lui f| ei|a)?$"#, t) != nil { x = "derivata lui \(e)" }
        else if Calcul.gaseste(LEG + #"(?:primitiva|integrala)(?: lui f| ei)?$"#, t) != nil { x = "primitiva lui \(e)" }
        else if let g = Calcul.gaseste(LEG + #"integrala (?:lui f |ei )?(?:de la|intre) (\S+) (?:la|si) (\S+)$"#, t) { x = "integrala de la \(g[1]) la \(g[2]) din \(e)" }
        return x.flatMap { calc($0) == nil ? nil : $0 }
    }

    /// „dar cu −7x în loc de −5x și +12?”
    static func coeficient(_ q: String, _ baza: String) -> String? {
        let n = q.replacingOccurrences(of: "−", with: "-"); var b = baza.replacingOccurrences(of: "−", with: "-")
        // „dacă în loc de 12 pun 10?”: același lucru, spus invers
        if let h = Calcul.gaseste(#"(?i)(?:în|in) loc(?:ul)? de ([^ ?]+),? (?:pun |punem |am |ar fi |era |este |e |scriu |avem )?([-+−]? ?[\d.,]*[a-z²³^\d]*)\W*$"#, q), !h[2].isEmpty { return coeficient(h[2] + " în loc de " + h[1], baza) }
        guard let g = Calcul.gaseste(#"(?i)\b(?:cu |pun |punem )?([-+]? ?[\d.,]*[a-z²³^\d]*|\S+) (?:în|in) loc(?:ul)? de ([^ ?]+)(?:,? (?:și|si) (?:cu )?([-+] ?\d+(?:[.,]\d+)?))?\W*$"#, n), !g[1].isEmpty else { return nil }
        let nou = g[1].replacingOccurrences(of: " ", with: ""), vechi = g[2], semn = "-+".contains(vechi.first!)
        guard let r = b.range(of: "(?<![\\w.,])" + (semn ? "\\\(vechi.first!) ?" : "") + NSRegularExpression.escapedPattern(for: semn ? String(vechi.dropFirst()) : vechi) + "(?![\\w.,]*\\w)", options: .regularExpression) ?? (vechi.contains(where: \.isLetter) && semn ? b.range(of: vechi) : nil) else { return nil }
        b.replaceSubrange(r, with: semn && !"-+".contains(nou.first!) ? "+" + nou : nou)
        if !g[3].isEmpty, let z = b.range(of: #"[-+] ?\d+(?:[.,]\d+)?(?= ?=)"#, options: .regularExpression) { b.replaceSubrange(z, with: g[3].replacingOccurrences(of: " ", with: "")) }
        return calc(b) != nil && b != baza ? b : nil
    }

    /// „cât e x·y?” după un sistem rezolvat; „și radicalul rezultatului?”
    static func valori(_ t: String, _ baza: String) -> String? {
        if Calcul.gaseste(#"^(?:si |dar |acum )?(?:cat (?:e|este) )?radical(?:ul)? (?:din )?(?:el|asta|rezultat(?:ul|ului)?)$"#, t) != nil, let r = calc(baza), let v = primul(r) { return "√(\(v))" }
        guard let g = Calcul.gaseste(#"^(?:si |dar |iar )?(?:cat (?:e|este|face|fac) )?([-+*/^().,\dxyz· ]*[xyz][-+*/^().,\dxyz· ]*)$"#, t), g[1].contains(where: { "+-*/^·".contains($0) }), let r = calc(baza) else { return nil }
        var e = g[1]; for m in Probleme.toateGrupurile(#"\b([xyz]) = ([-−]?\d+(?:,\d+)?(?:/\d+)?)(?=,|$|;)"#, r.rezultat) { e = e.replacingOccurrences(of: m[1], with: "(" + m[2].replacingOccurrences(of: "−", with: "-") + ")") }
        e = e.replacingOccurrences(of: ")(", with: ")*("); guard !e.contains(where: \.isLetter) else { return nil }
        return calc(e) == nil ? nil : e
    }

    /// Un lanț de schimbări ale aceleiași sume: „și dacă apoi se ieftinește cu 25%?”, „dar dacă mai cheltui 40 de lei?”, „cât mai am?”
    static func bani(_ q: String, _ t: String, _ baza: String) -> String? {
        guard let r = calc(baza), r.rezultat.range(of: #"^\d[\d\x{202F}]*(?:,\d+)? (?:lei|€|\$)(?: cu TVA)?$"#, options: .regularExpression) != nil, let v = primul(r) else { return nil }
        let u = r.rezultat.contains("€") ? "euro" : r.rezultat.contains("$") ? "dolari" : "lei"
        if Calcul.gaseste(#"^(?:si |deci |iar )?cat(?:i bani|i lei)? (?:mai (?:am|raman|ramane|platesc)|(?:imi |i )?(?:mai )?(?:ramane|raman|a ramas)|am acum|costa acum|costa)$"#, t) != nil { return baza }
        guard t.range(of: #"\b(?:cat|cati|ce|care|cine)\b"#, options: .regularExpression) == nil || t.hasSuffix("cat costa") || t.hasSuffix("cat e") else { return nil }
        if let g = Calcul.gaseste(#"\b(?:apoi|dupa (?:aceea|asta)|pe urma|iar|din nou|inca o data)\b.*?\b(ieftin|scump|scad|scade|reduc|cresc|creste|major)\w*\b[^\d]*(\#(Probleme.N)) ?(?:%|la suta)"#, t) { let x = "\(v) \(u) se \(["scump", "cresc", "creste", "major"].contains(g[1]) ? "scumpește" : "ieftinește") cu \(g[2])%. Cât costă?"; if calc(x) != nil { return x } }
        // „apoi se scumpește cu 20 de lei”
        if let g = Calcul.gaseste(#"\b(ieftin|scump|scad|reduc|cresc|creste|major)\w*\b[^\d]*(\#(Probleme.N)) ?(?:de )?(?:lei|euro|dolari)\b"#, t) { let x = "\(v) \(u) \(["scump", "cresc", "creste", "major"].contains(g[1]) ? "+" : "-") \(g[2]) \(u)"; return calc(x) != nil ? x : nil }
        if let g = Calcul.gaseste(#"\bmai (cheltui\w*|pierd|dau|platesc|donez|primesc|castig|pun|adaug) (?:inca )?(\#(Probleme.N)) ?(?:de )?(?:lei|euro|dolari)?$"#, t), !baza.contains("+ ") { return "\(v) \(u) \(["primesc", "castig", "pun", "adaug"].contains(g[1]) ? "+" : "-") \(g[2]) \(u)" }
        return nil
    }

    /// „Câți locuitori are Franța?” → „dar Germania?”: aceeași întrebare despre alt nume.
    static func altNume(_ q: String, _ t: String, _ baza: String) -> String? {
        guard let g = Calcul.gaseste(#"^\W*(?:[Dd]ar|[ȘșSs]i|[Ii]ar)\s+(?:(?:în|in|a|al|la|pentru|din) )?(\p{Lu}[\p{L}-]+(?: (?:de |lui |al |cel |din )?\p{Lu}[\p{L}-]+){0,3})\W*$"#, q), Cautare.termenDefinit(baza) == nil, Atribut.potrivit(baza) == nil || Text.faraDiacritice(baza).lowercased().range(of: #"^(?:cat|cati|cate|cand|unde|ce) "#, options: .regularExpression) != nil else { return nil }
        let nume = Probleme.toateGrupurile(#"(?<=[\s„"])\p{Lu}[\p{L}-]+(?: (?:de |lui |al |cel |din )?\p{Lu}[\p{L}-]+)*"#, baza).map { $0[0] }
        guard nume.count == 1, nume[0] != g[1], let r = baza.range(of: nume[0], options: .backwards) else { return nil }
        return baza.replacingCharacters(in: r, with: g[1])
    }

    /// Opera despre care se vorbește: „Cine a scris Baltagul?” → „cine e personajul principal?”, „de ce pleacă la drum?”
    static func opera(_ q: String, _ t: String, _ baza: String, _ vechi: [String]) -> String? {
        let c = Text.cuvinte(q); guard c.count <= 8, Text.numeProprii("x " + q.prefix(1).lowercased() + q.dropFirst()).isEmpty else { return nil }
        let SCRIS = #"(?i)^\W*(?:cine (?:a|e|este) (?:scris|compus|autorul|autoarea)|despre ce (?:e|este) (?:vorba )?(?:în|in)?|rezumat(?:ul)?(?: la| pentru)?) (?:(?:romanul|nuvela|poezia|piesa|basmul|balada|cartea|poemul|volumul|opera|operei|romanului) )?[„"«]?(\p{Lu}[^?.!”"»]*)"#
        guard let o = Calcul.gaseste(#"\bdin „([^”]+)”"#, baza)?[1] ?? Calcul.gaseste(SCRIS, baza)?[1].trimmingCharacters(in: .whitespaces) else { return nil }
        if t.range(of: #"^(?:si |dar )?despre ce (?:e|este)(?: vorba)?$"#, options: .regularExpression) != nil { return "Despre ce este „\(o)”?" }
        let r = c.map(Text.radacina), curat = q.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")).replacingOccurrences(of: #"(?i)^(?:dar|și|si|iar)\s+"#, with: "", options: .regularExpression)
        if !autori.isDisjoint(with: c) { return nil }
        let desOpera = r.contains { x in ["personaj", "erou", "speci", "tem", "rezumat", "capitol", "actiun", "gen", "publicat", "aparut", "curent", "narator", "titlu", "final", "conflict", "subiect", "incipit"].contains { x.hasPrefix($0) } }
        // o întrebare fără niciun nume, pusă după ce s-a vorbit despre ce e în carte
        let inCarte = baza.contains("din „") && ["de", "cum", "unde", "cand", "ce", "cine", "cu"].contains(c.first ?? "")
        guard desOpera || inCarte else { return nil }
        return curat + " din „\(o)”?"
    }
    /// Cine a făcut opera: ultima întrebare de felul „cine a scris/pictat/compus…”, nu „cine e personajul…”.
    static func intrebareaDespreAutor(_ vechi: [String]) -> String? {
        vechi.last { Text.cuvinte($0).joined(separator: " ").range(of: #"^cine (?:a|e autorul|este autorul) "#, options: .regularExpression) != nil && !Text.cuvinte($0).contains("fost") } ?? vechi.last { Text.cuvinte($0).first == "cine" }
    }
    /// „care e mai mare ca suprafață?” după două locuri întrebate pe rând: se arată amândouă valorile, din texte.
    static func comparatie(_ q: String, _ vechi: [String], in c: Cautare) -> Raspuns? {
        guard let g = Calcul.gaseste(#"^(?:si |dar |iar )?care (?:e|este|dintre ele e|dintre ele este|are) (?:mai )?(?:mare|mic|mica|intins|intinsa|populat|populata|inalt|inalta|lung|lunga)(?: (?:ca|dupa) ([a-z]+))?$"#, Text.cuvinte(q).joined(separator: " ")) else { return nil }
        var nume: [String] = []
        for x in vechi { let n = Calcul.gaseste(#"(?<=\s)(\p{Lu}[\p{L}-]+(?: (?:de |lui |cel )?\p{Lu}[\p{L}-]+)*)\W*$"#, x)?[1]; if let n, !nume.contains(n) { nume.append(n) } }
        guard nume.count >= 2 else { return nil }; let t = Text.cuvinte(q), ce = g[1].isEmpty ? (t.contains { $0.hasPrefix("populat") } ? "populatie" : t.contains { $0.hasPrefix("inalt") } ? "inaltime" : t.contains { $0.hasPrefix("lung") } ? "lungime" : "suprafata") : g[1]
        let l = nume.suffix(2).compactMap { n -> (String, Rezultat, String)? in if case .gasit(let r, let e) = Asamblare.raspunde("Ce \(ce) are \(n)?", in: c) { (n, r, e) } else { nil } }
        guard l.count == 2 else { return .mesaj("Nu am amândouă valorile ca să le compar. Întreabă-mă pe rând, de exemplu „Ce \(ce == "suprafata" ? "suprafață" : ce == "inaltime" ? "înălțime" : ce == "populatie" ? "populație" : ce) are \(nume.last!)?”.", apropiate: []) }
        var r = l[0].1; r.gasite = l.compactMap { $0.1.gasite.first }
        return .gasit(r, extras: l.map(\.2).joined(separator: "\n"))
    }
}
