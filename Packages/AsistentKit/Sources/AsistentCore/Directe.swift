import Foundation

/// Întrebări la care răspunsul e o singură propoziție din text: definiția unui termen sau „cel mai … din lume”.
extension Cautare {
    /// Pentru reglaj: primul pasaj găsit și cuvintele din întrebare pe care nu le conține.
    public func lipsuri(_ q: String) -> (scor: Double, acoperire: Double, tip: String, titlu: String, lipsa: String)? {
        cauta(q).gasite.first.map { g in (g.scor, g.acoperire, g.pasaj.fisa.tip.rawValue, g.pasaj.fisa.titlu, g.lipsa.map { String(format: "%@=%.2f", $0.0, $0.1) }.joined(separator: " ")) }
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
        let w = Text.cuvinte(x).filter { !Text.goale.contains($0) }, rad = w.map(Text.radacina); guard !rad.isEmpty else { return nil }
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
        case .om: return Probleme.toateGrupurile(#"\p{Lu}[\p{Ll}.]{1,}"#, s).contains { !nq.contains(Text.radacina(Text.cuvinte($0[0]).first ?? "")) }
        }
    }
    /// Cea mai bună propoziție dintre pasajele găsite: cât din întrebare spune chiar ea, cu titlul ei, și dacă are felul de răspuns cerut.
    func propozitie(_ q: String, _ r: Rezultat) -> (gasit: Gasit, text: String, acoperire: Double, prima: Double)? {
        let a = Cautare.asteptat(q); guard a != .orice, !r.ponderi.isEmpty else { return nil }
        var bun: (Gasit, String, Double)?, prima = 0.0
        for (k, g) in r.gasite.enumerated() where g.pasaj.fisa.tip != .lege {
            let titlu = Set(Text.cuvinte(g.pasaj.fisa.titlu).map(Text.radacina))
            for s in g.pasaj.nr >= Pachet.nrIntrebari ? [g.pasaj.text] : Text.propozitii(g.pasaj.text) where s.count < 450 {
                let w = Set(Text.cuvinte(s).map(Text.radacina)); guard Cautare.areRaspuns(s, a, q) else { continue }
                var n = 0.0; for p in r.ponderi { n += !p.forme.isDisjoint(with: w) ? p.pondere : !p.forme.isDisjoint(with: titlu) ? 0.9 * p.pondere : 0 }
                if k == 0 { prima = max(prima, n) }
                let v = n - Double(k) * 0.02 - Double(s.count) / 6000; if v > (bun?.2 ?? 0) { bun = (g, s, v) }
            }
        }
        return bun.map { ($0.0, $0.1, $0.2, prima) }
    }

    /// „Care este cel mai adânc lac din lume?”: propoziția trebuie să spună chiar „cel mai adânc lac”, nu doar să vorbească despre lacuri.
    func superlativ(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(q).joined(separator: " ")
        guard let g = Calcul.gaseste(#"\b(?:cel|cea|cei|cele) mai ([a-z]{3,}) ([a-z]{3,})(?: ([a-z]{4,}))??(?: (?:din|de pe|de la|a|al|ale|ai|in)(?: toata| intreaga)? ([a-z ]{3,}?))?(?: (?:este|e|dupa .+))?$"#, t), !t.contains(" dupa ") else { return nil }
        let adj = Set(Text.variante(g[1]) + (Text.sinonime[Text.radacina(g[1])] ?? [])), subst = Text.radacina(g[2]), loc = Text.cuvinte(g[4]).filter { !Text.goale.contains($0) }.map(Text.radacina)
        guard !Text.goale.contains(g[1]), !Text.usoare.contains(g[2]) else { return nil }
        let lume = ["lum", "pamant", "glob", "planet"]
        var bun: (Double, Pasaj, String)?
        for p in pachete {
            let a = "(" + adj.map { "\"\($0)\"" }.joined(separator: " OR ") + ")", l = loc.isEmpty ? "" : " AND (" + (loc.contains(where: lume.contains) ? lume : loc).map { "\"\($0)\"" }.joined(separator: loc.contains(where: lume.contains) ? " OR " : " AND ") + ")"
            var ids: [Int] = []; try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 120", [.text("\(a) AND \"\(subst)\"\(l)")]) { ids.append($0.int(0)); return true }
            for id in ids {
                guard let pas = try? p.pasaj(id), !p.ascunse.contains(pas.fisa.doc), pas.fisa.tip != .lege else { continue }
                let titlu = Text.cuvinte(pas.fisa.titlu.replacingOccurrences(of: #"\(.*\)"#, with: "", options: .regularExpression)).filter { !Text.goale.contains($0) }.map(Text.radacina)
                for s in pas.nr >= Pachet.nrIntrebari ? [pas.text] : Text.propozitii(pas.text) where s.count < 420 {
                    let w = Text.cuvinte(s), r = w.map(Text.radacina)
                    guard let i = w.indices.first(where: { w[$0] == "mai" && $0 > 0 && ["cel", "cea", "cei", "cele", "celui", "celei"].contains(w[$0 - 1]) && $0 + 1 < w.count && adj.contains(r[$0 + 1]) && ($0 < 3 || !["dintre", "al", "a"].contains(w[$0 - 2]) || !["unul", "una", "doilea", "doua", "treilea", "treia", "patrulea", "patra"].contains(w[$0 - 3])) }) else { continue }
                    let langa = r[max(0, i - 4)..<min(r.count, i + 6)]; guard langa.contains(subst) else { continue }
                    let dupa = r[(i + 2)...]
                    if !loc.isEmpty { if loc.contains(where: lume.contains) { guard dupa.prefix(9).contains(where: lume.contains) else { continue } } else { guard loc.allSatisfy({ x in dupa.prefix(10).contains { $0.prefix(5) == x.prefix(5) } }) else { continue } } }
                    if w.contains("unul"), w.contains("dintre") || w.contains("din") { continue }; if w.contains("una"), w.contains("dintre") || w.contains("din") { continue }
                    let inceput = !titlu.isEmpty && r.prefix(8).contains(titlu[0]), n = (inceput ? 1 : 0) + (pas.nr == 0 ? 0.4 : 0) + (pas.fisa.tip == .lectie ? 0.7 : 0) - Double(s.count) / 600 - Double(i) / 60
                    if n > (bun?.0 ?? -1) { bun = (n, pas, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) }
    }
}
