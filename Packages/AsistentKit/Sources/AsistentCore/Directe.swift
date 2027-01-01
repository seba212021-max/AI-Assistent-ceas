import Foundation

/// Întrebări la care răspunsul e o singură propoziție din text: definiția unui termen sau „cel mai … din lume”.
extension Cautare {
    /// Pentru reglaj: primul pasaj găsit și cuvintele din întrebare pe care nu le conține.
    public func lipsuri(_ q: String) -> (scor: Double, acoperire: Double, tip: String, titlu: String, lipsa: String)? {
        let r = cauta(q); if let x = propozitie(q, r) { return (x.acoperire, x.prima, "P", x.gasit.pasaj.fisa.titlu, x.text.prefix(120).replacingOccurrences(of: "\n", with: " ")) }
        return r.gasite.first { Cautare.quizPotrivit(q, $0.pasaj, r.ponderi) }.map { g in (g.scor, Cautare.strans(g.pasaj, r.ponderi), g.pasaj.fisa.tip.rawValue + " " + g.pasaj.titlu.prefix(8), g.pasaj.fisa.titlu, g.lipsa.map { String(format: "%@=%.2f", $0.0, $0.1) }.joined(separator: " ")) }
    }
    /// Termenul din „Ce este X?”, „Cine a fost X?”, „X ce e?”, „Nu înțeleg X”.
    static func termenDefinit(_ q: String) -> (termen: String, cine: Bool, materie: String?)? {
        var t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " "), materie: String?
        for r in [#"^(?:pe scurt|si|dar|deci|pai|ok|hei|salut|auzi|(?:explica|spune|zi)(?: mi)?(?: te rog)?(?: ca (?:la|pentru) (?:\d+ ani|un copil|copii|prosti))?(?= (?:ce|cine) )) "#, #" (?:pe scurt|te rog|simplu|pe intelesul meu|exact|mai exact|de fapt|ca (?:la|pentru) .+|cu un exemplu)$"#] { t = t.replacingOccurrences(of: r, with: "", options: .regularExpression) }
        if let g = Calcul.gaseste(#"^(.+) (?:in|la) ([a-z]+)$"#, t), let m = Dialog.materia(g[2]) { t = g[1]; materie = m }
        let fel = #"(?:o |un |al |ala |aia |aceea |acela |niste |notiunea de |termenul(?: de)? |cuvantul |conceptul de |ceva )?"#
        guard let g = Calcul.gaseste(#"^(?:ca la 5 ani )?(ce|cine)(?: mai)? (?:e|i|este|sunt|era|erau|a fost|au fost|inseamna|semnifica|reprezinta)(?: aia| ala| ce)? \#(fel)(.+)$"#, t)
            ?? Calcul.gaseste(#"^()(?:defineste|definitia(?: lui| pentru| notiunii(?: de)?)?|nu inteleg|explica(?: mi)?|ceva despre|despre|ce stii despre|ce se intelege prin|ce intelegem prin) \#(fel)(.+)$"#, t)
            ?? Calcul.gaseste(#"^()(.+) ce (?:e|este|inseamna|i)(?: asta| aia)?$"#, t) else { return nil }
        let x = g[2]; guard x.split(separator: " ").count <= 6, x.range(of: #"\b(?:care|cand|daca|decat|cat|ce|cel mai|cea mai)\b"#, options: .regularExpression) == nil else { return nil }
        return (x, g[1] == "cine", materie)
    }

    /// „F_f = μ · N” nu spune ce este forța de frecare.
    /// „Acizi: HCl, H2SO4, HNO3”: exemple, nu o definiție.
    static func insirare(_ s: String) -> Bool { s.range(of: #"\b(?:[A-Z][a-z]?\d*){2,}\b[^,]*,[^,]*\b(?:[A-Z][a-z]?\d*){2,}\b"#, options: .regularExpression) != nil }
    static func formulaGoala(_ s: String) -> Bool { s.contains("=") && s.split(whereSeparator: { !$0.isLetter }).filter { $0.count > 3 }.count < 3 }
    static let copule: Set<String> = ["este", "e", "sunt", "inseamna", "reprezinta", "se numeste", "numeste", "arata", "spune"]
    /// Propoziția începe cu termenul și continuă cu „este”, „înseamnă” sau două puncte. 0 = nu îl definește.
    static func defineste(_ s: String, _ rad: [String]) -> Double {
        let cap = s.prefix(160), fara = cap.replacingOccurrences(of: #"\([^)]*\)"#, with: " ", options: .regularExpression)
        // „Permutare: o ordonare…”
        if let i = fara.firstIndex(where: { $0 == ":" || $0 == "=" }), fara[fara.index(after: i)...].count > 8, fara[fara.index(after: i)...].range(of: #"^\s*(?:\p{L}*\d|\p{Lu}\p{Ll}?\p{Lu}\p{Ll}? ?\()"#, options: .regularExpression) == nil {
            let a = Text.cuvinte(String(fara[..<i])).filter { !Text.goale.contains($0) }.map(Text.radacina); if a == rad { let u = String(fara[fara.index(after: i)...]); return Self.formulaGoala(u) || Self.insirare(u) ? 0.7 : 0.97 }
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
        if let r = definitie(x, cine, materie, q) { return r }
        // „derivata unei funcții”, „panta unei drepte”: lecția definește „derivata”, fără să mai spună a cui
        guard let g = Calcul.gaseste(#"^([a-z]{4,}(?: [a-z]{4,})?) (?:unei|unui|unor|intr o|intr un|in|din|la) ([a-z]{4,})(?: [a-z]+)?$"#, x), let r = definitie(g[1], cine, materie, q, context: Text.radacina(g[2])), r.gasit.pasaj.fisa.tip == .lectie else { return nil }
        return Set(Text.cuvinte(r.gasit.pasaj.fisa.titlu + " " + r.gasit.pasaj.fisa.capitol + " " + r.gasit.pasaj.text).map(Text.radacina)).contains(Text.radacina(g[2])) ? r : nil
    }
    private func definitie(_ x: String, _ cine: Bool, _ materie: String?, _ q: String, context: String? = nil) -> (gasit: Gasit, text: String)? {
        let q0 = String(Text.faraRugaminte(q).trimmingCharacters(in: .whitespaces).dropFirst()), original = Calcul.gaseste(#"(\p{L}[\p{L} -]*?)\W*$"#, q0)?[1].split(separator: " ").suffix(x.split(separator: " ").count).joined(separator: " ") ?? x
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
                    if let context, !Text.cuvinte(pas.fisa.titlu + " " + pas.fisa.capitol + " " + pas.fisa.cuvinte + " " + pas.text).map(Text.radacina).contains(context) { continue }
                    let titlu = Text.cuvinte(pas.fisa.titlu).filter { !Text.goale.contains($0) }.map(Text.radacina)
                    var plus = titlu == rad ? 0.3 : titlu.first == rad.first ? 0.1 : 0; if let materie { plus += pas.fisa.materie == materie ? 0.5 : -0.5 }
                    if ["V", "VI", "VII", "VIII"].contains(pas.fisa.clasa) { plus -= 0.05 }; if pas.titlu == "Definiții" { plus += 0.08 }
                    if pas.nr >= Pachet.nrIntrebari {   // „Ce este X?” dintr-un quiz are deja răspunsul alături
                        let l = pas.text.split(separator: "\n", maxSplits: 1).map(String.init)
                        if l.count == 2, let d = Cautare.termenDefinit(l[0]), Text.cuvinte(d.termen).filter({ !Text.goale.contains($0) }).map(Text.radacina) == rad, l[1].count > 25, 0.85 + plus > (bun?.0 ?? 0) { bun = (0.85 + plus, pas, l[1]) }
                        continue
                    }
                    // „inimă = heart” e o traducere, nu o definiție
                    for rand in pas.text.split(separator: "\n") where !(rand.contains(" = ") && pas.fisa.materie.hasPrefix("Limba ") && !pas.fisa.materie.contains("română")) {
                        let prop = Text.propozitii(String(rand))
                        for (i, s) in prop.enumerated() where s.count > 20 || pas.titlu == "Definiții" && s.count > 8 && s.contains(": ") {
                            // „Although: deși.”: un singur cuvânt de legătură e tot o definiție
                            let scurta = s.count <= 40 && pas.titlu == "Definiții" && s.components(separatedBy: ": ").first.map { Text.cuvinte($0).map(Text.radacina) == rad } == true
                            // „Un graf este bipartit exact când…” definește „bipartit”, nu graful
                            let alta = s.range(of: #"(?i)^(?:un |o )?\p{L}+ (?:este|e) \p{L}+,? (?:exact |numai |doar )?(?:când|dacă)\b"#, options: .regularExpression) != nil
                            let n = max(Cautare.defineste(s, rad) - (alta ? 0.3 : 0), scurta ? 0.85 : 0); guard n > 0, n + plus - Double(i) * 0.01 > (bun?.0 ?? 0) else { continue }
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
            // „un vulcan” e un lucru, nu omul cu acest nume; articolul cu titlul întocmai trece înaintea celor care doar se numesc la fel
            let comun = !cine && q0.range(of: "(?:^|\\P{L})" + NSRegularExpression.escapedPattern(for: x.prefix(1).uppercased()), options: .regularExpression) == nil && !q0.contains(where: \.isUppercase)
            for p in pachete where p.enciclopedie {
                let exact = comun ? ((try? p.sql.toate("SELECT id FROM document WHERE titlu IN (?,?)", [.text(x.prefix(1).uppercased() + x.dropFirst()), .text(original.prefix(1).uppercased() + original.dropFirst())]) { $0.int(0) }) ?? []) : []
                // „Alexandru cel Bun” are articolul lui: nu se trece la orice alt Alexandru
                let intreg = p.intocmai(x), scurtat = !intreg.isEmpty && w.count < x.split(separator: " ").count
                for d in exact + intreg + (scurtat ? [] : p.intocmai(w.joined(separator: " ")) + p.numit(rad.joined(separator: " "))) where !p.ascunse.contains(d) {
                    let toate = (try? p.pasaje(doc: d)) ?? []
                    // prima secțiune poate fi doar un rând cu anii; atunci vorbește următoarea
                    guard let pas = toate.first(where: { $0.titlu != Atribut.sectiune && (!intreg.contains(d) || $0.text.range(of: #"\b(?:este|sunt|era|erau|a fost|au fost)\b"#, options: .regularExpression) != nil) }) else { continue }
                    // „volumul” nu e rezervația Võlumäe: un nume comun se potrivește doar cu terminațiile românești
                    if comun, !exact.contains(d), w.count == 1, let r = rad.first, let tt = Text.cuvinte(pas.fisa.titlu).first, tt.hasPrefix(r), tt.dropFirst(r.count).range(of: #"^(?:u|ul|ului|a|e|i|ii|ie|ia|iei|le|lor|uri|urile|ea|ele|lui|re|ri|ul ui|at|ata|ari|are)?$"#, options: .regularExpression) == nil, !w[0].hasPrefix(tt), !tt.hasPrefix(w[0]) { continue }
                    let prop = Text.propozitii(pas.text); guard let s = prop.first, s.count > 25, s.range(of: #"se poate referi|poate însemna|pot însemna|poate să însemne|se pot referi|poate desemna|următoarele sensuri|\bse referă la:"#, options: .regularExpression) == nil else { continue }
                    if s.range(of: #"\b(?:este|sunt|e|era|erau|a fost|au fost|reprezintă|înseamnă|constă|desemnează|numește)\b"#, options: .regularExpression) == nil { continue }
                    if let materie, Dialog.materia(Text.cuvinte(pas.fisa.titlu).joined(separator: " ")) != nil, pas.fisa.materie == materie { return gata(pas, s) }
                    // „RAM” scris cu majuscule e o prescurtare: textul trebuie să o scrie la fel
                    if (2...6).contains(x.count), q.contains(x.uppercased()), !(pas.fisa.titlu + " " + s).contains(x.uppercased()) { continue }
                    if comun, s.prefix(160).range(of: #"\((?:[^()]*\b)?n\. |\bnăscut"#, options: .regularExpression) != nil { continue }
                    if cine, Self.eOpera(s) { continue }   // „cine e primul om pe Lună” nu cere romanul cu titlul ăsta
                    var t = s; for u in prop.dropFirst().prefix(2) where t.count + u.count < 380 { t += " " + u }
                    return gata(pas, t)
                }
            }
            return nil
        }
        return cine ? articol() ?? lectie() : lectie() ?? articol()
    }

    /// Propoziția spune că subiectul ei este o carte, un film, un cântec.
    static func eOpera(_ s: String) -> Bool { s.range(of: #"\b(?:este|e|a fost|sunt) (?:un|o|al \w+|a \w+|titlul)\b[^.]{0,30}\b(?:roman|romanul|film|filmul|album|albumul|cântec|cântecul|serial|serialul|joc video|carte|nuvelă|single|poezie|melodie|documentar)\b"#, options: .regularExpression) != nil }

    /// Ce fel de răspuns cere întrebarea: un om, un an, un număr sau nimic anume.
    enum Asteptat { case om, an, numar, cauza, orice }
    static func asteptat(_ q: String) -> Asteptat {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        if t.range(of: #"^(?:de |cu |pe |la )?cine\b(?! (?:e|este|a fost) (?:un|o) )"#, options: .regularExpression) != nil { return .om }
        if t.range(of: #"^(?:in ce an|cand|din ce an|in ce ani|in ce perioada|in ce secol)\b(?! (?:se|folosesc|folosim|este corect|scriu|trebuie|un|o|punem|pun|ajunge|apare|apar|scade|creste|merge|poate|pot|este|sunt|e|are|au|avem|dau|da|cere|cer|spui|spunem|schimba|devine|iau|ia)\b)"#, options: .regularExpression) != nil { return .an }
        if t.range(of: #"^(?:de |la |cu |in |pe )?(?:cat|cati|cate|cata)\b (?!de ce)"#, options: .regularExpression) != nil { return .numar }
        if t.range(of: #"^(?:de ce(?! (?:are|au|am|ai|avem|aveti) nevoie| depinde| tine| se ocupa| e vorba| sufera| animal| culoare)|din ce cauza|din ce motiv|cum (?:de|se face ca))\b"#, options: .regularExpression) != nil { return .cauza }
        return .orice
    }
    static func areRaspuns(_ s: String, _ a: Asteptat, _ q: String) -> Bool {
        let nq = Set(Text.cuvinte(q).map(Text.radacina))
        switch a {
        case .orice: return true
        case .cauza: return s.range(of: #"(?i)\b(?:pentru că|fiindcă|deoarece|căci|întrucât|din cauz|datorit|caus|cauz|de aceea|de asta|ca să|astfel încât|ceea ce face|provoac|împiedic|așa că|deci)|^De ce\b"#, options: .regularExpression) != nil
        case .an: return s.range(of: #"\b\d{3,4}\b|î\.Hr|\bsecol"#, options: .regularExpression) != nil
        case .numar: return Text.cuvinte(s).contains { ($0.contains(where: \.isNumber) || Probleme.numerale[$0] != nil && $0 != "un" && $0 != "o" && $0 != "una") && !nq.contains($0) }
        case .om:   // primul cuvânt al propoziției are literă mare oricum: e nume doar dacă după el vine alt nume
            let nume = Probleme.toateGrupurile(#"(?:^|[\n.?!] ?)\p{Lu}[\p{Ll}.]+(?: (?=\p{Ll})|[,?] )|(\p{Lu}[\p{Ll}.]+)"#, s).map { $0[1] }.filter { !$0.isEmpty }
            return nume.contains { !nq.contains(Text.radacina(Text.cuvinte($0).first ?? "")) && !Text.goale.contains(Text.cuvinte($0).first ?? "") }
        }
    }
    /// O întrebare de quiz răspunde doar la aproape aceeași întrebare: „Câți autozomi are o celulă?” nu răspunde la „câți cromozomi are?”.
    /// „unghi drept” și „unghi alungit”: același cuvânt, dar alt fel. Quizul despre celălalt fel nu răspunde.
    static func altCalificativ(_ q: String, _ quiz: String, _ text: String) -> Bool {
        func perechi(_ s: String) -> [(String, String)] { let c = Text.cuvinte(s), nume = Set(s.split(whereSeparator: { !$0.isLetter }).filter { $0.first!.isUppercase }.flatMap { Text.cuvinte(String($0)) }); return zip(c, c.dropFirst()).filter { !nume.contains($1) &&  !Text.goale.contains($0) && !Text.goale.contains($1) && !Text.usoare.contains($1) && $1.count > 3 }.map { (Text.radacina($0), Text.radacina($1)) } }
        let a = perechi(q), b = perechi(quiz); guard !a.isEmpty, !b.isEmpty else { return false }
        let mele = Set(Text.cuvinte(q).map(Text.radacina)), strain = Set(Text.cuvinte(quiz).filter { !Text.goale.contains($0) && !Text.usoare.contains($0) }.map(Text.radacina)).subtracting(mele); guard strain.count == 1 else { return false }   // singura deosebire
        let ale = Set(Text.cuvinte(text).map(Text.radacina))
        let inText = Set(perechi(text).map { $0.0 + " " + $0.1 }); return a.contains { x in !(ale.contains(x.1) && inText.contains(x.0 + " " + x.1)) && b.contains { $0.0 == x.0 && $0.1 != x.1 && !mele.contains($0.1) } }
    }
    static func quizPotrivit(_ q: String, _ p: Pasaj, _ ponderi: [(forme: Set<String>, pondere: Double, original: String)]) -> Bool {
        guard p.nr >= Pachet.nrIntrebari, !ponderi.isEmpty else { return true }
        // „Cu ce țară NU se învecinează…” nu răspunde la „cu cine se învecinează”
        if p.text.prefix(while: { $0 != "\n" }).contains(" NU "), !Text.cuvinte(q).contains("nu") { return false }
        let rand = p.text.split(separator: "\n", maxSplits: 1).map(String.init), ale = Set(Text.cuvinte(rand[0]).filter { !Text.goale.contains($0) && !Text.usoare.contains($0) }.map(Text.radacina))
        // „care sunt planetele?” cere lista, nu câte sunt
        if rand.count == 2, Text.cuvinte(q).starts(with: ["care", "sunt"]), !(rand[1].components(separatedBy: ". ")[0]).contains(","), numarat(rand[0]) != nil { return false }
        if altCalificativ(q, rand[0], p.text) { return false }
        if let a = numarat(q) { if let b = numarat(rand[0]) { return !a.isDisjoint(with: b) }; let mele = ponderi.reduce(into: Set<String>()) { $0.formUnion($1.forme) }; return numara(p.text, a) && ale.filter(mele.contains).count * 2 >= ale.count }
        guard !ale.isEmpty else { return false }
        if altCalificativ(q, rand[0], p.text) { return false }
        let mele = ponderi.reduce(into: Set<String>()) { $0.formUnion($1.forme) }, titlu = Set(Text.cuvinte(p.fisa.titlu).map(Text.radacina))
        // „Cine a formulat imperativul?” nu răspunde la „ce cere imperativul?”
        if Text.cuvinte(rand[0]).first == "cine", Set(Text.cuvinte(q)).isDisjoint(with: ["cine", "cui", "autor", "autorul", "care"]), !ale.isSubset(of: mele) { return false }
        let comune = Double(ale.filter { mele.contains($0) || titlu.contains($0) }.count) / Double(ale.count)
        let acoperit = ponderi.reduce(0.0) { $0 + ($1.forme.isDisjoint(with: ale) ? 0 : $1.pondere) }
        let tot = Set(Text.cuvinte(p.text).map(Text.radacina)).union(titlu)
        return comune >= 0.5 && acoperit >= 0.45 || comune >= 0.3 && ponderi.reduce(0.0) { $0 + ($1.forme.isDisjoint(with: tot) ? 0 : $1.pondere) } >= (Text.cuvinte(q).contains("sau") ? 0.6 : 0.85)
    }
    /// „Imperativul categoric al lui Kant: …”: o definiție al cărei cap numește subiectul întrebării răspunde mai bine
    /// decât un quiz care pomenește subiectul abia în explicație.
    static func definitieNumita(_ r: Rezultat) -> Gasit? {
        guard let g = r.gasite.first, g.pasaj.nr >= Pachet.nrIntrebari, r.ponderi.count > 1 else { return nil }
        func cat(_ s: String) -> Double { let w = Set(Text.cuvinte(s).map(Text.radacina)); return r.ponderi.reduce(0) { $0 + ($1.forme.isDisjoint(with: w) ? 0 : $1.pondere) } }
        let quiz = cat(g.pasaj.text.components(separatedBy: "\n")[0])
        return r.gasite.dropFirst().first { x in x.pasaj.titlu == "Definiții" && x.pasaj.text.split(separator: "\n").contains { l in
            guard let i = l.firstIndex(of: ":") else { return false }; let c = cat(String(l[..<i])); return c >= 0.6 && c > quiz + 0.2 } }
    }
    /// Cât din întrebare stă la un loc, într-o propoziție sau două vecine, socotind și titlul: un pasaj lung are toate cuvintele, dar despre lucruri diferite.
    static func strans(_ p: Pasaj, _ ponderi: [(forme: Set<String>, pondere: Double, original: String)], fereastra: Int? = nil) -> Double {
        let titlu = Set(Text.cuvinte(p.fisa.titlu + " " + p.fisa.cuvinte).map(Text.radacina)), n = fereastra ?? (p.fisa.tip == .articol ? 14 : 20), pas = n < 10 ? 1 : 5
        let r = Text.cuvinte(p.titlu == "Exemplu rezolvat" ? p.text.replacingOccurrences(of: #"„[^”]*”"#, with: " ", options: .regularExpression) : p.text).map(Text.radacina); var bun = 0.0
        for i in stride(from: 0, through: max(0, r.count - n), by: pas) { let w = Set(r[i..<min(r.count, i + n)])
            bun = max(bun, ponderi.reduce(0.0) { $0 + (!$1.forme.isDisjoint(with: w) ? $1.pondere : !$1.forme.isDisjoint(with: titlu) ? 0.9 * $1.pondere : 0) }) }
        return bun
    }
    /// „Când s-a născut X?”: anul stă de obicei în paranteza de la începutul articolului.
    func viata(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        guard let g = Calcul.gaseste(#"^(?:cand|in ce an|in ce data|la ce data|unde) (?:s a|a|au|s au) (nascut|murit|decedat) (.+)$"#, t) ?? Calcul.gaseste(#"^(?:cati ani|cat) a (trait) (.+)$"#, t) ?? Calcul.gaseste(#"^(?:la ce varsta|la cati ani|cati ani avea cand) a (murit|decedat) (.+)$"#, t).map({ [$0[0], "trait", $0[2]] }) else { return nil }
        let x = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }; guard !x.isEmpty, x.count <= 5 else { return nil }
        let data = #"(?:\d{1,2} \p{Ll}+ )?\d{3,4}(?: î\.Hr\.)?"#
        for p in pachete where p.enciclopedie { for d in (p.intocmai(x.joined(separator: " ")) + p.numit(x.map(Text.radacina).joined(separator: " "))).prefix(4) where !p.ascunse.contains(d) {
            guard let pas = try? p.pasaje(doc: d), let prim = pas.first, let k = Calcul.gaseste(#"\(([^()]*(?:\bn\.|născut|[–-] ?d\.)[^()]*)\)"#, String(prim.text.prefix(500)))?[1] else { continue }
            let nume = Dialog.titluCurat(prim), n = Calcul.gaseste("(?:n\\.|născută?)\\D{0,20}?(\(data))", k)?[1], m = Calcul.gaseste("(?:\\bd\\.|decedată?)\\D{0,20}?(\(data))", k)?[1]
            func an(_ s: String) -> Int? { Calcul.gaseste(#"(\d{3,4})"#, s).flatMap { Int($0[1]) } }
            if g[1] == "trait" { guard let n, let m, let a = an(n), let b = an(m), b > a, !k.contains("î.Hr") else { continue }
                return (Gasit(pasaj: prim, scor: 1.2, acoperire: 1), "\(nume) a trăit aproximativ \(b - a) ani (\(k)).") }
            guard (g[1] == "nascut" ? n : m) != nil else { continue }
            // „unde a murit?”: paranteza trebuie să spună și locul; altfel, îl caută în „Date principale”, iar dacă nici acolo nu e, răspunde căutarea obișnuită
            if t.hasPrefix("unde") {
                let nascut = g[1] == "nascut", parte = k.range(of: #"[–;-] ?(?:d\.|decedat)"#, options: .regularExpression).map { nascut ? String(k[..<$0.lowerBound]) : String(k[$0.lowerBound...]) } ?? k
                if parte.range(of: "\\d{3,4}(?: î\\.Hr\\.)?, ?(?:în |la )?\\p{Lu}", options: .regularExpression) == nil {
                    guard let f = pas.first(where: { $0.titlu == Atribut.sectiune }), let r = Calcul.gaseste(nascut ? #"Locul nașterii: ([^\n]+)"# : #"Locul (?:decesului|morții): ([^\n]+)"#, f.text) else { continue }
                    return (Gasit(pasaj: f, scor: 1.2, acoperire: 1), "\(nume), locul \(nascut ? "nașterii" : "decesului"): \(r[1])")
                }
            }
            return (Gasit(pasaj: prim, scor: 1.2, acoperire: 1), "\(nume) (\(k)).")
        } }
        return nil
    }

    /// „Cum se spune „carte” în franceză?”, „ce înseamnă chien?”: perechile „carte = livre” din lecțiile de vocabular.
    static let limbi: [(cere: String, materie: String)] = [("englez\\w*", "Limba engleză"), ("francez\\w*", "Limba franceză"), ("latin\\w*", "Limba latină")]
    func traducere(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        let tot = Cautare.limbi.map(\.cere).joined(separator: "|"), dus = Calcul.gaseste("^cum (?:se |as |sa )?(?:spune|zice|zici|spui|spun|zic|traduce|traduc|scrie)(?: la)? (.+?) (?:in|pe) (?:limba )?(\(tot))$", t) ?? Calcul.gaseste("^(?:tradu|traducerea|traduce)(?: mi)?(?: lui| cuvantului| cuvantul)? (.+?) (?:in|pe) (?:limba )?(\(tot))$", t)
        let intors = dus == nil ? Calcul.gaseste("^(?:ce inseamna|tradu|traducerea lui) (.+?)(?: (?:din|in) (?:limba )?(\(tot)|romana|romaneste))?$", t) : nil
        guard let g = dus ?? intors, g[1].split(separator: " ").count <= 4 else { return nil }
        let mat = Cautare.limbi.first { Calcul.gaseste("^(?:\($0.cere))$", g[2]) != nil }?.materie, vrea = Text.cuvinte(g[1]).joined(separator: " ")
        func gol(_ x: String) -> String { Text.cuvinte(x.replacingOccurrences(of: #"^(?:a|to|the|le|la|les|un|une|l') "#, with: "", options: .regularExpression)).joined(separator: " ") }
        for p in pachete where !p.enciclopedie {
            var doc: [Int] = []; try? p.sql.ruleaza("SELECT id FROM document WHERE titlu LIKE '%vocabular%' AND materie LIKE ?", [.text("Limba %")]) { doc.append($0.int(0)); return true }
            for slab in [false, true] { for d in doc { for y in (try? p.pasaje(doc: d)) ?? [] where y.titlu == "Formule" && (mat == nil || y.fisa.materie == mat) {
                for x in y.text.replacingOccurrences(of: "\n", with: "; ").components(separatedBy: "; ") {
                    let k = x.components(separatedBy: " = "); guard k.count == 2 else { continue }
                    let a = dus != nil ? [gol(k[0])] : k[1].components(separatedBy: ", ").map(gol), v = gol(vrea)
                    guard a.contains(v) || slab && dus != nil && v.count > 3 && a.contains(where: { Text.radacina($0) == Text.radacina(v) }) else { continue }
                    let limba = y.fisa.materie == "Limba engleză" ? "engleză" : y.fisa.materie == "Limba franceză" ? "franceză" : "latină"
                    return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), dus != nil ? "„\(k[0])” în \(limba): \(k[1])." : "„\(k[1])” (\(limba)) înseamnă „\(k[0])”.")
                }
            } } }
        }
        return nil
    }
    /// „Cât a domnit Cuza?”: propoziția despre domnie care are și începutul, și sfârșitul.
    func durata(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        guard let g = Calcul.gaseste(#"^(?:cat|cati ani|cat timp) (?:a|au) (domnit|condus|guvernat) (.+)$"#, t) else { return nil }
        let x = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }; guard !x.isEmpty, x.count <= 4 else { return nil }
        // lecția spune de-a dreptul „a domnit 47 de ani”
        let rx = x.map(Text.radacina)
        for p in pachete where !p.enciclopedie { var bun: (Pasaj, String)?
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? LIMIT 60", [.text(rx.map { "\"\($0)\"" }.joined(separator: " AND "))]) { r in
                guard let y = try? p.pasaj(r.int(0)), y.nr < Pachet.nrIntrebari, y.fisa.tip == .lectie, y.titlu != "Exemplu rezolvat" else { return true }
                for s in Text.propozitii(y.text).flatMap({ $0.split(separator: "\n").map(String.init) }) where s.count < 220 && s.range(of: #"(?i)\b(?:domnit|condus|guvernat)\b[^.;]*\b\d+ (?:de )?ani\b"#, options: .regularExpression) != nil {
                    let w = Text.cuvinte(s).map(Text.radacina); if rx.allSatisfy(w.contains) { bun = (y, s); return false }
                }
                return true }
            if let bun { return (Gasit(pasaj: bun.0, scor: 1.2, acoperire: 1), bun.1) }
        }
        var id: [(Pachet, Int)] = []
        for p in pachete where p.enciclopedie { id += (p.intocmai(x.joined(separator: " ")) + p.numit(x.map(Text.radacina).joined(separator: " "))).prefix(5).map { (p, $0) } }
        for (p, d) in id where !p.ascunse.contains(d) { for y in ((try? p.pasaje(doc: d)) ?? []).prefix(10) {
            for u in Text.propozitii(y.text).flatMap({ $0.split(separator: "\n").map(String.init) }) where u.count < 420 && !u.hasPrefix("•") && u.range(of: #"(?i)\bdomni|\bdomnitor|condus|\brege|mandat|guvern"#, options: .regularExpression) != nil {
                guard let m = Calcul.gaseste(#"(\d{3,4})\s*(?:[-–—]|și|până (?:la|în)|pana (?:la|in))\s*(?:\d{1,2} \p{Ll}+ )?(\d{3,4})"#, u.replacingOccurrences(of: #"\([^)]*(?:\bn\.|născut|\bd\.|decedat)[^)]*\)"#, with: " ", options: .regularExpression)), let a = Int(m[1]), let b = Int(m[2]), b >= a, b - a < 90 else { continue }
                return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), Cautare.cuTitlu(u, y) + "\nAdică aproximativ \(b - a) ani.")
            }
        } }
        return nil
    }
    /// „Cel mai mare oraș după București” cere locul al doilea, nu primul.
    static func dupaPrimul(_ q: String) -> String? {
        guard let g = Calcul.gaseste(#"\b(cel|cea) mai ([a-z]{3,}) ([a-z]{3,})(?: (?:din|de pe|a|al|in) ([a-z ]{3,}?))? dupa ([a-z ]{3,})$"#, Text.cuvinte(q).joined(separator: " ")) else { return nil }
        return (g[1] == "cea" ? "a doua " : "al doilea ") + g[3] + " ca marime din " + g[4]
    }

    /// „formula ariei cercului”: rândul din secțiunea „Formule” a unei lecții care numește chiar acel lucru.
    func formula(_ despre: String) -> (gasit: Gasit, text: String)? {
        let x = Text.cuvinte(despre).filter { !Text.goale.contains($0) }.map(Text.radacina); guard !x.isEmpty, x.count <= 4 else { return nil }
        let forme = x.map { Set([$0] + (Text.sinonime[$0] ?? [])) }; var bun: (Double, Pasaj, String)?
        for p in pachete where !p.enciclopedie {
            var ids: [Int] = []; let m = forme.map { "(" + $0.sorted().map { "\"\($0)\"" }.joined(separator: " OR ") + ")" }.joined(separator: " AND ")
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? AND rowid IN (SELECT id FROM pasaj WHERE titlu = 'Formule') ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 40", [.text(m)]) { ids.append($0.int(0)); return true }
            for id in ids {
                guard let y = try? p.pasaj(id), !p.ascunse.contains(y.fisa.doc) else { continue }
                for u in y.text.split(separator: "\n").map(String.init) where u.contains("=") && u.count < 220 {
                    // cuvintele stau în numele formulei, înainte de „=”, iar numele nu spune mult altceva
                    let nume = Text.cuvinte(u.components(separatedBy: "=")[0]).filter { !Text.goale.contains($0) && $0.count > 1 }.map(Text.radacina)
                    guard forme.allSatisfy({ !$0.isDisjoint(with: nume) }) else { continue }
                    let n = 2 - (y.fisa.clasa.hasPrefix("F") || y.fisa.titlu.lowercased().contains("relativ") ? 0.2 : 0) - 0.25 * Double(max(0, nume.count - x.count)) - (x.contains { !nume.contains($0) } ? 0.3 : 0) - Double(u.count) / 1000
                    if n > (bun?.0 ?? 1) { bun = (n, y, u) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) }
    }

    /// „Ce spune teorema lui Pitagora?”: enunțul, din lecția care o are în titlu sau din propoziția care o numește și o spune.
    func enunt(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        guard let g = Calcul.gaseste(#"^(?:ce (?:spune|zice|afirma|prevede|exprima|enunta)|enunta|enuntul|care (?:e|este) enuntul|cum (?:suna|se enunta|se formuleaza)) (?:la )?((?:teorema|legea|principiul|axioma|postulatul|regula|lema|reciproca|legile|criteriul|relatia|ecuatia)\b.*)$"#, t) else { return nil }
        let x = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) || ["doua", "treia", "intai", "intaia", "prima"].contains($0) }.map(Text.radacina), miez = x.dropFirst(); guard !miez.isEmpty, x.count <= 6 else { return nil }
        var bun: (Double, Pasaj, String)?
        for p in pachete where !p.enciclopedie {
            var ids: [Int] = []; try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 40", [.text(miez.filter { !Text.goale.contains($0) }.map { "\"\($0)\"" }.joined(separator: " AND "))]) { ids.append($0.int(0)); return true }
            for id in ids {
                guard let y = try? p.pasaj(id), !p.ascunse.contains(y.fisa.doc), y.fisa.tip == .lectie, y.nr < Pachet.nrIntrebari, !["Exemplu rezolvat", "Greșeli frecvente"].contains(y.titlu) else { continue }
                let titlu = Set(Text.cuvinte(y.fisa.titlu).map(Text.radacina)), inTitlu = miez.allSatisfy(titlu.contains)
                for (i, s) in Text.propozitii(y.text).enumerated() where s.count > 25 && s.count < 420 {
                    let r = Text.cuvinte(s).map(Text.radacina), numita = x.allSatisfy(r.contains), spune = s.range(of: #"(?i)\b(?:spune|afirmă|arată|enunț|dacă|este (?:egal|suma|direct|invers|constant)|atunci)\b|: "#, options: .regularExpression) != nil
                    guard numita && spune || inTitlu && y.nr == 0 && i == 0 else { continue }
                    let n = (numita && spune ? 1.0 : 0.7) + (inTitlu ? 0.4 : 0) - (Self.formulaGoala(s) ? 0.6 : s.contains("=") && r.count < 12 ? 0.35 : 0) - (r.contains("reciproc") && !x.contains("reciproc") ? 0.6 : 0) - Double(s.count) / 2000
                    if n > (bun?.0 ?? 0.6) { bun = (n, y, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) } ?? definitie("ce este " + g[1])
    }

    /// Răspunsurile scurte, cele mai exacte întâi.
    func direct(_ q: String) -> (gasit: Gasit, text: String)? {
        for f in [vecini, enunt, traducere, subordonata, autorul, viata, durata, inAnul, citat, forma, datele, alegere, procedeu, rolul, definitie, deosebire, superlativ, intaiul, sectiune, cerere] as [(String) -> (gasit: Gasit, text: String)?] { if let x = f(q) { return x } }
        return nil
    }
    /// „Cum se calculează media aritmetică?”: lecția care are chiar subiectul în titlu sau printre cuvintele-cheie, nu una care îl pomenește.
    func procedeu(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        guard let g = Calcul.gaseste(#"^cum (?:se |as |sa |pot (?:sa )?|putem |trebuie sa |imi |ne |le |o |il |fac sa )*(?:rezolv\w*|calculeaz\w*|calculez\w*|calcula|afl\w+|determin\w*|gases\w*|scri\w+|scrie|fac|face|demonstr\w*|deriv\w*|integr\w*) (?:o |un |niste )?(.+)$"#, t) ?? Calcul.gaseste(#"^(?:care sunt|enumera(?: mi)?|numeste) (.+)$"#, t) else { return nil }
        let lista = !t.hasPrefix("cum"), x = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }.map(Text.radacina); guard !x.isEmpty, x.count <= 5 else { return nil }
        var bun: (Double, Int, Pachet)?
        for p in pachete where !p.enciclopedie {
            try? p.sql.ruleaza("SELECT id, titlu, cuvinte FROM document WHERE tip = 'lectie'") { r in
                let titlu = Text.cuvinte(r.text(1).components(separatedBy: ":")[0]).filter { !Text.goale.contains($0) }.map(Text.radacina)
                let cheie = r.text(2).components(separatedBy: ",").contains { Text.cuvinte($0).filter { !Text.goale.contains($0) }.map(Text.radacina) == x }
                let n: Double = titlu == x ? 1 : titlu.starts(with: x) && (x.count > 1 || lista) ? 0.95 - Double(titlu.count - x.count) * 0.03 : cheie && x.count > 1 ? 0.7 : 0
                if n > (bun?.0 ?? (lista ? 0.8 : 0)), !p.ascunse.contains(r.int(0)) { bun = (n, r.int(0), p) }
                return true
            }
        }
        guard let bun, let d = try? bun.2.pasaje(doc: bun.1), let y = d.first(where: { $0.titlu == "Pe scurt" }) else { return nil }
        // „care sunt X”: textul trebuie să le înșire
        if lista { guard y.text.contains(", ") else { return nil }; return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), Asamblare.extras(q, y)) }
        let pasi = d.first { $0.titlu == "Ce faci" }, f = d.first { $0.titlu == "Formule" }
        return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), y.text + (pasi.map { "\n" + $0.text } ?? f.map { "\n" + $0.text } ?? ""))
    }
    static let actiuni = Set("produce pompeaza filtreaza transporta controleaza apara sustine ajuta regleaza transforma serveste permite asigura depoziteaza masoara leaga conduce absoarbe elimina protejeaza coordoneaza pune pastreaza capteaza citeste pregateste verifica".split(separator: " ").map { Text.radacina(String($0)) })
    /// „Ce face ficatul?”, „ce rol are inima?”: propoziția din lecții care începe cu acel lucru și spune ce face.
    func rolul(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"^(?:ce (?:face|fac)|la ce (?:foloseste|folosesc|e bun|e buna|serveste|ajuta)|ce (?:rol|functie|functii) (?:are|au|indeplineste)|care (?:e|este) (?:rolul|functia)|rolul|functia) (?:un |o |lui |al |a )?([a-z]+(?: [a-z]+)?)$"#, Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")) else { return nil }
        let x = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }.map(Text.radacina); guard !x.isEmpty else { return nil }
        var bun: (Double, Pasaj, String)?
        for p in pachete where !p.enciclopedie {
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 80", [.text(x.map { "\"\($0)\"" }.joined(separator: " AND "))]) { r in
                guard let y = try? p.pasaj(r.int(0)), y.fisa.tip == .lectie, ["Definiții", "Pe scurt"].contains(y.titlu), !p.ascunse.contains(y.fisa.doc) else { return true }
                for l in y.text.split(separator: "\n") { for s in Text.propozitii(String(l)) where s.count > 30 {
                    let w = Text.cuvinte(s); guard w.count > x.count + 2, w.prefix(x.count).map(Text.radacina) == x, !Cautare.copule.contains(w[x.count]), !["se", "nu", "are", "au", "poate"].contains(w[x.count]) else { continue }
                    let n = 1 + min(Double(s.count), 200) / 400 + (y.titlu == "Definiții" ? 0.1 : 0) + (Cautare.actiuni.contains(Text.radacina(w[x.count])) ? 0.6 : 0); if n > (bun?.0 ?? 0) { bun = (n, y, s) }
                } }
                return true
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) }
    }
    /// Locul din lecții care le pune față în față: o lecție cu amândouă în titlu sau o propoziție care le compară.
    func fataInFata(_ a: [String], _ b: [String], scurte: [String] = []) -> (gasit: Gasit, text: String)? {
        // „RAM” și „ROM” se caută așa cum sunt, nu ca rădăcini pentru „ramă” și „roman”
        func exact(_ s: String) -> Bool { scurte.isEmpty || Set(scurte).isSubset(of: Text.cuvinte(s)) }
        for p in pachete where !p.enciclopedie {
            var doc: Int?; try? p.sql.ruleaza("SELECT id, titlu FROM document WHERE tip='lectie'") { let t = Set(Text.cuvinte($0.text(1)).map(Text.radacina)); if (a + b).allSatisfy(t.contains), exact($0.text(1)) { doc = $0.int(0) }; return doc == nil }
            if let doc, let y = (try? p.pasaje(doc: doc))?.first(where: { $0.titlu == "Pe scurt" }) { return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), Asamblare.extras((a + b).joined(separator: " "), y, maxim: 360)) }
            var bun: (Double, Pasaj, String)?
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? LIMIT 80", [.text((a + b).map { "\"\($0)\"" }.joined(separator: " AND "))]) { r in
                guard let y = try? p.pasaj(r.int(0)), y.nr < Pachet.nrIntrebari, y.titlu != "Exemplu rezolvat" else { return true }
                for l in y.text.split(separator: "\n") { for s in Text.propozitii(String(l)) {
                    let w = Set(Text.cuvinte(s).map(Text.radacina)); guard (a + b).allSatisfy(w.contains), exact(s), s.range(of: #"(?i)diferen|deoseb|, iar |, dar |; | nu "#, options: .regularExpression) != nil,
                          // „Folosești o stivă în loc de coadă” este un sfat, nu o comparație
                          s.range(of: #"(?i)\bîn loc (?:de|să|pe)\b"#, options: .regularExpression) == nil else { continue }
                    let n = min(Double(s.count), 160) / 160 + (y.titlu == "Greșeli frecvente" ? 0 : 0.4); if n > (bun?.0 ?? 0) { bun = (n, y, s) }
                } }
                return true
            }
            if let bun { return (Gasit(pasaj: bun.1, scor: 1.2, acoperire: 1), bun.2) }
        }
        return nil
    }
    /// „TCP sau UDP pentru…?”, „mitoza față de meioză?”: o alegere sau o comparație între două noțiuni.
    func alegere(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        guard let g = Calcul.gaseste(#"^(?:rezultatul |compara |ce e mai bun |folosesc )?([a-z0-9]+(?: [a-z]+)?) (?:sau|fata de|versus|vs|comparativ cu) (?:cea |cel )?([a-z0-9]+(?: [a-z]+)?)(?: (?:pentru|la|cand|in|si) .+)?$"#, t) else { return nil }
        let a = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }.map(Text.radacina), b = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }.map(Text.radacina)
        guard !a.isEmpty, !b.isEmpty, a != b else { return nil }
        return fataInFata(a, b)
    }
    /// „Ce subordonată este în „E clar că vine”?”: felul se vede din regentă și din cuvântul de legătură. Fără un tipar sigur, nimic.
    func subordonata(_ q: String) -> (gasit: Gasit, text: String)? {
        guard Text.faraDiacritice(q).contains("subordonat"), let g = Calcul.gaseste(#"[„"“«]([^„”"“»]{6,120})[”"“»]"#, q) else { return nil }
        let t = Text.cuvinte(g[1]).joined(separator: " ")
        guard let m = Calcul.gaseste(#"^(.+?) (pentru ca|deoarece|fiindca|intrucat|din cauza ca|ca sa|inainte sa|dupa ce|pana cand|pana ce|in timp ce|desi|chiar daca|cu toate ca|care|caruia|careia|pe care|cand|unde|cum|daca|sa|ca) (.+)$"#, t) else { return nil }
        let r = m[1], leg = m[2]; func are(_ x: String) -> Bool { r.range(of: x, options: .regularExpression) != nil }
        let (fel, dece): (String, String)
        if ["pentru ca", "deoarece", "fiindca", "intrucat", "din cauza ca"].contains(leg) { (fel, dece) = ("circumstanțială de cauză", "arată cauza (din ce cauză?)") }
        else if leg == "ca sa" { (fel, dece) = ("circumstanțială de scop (finală)", "arată scopul (cu ce scop?)") }
        else if ["desi", "chiar daca", "cu toate ca"].contains(leg) { (fel, dece) = ("circumstanțială concesivă", "arată o piedică ce nu a împiedicat acțiunea") }
        else if ["inainte sa", "dupa ce", "pana cand", "pana ce", "in timp ce"].contains(leg) { (fel, dece) = ("circumstanțială de timp", "răspunde la „când?”") }
        else if are(#"^(?:nu )?(?:(?:e|este|era|ar fi|a fost|va fi) (?:foarte |mai |atat de )?(?:bine|rau|clar|important|necesar|nevoie|posibil|imposibil|usor|greu|adevarat|sigur|evident|util|frumos|normal|firesc|interzis|recomandat|obligatoriu|pacat|esential|vital|ciudat|limpede|bun)|trebuie|trebuia|se (?:pare|cuvine|cade|stie|spune|zice|poate|intampla|vede|crede|aude)|ajunge|rezulta|conteaza|merita|imi place|ii place|iti place|ma mira|ma bucura)$"#) { (fel, dece) = ("subiectivă", "regenta „\(r)” nu are subiect, iar subordonata îi ține locul (ce \(r)?)") }
        else if are(#"^(?!nu ?$)\w+(?: \w+){0,4} (?:e|este|era|a fost|va fi|ramane|devine|pare)$"#) { (fel, dece) = ("predicativă", "stă după verbul copulativ și arată ce este subiectul") }
        else if ["care", "pe care", "caruia", "careia"].contains(leg), !are(#"\b(?:stiu|spune|intreb|intreaba|aflu|vad|nu stie)$"#) { (fel, dece) = ("atributivă", "determină substantivul dinainte (care? ce fel de?)") }
        else if ["ca", "sa", "daca"].contains(leg), are(#"\b(?:stiu|stie|stii|spune|spun|spui|zice|zic|crede|cred|vad|vede|aud|aude|vreau|vrea|vor|doresc|doreste|afla|aflu|intreaba|intreb|intelege|inteleg|a (?:spus|zis|aflat|inteles|vazut|auzit|crezut|vrut)|am (?:spus|zis|aflat|inteles|vazut|auzit|crezut|vrut)|poate|pot|sper|spera|promite|promit|invat|invata)$"#) { (fel, dece) = ("completivă directă", "răspunde la „ce?” pe lângă un verb care are subiect") }
        else if ["sa", "ca", "daca"].contains(leg), are(#"\b(?:ma|te|se|ne|va) (?:gandesc|gandeste|tem|teme|bucur|bucura|mir|mira|bazez|bazeaza|apuc|apuca|pregatesc|pregateste)$"#) { (fel, dece) = ("completivă indirectă", "răspunde la „la ce?”, „de ce?”, „despre ce?”") }
        else if leg == "cand" { (fel, dece) = ("circumstanțială de timp", "răspunde la „când?”") } else if leg == "unde" { (fel, dece) = ("circumstanțială de loc", "răspunde la „unde?”") } else { return nil }
        for p in pachete where !p.enciclopedie { var d: Int?; try? p.sql.ruleaza("SELECT id FROM document WHERE titlu LIKE 'Felurile subordonatelor%'") { d = $0.int(0); return false }
            if let d, let y = (try? p.pasaje(doc: d))?.first { return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), "Subordonată \(fel): „\(leg) \(m[3])”. Motivul: \(dece).") } }
        return nil
    }
    /// „Datele dublei alegeri”, „ordinea unirilor din 1918”: rândurile potrivite dintr-o cronologie.
    func datele(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        // „ce teritorii a pierdut România în 1940?”: anul are mai multe rânduri în cronologia unei lecții
        let peAn = Calcul.gaseste(#"^ce ([a-z]+(?:i|e) .+ (?:in|din) (?:anul )?\d{4})$"#, t)
        guard let g = peAn ?? Calcul.gaseste(#"^(?:in ce ani (?:au fost |au avut loc |s au )?|care (?:sunt|au fost) (?:datele|anii|etapele|ordinea) |(?:datele|anii|ordinea|cronologia|etapele)(?: si (?:datele|anii|ordinea))? )(.+)$"#, t) else { return nil }
        let cuv = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) && !["lui", "ale", "datele", "anii"].contains($0) }, x = cuv.map { Set(Text.variante($0) + [Text.radacina($0)]) }; guard x.count >= 2 else { return nil }
        var bun: (Double, Pasaj, String)?
        for p in pachete where !p.enciclopedie {
            try? p.sql.ruleaza("SELECT rowid FROM pasaj WHERE titlu = 'Cronologie'") { r in
                guard let y = try? p.pasaj(r.int(0)), !p.ascunse.contains(y.fisa.doc) else { return true }
                let rand = y.text.split(separator: "\n").map { l in (String(l), x.filter { !$0.isDisjoint(with: Text.cuvinte(String(l)).map(Text.radacina)) }.count) }
                guard let m = rand.map(\.1).max(), m > 0, peAn == nil || m > 1 && rand.filter({ $0.1 == m }).count > 1 else { return true }
                let l = rand.filter { $0.1 * 2 >= m && $0.1 > 0 }.map(\.0), tot = Set(Text.cuvinte(y.fisa.titlu + " " + l.joined(separator: " ")).map(Text.radacina))
                if peAn == nil, zip(cuv, x).contains(where: { $0.count > 4 && !["primul", "primului", "doilea", "doua", "ultimul", "celui"].contains($0) && $1.isDisjoint(with: tot) }) { return true }
                let n = Double(x.filter { !$0.isDisjoint(with: tot) }.count) / Double(x.count) + 0.05 * Double(min(l.count, 4)) + 0.1 * Double(m); if n > (bun?.0 ?? 0.8) { bun = (n, y, l.prefix(6).joined(separator: "\n")) }
                return true
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) }
    }
    /// „Corect: „care am citit-o” sau „pe care am citit-o”?”: ce spun lecțiile de română despre cuvintele prin care se deosebesc variantele.
    func forma(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"[„"“«]([^„”"“»]{1,60})[”"“»],? (?:sau|ori) [„"“«]([^„”"“»]{1,60})[”"“»]"#, q) else { return nil }
        let a = Text.cuvinte(g[1]), b = Text.cuvinte(g[2]); guard a != b, !a.isEmpty, !b.isEmpty else { return nil }
        var i = 0; while i < min(a.count, b.count), a[i] == b[i] { i += 1 }
        var j = 0; while j < min(a.count, b.count) - i, a[a.count - 1 - j] == b[b.count - 1 - j] { j += 1 }
        /// Cuvintele diferite, cu unul dinainte și unul de după, dacă sunt.
        func bucati(_ w: [String]) -> [String] {
            let de = max(0, i - 1), pana = min(w.count, w.count - j + 1), z = w.count - j
            return [(de, pana), (de, z), (i, pana), (i, z)].filter { $0.0 < $0.1 }.map { w[$0.0..<$0.1].joined(separator: " ") }
        }
        let A = bucati(a), B = bucati(b); var bun: (Double, Pasaj, String)?
        for p in pachete where !p.enciclopedie {
            try? p.sql.ruleaza("SELECT p.rowid FROM pasaj p JOIN document d ON d.id = p.doc WHERE d.materie = 'Limba și literatura română' AND d.tip = 'lectie'") { r in
                guard let y = try? p.pasaj(r.int(0)), y.titlu != "Exemplu rezolvat", !p.ascunse.contains(y.fisa.doc) else { return true }
                for l in y.nr >= Pachet.nrIntrebari ? [y.text] : y.text.split(separator: "\n").flatMap({ Text.propozitii(String($0)) }) {
                    let citate = Probleme.toateGrupurile(#"„([^”]+)”"#, l).map { " " + Text.cuvinte($0[1]).joined(separator: " ") + " " }; guard !citate.isEmpty else { continue }
                    func cat(_ x: [String]) -> Double { Double(x.filter { v in citate.contains { $0.contains(" " + v + " ") } }.map { $0.split(separator: " ").count }.max() ?? 0) }
                    let vecine = Double(Set(A[0].split(separator: " ") + B[0].split(separator: " ")).filter { v in citate.contains { $0.contains(" " + v + " ") } }.count)
                    let m = cat(A), n = cat(B); guard max(m, n) >= 2 || min(m, n) >= 1 else { continue }
                    let nota = m + n + 0.8 * vecine + (min(m, n) > 0 ? 1 : 0) + (l.range(of: #"(?i)corect|greșit|se scrie|se spune|se folose|nu „"#, options: .regularExpression) != nil ? 1 : 0) + (y.nr < Pachet.nrIntrebari ? 0.2 : 0) - Double(l.count) / 1000
                    if nota > (bun?.0 ?? 2.5) { bun = (nota, y, l) }
                }
                return true
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), $0.2) }
    }
    /// „Cine era regele României în 1935?”: rândul „Nume: 1930-1940” dintr-o lecție, dacă anul cade înăuntru.
    func inAnul(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"^cine (?:era|a fost|conducea|domnea) ?(?:pe atunci )?([a-z]*)(?: (?:al |a |in |la )?([a-z ]+?))? (?:in|la|prin) (?:anul )?(\d{3,4})$"#, Text.cuvinte(q).joined(separator: " ")), let an = Int(g[3]) else { return nil }
        let sefi = ["conducator", "domnitor", "rege", "presedinte"].map(Text.radacina)
        var rol = Set(Text.variante(g[1]) + (Text.sinonime[Text.radacina(g[1])] ?? [])), loc = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }.map(Text.radacina)
        // „cine conducea România în 1970”: după „conducea” vine țara, nu funcția
        if rol.isDisjoint(with: sefi) { guard loc.isEmpty, !g[1].isEmpty else { return nil }; loc = [Text.radacina(g[1])]; rol = Set(sefi) }
        let cere = ([" (" + rol.sorted().map { "\"\($0)\"" }.joined(separator: " OR ") + ")"] + loc.map { "\"\($0)\"" }).joined(separator: " AND ")
        for p in pachete where !p.enciclopedie {
            var bun: (Pasaj, String)?
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 120", [.text(cere)]) { r in
                guard let y = try? p.pasaj(r.int(0)), y.nr < Pachet.nrIntrebari else { return true }
                let t = Set(Text.cuvinte(y.fisa.titlu + " " + y.titlu + " " + y.text).map(Text.radacina)); guard !rol.isDisjoint(with: t) else { return true }
                for l in y.text.split(separator: "\n") {
                    guard let m = Calcul.gaseste(#"^\W*([^:]{3,90}): (\d{3,4})\s*[-–]\s*(\d{3,4})"#, String(l)), let x = Int(m[2]), let z = Int(m[3]), x <= an, an <= z else { continue }
                    if an == z, bun == nil { bun = (y, String(l)); continue }   // la schimbare contează cel care a urmat
                    bun = (y, String(l)); return false
                }
                return true
            }
            if let bun { return (Gasit(pasaj: bun.0, scor: 1.2, acoperire: 1), bun.1) }
        }
        return nil
    }
    /// „Autorul, anul și tipul romanului „Ion”?”: titlul dintre ghilimele e subiectul, nu un cuvânt oarecare.
    func citat(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"[„"“«]([^„”"“»]{2,60})[”"“»]"#, q), g[1].first!.isUppercase, Text.faraDiacritice(q).range(of: #"\b(corect|scrie|cuvantul|cuvinte|inseamna)\b"#, options: .regularExpression) == nil else { return nil }
        let titlu = Text.cuvinte(g[1]).joined(separator: " "); guard !titlu.isEmpty else { return nil }
        for p in pachete where !p.enciclopedie {
            var doc: Int?; try? p.sql.ruleaza("SELECT id, titlu FROM document WHERE tip='lectie'") {
                if let x = Calcul.gaseste(#"„([^”]+)”"#, $0.text(1)), Text.cuvinte(x[1]).joined(separator: " ") == titlu { doc = $0.int(0) }; return doc == nil }
            guard let doc, let d = try? p.pasaje(doc: doc) else { continue }
            let rest = q.replacingOccurrences(of: g[0], with: " "), cer = Text.cuvinte(rest).filter { !Text.goale.contains($0) && !["romanul", "romanului", "poezia", "poeziei", "opera", "operei", "nuvela", "nuvelei", "comedia", "basmul", "poemul", "drama"].contains($0) }.map { Set(Text.variante($0) + (Text.sinonime[Text.radacina($0)] ?? [])) }
            let multe = cer.count >= 2 && Text.faraDiacritice(q).contains(" si ") || cer.isEmpty
            func nota(_ y: Pasaj) -> Double {
                let r = Set(Text.cuvinte(y.text).map(Text.radacina)), n = Double(cer.filter { !$0.isDisjoint(with: r) }.count)
                return n + (y.titlu == "Pe scurt" ? (multe ? 1.2 : 0.4) : y.titlu == "Exemplu rezolvat" ? -0.5 : 0)
            }
            guard let y = d.max(by: { nota($0) < nota($1) }) else { continue }
            let x = Gasit(pasaj: y, scor: 1.2, acoperire: 1)
            // titlul lecției „Liviu Rebreanu: „Ion”” spune autorul
            if Text.cuvinte(rest).contains(where: { $0.hasPrefix("autor") }) || Calcul.gaseste(#"^cine a scris"#, Text.cuvinte(q).joined(separator: " ")) != nil, let a = Calcul.gaseste(#"^(.{4,40}?): „"#, y.fisa.titlu) {
                return (x, "Autorul: \(a[1]).\n" + (cer.count > 1 ? Asamblare.extras(rest, d.first { $0.titlu == "Pe scurt" } ?? y, maxim: 300) : Text.propozitii((d.first { $0.titlu == "Pe scurt" } ?? y).text).first ?? ""))
            }
            return (x, multe && y.titlu == "Pe scurt" ? Asamblare.extras(rest, y, maxim: 420) : Asamblare.complet(rest, x, in: self))
        }
        return nil
    }
    /// „Care e diferența dintre X și Y?”: dacă nicio lecție nu le pune față în față, se dau cele două definiții.
    func deosebire(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"^(?:care (?:e|este) |ce )?(?:diferenta|deosebirea|deosebiri|diferente)(?: \w+)? (?:dintre|intre) (.+?) si (.+)$"#, Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")) else { return nil }
        let a = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }.map(Text.radacina), b = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }.map(Text.radacina); guard !a.isEmpty, !b.isEmpty else { return nil }
        if let x = fataInFata(a, b, scurte: (Text.cuvinte(g[1]) + Text.cuvinte(g[2])).filter { !Text.goale.contains($0) && $0.count <= 3 }) { return x }
        guard let u = definitie("ce este " + g[1]), let v = definitie("ce este " + g[2]), u.gasit.pasaj.fisa.tip == .lectie || v.gasit.pasaj.fisa.tip == .lectie else { return nil }
        // „stiva” din informatică și „coada” din biologie nu se compară: amândouă din aceeași materie
        let mu = u.gasit.pasaj.fisa, mv = v.gasit.pasaj.fisa
        if mu.materie != mv.materie, mu.tip != .articol || mv.tip != .articol {
            func aici(_ x: [String], _ m: String) -> (Pasaj, String)? {
                for p in pachete where !p.enciclopedie { var bun: (Pasaj, String)?
                    try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 60", [.text(x.map { "\"\($0)\"" }.joined(separator: " AND "))]) { r in
                        guard let y = try? p.pasaj(r.int(0)), y.fisa.materie == m, y.nr < Pachet.nrIntrebari, y.titlu != "Exemplu rezolvat" else { return true }
                        for s in y.text.split(separator: "\n").flatMap({ Text.propozitii(String($0)) }) where Text.cuvinte(s).prefix(x.count).map(Text.radacina) == x { bun = (y, s); return false }
                        return true }
                    if let bun { return bun } }
                return nil
            }
            if mu.tip != .articol, let y = aici(b, mu.materie) { return (u.gasit, u.text + "\n" + y.1) }
            if mv.tip != .articol, let y = aici(a, mv.materie) { return (v.gasit, y.1 + "\n" + v.text) }
            return nil
        }
        return (u.gasit, u.text + "\n" + v.text)
    }
    /// „Cine a descoperit X?”: propoziția trebuie să lege un nume de om chiar de verb și de lucrul cerut.
    static let fapte = "(inventat|descoperit|compus|scris|pictat|sculptat|infrant|invins|fondat|infiintat|construit|proiectat|ucis|omorat|asasinat|spus|formulat|demonstrat|creat)"
    func autorul(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(q).joined(separator: " ")
        guard let g = Calcul.gaseste("^(?:de )?cine (?:a|au|l a|i a|le a|a fost cel care a|este cel care a) \(Cautare.fapte) (.+)$", t) else { return nil }
        var x = Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }.map(Text.radacina); let opere = ["romanul", "poezia", "poemul", "nuvela", "piesa", "comedia", "drama", "cartea", "povestea", "basmul", "tabloul", "pictura", "sculptura", "statuia", "opera", "balada", "simfonia"].map(Text.radacina)
        if x.count > 1, opere.contains(x[0]) { x.removeFirst() }; guard !x.isEmpty, x.count <= 6 else { return nil }
        // titlul lecției spune deja cine: „Liviu Rebreanu: „Ion””
        if g[1] == "scris" { for p in pachete where !p.enciclopedie {
            var d: [(Int, String)] = []; try? p.sql.ruleaza("SELECT id, titlu FROM document WHERE titlu LIKE ?", [.text("%: „%")]) { d.append(($0.int(0), $0.text(1))); return true }
            for (id, titlu) in d { if let m = Calcul.gaseste(#"^(\p{Lu}[^:„]+): „([^”]+)”$"#, titlu), Set(Text.cuvinte(m[2]).filter { !Text.goale.contains($0) }.map(Text.radacina)) == Set(x), let y = (try? p.pasaje(doc: id))?.first { return (Gasit(pasaj: y, scor: 1.2, acoperire: 1), "„\(m[2])”: autorul este \(m[1]).\n" + (Text.propozitii(y.text).first ?? "")) } }
        } }
        let fel: [String: String] = ["inventat": "inventat|inventator|invenți|brevet", "compus": "compus|compozi", "scris": "scris|autor|publicat", "pictat": "pictat|pictor|pictur", "sculptat": "sculpt", "infrant": "înfrân|învin|învins", "invins": "înfrân|învin", "infiintat": "înființ|fonda", "fondat": "înființ|fonda", "omorat": "omor|ucis|asasin", "asasinat": "omor|ucis|asasin", "ucis": "omor|ucis|asasin", "descoperit": "\\bdescoperi"]
        let creatie = ["compus": "simfoni|cântec|operă|melodi|sonat|concert|balet", "pictat": "tablou|pictur|ulei", "sculptat": "sculptur|statui"][g[1]] ?? "roman|nuvel|poezi|poem|pies|comedi|dram|tragedi|balad|basm|cart"
        let verb = fel[g[1]] ?? String(g[1].prefix(6)), N = #"\p{Lu}\p{Ll}+(?:[ -](?:de |van |von |da |al |cel )?\p{Lu}[\p{Ll}.]+)*"#
        let nq = Set(Text.cuvinte(q).map(Text.radacina)); var bun: (Double, Pasaj, String)?
        for p in pachete {
            let m = x.map { r in "(" + ([r] + (Text.sinonime[r] ?? [])).map { "\"\($0)\"" }.joined(separator: " OR ") + ")" }.joined(separator: " AND "); var ids: [Int] = []
            let v = Set(Text.variante(g[1]) + ["inventat": ["inventator", "inventie"], "descoperit": ["descoperire", "descoperitor"], "infrant": ["infrangere", "invins"], "invins": ["infrant"]][g[1], default: []].map(Text.radacina)).map { "\"\($0)\"" }.joined(separator: " OR ")
            for (cauta, n) in [(m + " AND (" + v + ")", 80), (m, 40)] { try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT ?", [.text(cauta), .numar(n)]) { ids.append($0.int(0)); return true } }
            // articolul despre chiar acel lucru: „Gânditorul” → „o sculptură realizată de Auguste Rodin”
            for d in Set(p.intocmai(Text.cuvinte(g[2]).filter { !Text.goale.contains($0) }.joined(separator: " ")) + p.numit(x.joined(separator: " "))).sorted().prefix(6) where !p.ascunse.contains(d) { try? p.sql.ruleaza("SELECT id FROM pasaj WHERE doc = ? ORDER BY nr LIMIT 3", [.numar(d)]) { ids.append($0.int(0)); return true } }
            for id in Set(ids).sorted() {
                guard let y = try? p.pasaj(id), !p.ascunse.contains(y.fisa.doc), y.fisa.tip != .lege else { continue }
                let titlu = Set(Text.cuvinte(Dialog.titluCurat(y)).map(Text.radacina)), inTitlu = x.allSatisfy(titlu.contains), intocmai = titlu == Set(x)
                for u in y.nr >= Pachet.nrIntrebari ? [y.text] : Text.propozitii(y.text).flatMap({ $0.split(separator: "\n").map(String.init) }) where u.count < 420 && u.count > 12 {
                    let r = Text.cuvinte(u).map(Text.radacina), cap = Set(r); guard x.allSatisfy({ cap.contains($0) || inTitlu }) else { continue }
                    // un singur cuvânt obișnuit („Ion”) e nume de operă doar între ghilimele sau ca titlu
                    if x.count == 1, !intocmai, ["scris", "compus", "pictat", "sculptat"].contains(g[1]), !Probleme.toateGrupurile(#"[„"«]([^”"»]{2,60})[”"»]"#, u).contains(where: { Set(Text.cuvinte($0[1]).filter { !Text.goale.contains($0) }.map(Text.radacina)) == Set(x) }) { continue }
                    var n = 0.0
                    if y.nr >= Pachet.nrIntrebari { guard u.range(of: "(?i)^cine", options: .regularExpression) != nil, u.range(of: "(?i)\(verb)", options: .regularExpression) != nil, Cautare.areRaspuns(u, .om, q) else { continue }; n = 1.2 }
                    else {
                        // „X a descoperit …” sau „… descoperit de X”; „nu a inventat” spune altceva
                        guard u.range(of: "(?i)\\bnu (?:a|l-a|au) (?:fost )?(?:\(verb))", options: .regularExpression) == nil else { continue }
                        let inainte = Probleme.toateGrupurile("(\(N))(?: \\([^)]*\\))?,?(?: [\\p{Ll}-]+){0,4} (?:a|l-a|au|i-a|le-a) (?:\(verb))\\p{Ll}*(?<=[ts])\\b", u).map { $0[1] }, dupa = Probleme.toateGrupurile("(?:\(verb))\\p{Ll}*(?: [\\p{Ll}\\d-]+){0,5}? (?:de către|de|lui|al lui|fiind) (?:[\\p{Ll}]+ ){0,3}(\(N))", u).map { $0[1] }
                        let deCine = ["scris", "compus", "pictat", "sculptat"].contains(g[1]) && (intocmai || x.count > 1) ? Probleme.toateGrupurile("(?:\(creatie))\\p{Ll}*(?: [\\p{Ll}\\d-]+){0,2}? (?:de|al lui|a lui|lui) (\(N))", u).map { $0[1] } : []
                        let realizat = intocmai ? Probleme.toateGrupurile("(?:\(creatie))[^.;]{0,60}?(?:realizat|creat|executat|semnat|făcut|compus|scris)\\p{Ll}* (?:[\\p{Ll}\\d ]{0,20})?de(?: către)? (?:[\\p{Ll}]+ ){0,3}(\(N))", u).map { $0[1] } : []
                        let ok = (inainte + dupa + deCine + realizat).filter { a in !Text.cuvinte(a).map(Text.radacina).contains(where: nq.contains) && !Text.goale.contains(Text.cuvinte(a).first ?? "") }; guard let om = ok.first else { continue }
                        n = (om.contains(" ") ? 0.5 : 0.1) + (inTitlu ? 0.3 : 0) + (intocmai ? 0.6 : 0) + (y.nr == 0 ? 0.3 : 0)
                    }
                    // „a inventat telefonul”, nu „a inventat prototipul telefonului”
                    if y.nr < Pachet.nrIntrebari, let k = Text.cuvinte(u).firstIndex(where: { $0.range(of: "^(?:\(verb))", options: .regularExpression) != nil && $0.hasSuffix("t") || $0.hasPrefix(g[1].prefix(6)) }) {
                        let w = Text.cuvinte(u), dupa = w[(k + 1)...].first { !Text.goale.contains($0) || $0.count > 4 }.map(Text.radacina), inainte = w[..<k].last { !Text.goale.contains($0) }.map(Text.radacina)
                        if dupa == x[0] || inainte == x.last { n += 0.5 }
                    }
                    n += (y.fisa.tip == .lectie ? 0.4 : 0) - Double(u.count) / 700; if n > (bun?.0 ?? 0) { bun = (n, y, u) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
    }

    /// Cea mai bună propoziție dintre pasajele găsite: cât din întrebare spune chiar ea, cu titlul ei, și dacă are felul de răspuns cerut.
    func propozitie(_ q: String, _ r: Rezultat) -> (gasit: Gasit, text: String, acoperire: Double, prima: Double)? {
        let a = Cautare.asteptat(q), nr = Cautare.numarat(q); guard a != .orice, !r.ponderi.isEmpty else { return nil }
        var bun: (Gasit, String, Double)?, prima = 0.0
        for (k, g) in (r.larg.isEmpty ? r.gasite : r.larg).enumerated() where g.pasaj.fisa.tip != .lege {
            let titlu = Set(Text.cuvinte(g.pasaj.fisa.titlu).map(Text.radacina))
            for s in g.pasaj.nr >= Pachet.nrIntrebari ? [g.pasaj.text] : Text.propozitii(g.pasaj.text) where s.count < 450 && !s.hasSuffix(":") {
                let l = Text.cuvinte(s).map(Text.radacina); guard Cautare.areRaspuns(s, a, q), Cautare.quizPotrivit(q, g.pasaj, r.ponderi), nr.map({ Cautare.numara(s, $0) }) ?? true else { continue }
                // într-o enumerare lungă cuvintele se adună fără legătură: contează doar cele aflate aproape unele de altele
                let pas = g.pasaj.fisa.tip == .articol && l.count > 16 ? 16 : l.count
                var n = 0.0
                for i in stride(from: 0, through: max(0, l.count - pas), by: 4) { let w = Set(l[i..<min(l.count, i + pas)])
                    n = max(n, r.ponderi.reduce(0.0) { $0 + (!$1.forme.isDisjoint(with: w) ? $1.pondere : !$1.forme.isDisjoint(with: titlu) ? 0.9 * $1.pondere : 0) }) }
                if k == 0 { prima = max(prima, n) }
                var v = n - Double(k) * 0.02 - Double(s.count) / 6000
                if nr != nil, let i = Text.cuvinte(s).firstIndex(where: { ["are", "au", "contine", "cuprinde", "numara", "dureaza"].contains($0) }), i > 0, i + 1 < l.count, l[i + 1].first?.isNumber ?? false, r.ponderi.contains(where: { $0.forme.contains(l[i - 1]) }) { v += 0.3 }
                if v > (bun?.2 ?? 0) { bun = (g, s, v) }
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
        let brut = q.split(whereSeparator: { !$0.isLetter && $0 != "-" }).map(String.init).filter { !["a", "al", "ale", "chimică", "chimica", "moleculară", "moleculara"].contains($0.lowercased()) }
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
        let t = Text.faraDiacritice(q).lowercased(), nume = Text.numeProprii(q); guard nume.contains(where: { Text.pomeneste([$0], p.fisa.titlu) }) else { return nil }
        guard let x = aparitii.first(where: { t.range(of: "\\b(?:\($0.cuvant))", options: .regularExpression) != nil }) else { return nil }
        let ani = Probleme.toateGrupurile(#"\b(\d{3,4})\b"#, p.text).compactMap { Int($0[1]) }.filter { $0 < 2100 }
        guard let ultim = ani.max(), ultim + 60 < x.an else { return nil }
        return "Întrebarea nu se potrivește: \(x.nume) a apărut abia în jurul anului \(x.an), iar textul despre \(Dialog.titluCurat(p)) se oprește în \(ultim)."
    }

    /// „Care sunt simptomele gripei?”, „cauzele inflației”: secțiunea cu acel nume din articolul sau lecția despre subiect.
    static let sectiuni: [(cere: String, titlu: String)] = [
        ("simptom\\w*|semnele", #"simptom|semne|manifest|tablou clinic"#), ("cauz\\w*|de ce apare", #"cauz|etiolog"#), ("trat\\w*|cum se trateaza", #"tratament|terapi"#),
        ("consecint\\w*|efectel?e?|urmaril?e?", #"consecin|efect|urm[aă]ri"#), ("avantaj\\w*", "avantaj"), ("tipuri\\w*|feluri\\w*", "tipuri|clasific"), ("utiliz\\w*|folosir\\w*", "utiliz|folosi|aplica"), ("prevenir\\w*|cum previn", "preven|profilax"), ("cum (?:functioneaza|merge|lucreaza)|functionarea|principiul de functionare", "func[țt]ion|principiu|mod de lucru")]
    func sectiune(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        for (cere, titlu) in Cautare.sectiuni {
            guard let g = Calcul.gaseste("^(?:(?:care|ce) (?:sunt|e|este|sint|are|au) )?(?:\(cere)) (?:(?:lui|ale|al|a|la|in|pentru|unei|unui|de) )*([a-z0-9 ]{3,40})$", t) else { continue }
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
        (#"^(?:(?:care|ce) (?:e|este) )?formula(?: chimica| moleculara)? (?:a |al )?(.+)$"#, #"formul\w+[^.]{0,60}\b(?!E\d)[A-Z][A-Za-z0-9₀-₉()]*[0-9₀-₉]|\b(?!E\d)(?:[A-Z][a-z]?)+[0-9₀-₉]|\((?:Na|K|Ca|Mg|Fe|Ag|Cu|Zn|H|Li|Ba|Al)(?:[A-Z][a-z]?)+\)|\b(?:Na|K|Ca|Mg|Fe|Ag|Cu|Zn|H|Li|Ba|Al)(?:[A-Z][a-z]?)+ \("#),
        (#"^(?:(?:da|spune|zi|vreau|arata)(?: mi)? )?(?:\d+ |niste |cateva |un )?exempl(?:e|u) de (.+)$"#, #"(?i)\bde exemplu|cum (?:ar fi|sunt)\b|precum|\bexempl\w*|\b(?:sunt|includ|cuprind)\b[^.]*,"#),
        (#"^ce (?:temperatura|masa|varsta|viteza|diametru|raza|greutate) (?:are|au) (.+)$"#, "")]
    func cerere(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " ")
        if let g = Calcul.gaseste(#"^(?:(?:care|ce) (?:e|este) )?formula (?:lui |pentru |la |a |al |de calcul (?:a |al |pentru )?)?(.+)$"#, t), let f = formula(g[1]) { return f }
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
            let rad = x.map(Text.radacina), forma = cere.contains("formula") ? x.map { "(?:" + Set(Text.variante($0)).filter { $0.count > 1 }.joined(separator: "|") + ")\\p{L}{0,4}" }.joined(separator: "\\W+(?:de |al |a )?") : ""
            var bun: (Double, Pasaj, String)?
            for p in pachete {
                var pas: [Pasaj] = []
                if p.enciclopedie { for d in (p.intocmai(x.joined(separator: " ")) + p.numit(rad.joined(separator: " "))).prefix(8) where !p.ascunse.contains(d) { pas += ((try? p.pasaje(doc: d)) ?? []).prefix(12) } }
                else { try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ?" + (forma.isEmpty ? "" : " AND rowid IN (SELECT p.id FROM pasaj p JOIN document d ON d.id = p.doc WHERE d.materie = 'Chimie')") + " ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT ?", [.text(rad.map { "\"\($0)\"" }.joined(separator: " AND ") + (forma.isEmpty ? "" : "")), .numar(forma.isEmpty ? 25 : 200)]) { if let y = try? p.pasaj($0.int(0)) { pas.append(y) }; return true } }
                for (k, y) in pas.enumerated() where (y.nr < Pachet.nrIntrebari || cere.contains("formula")) && y.fisa.tip != .lege && y.titlu != "Greșeli frecvente" && y.titlu != "Exemplu rezolvat" {
                    for u in Text.propozitii(y.text).flatMap({ $0.split(separator: "\n").map(String.init) }) where u.count > 15 && u.count < 420 && !u.hasSuffix(":") {
                        guard u.range(of: regula, options: [.regularExpression]) != nil else { continue }
                        let r = Text.cuvinte(u).map(Text.radacina), are = rad.allSatisfy(r.contains)
                        // în lecții propoziția trebuie să numească subiectul; în articolul despre X, e destul să fie la început
                        let formula = cere.contains("formula") && y.fisa.materie == "Chimie" && u.range(of: "(?i)\\b(?:\(forma))\\W{1,3}(?:este |are formula |\\()?(?-i:(?!E\\d)[A-Z][A-Za-z0-9₀-₉()]*[0-9₀-₉][A-Za-z0-9₀-₉()]*)|(?-i:(?!E\\d)[A-Z][A-Za-z0-9₀-₉()]*[0-9₀-₉][A-Za-z0-9₀-₉()]*)\\W{1,3}(?:\(forma))", options: .regularExpression) != nil
                        guard are || y.fisa.tip == .articol, y.fisa.tip != .lectie || r.prefix(4).contains(rad[0]) || formula else { continue }
                        let n = (are ? 0.5 : 0) + (formula ? 0.6 : 0) + (r.prefix(4).contains(rad[0]) ? 0.5 : 0) + (y.nr == 0 ? 0.3 : 0) - Double(k) * 0.05 - Double(u.count) / 1500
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
        let w = Text.cuvinte(s.replacingOccurrences(of: #"(?<=\d) ?°(?! ?[CF])"#, with: " grade ", options: .regularExpression)), r = w.map(Text.radacina)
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
                    // „Primii oameni în Lună este un roman”: cine întreabă de un om nu întreabă de o carte cu acel titlu
                    if cine, Self.eOpera(s) { continue }
                    let n = (incepe ? 1 : 0) + (pas.nr == 0 ? 0.5 : 0) + (pas.fisa.tip == .lectie ? 0.7 : 0) - Double(s.count) / 600 - Double(i) / 50
                    if n > (bun?.0 ?? -1) { bun = (n, pas, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
    }

    /// „Care este cel mai adânc lac din lume?”: propoziția trebuie să spună chiar „cel mai adânc lac”, nu doar să vorbească despre lacuri.
    func superlativ(_ q: String) -> (gasit: Gasit, text: String)? {
        // „cel mai înalt vârf din România, altitudinea și masivul?”: subiectul e înaintea virgulei
        let t = Text.cuvinte(q.components(separatedBy: ", ")[0]).joined(separator: " ")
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
                    // „cel mai mare deșert de sare” nu e cel mai mare deșert
                    if let k = r[i...].firstIndex(of: subst), k + 2 < w.count, w[k + 1] == "de", !["pe", "pana"].contains(w[k + 2]), !Set(Text.cuvinte(q).map(Text.radacina)).contains(r[k + 2]) { continue }
                    if w.contains("unul"), w.contains("dintre") || w.contains("din") { continue }; if w.contains("una"), w.contains("dintre") || w.contains("din") { continue }
                    let inceput = !titlu.isEmpty && r.prefix(8).contains(titlu[0]), n = (inceput ? 1 : 0) + (pas.nr == 0 ? 0.4 : 0) + (pas.fisa.tip == .lectie ? 0.7 : 0) - Double(s.count) / 600 - Double(i) / 60
                    if n > (bun?.0 ?? -1) { bun = (n, pas, s) }
                }
            }
        }
        return bun.map { (Gasit(pasaj: $0.1, scor: 1.2, acoperire: 1), Cautare.cuTitlu($0.2, $0.1)) }
    }
}
