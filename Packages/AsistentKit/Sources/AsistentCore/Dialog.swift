import Foundation

/// Conversația: continuări, „mai simplu”, contestări, clarificări, urgențe. Tot ce spune aici robotul e cod, nu model.
public enum Dialog {
    /// `inainte`: ce a scris utilizatorul până acum, de la vechi la nou. Întoarce și întrebarea completată, folosită la căutare.
    public static func raspunde(_ brut: String, dupa inainte: [String], in c: Cautare, acum: Date = Date()) -> (Raspuns, String) {
        let q = c.indreptat(Text.indreapta(brut))
        let t = Text.cuvinte(q).joined(separator: " "); func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        if let u = Urgente.raspunde(q, in: c) { return (u, q) }
        if let x = Robot.raspunde(q, acum: acum) { return (.mesaj(x, apropiate: []), q) }
        let baza = inainte.map { c.indreptat(Text.indreapta($0)) }.reduce(nil as String?) { b, x in meta(x) || Robot.raspunde(x, acum: acum) != nil ? b : b.map { legat(x, $0, vechi: inainte, in: c) } ?? x }
        if let m = fel(q) {
            guard let baza else { return (.mesaj(m == .contest ? "Spune-mi ce anume nu e corect, cu întrebarea întreagă, și verific." : "Ce anume să explic? Scrie întrebarea sau numele subiectului.", apropiate: []), q) }
            let r = Asamblare.raspunde(baza, in: c)
            switch (m, r) {
            case (.contest, .calcul(let x)):
                return (.mesaj("Am refăcut calculul și rezultatul rămâne \(x.rezultat).\n" + x.pasi.joined(separator: "\n") + "\nDacă datele erau altele, scrie-le din nou.", apropiate: []), baza)
            case (.contest, .gasit(let g, let e)): return (.gasit(g, extras: "Am căutat din nou. Textul din care răspund spune:\n" + e), baza)
            case (.simplu, .gasit(let g, _)), (.detalii, .gasit(let g, _)):
                let p = g.gasite[0].pasaj; return (.gasit(g, extras: m == .simplu ? Asamblare.simplu(p, c.document(p)) : Asamblare.detalii(p, c.document(p))), baza)
            case (.simplu, .calcul(let x)), (.detalii, .calcul(let x)): return (.mesaj("Pas cu pas:\n" + x.pasi.joined(separator: "\n") + "\nRezultat: " + x.rezultat, apropiate: []), baza)
            default: return (r, baza)
            }
        }
        let sens = Text.cuvinte(q).filter { !Text.goale.contains($0) }
        if sens.isEmpty, baza == nil, !q.contains(where: \.isNumber), !are(#"\b(?:sau|ori|nici)\b"#), !q.contains("-") {
            return (.mesaj(are("cat (?:face|fac|e|este|da)") ? "Ce anume să calculez? Scrie numerele, de exemplu 12 · 7 sau 15% din 80." : "Nu am înțeles la ce te referi. Scrie întrebarea întreagă.", apropiate: []), q)
        }
        if let p = plan(q, t, in: c) { return (p, q) }
        // „dă-mi un exemplu”: exemplul lucrat din lecția despre care vorbim
        if let baza, are(#"^(?:(?:da|dai|arata|spune|zi)(?: mi| ne)?(?: si)? )?(?:un|inca un|alt|si un) exemplu(?: te rog| concret| simplu)?$|^(?:de )?exemplu$"#) {
            var r = c.cauta(baza); if case .gasit(let g, _) = Asamblare.raspunde(baza, in: c) { r.gasite = g.gasite + r.gasite }
            for g in r.gasite where g.pasaj.fisa.tip == .lectie { if let e = c.document(g.pasaj).first(where: { $0.titlu == "Exemplu rezolvat" }) { r.gasite = [Gasit(pasaj: e, scor: 1, acoperire: 1)]; return (.gasit(r, extras: e.text), baza) } }
        }
        if let p = alegere(q, in: c) ?? comparatie(q, inainte, in: c) { return (p, q) }
        let x = baza.map { legat(q, $0, vechi: inainte, in: c) } ?? q
        if let baza, let r = calc(baza) {
            // „de ce?”, „cum ai calculat?” după un calcul: pașii lui
            if are(#"^(?:de ce|cum|cum (?:ai |s a )?(?:calculat|aflat|ajuns|facut|obtinut|gasit)\b.*|arata mi pasii|care sunt pasii|explica(?: mi)?(?: pasii)?)$"#) { return (.mesaj("Pașii au fost:\n" + r.pasi.joined(separator: "\n") + "\nRezultat: \(r.rezultat).", apropiate: []), baza) }
            // o continuare care nu s-a putut lega de calculul dinainte: un text oarecare din bază ar fi pe lângă
            if x == q, calc(q) == nil, are(#"^(?:dar|si|iar|apoi|atunci|cu cat)\b"#), sens.count <= 4, Text.numeProprii("x " + q).isEmpty, !are(#"^(?:dar |si |iar )?(?:ce (?:e|este|inseamna)|cine)\b"#) { return (.mesaj("Nu am înțeles cum se leagă de calculul dinainte. Scrie întrebarea întreagă, cu numerele ei.", apropiate: []), q) }
        }
        if x != q, let p = plan(x, Text.cuvinte(x).joined(separator: " "), in: c) { return (p, x) }
        // „când a trăit X?”: anii stau în fișa omului
        let r = Asamblare.raspunde(Calcul.gaseste(#"(?i)^\W*(?:când|cand|în ce (?:ani|perioadă)|in ce (?:ani|perioada)) a trăit (.+?)\W*$"#, x).map { "Cine a fost \($0[1])?" } ?? x, in: c)
        // subiectul dinainte nu s-a potrivit: întrebarea se încearcă și așa cum a fost scrisă, dacă nu trimite la ceva („el”, „acolo”)
        if x != q, !r.sigur, sens.count >= 2, !Text.cuvinte(q).contains(where: { pronume.contains($0) }), !["dar", "si", "iar"].contains(Text.cuvinte(q)[0]) {
            let singura = Asamblare.raspunde(q, in: c); if singura.sigur, case .gasit(let g, _) = singura, g.gasite.first?.acoperire ?? 0 >= 0.9 { return (singura, q) }
        }
        return (r, x)
    }

    /// Întrebarea nouă, întregită din cea dinainte dacă singură nu spune despre ce e vorba.
    static func legat(_ q: String, _ baza: String, vechi: [String] = [], in c: Cautare) -> String {
        if deSineStatatoare(q, in: c) { return q }
        if let x = urmatoarea(q, baza, vechi: vechi) ?? continua(q, baza) { return x }
        if let x = formula(q, baza) { return x }
        let t = Text.cuvinte(q).joined(separator: " "); func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        // „la matematică”, „peste 3 săptămâni”: răspunsuri la întrebările planului
        if t.split(separator: " ").count <= 5, materia(t) != nil || are(#"\b(?:zile|saptaman\w*|luni|ore|maine)\b"#), plan(baza, Text.cuvinte(baza).joined(separator: " "), in: c) != nil { return baza + ", " + q }
        // „am 3000 lei pe lună”, apoi „și chiria e 1200”: aceeași socoteală
        if t.range(of: #"\b(?:cat|cati|cate|ce|cine|cum|unde|cand)\b"#, options: .regularExpression) == nil, q.contains(where: \.isNumber), Text.faraDiacritice(baza).range(of: #"\b(?:am|castig|primesc|salariu\w*)\b.*\d+.*\blei\b"#, options: .regularExpression) != nil {
            let x = baza + ", " + q + ". Cât îmi rămâne?"; if Probleme.rezolva(x) != nil { return x }
        }
        // „în cât timp îl termin cu 10 km/h?”: distanța e în răspunsul dinainte
        if are(#"\b(?:in cat timp|cat timp|cat (?:dureaza|fac|imi ia)|cate ore)\b"#), let v = Calcul.gaseste(#"(\d+(?:[.,]\d+)?) ?km ?/ ?h"#, q)?[1], Calcul.gaseste(#"\d ?(?:km|m|metri)(?! ?/)\b"#, q) == nil,
           case .gasit(_, let e) = Asamblare.raspunde(baza, in: c), let d = Calcul.gaseste(#"(\d+(?:[.,]\d+)?) ?(?:de )?(?:km|kilometri)\b(?! ?/)"#, e)?[1] { let x = "În cât timp parcurg \(d) km cu \(v) km/h?"; if Calcul.rezolva(x) ?? Probleme.rezolva(x) != nil { return x } }
        if let x = deriva(q, baza) ?? aceleasiDate(q, baza, vechi: vechi, in: c) ?? superlativ(q, baza) { return x }
        if Calcul.rezolva(q) ?? Probleme.rezolva(q) != nil { return q }   // o problemă întreagă nu are nevoie de context
        return urmare(q, baza, vechi: vechi, in: c) ?? Asamblare.completeaza(q, dupa: baza)
    }
    /// „ce este mitoza”, „de ce plouă”: întrebarea își are subiectul, oricât de scurtă ar fi, deci nu primește subiectul dinainte.
    static func deSineStatatoare(_ q: String, in c: Cautare) -> Bool {
        let t = Text.cuvinte(q); guard t.count >= 2, !["dar", "si", "iar"].contains(t[0]), !t.contains(where: { pronume.contains($0) && !["o", "le"].contains($0) }) else { return false }
        if t.contains(where: { ["ploua", "ninge", "tuna", "fulgera", "cutremur", "cutremurele"].contains($0) }) { return true }
        guard ["ce", "defineste", "explica", "definitia"].contains(t[0]), Atribut.potrivit(q) == nil, let d = Cautare.termenDefinit(q), !d.cine, t.count > 2 || t[0] != "ce" else { return false }
        return c.definitie(q) != nil || c.dictionar != nil && Text.cuvinte(d.termen).count == 1 && c.cuvant("ce inseamna " + d.termen) != nil
    }
    static func formula(_ q: String, _ baza: String) -> String? {
        // „cât e pentru m = 2 kg și v = 3 m/s?” după „care e formula energiei cinetice?”
        if q.contains("="), q.contains(where: { $0.isNumber }), let g = Calcul.gaseste(#"(?i)\b(?:formula|formulele|relația|relatia|legea)\s+(?:de calcul (?:a |al |pentru )?)?([^?.!]+)"#, baza) {
            let x = "\(g[1].trimmingCharacters(in: .whitespaces)) \(q[(q.range(of: #"(?i)\bpentru\b|\bcu\b|\bdacă\b|\bdaca\b"#, options: .regularExpression)?.lowerBound ?? q.startIndex)...])"
            if Calcul.rezolva(x) ?? Probleme.rezolva(x) != nil { return x }
        }
        return nil
    }
    /// „și în x = 2?” după o derivată; „dar aria totală?” după un volum: aceleași date, altă cerere.
    static func deriva(_ q: String, _ baza: String) -> String? {
        let t = Text.faraDiacritice(q).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")), b = Text.faraDiacritice(baza)
        if b.contains("derivata"), let g = Calcul.gaseste(#"^(?:si |dar |iar )?(?:in |pentru )?(?:punctul )?(?:x ?= ?)?(-?\d+(?:[.,]\d+)?)$"#, t) { let x = baza.trimmingCharacters(in: CharacterSet(charactersIn: " ?")) + " în x = " + g[1]; if Calcul.rezolva(x) != nil { return x } }
        if let g = Calcul.gaseste(#"^(?:si|dar|iar) ((?:aria|volumul|perimetrul|diagonala|suprafata|lungimea|ipotenuza|generatoarea|perioada|frecventa|viteza|suma|panta)(?: [a-z]+)?)$"#, t.replacingOccurrences(of: #" (?:lui|ei|sa|sau)$"#, with: "", options: .regularExpression)), let r = b.range(of: #"^\W*(?:cat e(?:ste)? |care e(?:ste)? |calculeaza )?(?:aria|volumul|perimetrul|diagonala|suprafata|lungimea|ipotenuza)(?: (?:totala|laterala))?"#, options: .regularExpression) { let x = g[1] + String(b[r.upperBound...]).replacingOccurrences(of: g[1] == "lungimea" ? #"\bunui cerc\b"# : "$^", with: "cercului", options: .regularExpression); if Calcul.rezolva(x) ?? Probleme.rezolva(x) != nil { return x } }
        return nil
    }

    /// „și suma lor?”, „dar a CO2?”, „și cât economisesc așa?”: o cerere nouă pe datele problemei dinainte.
    static func aceleasiDate(_ q: String, _ baza: String, vechi: [String], in c: Cautare) -> String? {
        let t = Text.faraDiacritice(q).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")); func calc(_ s: String) -> RezultatCalcul? { Calcul.rezolva(s) ?? Probleme.rezolva(s) }
        func numar(_ s: String) -> String? { calc(s).flatMap { Calcul.gaseste(#"[-−]?\d[\d\x{202F}]*(?:,\d+)?"#, $0.rezultat)?[0] }.map { $0.replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: "−", with: "-") } }
        // ultimele două rezultate
        if let g = Calcul.gaseste(#"^(?:si |dar |cat (?:e|este|fac|face) )*(suma|diferenta|produsul|media|raportul|catul)(?: lor| celor doua| dintre ele| rezultatelor| amandurora)?$"#, t), t.contains(" lor") || t.contains("celor") || t.contains("dintre ele") || t.contains("rezultatel") {
            var b: String?, v: [String] = []; for x in vechi { b = b.map { legat(x, $0, vechi: [], in: c) } ?? x; if let n = numar(b!) { v.append(n) } }
            guard v.count >= 2 else { return nil }; let a = v[v.count - 2], z = v[v.count - 1]
            return ["suma": "\(a) + (\(z))", "diferenta": "\(a) - (\(z))", "produsul": "\(a) * (\(z))", "media": "(\(a) + (\(z))) / 2"][g[1]] ?? "\(a) / (\(z))"
        }
        // „Am 200 lei și cheltui 45”, apoi „cât mai am?”: datele se leagă de întrebare
        if calc(baza) == nil, t.range(of: #"^(?:si |deci |atunci )?(?:cat|cati)\b"#, options: .regularExpression) != nil, !Probleme.Problema(baza).m.isEmpty { let x = baza.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")) + ". " + q.replacingOccurrences(of: #"(?i)^\W*(?:și|si|deci|atunci)\s+"#, with: "", options: .regularExpression); return calc(x) == nil ? nil : x }
        // „Un tricou costă 200 lei”, apoi „dar dacă se ieftinește cu 10%?”
        if calc(baza) == nil, Probleme.Problema(baza).m.count == 1, Probleme.Problema(baza).una("bani") != nil, t.range(of: #"\b(?:ieftin|scump|scad|reduc|cresc|creste|major)\w*\b.*\d"#, options: .regularExpression) != nil {
            let schimb = q.replacingOccurrences(of: #"(?i)^\W*(?:(?:și|si|dar|iar|apoi)\s+)*(?:(?:dacă|daca)\s+)?|[ ?.!]+$"#, with: "", options: .regularExpression), x = baza.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")) + " și " + schimb + ". Cât costă acum?"; if calc(x) != nil { return x }
        }
        guard let vechiul = calc(baza) else { return nil }
        // „dar a CO2?”, „dar din 225?”: ultimul cuvânt al întrebării e altul
        if let g = Calcul.gaseste(#"^(?:si|dar|iar) (?:la fel )?(?:pentru |cu |cea |cel )?(?:(?:a|al|ale|din|de|la|o|un|într-o|intr-o|intr-un) )?(?:lui )?([A-Za-z\d.,]+)$"#, t), let r = baza.range(of: #"(?<=\b(?:a|al|ale|lui|pentru|la|din|de|cu|o|un) )[^ ]+\s*\??\s*$"#, options: .regularExpression) {
            let i = (Text.cuvinte(q).last.flatMap { u in q.split(separator: " ").last { Text.faraDiacritice(String($0)).lowercased().contains(u) } }).map(String.init) ?? g[1]
            let x = baza.replacingCharacters(in: r, with: i.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")) + "?"); if let y = calc(x), y != vechiul { return x }
        }
        // „dacă mai adaug 120 de lei”: suma dinainte crește
        if !t.contains("in loc"), let g = Calcul.gaseste(#"\b(?:mai )?(adaug|adaugam|pun|punem|primesc|primim|scot|scoatem|cheltui|cheltuim|pierd|pierdem) (?:inca )?(\#(Probleme.N))\b ?(?:de )?([a-z]*)"#, t) {
            let p = Probleme.Problema(baza), n = Probleme.Problema(q).m.first, minus = ["scot", "scoatem", "cheltui", "cheltuim", "pierd", "pierdem"].contains(g[1])
            if let n, let o = p.m.first(where: { !n.fel.isEmpty ? $0.fel == n.fel : g[3].isEmpty || $0.simbol == n.simbol }) {
                let brut = p.brut as NSString, r = brut.range(of: Probleme.N, options: .regularExpression, range: NSRange(location: o.loc, length: brut.length - o.loc)), v = o.n + (minus ? -n.n : n.n)
                if r.location == o.loc, v > 0 { let x = brut.replacingCharacters(in: r, with: String(format: v == v.rounded() ? "%.0f" : "%.2f", v).replacingOccurrences(of: ".", with: ",")); if calc(x) != nil { return x } }
            }
        }
        // „și dacă mai fac o pauză de 15 minute?”, „cu 10% reducere la toate?”: încă o condiție
        if t.range(of: #"\b(?:cat|cata|cati|cate|ce|care|cand|cine)\b"#, options: .regularExpression) == nil, let g = Calcul.gaseste(#"(?i)^\W*(?:(?:și|si|dar|iar) )?(?:dacă |daca )?(.+?)\W*$"#, q), t.contains(where: \.isNumber) {
            let fara = baza.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!"))
            for x in [fara + ", " + g[1] + "?", fara + " și " + g[1] + "?"] { if let r = calc(x), r.rezultat != vechiul.rezultat, Probleme.nefolosite(q + " și atât, din toate datele", r).isEmpty, Probleme.nefolosite(x, r).isEmpty { return x } }
        }
        // o întrebare nouă despre aceleași date
        guard t.range(of: #"\b(?:cat|cata|cati|cate|ce|care|cand|cum|diagonala|aria|perimetrul|volumul|latura|viteza|timpul|puterea|energia|masa|pretul|profitul|reducerea|restul|diferenta)\b"#, options: .regularExpression) != nil, t.split(separator: " ").count <= 12,
              t.range(of: #"^(?:ce (?:e|este|inseamna|sunt)|cine|de ce) [a-z]+$|^cine|^de ce"#, options: .regularExpression) == nil, t.range(of: #"\b(?:tu|esti|poti|numele)\b"#, options: .regularExpression) == nil else { return nil }
        let cerere = q.replacingOccurrences(of: #"(?i)^\W*(?:și|si|dar|iar|atunci)\s+"#, with: "", options: .regularExpression)
        var date = baza.trimmingCharacters(in: .whitespaces)
        if let r = date.range(of: #"(?<=[.;!]) [^.;!?]*\?$|(?<=[.;!]) [^.;!?]*$"#, options: .regularExpression) { date = String(date[..<r.lowerBound]) }
        else { date = date.replacingOccurrences(of: #"(?i)^\W*(?:cât|cat|câți|cati|câte|cate|ce|care|în cât|in cat|calculează|calculeaza)\b(?: \p{L}+){0,4}? (?=(?:printr|într|intr|unui|unei|de|cu|la|pentru|dacă|daca|un|o|pe)[ -]|\d)"#, with: "", options: .regularExpression) }
        date = date.trimmingCharacters(in: CharacterSet(charactersIn: " ?.;"))
        let areDate = !Probleme.Problema(baza).m.isEmpty
        // „din el”, „din ea”: lucrul de la sfârșitul întrebării dinainte
        let lucru = baza.trimmingCharacters(in: CharacterSet(charactersIn: " ?.")).split(separator: " ").last.map(String.init) ?? ""
        for x in (areDate ? [date + ". " + cerere, date + ", " + cerere] : []) + (t.range(of: #"\b(?:din|de|cu|in) (?:el|ea|asta|acesta|aceasta)$"#, options: .regularExpression) == nil ? [] : [cerere.replacingOccurrences(of: #"(?i)\b(?:el|ea|asta|acesta|aceasta)\W*$"#, with: lucru + "?", options: .regularExpression)]) {
            guard let r = calc(x), r != vechiul, r.rezultat != vechiul.rezultat, Probleme.nefolosite(q, r).isEmpty, calc(date) != r else { continue }
            return x
        }
        return nil
    }
    /// „dar cel mai mic?” după „cel mai mare ocean”; „care e cea mai mare?” după „câte planete are…”.
    static func superlativ(_ q: String, _ baza: String) -> String? {
        let t = Text.cuvinte(q).joined(separator: " ")
        // „dar cel mai lung fluviu?”: „din lume” rămâne din întrebarea dinainte
        if let g = Calcul.gaseste(#"^(?:si|dar|iar) (?:care (?:e|este) )?((?:cel|cea|cei|cele) mai [a-z]+ [a-z]+)$"#, t), let u = Calcul.gaseste(#"(?i)\b(?:cel|cea|cei|cele) mai \p{L}+ \p{L}+ ((?:din|de pe|al|a|ale|în|in|de la) .+?)\W*$"#, baza)?[1] { return "care este \(g[1]) \(u)" }
        guard let g = Calcul.gaseste(#"^(?:si |dar |iar )?(?:(?:care|cine|ce) (?:e|este|sunt) |cum se numeste )?((?:cel|cea|cei|cele) mai [a-z]+)$"#, t) else { return nil }
        if let r = baza.range(of: #"(?i)\b(?:cel|cea|cei|cele) mai \p{L}+"#, options: .regularExpression) { return Text.faraDiacritice(String(baza[r])) == g[1] ? nil : baza.replacingCharacters(in: r, with: g[1]) }
        guard let b = Calcul.gaseste(#"(?i)^\W*(?:câte|cate|câți|cati|ce|care)\s+(?:sunt\s+)?(\p{L}{4,})\s+(?:are|au|sunt|există|exista|fac parte|din|în|in|ale)\s*(.*?)\W*$"#, baza), b[1].lowercased().hasSuffix("e") || b[1].lowercased().hasSuffix("i") else { return nil }
        return "care este \(g[1]) \(b[1].lowercased()) \(["", "exista", "există"].contains(b[2]) ? "" : "din " + b[2])"
    }

    static let pronume: Set<String> = ["el", "ea", "ei", "ele", "lui", "acesta", "aceasta", "acestia", "acestea", "asta", "aia", "ala", "acolo", "atunci", "lor", "o", "il", "ii", "le", "tabloul", "cartea", "romanul", "filmul", "orasul", "muntele", "fluviul", "raul", "planeta", "tara", "regele"]
    static let deLucru = ["varsa", "trec", "tar", "mar", "strabat", "izvor", "izvoras", "afluent", "rege", "conduc", "condus", "loc", "plec", "ajung", "durat", "incep", "sfarsit", "castig", "pierd", "semn", "temperatur", "fierb", "topest", "densit", "greutat", "curent", "publicat", "aparut", "scris", "formul", "mas", "molar", "masoar", "unitat", "aparat", "instrument", "simbol", "locuit", "populat", "suprafat", "inaltim", "lungim", "adancim", "camer", "reform", "rol", "cauz", "efect", "simptom", "tratament", "tip", "propriet", "important", "clasific", "consecint", "component", "alcatu", "culoar", "limb", "moned", "vecin", "presedint", "caracterist", "functi", "structur", "formeaz", "produc", "folos"]
    static let deViata = ["varst", "murit", "deced", "trait", "nascut", "domnit", "condus", "epoc", "perioad", "secol", "an", "tar", "oras", "local", "sat", "national", "profesi", "meseri", "ocup", "studi", "scoal", "facultat", "casator", "sotie", "sotul", "copii", "premi", "luat", "primit", "obtinut", "muzical", "literar", "curent", "origin", "cauz"]
    static let autori: Set<String> = ["pictorul", "autorul", "scriitorul", "compozitorul", "inventatorul", "regizorul", "sculptorul", "poetul", "arhitectul"]
    /// Despre cine sau ce a fost vorba: termenul definit, titlul articolului ori numele din răspuns.
    static func subiect(_ baza: String, in c: Cautare, omul: Bool = false) -> String? {
        // „Când a început al Doilea Război Mondial?”: subiectul e scris chiar în întrebare
        let tb = Text.cuvinte(baza).joined(separator: " ")
        if tb.range(of: #"^cine (?!e |este |a fost |sunt )|\b(?:cel|cea|cei|cele) mai\b| sau |\bcapitala\b|\bprim(?:ul|a)\b|\bultim(?:ul|a)\b"#, options: .regularExpression) == nil,
           let n = Probleme.toateGrupurile(#"(?<=[ „"])(?:al |a |lui )?\p{Lu}[\p{L}\d.-]*(?: (?:de |al |a |cel |din |în |la |lui )?(?:\p{Lu}[\p{L}\d.-]*|\d+))*"#, " " + baza.prefix(1).lowercased() + baza.dropFirst()).map({ $0[0] }).max(by: { $0.count < $1.count }), n.count > 2 { return n }
        let r = Asamblare.raspunde(baza, in: c); guard case .gasit(let g, let extras) = r, let p = g.gasite.first?.pasaj else { return nil }
        // „Cine a scris…” → subiectul care urmează e omul din răspuns
        let e = p.nr >= Pachet.nrIntrebari ? extras.split(separator: "\n").dropFirst().joined(separator: "\n") : extras   // la quiz contează răspunsul, nu întrebarea
        if Text.cuvinte(baza).first == "cine", Cautare.termenDefinit(baza) == nil || omul || tb.range(of: #"\b(?:primul|prima|ultimul|ultima|cel mai|cea mai)\b"#, options: .regularExpression) != nil { let nq = Set(Text.cuvinte(baza).map(Text.radacina))
            // „a fost descoperită de Alexander Fleming”: cine a făcut fapta stă după „de”
            if let m = Calcul.gaseste(#"\b(?:de|de către) (\p{Lu}[\p{Ll}.]+(?:[ -](?:(?:de|van|da|von|al|cel) )?\p{Lu}[\p{Ll}.]+)+)"#, e)?[1], Set(Text.cuvinte(m).map(Text.radacina)).isDisjoint(with: nq) { return m }
            for m in Probleme.toateGrupurile(#"\p{Lu}[\p{Ll}.]+(?: (?:de|van|da|von|al|cel))?(?:[ -]\p{Lu}(?:\p{Ll}+|[IVX]*\b))+"#, (p.fisa.tip == .articol ? "" : p.fisa.titlu + "\n") + e) where Set(Text.cuvinte(m[0]).map(Text.radacina)).isDisjoint(with: nq) { return m[0] }
        }
        if let d = Cautare.termenDefinit(baza) { return p.fisa.tip == .articol ? titluCurat(p) : d.termen }
        if p.fisa.tip == .articol { return titluCurat(p) }
        // lecția răspunde despre altceva decât titlul ei: numele propriu din propoziția aleasă
        let nq = Set(Text.cuvinte(baza).map(Text.radacina))
        return Probleme.toateGrupurile(#"\p{Lu}\p{Ll}{2,}(?:[ -]\p{Lu}\p{Ll}+)*"#, e).map { $0[0] }.first { !Text.goale.contains(Text.cuvinte($0).first ?? "") && Set(Text.cuvinte($0).map(Text.radacina)).isDisjoint(with: nq) && !e.hasPrefix($0 + " ") || $0.contains(" ") }
    }
    static func titluCurat(_ p: Pasaj) -> String { p.fisa.titlu.replacingOccurrences(of: #"\s*\(.*\)$"#, with: "", options: .regularExpression) }
    /// „când a murit?” → „când a murit Mihai Eminescu”; „dar meioza?” → „ce este meioza”.
    static func urmare(_ q: String, _ baza: String, vechi: [String] = [], in c: Cautare) -> String? {
        let t = Text.cuvinte(q), leg = ["dar", "si", "iar", "da"].contains(t.first ?? ""), rest = leg ? Array(t.dropFirst()) : t
        guard !rest.isEmpty, rest.count <= 7 else { return nil }
        let intreaba = ["ce", "cine", "cand", "unde", "cat", "cati", "cate", "cum", "care", "in", "de", "din", "cu", "la", "pe", "cui", "pana", "prin", "pentru", "despre", "spre"].contains(rest[0]) && (rest.contains { ["ce", "cine", "cand", "unde", "cat", "cati", "cate", "cum", "care", "cui"].contains($0) })
        let curat = q.replacingOccurrences(of: #"^\s*(?:[Dd]ar|[ȘșSs]i|[Ii]ar)\s+"#, with: "", options: .regularExpression).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!"))
        if !intreaba {
            guard leg || rest.count <= 2 else { return nil }
            // aceeași întrebare despre altceva
            if let d = Cautare.termenDefinit(baza) {
                if let m = materia(rest.joined(separator: " ")), rest.count <= 3, ["la", "in"].contains(rest[0]) { return "ce este \(d.termen) la \(m)" }
                if rest.contains(where: { pronume.contains($0) }) { return nil }
                return (d.cine ? "cine este " : "ce este ") + curat
            }
            if let (a, _) = Atribut.potrivit(baza), !rest.isEmpty {
                let nou = curat.replacingOccurrences(of: #"^(?:a|al|ale|ai|la|in|în|pentru) "#, with: "", options: .regularExpression)
                let p = Text.faraDiacritice(baza).lowercased(); if let r = p.range(of: a.cere, options: .regularExpression) { return "care este " + p[r] + " " + nou }
            }
            // „dar K2?” după „ce înălțime are?”
            return nil
        }
        // „când?”, „unde?” singur: aceeași faptă, alt amănunt
        let intrebatoare = "(?:cine|când|cand|unde|cum|de ce|în ce an|in ce an)"
        if rest.count <= 2, rest.allSatisfy({ ["cine", "cand", "unde", "cum", "de", "ce"].contains($0) }), rest != ["ce"], let r = baza.range(of: "(?i)^\\W*" + intrebatoare + "\\b", options: .regularExpression), Text.cuvinte(String(baza[r])) != rest { return rest.joined(separator: " ") + String(baza[r.upperBound...]) }
        // întrebarea are deja subiectul ei
        // „ce curent literar?”: e vorba de operă, nu de autor
        let sens = rest.filter { !Text.goale.contains($0) }, omul = !autori.isDisjoint(with: rest)
        let atribut = Atribut.potrivit(q).map { Text.cuvinte($0.1).filter { !Text.goale.contains($0) && !pronume.contains($0) && !autori.contains($0) && !Atribut.trecatoare.contains($0) } }
        // „la ce vârstă a murit?”, „în ce epocă a trăit?”: numai vorbe despre viața cuiva, fără să spună a cui
        let despreLucru = sens.count <= 3 && !sens.isEmpty && sens.allSatisfy { x in Dialog.deLucru.contains(where: { x.hasPrefix($0) }) }
        let viata = despreLucru || sens.allSatisfy { x in Dialog.deViata.contains(where: { x.hasPrefix($0) }) }
        // „cine e personajul principal?” după „cine a scris „Baltagul”?”: e vorba de carte, nu de autor
        if sens.contains(where: { x in ["personaj", "oper", "speci", "tem", "rezumat", "capitol", "actiun", "gen", "publicat", "aparut", "curent"].contains { x.hasPrefix($0) } }), !omul, let o = Calcul.gaseste(#"[„"«]([^”"»]+)[”"»]|\b(?:romanul|nuvela|poezia|piesa|basmul|balada|cartea|poemul) (\p{Lu}[^?.!]*)"#, baza) {
            return q.trimmingCharacters(in: CharacterSet(charactersIn: " ?.!")) + " din „" + (o[1] + o[2]).trimmingCharacters(in: .whitespaces) + "”?"
        }
        guard omul || viata || atribut?.isEmpty ?? false || sens.allSatisfy({ pronume.contains($0) }) || sens.count <= 1 || sens.count <= 2 && rest.contains(where: { pronume.contains($0) }) else { return nil }
        guard Text.numeProprii("x " + q.prefix(1).lowercased() + q.dropFirst()).isEmpty else { return nil }
        // „în ce an s-a născut pictorul?”: omul e în răspunsul la „cine a pictat…”, chiar dacă între timp s-a întrebat altceva
        let sursa = omul ? intrebareaDespreAutor(vechi) ?? baza : baza
        guard let s = subiect(sursa, in: c, omul: omul) else { return nil }
        let fara = q.replacingOccurrences(of: #"(?i)\b(?:tabloul|cartea|romanul|filmul|orașul|orasul|muntele|fluviul|râul|raul|planeta|țara|tara|pictorul|autorul|scriitorul|compozitorul|inventatorul|regizorul|sculptorul|poetul|arhitectul|el|ea|lui|ei|acesta|aceasta|asta|o)\b"#, with: "", options: .regularExpression).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!"))
        return fara + " " + s + "?"
    }

    enum Fel { case simplu, detalii, contest }
    static func fel(_ q: String) -> Fel? {
        let t = Text.cuvinte(q).joined(separator: " "); func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        if are(#"^(?:te rog )?(?:explica(?:-mi)? |explica mi |spune |zi )?(?:(?:mult |si )?mai (?:simplu|usor|clar|pe scurt|scurt)|pe intelesul meu|ca (?:la|pentru) (?:un copil|copii|prosti)|nu (?:am inteles|inteleg)(?: nimic)?)(?: te rog)?$"#) { return .simplu }
        if are(#"^(?:te rog )?(?:explica |spune |da |vreau |zi )?(?:mi )?(?:mai (?:multe )?(?:detalii|detaliat|pe larg|mult)|mai multe|detalii|detaliaza|continua|dezvolta)(?: te rog)?$"#) { return .detalii }
        if are(#"^(?:nu )?(?:esti sigur\w*|gresit|e gresit|ai gresit|nu e (?:corect|bine|adevarat)|nu cred|fals|nu nu|sigur|incorect)\b"#), t.split(separator: " ").count <= 7 { return .contest }
        return nil
    }
    static func meta(_ q: String) -> Bool { fel(q) != nil }

    /// „și pentru 8?”, „dar la 20%?”, „plus 5”: aceeași problemă cu un număr schimbat sau rezultatul dus mai departe.
    static func continua(_ q: String, _ baza: String) -> String? {
        guard let x = Calcul.rezolva(baza) ?? Probleme.rezolva(baza) else { return nil }
        let t = Text.faraDiacritice(q).trimmingCharacters(in: CharacterSet(charactersIn: " ?.!"))
        let N = Probleme.N
        // „dar 13 la puterea 2?”: un calcul întreg, doar legat cu „dar”
        if let r = q.range(of: #"(?i)^\W*(?:dar|și|si|iar)\s+(?=[-\d(√x])"#, options: .regularExpression) { let y = String(q[r.upperBound...]); if y.range(of: #"\p{L}|[+*/^=·×]"#, options: .regularExpression) != nil, Calcul.rezolva(y) != nil { return y } }
        // „și dacă plec la 9:00?”: alt ceas
        let CEAS = #"\b(?:[01]?\d|2[0-3]):[0-5]\d\b"#
        if t.range(of: #"^(?:si|dar|iar|daca)\b"#, options: .regularExpression) != nil, t.range(of: #"\b(?:cand|la ce ora)\b"#, options: .regularExpression) == nil, let o = q.range(of: CEAS, options: .regularExpression), Probleme.toateGrupurile(CEAS, baza).count == 1, let v = baza.range(of: CEAS, options: .regularExpression) { let y = baza.replacingCharacters(in: v, with: String(q[o])); if Probleme.rezolva(y) != nil { return y } }
        if let g = Calcul.gaseste(#"^(?:si |acum |apoi )?(?:(?:il |o )?(plus|\+|adunat cu|aduna|minus|-|scade|ori|\*|x|inmultit cu|inmulteste cu|impartit la|imparte la|:|/)) ?(\#(N))$"#, t), let v = Calcul.gaseste(#"^[-−]?[\d\x{202F} ]+(?:,\d+)?"#, x.rezultat)?[0] {
            let s = ["plus", "+", "adunat cu", "aduna"].contains(g[1]) ? "+" : ["minus", "-", "scade"].contains(g[1]) ? "-" : g[1].hasPrefix("impart") || [":", "/"].contains(g[1]) ? "/" : "*"
            return v.replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "−", with: "-") + " \(s) " + g[2]
        }
        if let g = Calcul.gaseste(#"^(?:si |acum |apoi )?(la patrat|la cub|la puterea a? ?(\d+)(?:-a)?|radical din (?:el|asta|rezultat)|(?:pe )?jumatate|dublul|triplul)$"#, t), let v = Calcul.gaseste(#"^[-−]?[\d\x{202F} ]+(?:,\d+)?"#, x.rezultat)?[0] {
            let n = "(" + v.replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "−", with: "-") + ")"
            return g[1] == "la patrat" ? n + "^2" : g[1] == "la cub" ? n + "^3" : g[1].hasPrefix("la put") ? n + "^" + g[2] : g[1].hasPrefix("rad") ? "√" + n : g[1] == "dublul" ? n + " * 2" : g[1] == "triplul" ? n + " * 3" : n + " / 2"
        }
        let adauga = t.range(of: #"\b(?:mai|inca)\b|\b(?:adaug|scot|scad|pierd|cand|cat|ce)\w*"#, options: .regularExpression) != nil, n1 = Probleme.Problema(q).m
        // numărul nou îl înlocuiește pe cel cu aceeași unitate; fără unitate, pe ultimul
        if !adauga, n1.count == 1, !n1[0].fel.isEmpty, t.range(of: #"^(?:si|dar|iar|daca)\b"#, options: .regularExpression) != nil, t.split(separator: " ").count <= 9, Probleme.Problema(baza).m.filter({ $0.fel == n1[0].fel }).count == 1 {
            let p = Probleme.Problema(baza), o = p.m.first { $0.fel == n1[0].fel }!, brut = p.brut as NSString, r = brut.range(of: N, options: .regularExpression, range: NSRange(location: o.loc, length: brut.length - o.loc)), noi = Probleme.Problema(q).brut as NSString
            if r.location == o.loc, o.simbol == n1[0].simbol { let w = noi.range(of: N, options: .regularExpression, range: NSRange(location: n1[0].loc, length: noi.length - n1[0].loc)); let y = brut.replacingCharacters(in: r, with: noi.substring(with: w)); if Calcul.rezolva(y) ?? Probleme.rezolva(y) != nil { return y } }
        }
        if !adauga, let h = Calcul.gaseste(#"\b([a-z]{3,}|x|n) ?(?:e|este|ar fi|de|=|are)? ?(-?\#(N))$"#, t), !["daca", "dar", "pentru"].contains(h[1]) {
            let bp = Probleme.Problema(baza).brut, plat = Text.faraDiacritice(bp).lowercased()
            if plat.count == bp.count, let r = plat.range(of: "\\b\(h[1])[a-z]* ?(?:e|este|de|=|are|cu)? ?(-?\(N))", options: .regularExpression), let z = plat.range(of: "-?\(N)$", options: .regularExpression, range: r) {
                let a = plat.distance(from: plat.startIndex, to: z.lowerBound), b = plat.distance(from: plat.startIndex, to: z.upperBound); var c = Array(bp); c.replaceSubrange(a..<b, with: Array(h[2])); let y = String(c); if Calcul.rezolva(y) ?? Probleme.rezolva(y) != nil { return y }
            }
        }
        guard let g = Calcul.gaseste(#"^(?:si|dar|iar|dar daca|si daca)?\s*(?:(?:e|sunt|ar fi|am|are|au|daca|pentru|la|cu|din|pe|de|in|costa|x ?=|merg|punctul|x)(?:\s+|(?=-?\d)))*(-?\#(N)) ?(.*)$"#, t), t.hasPrefix("si") || t.hasPrefix("dar") || t.hasPrefix("iar") || t.hasPrefix("pentru") || t.hasPrefix("la ") || t.hasPrefix("cu "), t.split(separator: " ").count <= 7 else { return nil }
        let m = Probleme.Problema(baza).m, n = Probleme.Problema(q).m; guard let nou = n.first, !m.isEmpty else { return nil }
        let i = m.lastIndex { !nou.simbol.isEmpty && ($0.simbol == nou.simbol || !nou.fel.isEmpty && $0.fel == nou.fel) } ?? (g[2].isEmpty ? m.count - 1 : nil)
        guard let i else { return nil }
        let brut = Probleme.Problema(baza).brut as NSString, r = brut.range(of: N, options: .regularExpression, range: NSRange(location: m[i].loc, length: brut.length - m[i].loc))
        guard r.location == m[i].loc else { return nil }
        let semn = r.location > 0 && brut.substring(with: NSRange(location: r.location - 1, length: 1)) == "-" && (r.location < 2 || [" ", "="].contains(brut.substring(with: NSRange(location: r.location - 2, length: 1))))
        let s = brut.replacingCharacters(in: semn ? NSRange(location: r.location - 1, length: r.length + 1) : r, with: g[1]); return Calcul.rezolva(s) ?? Probleme.rezolva(s) != nil ? s : nil
    }

    static func materia(_ t: String) -> String? {
        let scurte: [(String, String)] = [("mate", "Matematică"), ("info", "Informatică"), ("bio", "Biologie"), ("geogra", "Geografie"), ("geo", "Geografie"), ("roman", "Limba și literatura română"), ("engl", "Limba engleză"), ("franc", "Limba franceză"), ("civic", "Educație civică"), ("psiho", "Psihologie")]
        let c = t.split(separator: " ").map(String.init)
        for m in Interfata.materii.keys.sorted() where !m.contains(" ") { let r = Text.radacina(Text.cuvinte(m)[0]); if c.contains(where: { Text.radacina($0) == r }) { return m } }
        for (s, m) in scurte where c.contains(where: { $0 == s || s.count > 3 && $0.hasPrefix(s) }) { return m }
        return nil
    }
    /// „Am test la istorie mâine și doar 2 ore”: un plan pe timpul care a rămas.
    static func plan(_ q: String, _ t: String, in c: Cautare) -> Raspuns? {
        func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        guard are(#"\b(?:test|teza|examen|examenul|bac|bacul|bacalaureat|evaluare|evaluarea|lucrare|extemporal|teste)\b"#), are(#"\b(?:am|dau|avem|vine|trebuie sa (?:invat|ma pregatesc)|cum (?:sa )?(?:invat|ma pregatesc)|sa ma pregatesc|vreau sa invat)\b"#), are(#"vreau sa invat"#) || are(#"\b(?:maine|poimaine|azi|astazi|peste|saptamana|luni|marti|miercuri|joi|vineri|ore|ora|zile|minute)\b"#), !are(#"\b(?:note|nota|media)\b"#) else { return nil }
        let m = materia(t), N = #"(\d+|o|doua|trei|patru|cinci)"#
        let ore = Calcul.gaseste("\\b\(N) (?:de )?(?:ore|ora)\\b", t).flatMap { Probleme.cuvantNumar($0[1]) } ?? Calcul.gaseste("\\b(\\d+) (?:de )?minute\\b", t).flatMap { Double($0[1]) }.map { $0 / 60 }
        let zile = Calcul.gaseste("\\b\(N) (?:de )?(zile|saptamani|luni|saptamana|luna)\\b", t).flatMap { g in Probleme.cuvantNumar(g[1]).map { $0 * (g[2].hasPrefix("s") ? 7 : g[2].hasPrefix("l") ? 30 : 1) } }
        var l: [String]
        if let ore, (zile ?? 1) <= 1 || zile == nil {
            let min = ore * 60; func x(_ p: Double) -> String { Probleme.durata((min * p / 5).rounded(.up) * 5 * 60) }
            l = ["Ai \(Probleme.durata(min * 60)). Un plan realist:", "1. \(x(0.1)): scrii lista capitolelor și le bifezi pe cele știute.", "2. \(x(0.4)): citești „Pe scurt” și „Definiții” doar la cele neștiute, cele mai mari întâi.", "3. \(x(0.35)): faci exerciții sau quiz, fără să te uiți în lecție.", "4. \(x(0.1)): refaci ce ai greșit. Restul e pauză."]
            if ore < 4 { l.append("Nu încerca totul: mai bine trei capitole stăpânite decât zece răsfoite. Dormi.") }
        } else {
            l = ["Plan\(zile.map { " pe \(Probleme.s($0)) zile" } ?? ""):", "1. Azi: lista capitolelor, împărțită în știute, pe jumătate și neștiute.", "2. Zilele următoare: 1-2 capitole pe zi. Citești, apoi faci quiz fără lecție.", "3. A doua zi repeți întâi greșelile de ieri, cu flashcarduri.", "4. Ultima zi: doar recapitulare și un subiect întreg cu ceasul în față."]
        }
        l.append(m == nil ? "La ce materie e testul și din ce capitol?" : "Spune-mi capitolul și începem cu el.")
        var v = Set<String>(); let fise = m.map { m in c.pachete.filter { !$0.enciclopedie }.flatMap { p in ((try? p.clase(materie: m)) ?? []).flatMap { k in ((try? p.capitole(materie: m, clasa: k)) ?? []).compactMap { x in v.insert(x).inserted ? (try? p.documente(materie: m, clasa: k, capitol: x))?.first : nil } } } } ?? []
        return .mesaj(l.joined(separator: "\n"), apropiate: Array(fise.prefix(4)))
    }
    /// „Messi sau Ronaldo?”: două nume și nicio altă întrebare. Se spune ce se știe despre fiecare, fără verdict.
    static func alegere(_ q: String, in c: Cautare) -> Raspuns? {
        guard let g = Calcul.gaseste(#"^\s*(?:[Cc]ine e mai bun\W+|[Cc]e e mai bun\W+)?(\p{Lu}[\p{L}\d+#.]*(?: \p{Lu}[\p{L}\d]*){0,2}) (?:sau|ori|vs\.?) (\p{Lu}[\p{L}\d+#.]*(?: \p{Lu}[\p{L}\d]*){0,2})\s*\??\s*$"#, q) else { return nil }
        let r = [g[1], g[2]].map { n in (n, c.cauta("Ce este \(n)?").gasite.first { Text.pomeneste(Text.cuvinte(n).map(Text.radacina), $0.pasaj.fisa.titlu) }) }
        guard r.contains(where: { $0.1 != nil }) else { return nil }
        let l = r.map { n, x in "\(n): " + (x.map { Asamblare.scurteaza($0.pasaj.text, 190) } ?? "nu am un text despre asta.") }
        return .mesaj("Nu există un singur răspuns corect; depinde ce compari.\n" + l.joined(separator: "\n") + "\nSpune-mi un criteriu și caut mai exact.", apropiate: r.compactMap { $0.1?.pasaj.fisa })
    }
}

/// Situațiile în care întâi se sună la 112. Se recunosc după felul în care vorbește cineva aflat în necaz, nu după o definiție cerută.
public enum Urgente {
    public static let materie = "Viața de zi cu zi"
    static let medical = #"\b(?:am|are|simt|simte|ma|il|o|mi|i)\b.*\b(?:dure\w*|doare|apas\w*|strang\w*|gheara)\b.*\bpiept\w*|\bpiept\w*\b.*\bdoare\b|\b(?:respir\w*|respir)\b (?:foarte )?greu|\bnu (?:mai )?(?:pot|poate) (?:sa )?respir\w*|\bnu (?:mai )?respir\w*|\bnu (?:mai )?(?:are puls|raspunde (?:la|cand)|isi revine)|\b(?:a lesinat|e inconstient\w*|este inconstient\w*|si a pierdut cunostinta|a cazut si nu)\b|\bsanger\w+ (?:mult|puternic|tare|abundent)|\bnu se opreste (?:sangele|sangerarea|din sangerat)|\b(?:are|face) (?:convulsii|o criza de epilepsie)|\b(?:gura|fata) (?:ii |i )?(?:e |este |s a )?(?:stramb\w*|cazut\w*)|\bvorbeste (?:dintr o data )?(?:incurcat|impleticit)|\b(?:a (?:inghitit|baut)|am (?:inghitit|baut)) (?:\w+ )?(?:clor|detergent|inalbitor|otrava|soda|antigel|medicamente|pastile|baterie|o baterie)|\bs a (?:electrocutat|curentat|inecat)|\bi s a umflat (?:limba|gatul|fata)|\bse ineaca\b"#
    static let suflet = #"\b(?:vreau|as vrea|imi vine) sa (?:mor|ma omor|ma sinucid|nu mai traiesc|imi fac rau|mi fac rau)\b|\bma gandesc la (?:sinucidere|moarte)\b|\bnu mai vreau sa traiesc\b"#
    static let casa = #"\b(?:miroase|mirosul|miros) (?:tare |puternic )?(?:a|de) (?:gaz|gaze)\b|\b(?:a luat foc|ia foc|au luat foc)\b|\barde (?:ceva|casa|blocul|bucataria|camera|apartamentul|masina|priza|tigaia|uleiul|perdeaua|hota|pubela)\b|\be (?:un )?incendiu\b|\bs a aprins\b|\bfum (?:in|din) (?:casa|bloc|camera|priza|bucatarie)"#

    static let accident = #"\b(?:m am|mi am|mi a|mi s a|ne am|ti ai|si a|s a|fratele|sora|mama|tata|bunic\w*|coleg\w*|prieten\w*|copilul)\b.*\b(?:rupt|taiat|ars|oparit|fript|varsat|inghitit|lovit|cazut|scrantit|luxat|intepat|muscat|zgariat|curentat)\b(?! (?:zidul|imperiul|guvernul))|\b(?:ce (?:sa |trebuie sa |ar trebui sa )?(?:fac|faci|facem|pun)|cum (?:sa )?(?:opresc|oprim|ma adapostesc|ma protejez|ma feresc|procedez|ajut))\b.*\b(?:cutremur\w*|inundati\w*|incendi\w*|furtun\w*|trasn\w*|fulger\w*|sanger\w*|arsur\w*|entors\w*|fractur\w*|intepatur\w*|lesin\w*|inec\w*|otravi\w*|gaz|gaze|gazul)\b|\b(?:imi |ii )?(?:curge|tasneste) sange\w*|\bma (?:doare|ustura)\b"#

    /// Un simptom obișnuit: fără diagnostic, dar cu semnele la care nu se mai așteaptă.
    static let simptom = #"\bma (?:doare|dor|ia cu)\b|\b(?:am|are|fac|face) (?:si )?(?:febra|ameteli|greata|frisoane|varsaturi|diaree|o durere|dureri|tuse|migrena)\b|\bmi e (?:greata|rau)\b|\bma simt rau\b|\bam ametit\b"#
    static let simptomGeneral = "Nu pot pune un diagnostic. Odihnește-te, bea apă și spune-i unui adult sau medicului de familie dacă nu trece într-o zi, două.\nSună la 112 dacă durerea e bruscă și foarte puternică, respiri greu, ai gâtul înțepenit, ești confuz, leșini, nu îți simți o parte a corpului sau febra trece de 39,5 °C și nu scade.\nNu lua medicamente fără să întrebi un medic sau un farmacist."

    static func raspunde(_ q: String, in c: Cautare) -> Raspuns? {
        let t = Text.cuvinte(q).joined(separator: " "); func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        if are(suflet) { return .mesaj("Îmi pare rău că treci prin asta. Nu ești singur și nu trebuie să rezolvi asta acum, de unul singur.\nDacă ești în pericol, sună la 112. Până la 18 ani poți suna gratuit, oricând, la Telefonul Copilului: 116 111.\nSpune chiar acum unui om în care ai încredere: „Nu sunt bine, stai cu mine.”", apropiate: []) }
        let med = are(medical), foc = are(casa)
        if !med, !foc, are(accident) {   // necaz fără pericol imediat: răspunsul se caută doar între lecțiile practice
            var r = c.cauta(q, materie: materie, praguri: 0.25)
            // „în caz de cutremur”, „dacă sângerează”: rămâne doar pericolul
            if r.gasite.isEmpty, let g = Calcul.gaseste(#"\b(cutremur|inundati|incendi|furtun|trasn|fulger|sanger|arsur|entors|fractur|intepatur|lesin|inec|otravi|gaz)\w*"#, t) {
                let nume = ["inundati": "inundație", "incendi": "incendiu", "furtun": "furtună", "trasn": "trăsnet", "sanger": "opresc o sângerare", "arsur": "arsură", "entors": "entorsă", "fractur": "fractură", "intepatur": "înțepătură", "inec": "înec cu mâncare", "otravi": "otrăvire"]
                r = c.cauta(nume[g[1]] ?? g[1], materie: materie, praguri: 0.25)
            }
            guard let p = r.gasite.first else { return are(simptom) ? .mesaj(simptomGeneral, apropiate: r.apropiate) : nil }
            return .gasit(r, extras: Asamblare.complet(q, p, in: c))
        }
        guard med || foc else { return are(simptom) && !are(#"^(?:ce (?:e|este|inseamna)|definitia|cauzele|de ce|cate|care)\b"#) ? .mesaj(simptomGeneral, apropiate: []) : nil }
        guard !are(#"^(?:ce (?:e|este|inseamna)|definitia|cauzele|de ce)\b"#) else { return nil }
        let sus = med ? "Sună acum la 112 și spune ce se întâmplă și unde ești. Nu pot pune un diagnostic." : "Ieși la aer și sună la 112 de afară."
        // lecțiile practice și cele de prim ajutor răspund amândouă; câștigă cea care se potrivește mai bine
        let doua = [materie, "Medicină"].map { c.cauta(q, materie: $0, praguri: 0.25) }
        let r = !med || (doua[0].gasite.first?.scor ?? 0) >= (doua[1].gasite.first?.scor ?? 0) ? doua[0] : doua[1]
        guard let p = r.gasite.first?.pasaj else { return .mesaj(sus, apropiate: r.apropiate) }
        let pasi = c.document(p).first { $0.titlu == "Ce faci" || $0.titlu == "Exemplu rezolvat" } ?? p
        // la foc, pasul potrivit cu ce arde vine înaintea celorlalți: capacul pe tigaie nu așteaptă
        return .gasit(r, extras: p.fisa.titlu.hasPrefix("Foc ") ? potriviti(q, pasi.text, sus) : sus + "\n" + pasi.text)
    }

    /// Pasul care pomenește ce e în întrebare, apoi îndemnul general, apoi restul pașilor.
    static func potriviti(_ q: String, _ pasi: String, _ sus: String) -> String {
        let c = Set(Text.cuvinte(q).filter { !Text.goale.contains($0) }.flatMap(Text.variante)), p = pasi.split(separator: "\n").map(String.init)
        let n = p.map { Set(Text.cuvinte($0).map(Text.radacina)).intersection(c).count }
        guard let m = n.max(), m > 0, let i = n.firstIndex(of: m) else { return sus + "\n" + pasi }
        func gol(_ s: String) -> String { s.replacingOccurrences(of: #"^\d+\. "#, with: "", options: .regularExpression) }
        return ([gol(p[i]), sus] + p.indices.filter { $0 != i }.map { gol(p[$0]) }).joined(separator: "\n")
    }
}

extension Asamblare {
    static func scurteaza(_ s: String, _ n: Int) -> String {
        let t = s.replacingOccurrences(of: #"\s*\([^()]*\)"#, with: "", options: .regularExpression)
        guard t.count > n else { return t }; let p = t.prefix(n); return (p.lastIndex(of: " ").map { String(p[..<$0]) } ?? String(p)) + "…"
    }
    /// Aceeași idee, mai puțin text și un exemplu concret.
    public static func simplu(_ p: Pasaj, _ toate: [Pasaj]) -> String {
        if let s = toate.first(where: { $0.titlu == "Mai simplu" }) { return s.text }
        guard p.fisa.tip == .lectie else { let x = Text.propozitii((toate.first ?? p).text); return x.prefix(2).map { scurteaza($0, 170) }.joined(separator: " ") }
        let prim = scurteaza(Text.propozitii((toate.first { $0.titlu == "Pe scurt" } ?? p).text).first ?? p.text, 200)
        guard let e = toate.first(where: { $0.titlu == "Exemplu rezolvat" }) else { return prim }
        var l: [String] = [], n = 0; for x in e.text.split(separator: "\n").map(String.init) { if n > 0, n + x.count > 260 { break }; l.append(x); n += x.count }
        return "Pe scurt: \(prim)\n\nUn exemplu: " + l.joined(separator: "\n")
    }
    /// „Detalii”: pasajul întreg, apoi definițiile, dacă pasajul era doar rezumatul.
    public static func detalii(_ p: Pasaj, _ toate: [Pasaj]) -> String {
        guard p.fisa.tip == .lectie else { return p.text }
        let s = ["Pe scurt", "Definiții", "Formule", "Cronologie"].compactMap { t in toate.first { $0.titlu == t && $0.nr != p.nr } }
        return ([p.text] + s.prefix(2).map { "\($0.titlu)\n\($0.text)" }).joined(separator: "\n\n")
    }
}

/// Ce știe robotul despre sine și ce știe ceasul: ora, data, ziua.
public enum Robot {
    static let lunile = ["ianuarie", "februarie", "martie", "aprilie", "mai", "iunie", "iulie", "august", "septembrie", "octombrie", "noiembrie", "decembrie"]
    static func raspunde(_ q: String, acum: Date) -> String? {
        let t = Text.cuvinte(q).joined(separator: " ").replacingOccurrences(of: #"^(?:dar|si|iar|spune mi|zi mi) "#, with: "", options: .regularExpression); func are(_ r: String) -> Bool { t.range(of: r, options: .regularExpression) != nil }
        guard t.count < 60 else { return nil }
        if are(#"^(?:cum te (?:cheama|numesti)|cine esti(?: tu)?|ce esti(?: tu)?|care e numele tau|esti (?:un )?(?:om|robot|ai|chatgpt|siri)|esti real)$"#) { return "Sunt Asistentul de pe ceasul tău, un program. Răspund din lecțiile și articolele salvate aici, fără internet." }
        if are(#"^(?:cine (?:te a|t a) (?:facut|creat|programat|inventat|construit)|de unde (?:stii|iei informatiile|ai informatiile))\b"#) { return "Sunt un program făcut pentru acest ceas. Răspund din lecții scrise pentru aplicație, din legi și din Wikipedia, iar sursa o vezi sub fiecare răspuns." }
        if are(#"^(?:ce (?:poti|stii) (?:sa )?(?:face|faci|sa faci|raspunzi)?|cu ce ma poti ajuta|la ce esti bun|ajutor|help)$"#) { return "Pot să explic lecții de clasa a V-a până la facultate, să rezolv calcule și probleme, să caut în legi și în enciclopedie, să fac quizuri și flashcarduri. Totul fără internet.\nNu știu știri, vreme, prețuri de azi sau lucruri despre tine." }
        if are(#"^(?:salut|buna|hei|noroc|servus|hello|hi|buna (?:ziua|dimineata|seara)|salutare|ceau|ciao)$"#) { return "Salut! Ce vrei să afli?" }
        if are(#"^(?:multumesc|mersi|merci|ms|multam|thanks)(?: mult| frumos)?$"#) { return "Cu plăcere!" }
        if are(#"^(?:pa|la revedere|noapte buna|pe curand)$"#) { return "Pe curând!" }
        if are(#"^(?:ce (?:mai )?faci|cum esti|esti bine)$"#) { return "Sunt gata de întrebări. Cu ce te ajut?" }
        var k = Calendar(identifier: .gregorian); k.timeZone = .current
        func data(_ z: Int) -> String { let d = k.date(byAdding: .day, value: z, to: acum) ?? acum, x = k.dateComponents([.day, .month, .year, .weekday], from: d); return "\(Probleme.saptamanaRo[(x.weekday! + 5) % 7]), \(x.day!) \(lunile[x.month! - 1]) \(x.year!)" }
        if are(#"^(?:cat e(?:ste)? (?:ceasul|ora)|ce ora (?:e|este)(?: acum)?|ora exacta)$"#) { let x = k.dateComponents([.hour, .minute], from: acum); return "Este ora \(x.hour!):" + String(format: "%02d", x.minute!) + ", după ceas." }
        if are(#"^(?:in )?ce (?:zi|data) (?:e|este|suntem)(?: (?:azi|astazi|acum))?$|^(?:azi|astazi) ce (?:zi|data) (?:e|este)$|^in cat suntem(?: (?:azi|astazi))?$"#) { return "Azi este \(data(0))." }
        if are(#"^ce (?:zi|data) (?:e|este|va fi) maine$|^maine ce (?:zi|data) (?:e|este)$"#) { return "Mâine este \(data(1))." }
        if are(#"^ce (?:zi|data) a fost ieri$|^ieri ce (?:zi|data) a fost$"#) { return "Ieri a fost \(data(-1))." }
        if are(#"^(?:in )?ce an (?:suntem|e|este)(?: (?:acum|azi))?$"#) { return "Suntem în \(k.component(.year, from: acum))." }
        if are(#"^(?:in )?ce luna (?:suntem|e|este)(?: (?:acum|azi))?$"#) { return "Suntem în \(lunile[k.component(.month, from: acum) - 1])." }
        return nil
    }
}
