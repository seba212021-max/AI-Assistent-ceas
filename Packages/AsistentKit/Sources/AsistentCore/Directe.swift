import Foundation

/// Întrebări la care răspunsul e o singură propoziție din text: definiția unui termen sau „cel mai … din lume”.
extension Cautare {
    /// Pentru reglaj: primul pasaj găsit și cuvintele din întrebare pe care nu le conține.
    public func lipsuri(_ q: String) -> (scor: Double, acoperire: Double, tip: String, titlu: String, lipsa: String)? {
        let r = cauta(q); if let x = propozitie(q, r) { return (x.acoperire, x.prima, "P", x.gasit.pasaj.fisa.titlu, x.text.prefix(120).replacingOccurrences(of: "\n", with: " ")) }
        return r.gasite.first.map { g in (g.scor, g.acoperire, g.pasaj.fisa.tip.rawValue, g.pasaj.fisa.titlu, g.lipsa.map { String(format: "%@=%.2f", $0.0, $0.1) }.joined(separator: " ")) }
    }
    /// Termenul din „Ce este X?”, „Cine a fost X?”, „X ce e?”, „Nu înțeleg X”.
    static func termenDefinit(_ q: String) -> (termen: String, cine: Bool, materie: String?)? {
        var t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " "), materie: String?
        for r in [#"^(?:pe scurt|si|dar|deci|pai|ok|hei|salut|auzi) "#, #" (?:pe scurt|te rog|simplu|pe intelesul meu|exact|mai exact|de fapt|ca (?:la|pentru) .+|cu un exemplu)$"#] { t = t.replacingOccurrences(of: r, with: "", options: .regularExpression) }
        if let g = Calcul.gaseste(#"^(.+) (?:in|la) ([a-z]+)$"#, t), let m = Dialog.materia(g[2]) { t = g[1]; materie = m }
        let fel = #"(?:o |un |al |ala |aia |aceea |acela |niste |notiunea de |termenul(?: de)? |cuvantul |conceptul de |ceva )?"#
        guard let g = Calcul.gaseste(#"^(?:ca la 5 ani )?(ce|cine)(?: mai)? (?:e|i|este|sunt|era|erau|a fost|au fost|inseamna|semnifica|reprezinta)(?: aia| ala| ce)? \#(fel)(.+)$"#, t)
            ?? Calcul.gaseste(#"^()(?:defineste|definitia(?: lui| pentru| notiunii(?: de)?)?|nu inteleg|explica(?: mi)?|ceva despre|despre|ce stii despre|ce se intelege prin|ce intelegem prin) \#(fel)(.+)$"#, t)
            ?? Calcul.gaseste(#"^()(.+) ce (?:e|este|inseamna|i)(?: asta| aia)?$"#, t) else { return nil }
        let x = g[2]; guard x.split(separator: " ").count <= 6, x.range(of: #"\b(?:care|cand|daca|decat|cat|ce|cel mai|cea mai)\b"#, options: .regularExpression) == nil else { return nil }
        return (x, g[1] == "cine", materie)
    }

    static let copule: Set<String> = ["este", "e", "sunt", "inseamna", "reprezinta", "se numeste", "numeste", "arata", "spune"]
    /// Propoziția începe cu termenul și continuă cu „este”, „înseamnă” sau două puncte. 0 = nu îl definește.
    static func defineste(_ s: String, _ rad: [String]) -> Double {
        let cap = s.prefix(160), fara = cap.replacingOccurrences(of: #"\([^)]*\)"#, with: " ", options: .regularExpression)
        // „Permutare: o ordonare…”
        if let i = fara.firstIndex(where: { $0 == ":" || $0 == "=" }), fara[fara.index(after: i)...].count > 8 {
            let a = Text.cuvinte(String(fara[..<i])).filter { !Text.goale.contains($0) }.map(Text.radacina); if a == rad { return 1 }
        }
        let w = Text.cuvinte(String(fara)); var i = 0, k = 0
        while i < w.count, k < rad.count { let r = Text.radacina(w[i]); if r == rad[k] { k += 1 } else if !(Text.goale.contains(w[i]) && !copule.contains(w[i])) { return 0 }; i += 1 }
        guard k == rad.count, i < w.count else { return 0 }
        if copule.contains(w[i]) { return ["arata", "spune"].contains(w[i]) ? 0.92 : 1 }
        if w[i] == "a", i + 1 < w.count, w[i + 1] == "fost" { return 1 }
        if w[i] == "se", i + 1 < w.count, ["numeste", "defineste"].contains(w[i + 1]) { return 0.95 }
        return 0
    }

    /// Definiția unui termen: întâi din lecții, apoi începutul articolului cu acel nume.
    func definitie(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let (x, cine, materie) = Cautare.termenDefinit(q) else { return nil }
        if let r = definitie(x, cine, materie) { return r }
        // „derivata unei funcții”, „panta unei drepte”: lecția definește „derivata”, fără să mai spună a cui
        guard let g = Calcul.gaseste(#"^([a-z]{4,}(?: [a-z]{4,})?) (?:unei|unui|unor) ([a-z]{4,})(?: [a-z]+)?$"#, x), let r = definitie(g[1], cine, materie), r.gasit.pasaj.fisa.tip == .lectie else { return nil }
        return Set(Text.cuvinte(r.gasit.pasaj.fisa.titlu + " " + r.gasit.pasaj.fisa.capitol + " " + r.gasit.pasaj.text).map(Text.radacina)).contains(Text.radacina(g[2])) ? r : nil
    }
    private func definitie(_ x: String, _ cine: Bool, _ materie: String?) -> (gasit: Gasit, text: String)? {
        var w = Text.cuvinte(x).filter { !Text.goale.contains($0) }
        // „regele Decebal”, „poetul Eminescu”: titlul nu face parte din nume
        if cine, w.count > 1, ["regele", "regina", "imparatul", "poetul", "poeta", "scriitorul", "scriitoarea", "pictorul", "savantul", "presedintele", "generalul", "domnitorul", "domnul", "voievodul", "filosoful", "filozoful", "matematicianul", "fizicianul", "compozitorul", "actorul", "maresalul"].contains(w[0]) { w.removeFirst() }
        let x = w.joined(separator: " "), rad = w.map(Text.radacina); guard !rad.isEmpty else { return nil }
        let m2 = rad.map { "\"\($0)\"" }.joined(separator: " AND ")
        func gata(_ p: Pasaj, _ t: String) -> (gasit: Gasit, text: String) { (Gasit(pasaj: p, scor: 1.2, acoperire: 1), t) }
        func lectie() -> (gasit: Gasit, text: String)? {
            var bun: (Double, Pasaj, String)?
            for p in pachete where !p.enciclopedie {
                var ids: [Int] = []; try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 60", [.text(m2)]) { ids.append($0.int(0)); return true }
                for id in ids {
                    guard let pas = try? p.pasaj(id), !p.ascunse.contains(pas.fisa.doc), pas.fisa.tip != .lege, pas.titlu != "Exemplu rezolvat", pas.titlu != "Greșeli frecvente" else { continue }
                    let titlu = Text.cuvinte(pas.fisa.titlu).filter { !Text.goale.contains($0) }.map(Text.radacina)
                    var plus = titlu == rad ? 0.3 : titlu.first == rad.first ? 0.1 : 0; if let materie { plus += pas.fisa.materie == materie ? 0.5 : -0.5 }
                    if ["V", "VI", "VII", "VIII"].contains(pas.fisa.clasa) { plus -= 0.05 }; if pas.titlu == "Definiții" { plus += 0.08 }
                    if pas.nr >= Pachet.nrIntrebari {   // „Ce este X?” dintr-un quiz are deja răspunsul alături
                        let l = pas.text.split(separator: "\n", maxSplits: 1).map(String.init)
                        if l.count == 2, let d = Cautare.termenDefinit(l[0]), Text.cuvinte(d.termen).filter({ !Text.goale.contains($0) }).map(Text.radacina) == rad, l[1].count > 25, 0.85 + plus > (bun?.0 ?? 0) { bun = (0.85 + plus, pas, l[1]) }
                        continue
                    }
                    for rand in pas.text.split(separator: "\n") {
                        let prop = Text.propozitii(String(rand))
                        for (i, s) in prop.enumerated() where s.count > 20 {
                            let n = Cautare.defineste(s, rad); guard n > 0, n + plus - Double(i) * 0.01 > (bun?.0 ?? 0) else { continue }
                            // propoziția următoare continuă explicația, dacă nu definește altceva
                            var t = s; if i + 1 < prop.count, t.count + prop[i + 1].count < 300, !prop[i + 1].hasPrefix("De exemplu") || t.count < 160 { t += " " + prop[i + 1] }
                            bun = (n + plus - Double(i) * 0.01, pas, t)
                        }
                    }
                }
            }
            return bun.flatMap { $0.0 >= 0.8 ? gata($0.1, $0.2) : nil }
        }
        func articol() -> (gasit: Gasit, text: String)? {
            for p in pachete where p.enciclopedie {
                for d in p.intocmai(x) + p.intocmai(w.joined(separator: " ")) + p.numit(rad.joined(separator: " ")) where !p.ascunse.contains(d) {
                    guard let pas = (try? p.pasaje(doc: d))?.first(where: { $0.titlu != Atribut.sectiune }) else { continue }
                    let prop = Text.propozitii(pas.text); guard let s = prop.first, s.count > 25, s.range(of: #"se poate referi|poate însemna|pot însemna|poate să însemne|se pot referi|poate desemna|următoarele sensuri|\bse referă la:"#, options: .regularExpression) == nil else { continue }
                    if s.range(of: #"\b(?:este|sunt|e|era|erau|a fost|au fost|reprezintă|înseamnă|constă|desemnează|numește)\b"#, options: .regularExpression) == nil { continue }
                    if let materie, Dialog.materia(Text.cuvinte(pas.fisa.titlu).joined(separator: " ")) != nil, pas.fisa.materie == materie { return gata(pas, s) }
                    var t = s; for u in prop.dropFirst().prefix(2) where t.count + u.count < 380 { t += " " + u }
                    return gata(pas, t)
                }
            }
            return nil
        }
        return cine ? articol() ?? lectie() : lectie() ?? articol()
    }

    /// Ce fel de răspuns cere întrebarea: un om, un an, un număr sau nimic anume.
    enum Asteptat { case om, an, numar, orice }
    static func asteptat(_ q: String) -> Asteptat {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        if t.range(of: #"^(?:de |cu |pe |la )?cine\b(?! (?:e|este|a fost) (?:un|o) )"#, options: .regularExpression) != nil { return .om }
        if t.range(of: #"^(?:in ce an|cand|din ce an|in ce ani|in ce perioada|in ce secol)\b(?! (?:se|folosesc|folosim|este corect|scriu|trebuie|un|o|punem|pun)\b)"#, options: .regularExpression) != nil { return .an }
        if t.range(of: #"^(?:de |la |cu |in |pe )?(?:cat|cati|cate|cata)\b (?!de ce)"#, options: .regularExpression) != nil { return .numar }
        return .orice
    }
    static func areRaspuns(_ s: String, _ a: Asteptat, _ q: String) -> Bool {
        let nq = Set(Text.cuvinte(q).map(Text.radacina))
        switch a {
        case .orice: return true
        case .an: return s.range(of: #"\b\d{3,4}\b|î\.Hr|\bsecol"#, options: .regularExpression) != nil
        case .numar: return Text.cuvinte(s).contains { ($0.contains(where: \.isNumber) || Probleme.numerale[$0] != nil && $0 != "un" && $0 != "o" && $0 != "una") && !nq.contains($0) }
        case .om:   // primul cuvânt al propoziției are literă mare oricum: e nume doar dacă după el vine alt nume
            let nume = Probleme.toateGrupurile(#"(?:^|[\n.?!] ?)\p{Lu}[\p{Ll}.]+(?: (?=\p{Ll})|[,?] )|(\p{Lu}[\p{Ll}.]+)"#, s).map { $0[1] }.filter { !$0.isEmpty }
            return nume.contains { !nq.contains(Text.radacina(Text.cuvinte($0).first ?? "")) && !Text.goale.contains(Text.cuvinte($0).first ?? "") }
        }
    }
    /// Cea mai bună propoziție dintre pasajele găsite: cât din întrebare spune chiar ea, cu titlul ei, și dacă are felul de răspuns cerut.
    func propozitie(_ q: String, _ r: Rezultat) -> (gasit: Gasit, text: String, acoperire: Double, prima: Double)? {
        let a = Cautare.asteptat(q), nr = Cautare.numarat(q); guard a != .orice, !r.ponderi.isEmpty else { return nil }
        var bun: (Gasit, String, Double)?, prima = 0.0
        for (k, g) in (r.larg.isEmpty ? r.gasite : r.larg).enumerated() where g.pasaj.fisa.tip != .lege {
            let titlu = Set(Text.cuvinte(g.pasaj.fisa.titlu).map(Text.radacina))
            for s in g.pasaj.nr >= Pachet.nrIntrebari ? [g.pasaj.text] : Text.propozitii(g.pasaj.text) where s.count < 450 && !s.hasSuffix(":") {
                let l = Text.cuvinte(s).map(Text.radacina); guard Cautare.areRaspuns(s, a, q), nr.map({ Cautare.numara(s, $0) }) ?? true else { continue }
                // într-o enumerare lungă cuvintele se adună fără legătură: contează doar cele aflate aproape unele de altele
                let pas = g.pasaj.fisa.tip == .articol && l.count > 16 ? 16 : l.count
                var n = 0.0
                for i in stride(from: 0, through: max(0, l.count - pas), by: 4) { let w = Set(l[i..<min(l.count, i + pas)])
                    n = max(n, r.ponderi.reduce(0.0) { $0 + (!$1.forme.isDisjoint(with: w) ? $1.pondere : !$1.forme.isDisjoint(with: titlu) ? 0.9 * $1.pondere : 0) }) }
                if k == 0 { prima = max(prima, n) }
                let v = n - Double(k) * 0.02 - Double(s.count) / 6000; if v > (bun?.2 ?? 0) { bun = (g, s, v) }
            }
        }
        return bun.map { ($0.0, Cautare.cuTitlu($0.1, $0.0.pasaj), $0.2, prima) }
    }
    /// „Este un lac…” scos din articol nu mai spune despre cine e vorba: i se pune numele articolului în față.
    static func cuTitlu(_ s: String, _ p: Pasaj) -> String {
        guard p.fisa.tip == .articol, p.nr < Pachet.nrIntrebari else { return s }
        // „lac” din „Lacul Baikal” nu spune despre care lac: se cere cuvântul propriu al titlului
        let c = Text.cuvinte(Dialog.titluCurat(p)).filter { !Text.goale.contains($0) }, propriu = c.filter { !Atribut.trecatoare.contains($0) }
        let t = (propriu.isEmpty ? c : propriu).map(Text.radacina), r = Set(Text.cuvinte(s).map(Text.radacina))
        return t.contains(where: r.contains) ? s : Dialog.titluCurat(p) + ": " + s
    }

    /// „regele Elveției”, „formula curajului”: cele două cuvinte trebuie să stea împreună și în text, altfel textul e despre altceva.
    static func perecheLipsa(_ q: String, _ p: Pasaj) -> Bool {
        let w = Text.cuvinte(q), brut = q.split(whereSeparator: { !$0.isLetter && $0 != "-" }).map(String.init); guard w.count == brut.count || true else { return false }
        for i in brut.indices.dropLast() {
            let a = Text.faraDiacritice(brut[i]).lowercased(), b = Text.faraDiacritice(brut[i + 1]).lowercased()
            guard a.count > 3, b.count > 3, a.hasSuffix("ul") || a.hasSuffix("le") || a.hasSuffix("a"), b.hasSuffix("ului") || b.hasSuffix("iei") || b.hasSuffix("ei"), !Text.goale.contains(a), !Text.usoare.contains(a), !Text.goale.contains(b) else { continue }
            guard ["regele", "regina", "presedintele", "imparatul", "imparateasa", "capitala", "autorul", "primarul", "campionul", "ministrul", "inventatorul", "formula", "imnul", "steagul", "moneda", "populatia", "suprafata"].contains(a) else { continue }
            let f = Set(Text.variante(a) + (Text.sinonime[Text.radacina(a)] ?? [])), h = Set(Text.variante(b)), r = Text.cuvinte(p.fisa.titlu + " . " + p.text).map(Text.radacina)
            if !r.indices.contains(where: { h.contains(r[$0]) && r[max(0, $0 - 6)..<min(r.count, $0 + 7)].contains(where: f.contains) }) { return true }
        }
        return false
    }
    /// Un personaj din trecut și un obiect care nu exista: întrebarea pornește de la ceva imposibil.
    static let aparitii: [(cuvant: String, nume: String, an: Int)] = [("telefon", "telefonul", 1876), ("internet", "internetul", 1983), ("televizor|la tv|televiziune", "televizorul", 1926), ("radio", "radioul", 1895), ("avion", "avionul", 1903), ("calculator|laptop", "calculatorul electronic", 1945), ("facebook|instagram|tiktok|whatsapp", "rețelele sociale", 2004), ("tren", "trenul cu aburi", 1804), ("fotograf|selfie", "fotografia", 1826), ("bicicleta", "bicicleta", 1817), ("metrou", "metroul", 1863), ("automobil|masina|taxi", "automobilul", 1886), ("elicopter", "elicopterul", 1907), ("bec", "becul", 1879)]
    static func anacronism(_ q: String, _ p: Pasaj) -> String? {
        let t = Text.faraDiacritice(q).lowercased(), nume = Text.numeProprii(q); guard !nume.isEmpty, Text.pomeneste(nume, p.fisa.titlu) else { return nil }
        guard let x = aparitii.first(where: { t.range(of: "\\b(?:\($0.cuvant))", options: .regularExpression) != nil }) else { return nil }
        let ani = Probleme.toateGrupurile(#"\b(\d{3,4})\b"#, p.text).compactMap { Int($0[1]) }.filter { $0 < 2100 }
        guard let ultim = ani.max(), ultim + 60 < x.an else { return nil }
        return "Întrebarea nu se potrivește: \(x.nume) a apărut abia în jurul anului \(x.an), iar textul despre \(Dialog.titluCurat(p)) se oprește în \(ultim)."
    }

    /// „Care sunt simptomele gripei?”, „cauzele inflației”: secțiunea cu acel nume din articolul sau lecția despre subiect.
    static let sectiuni: [(cere: String, titlu: String)] = [
        ("simptom\\w*|semnele", #"simptom|semne|manifest|tablou clinic"#), ("cauz\\w*|de ce apare", #"cauz|etiolog"#), ("trat\\w*|cum se trateaza", #"tratament|terapi"#),
        ("consecint\\w*|efectel?e?|urmaril?e?", #"consecin|efect|urm[aă]ri"#), ("avantaj\\w*", "avantaj"), ("tipuri\\w*|feluri\\w*", "tipuri|clasific"), ("utiliz\\w*|folosir\\w*", "utiliz|folosi|aplica"), ("prevenir\\w*|cum previn", "preven|profilax")]
    func sectiune(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        for (cere, titlu) in Cautare.sectiuni {
            guard let g = Calcul.gaseste("^(?:(?:care|ce) (?:sunt|e|este|sint|are|au) )?(?:\\(cere)) (?:(?:lui|ale|al|a|la|in|pentru|unei|unui|de) )*([a-z0-9 ]{3,40})$", t) else { continue }
            let x = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }, rad = x.map(Text.radacina); guard !rad.isEmpty else { return nil }
            for p in pachete { for d in p.intocmai(x.joined(separator: " ")) + p.numit(rad.joined(separator: " ")) where !p.ascunse.contains(d) {
                let pas = (try? p.pasaje(doc: d)) ?? []
                if let s = pas.first(where: { $0.titlu.range(of: titlu, options: [.regularExpression, .caseInsensitive]) != nil && $0.text.count > 60 }) { return (Gasit(pasaj: s, scor: 1.2, acoperire: 1), Asamblare.extras(q, s)) }
                // fără secțiune proprie: propoziția care spune „simptomele sunt/includ…”
                for s in pas where s.nr < Pachet.nrIntrebari { for u in Text.propozitii(s.text) where u.count < 420 && u.range(of: "(?i)\\b(?:" + titlu + #")\w*\b.{0,60}\b(?:sunt|includ\w*|cuprind\w*|constau|este|apar|frecvent\w*)\b"#, options: .regularExpression) != nil { return (Gasit(pasaj: s, scor: 1.1, acoperire: 1), Cautare.cuTitlu(u, s)) } }
            } }
        }
        return nil
    }
    /// Ce se cere despre X și ce trebuie să spună propoziția ca să fie un răspuns: „din ce e format X” → „X este un aliaj de…”.
    static let cereri: [(cere: String, spune: String)] = [
        (#"^din ce (?:e|este|sunt|i)(?: mai)? (?:format|formata|formati|formate|alcatuit|alcatuita|alcatuite|compus|compusa|facut|facuta|constituit)\w* (.+)$"#, #"(?:format|alcătui|compus|constitui|făcut)\w*(?: \w+){0,3} (?:din|dintr|de)|aliaj|amestec|conțin(?:e|ând)"#),
        (#"^(?:ce rol (?:are|au)|la ce (?:foloseste|ajuta|e bun|e buna|sunt bune|serveste)|ce functie (?:are|au)|care e(?:ste)? rolul) (.+)$"#, #"\brol|\bajut|regl(?:ea|ăr)|\bscad|\bpermit|\basigur|\bfolos|\bfuncți|responsabil"#),
        (#"^cat (?:a|au) (?:durat|tinut) (.+)$"#, #"a durat|între (?:anii )?\d{3,4}|\d{3,4} ?[-–] ?\d{3,4}|din \d{3,4} (?:și )?până"#),
        (#"^cum se (?:masoara|calculeaza|determina) (.+)$"#, #"măsoar|măsurat|măsurar|indic(?:e|i|ele)\b|unitat\w+ de măsur|se calculea|se determin"#),
        (#"^(?:care|ce) (?:e|este) formula(?: chimica| moleculara)? (?:a |al )?(.+)$"#, #"formul\w+[^.]{0,60}\b[A-Z][A-Za-z0-9₀-₉()]*[0-9₀-₉]|\b(?:[A-Z][a-z]?)+[0-9₀-₉]"#),
        (#"^ce (?:temperatura|masa|varsta|viteza|diametru|raza|greutate) (?:are|au) (.+)$"#, "")]
    func cerere(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        for (cere, spune) in Cautare.cereri {
            guard let g = Calcul.gaseste(cere, t) else { continue }
            var x = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }; guard !x.isEmpty, x.count <= 5 else { return nil }
            var regula = spune
            if regula.isEmpty {   // „ce temperatură are zero absolut în grade Celsius”: cuvântul cerut, un număr și unitatea
                guard let ce = Calcul.gaseste("^ce ([a-z]+)", t)?[1] else { return nil }; let r = String(ce.prefix(5)).replacingOccurrences(of: "greut", with: "greut|cântăr").replacingOccurrences(of: "varst", with: "vârst|vechi")
                regula = "(?:\(r)).*\\d|\\d.*(?:\(r))"
                if let i = x.firstIndex(where: { ["grade", "celsius", "kelvin", "km", "metri", "kg"].contains($0) }) { x = Array(x[..<i]) }; if x.isEmpty { return nil }
                if t.contains("celsius") { regula = #"(?:°|grade|º) ?C"# }
            }
            let rad = x.map(Text.radacina)
            var bun: (Double, Pasaj, String)?
            for p in pachete {
                var pas: [Pasaj] = []
                if p.enciclopedie { for d in (p.intocmai(x.joined(separator: " ")) + p.numit(rad.joined(separator: " "))).prefix(8) where !p.ascunse.contains(d) { pas += ((try? p.pasaje(doc: d)) ?? []).prefix(12) } }
                else { try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 25", [.text(rad.map { "\"\($0)\"" }.joined(separator: " AND "))]) { if let y = try? p.pasaj($0.int(0)) { pas.append(y) }; return true } }
                for (k, y) in pas.enumerated() where y.nr < Pachet.nrIntrebari && y.fisa.tip != .lege && y.titlu != "Greșeli frecvente" && y.titlu != "Exemplu rezolvat" {
                    for u in Text.propozitii(y.text).flatMap({ $0.split(separator: "\n").map(String.init) }) where u.count > 15 && u.count < 420 && !u.hasSuffix(":") {
                        guard u.range(of: regula, options: [.regularExpression]) != nil else { continue }
                        let r = Text.cuvinte(u).map(Text.radacina), are = rad.allSatisfy(r.contains)
                        // în lecții propoziția trebuie să numească subiectul; în articolul despre X, e destul să fie la început
                        guard are || y.fisa.tip == .articol, y.fisa.tip != .lectie || r.prefix(4).contains(rad[0]) else { continue }
                        let n = (are ? 0.5 : 0) + (r.prefix(4).contains(rad[0]) ? 0.5 : 0) + (y.nr == 0 ? 0.3 : 0) - Double(k) * 0.05 - Double(u.count) / 1500
                        if n > (bun?.0 ?? 0.2) { bun = (n, y, u) }
                    }
                }
            }
            return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
        }
        return nil
    }
    /// „Câte zile…”, „câți cromozomi…”: numărul trebuie să stea lângă lucrul numărat.
    static func numarat(_ q: String) -> Set<String>? {
        guard let g = Calcul.gaseste(#"\bcat[ie] (?:de )?([a-z]{3,})\b"#, Text.cuvinte(q).joined(separator: " ")), !Text.goale.contains(g[1]) else { return nil }
        return Set(Text.variante(g[1]) + (Text.sinonime[Text.radacina(g[1])] ?? []))
    }
    static func numara(_ s: String, _ f: Set<String>) -> Bool {
        let w = Text.cuvinte(s), r = w.map(Text.radacina)
        return w.indices.contains { i in (w[i].first?.isNumber ?? false || Probleme.numerale[w[i]] != nil && !["un", "o", "una"].contains(w[i])) && r[min(r.count, i + 1)..<min(r.count, i + 5)].contains(where: f.contains) }
    }

    /// „Cine a fost ultimul rege al României?”: propoziția trebuie să lege „ultimul” chiar de „rege”.
    func intaiul(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(q).joined(separator: " ")
        guard let g = Calcul.gaseste(#"\b(prim|ultim)(?:ul|a) ([a-z]{3,})(?: (?:al|a|ai|ale|din|pe|in|de pe|care a (?:ajuns|pasit|calcat|zburat|fost)(?: pe| in)?) ([a-z ]{3,}))?$"#, t), !Text.goale.contains(g[2]) else { return nil }
        let sf = Set(Text.variante(g[2])), loc = Text.cuvinte(g[3]).filter { !Text.goale.contains($0) }.map(Text.radacina), cine = t.contains("cine ")
        guard !loc.isEmpty else { return nil }
        var bun: (Double, Pasaj, String)?
        for p in pachete {
            let m = (["(" + sf.map { "\"\($0)\"" }.joined(separator: " OR ") + ")", "\"\(Text.radacina(g[1] + "ul"))\""] + loc.map { "\"\($0)\"" }).joined(separator: " AND ")
            var ids: [Int] = []; try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 100", [.text(m)]) { ids.append($0.int(0)); return true }
            for id in ids {
                guard let pas = try? p.pasaj(id), !p.ascunse.contains(pas.fisa.doc), pas.fisa.tip != .lege else { continue }
                let titlu = Text.cuvinte(Dialog.titluCurat(pas)).filter { !Text.goale.contains($0) }.map(Text.radacina)
                for s in pas.nr >= Pachet.nrIntrebari ? [pas.text] : Text.propozitii(pas.text) where s.count < 420 && !s.hasSuffix(":") {
                    let w = Text.cuvinte(s), r = w.map(Text.radacina)
                    guard let i = w.indices.first(where: { w[$0].hasPrefix(g[1]) && w[$0].count <= g[1].count + 4 && $0 + 1 < w.count && (sf.contains(r[$0 + 1]) || $0 + 2 < w.count && sf.contains(r[$0 + 2])) }) else { continue }
                    guard loc.allSatisfy({ x in r[(i + 1)...].prefix(9).contains { $0.prefix(5) == x.prefix(5) } }) else { continue }
                    let incepe = !titlu.isEmpty && r.prefix(10).contains(titlu[0]); if cine, !incepe, !Cautare.areRaspuns(s, .om, q) { continue }
                    let n = (incepe ? 1 : 0) + (pas.nr == 0 ? 0.5 : 0) + (pas.fisa.tip == .lectie ? 0.7 : 0) - Double(s.count) / 600 - Double(i) / 50
                    if n > (bun?.0 ?? -1) { bun = (n, pas, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
    }

    /// „Care este cel mai adânc lac din lume?”: propoziția trebuie să spună chiar „cel mai adânc lac”, nu doar să vorbească despre lacuri.
    func superlativ(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(q).joined(separator: " ")
        guard let g = Calcul.gaseste(#"\b(?:cel|cea|cei|cele) mai ([a-z]{3,}) ([a-z]{3,})(?: ([a-z]{4,}))??(?: (?:din|de pe|de la|a|al|ale|ai|in)(?: toata| intreaga)? ([a-z ]{3,}?))?(?: (?:este|e|dupa .+))?$"#, t), !t.contains(" dupa ") else { return nil }
        let adj = Set(Text.variante(g[1]) + (Text.sinonime[Text.radacina(g[1])] ?? [])), subst = Text.radacina(g[2]), loc = Text.cuvinte(g[4]).filter { !Text.goale.contains($0) }.map(Text.radacina)
        guard !Text.goale.contains(g[1]), !Text.usoare.contains(g[2]) else { return nil }
        // „cel mai mare număr prim”: și „prim” trebuie să fie acolo; „cele mai mari insule” nu răspunde la „cea mai mare insulă”
        let felul = g[3].isEmpty || Text.goale.contains(g[3]) ? nil : Text.radacina(g[3]), singular = t.range(of: #"\b(?:cel|cea) mai \#(g[1])\b"#, options: .regularExpression) != nil
        let lume = ["lum", "pamant", "glob", "planet"]
        var bun: (Double, Pasaj, String)?
        for p in pachete {
            let a = "(" + adj.map { "\"\($0)\"" }.joined(separator: " OR ") + ")", l = loc.isEmpty ? "" : " AND (" + (loc.contains(where: lume.contains) ? lume : loc).map { "\"\($0)\"" }.joined(separator: loc.contains(where: lume.contains) ? " OR " : " AND ") + ")"
            var ids: [Int] = []; try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 120", [.text("\(a) AND \"\(subst)\"\(l)")]) { ids.append($0.int(0)); return true }
            for id in ids {
                guard let pas = try? p.pasaj(id), !p.ascunse.contains(pas.fisa.doc), pas.fisa.tip != .lege else { continue }
                let titlu = Text.cuvinte(pas.fisa.titlu.replacingOccurrences(of: #"\(.*\)"#, with: "", options: .regularExpression)).filter { !Text.goale.contains($0) }.map(Text.radacina)
                for s in pas.nr >= Pachet.nrIntrebari ? [pas.text] : Text.propozitii(pas.text) where s.count < 420 && !s.hasSuffix(":") {
                    let w = Text.cuvinte(s), r = w.map(Text.radacina)
                    guard let i = w.indices.first(where: { w[$0] == "mai" && $0 > 0 && ["cel", "cea", "cei", "cele", "celui", "celei"].contains(w[$0 - 1]) && $0 + 1 < w.count && adj.contains(r[$0 + 1]) && ($0 < 2 || w[$0 - 2] != "a" && w[$0 - 2].first?.isNumber != true) && ($0 < 3 || !["dintre", "al", "a"].contains(w[$0 - 2]) || !["unul", "una", "doilea", "doua", "treilea", "treia", "patrulea", "patra"].contains(w[$0 - 3])) }) else { continue }
                    let langa = r[max(0, i - 4)..<min(r.count, i + 6)]; guard langa.contains(subst), felul.map(langa.contains) ?? true, singular == ["cel", "cea", "celui", "celei"].contains(w[i - 1]) else { continue }
                    let dupa = r[(i + 2)...]
                    if !loc.isEmpty { if loc.contains(where: lume.contains) { guard dupa.prefix(9).contains(where: lume.contains) else { continue } } else { guard loc.allSatisfy({ x in dupa.prefix(10).contains { $0.prefix(5) == x.prefix(5) } }) else { continue } } }
                    if w.contains("unul"), w.contains("dintre") || w.contains("din") { continue }; if w.contains("una"), w.contains("dintre") || w.contains("din") { continue }
                    let inceput = !titlu.isEmpty && r.prefix(8).contains(titlu[0]), n = (inceput ? 1 : 0) + (pas.nr == 0 ? 0.4 : 0) + (pas.fisa.tip == .lectie ? 0.7 : 0) - Double(s.count) / 600 - Double(i) / 60
                    if n > (bun?.0 ?? -1) { bun = (n, pas, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
    }
}
