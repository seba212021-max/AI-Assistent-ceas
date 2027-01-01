import Foundation

/// Întrebări despre cuvinte: înțeles, sinonime, plural, gen, traducere. Răspunsul vine din Wikționar, nu din căutarea generală.
extension Cautare {
    enum Cerere: Equatable { case inteles, sinonime, antonime, plural, fel, traducere(String), invers(String?), nume(String) }
    static let limbiDictionar = ["engleza": "engleză", "franceza": "franceză", "germana": "germană", "nemteste": "germană", "spaniola": "spaniolă", "italiana": "italiană", "latina": "latină", "englezeste": "engleză", "frantuzeste": "franceză"]

    /// Felul lucrului căutat după descriere și cum începe definiția lui în dicționar.
    static let clase: [(cere: String, spune: Set<String>)] = [
        ("studiu|stiint|ramur|disciplin", Set(["stiinta", "ramura", "disciplina", "studiul", "compartiment", "capitol", "specialitate"].map(Text.radacina))),
        ("aparat|instrument|dispozitiv|chesti|unealt|masin|obiect|lucru", Set(["aparat", "instrument", "dispozitiv", "unealta", "masina", "obiect"].map(Text.radacina))),
        ("medic|doctor|specialist", Set(["medic", "specialist", "doctor"].map(Text.radacina))),
        ("om|persoan|cel|cine|meseri", Set(["persoana", "om", "barbat", "lucrator", "muncitor", "savant", "mestesugar", "meserias"].map(Text.radacina))),
        ("fric|team|fobi", Set(["frica", "teama", "groaza", "fobie", "spaima"].map(Text.radacina)))]
    private func dupaDescriere(_ fel: String, _ rest: String) -> (Pasaj, String)? {
        guard let d = dictionar, let clasa = Cautare.clase.first(where: { Calcul.gaseste("^(?:\($0.cere))$", fel) != nil })?.spune else { return nil }
        let masoara = Set(["masoara", "inregistreaza", "arata", "indica", "studiaza", "studiul", "trateaza", "ocupa", "face", "vinde", "repara", "creste"].map(Text.radacina))
        let x = Text.cuvinte(rest).filter { !Text.goale.contains($0) }.map(Text.radacina).filter { !masoara.contains($0) }; guard !x.isEmpty, x.count <= 4 else { return nil }
        var bun: (Double, Pasaj, String)?
        try? d.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? LIMIT 1500", [.text(x.map { "\"\($0)\"" }.joined(separator: " AND "))]) { r in
            guard let y = try? d.pasaj(r.int(0)), y.titlu.isEmpty else { return true }
            for l in y.text.split(separator: "\n") where l.first?.isNumber ?? false {
                let w = Text.cuvinte(String(l).replacingOccurrences(of: #"\([^)]*\)"#, with: " ", options: .regularExpression)).filter { Int($0) == nil }.map(Text.radacina)
                guard x.allSatisfy(w.contains), w.prefix(2).contains(where: clasa.contains) else { continue }
                let n = Double(w.count) + (l.hasPrefix("1.") ? 0 : 4) + (l.contains("(înv.)") || l.contains("(reg.)") ? 8 : 0)
                if n < (bun?.0 ?? 26) { bun = (n, y, String(l.drop { $0.isNumber || $0 == "." || $0 == " " })) }
            }
            return true
        }
        // „medicul de inimă”: știința inimii e cardiologia, deci medicul e cardiologul
        if bun == nil, Calcul.gaseste("^(?:medic|doctor|specialist)$", fel) != nil, let s = dupaDescriere("studiu", rest), s.0.fisa.titlu.hasSuffix("logie"), let p = fisaCuvant(String(s.0.fisa.titlu.dropLast(2))) {
            return (p[0], "\(p[0].fisa.titlu.prefix(1).uppercased() + p[0].fisa.titlu.dropFirst()): \(p[0].text.split(separator: "\n").last ?? ""). \(s.1)")
        }
        return bun.map { ($0.1, "\($0.1.fisa.titlu.prefix(1).uppercased() + $0.1.fisa.titlu.dropFirst()): \($0.2)") }
    }

    /// Ce se cere și despre ce cuvânt, cu diacriticele scrise de utilizator.
    /// Perechi de antonime uzuale, pentru cuvintele la care dicționarul nu le dă.
    static let opuse: [String: String] = {
        var r: [String: String] = [:]
        for g in ["bun/rău", "mare/mic", "înalt/scund", "lung/scurt", "lat/îngust", "gros/subțire", "greu/ușor", "tare/moale", "cald/rece", "fierbinte/înghețat", "nou/vechi", "tânăr/bătrân", "frumos/urât", "deștept/prost", "inteligent/prost", "harnic/leneș", "curajos/laș", "curajos/fricos", "generos/zgârcit", "darnic/avar", "vesel/trist", "fericit/nefericit", "bogat/sărac", "plin/gol", "curat/murdar", "uscat/ud", "umed/uscat", "repede/încet", "rapid/lent", "devreme/târziu", "aproape/departe", "sus/jos", "înainte/înapoi", "înăuntru/afară", "deschis/închis", "aprins/stins", "început/sfârșit", "intrare/ieșire", "a urca/a coborî", "a intra/a ieși", "a deschide/a închide", "a începe/a termina", "a câștiga/a pierde", "a cumpăra/a vinde", "a da/a lua", "a iubi/a urî", "a râde/a plânge", "a construi/a dărâma", "a aprinde/a stinge", "a crește/a scădea", "a aduna/a scădea", "a înmulți/a împărți", "prieten/dușman", "pace/război", "zi/noapte", "lumină/întuneric", "viață/moarte", "adevăr/minciună", "dragoste/ură", "bucurie/tristețe", "curaj/teamă", "putere/slăbiciune", "bogăție/sărăcie", "victorie/înfrângere", "succes/eșec", "noroc/ghinion", "ordine/dezordine", "liniște/zgomot", "gălăgios/liniștit", "calm/agitat", "răbdător/nerăbdător", "politicos/obraznic", "modest/îngâmfat", "modest/lăudăros", "sincer/mincinos", "cinstit/necinstit", "sincer/fals", "adevărat/fals", "corect/greșit", "drept/strâmb", "simplu/complicat", "ușor/dificil", "clar/neclar", "limpede/tulbure", "dulce/amar", "sărat/nesărat", "viu/mort", "sănătos/bolnav", "puternic/slab", "gras/slab", "adânc/superficial", "ascuțit/bont", "neted/aspru", "des/rar", "mult/puțin", "tot/nimic", "mereu/niciodată", "primul/ultimul", "maxim/minim", "pozitiv/negativ", "activ/pasiv", "static/dinamic", "concret/abstract", "optimist/pesimist", "egoist/altruist", "ospitalier/neospitalier", "ieftin/scump", "interior/exterior", "intern/extern", "nord/sud", "est/vest", "stânga/dreapta", "permis/interzis", "obligatoriu/facultativ", "legal/ilegal", "moral/imoral", "vizibil/invizibil", "posibil/imposibil", "atent/neatent", "ordonat/dezordonat", "recunoscător/nerecunoscător", "încrezător/neîncrezător", "sigur/nesigur", "celebru/necunoscut", "efemer/etern", "trecător/veșnic", "a uita/a-și aminti", "a accepta/a refuza", "a permite/a interzice", "a lăuda/a critica", "a apropia/a îndepărta", "a uni/a despărți", "a ataca/a apăra", "a respecta/a disprețui"] {
            let p = g.split(separator: "/").map(String.init)
            for (a, b) in [(p[0], p[1]), (p[1], p[0])] { let k = Text.faraDiacritice(a).lowercased(); for c in [k, k.hasPrefix("a ") ? String(k.dropFirst(2)) : k] where !(r[c]?.components(separatedBy: ", ").contains(b) ?? false) { r[c] = r[c].map { $0 + ", " + b } ?? b } }
        }
        return r
    }()
    static func despreCuvant(_ q: String) -> (cerere: Cerere, cuvant: String)? {
        let t = Text.cuvinte(Text.faraRugaminte(q)).joined(separator: " "), al = #"(?:(?:pentru|la|al|a|ale|ai|lui|de|cu|cuvantului|cuvantul|cuvintele|termenului|verbului|substantivului|adjectivului) )*"#
        let da = #"^(?:(?:care|ce|cum|da|dami|zi|vreau|stii|gaseste)(?: mi)?(?: e| este| sunt| ii| i| se spune)?(?: un| niste| cateva| doua| trei| \d+)? )?"#, limbi = limbiDictionar.keys.sorted().joined(separator: "|")
        func original(_ x: String) -> String {   // „casa” sau „casă”: contează ce a scris omul
            let l = q.lowercased().split { !$0.isLetter && $0 != "-" }.map(String.init)
            return x.split(separator: " ").map { w in l.last { Text.cuvinte($0).joined(separator: " ") == w } ?? String(w) }.joined(separator: " ")
        }
        func scurt(_ x: String) -> Bool { x.split(separator: " ").count <= 3 }
        if let g = Calcul.gaseste(da + "(?:sinonim(?:ul|e|ele)?|(?:alt|un alt|alte) cuv(?:ant|inte)|(?:un )?cuvant(?:ul)? (?:asemanator|apropiat|similar|cu acelasi (?:sens|inteles)|cu sens asemanator)|cum altfel (?:pot |as putea |se poate )?(?:spun|spune|zic|zice|sa spun|sa zic)(?: la)?)(?: ca)? " + al + "(.+)$", t), scurt(g[1]) { return (.sinonime, original(g[1])) }
        if let g = Calcul.gaseste(da + "(?:antonim(?:ul|e|ele)?|opusul|contrarul|contrariul|inversul|cuvantul opus|cuvant opus|cuvantul contrar|cuvant contrar) " + al + "(.+)$", t), scurt(g[1]) { return (.antonime, original(g[1])) }
        if let g = Calcul.gaseste(da + "pluralul " + al + "(.+)$", t) ?? Calcul.gaseste("^(?:cum (?:se (?:spune|zice|scrie)|e|este|face) )?(?:la plural )?(.+?) la plural$", t) ?? Calcul.gaseste("^cum (?:se (?:spune|zice|scrie)|e|este|face) la plural " + al + "(.+)$", t), scurt(g[1]) { return (.plural, original(g[1])) }
        if let g = Calcul.gaseste("^ce (?:parte de vorbire|gen|fel de cuvant) (?:e|este|are|i)(?: cuvantul| substantivul)? (.+)$", t), scurt(g[1]) { return (.fel, original(g[1])) }
        if let g = Calcul.gaseste("^(?:cum (?:se |as |sa )?(?:spune|zice|zici|spui|spun|zic|traduce|traduc|scrie)(?: la)?|tradu|traducerea|ce inseamna) (.+?) (?:in|pe) (?:limba )?(\(limbi))$", t), scurt(g[1]), let l = limbiDictionar[g[2]] { return (.traducere(l), original(g[1])) }
        if let g = Calcul.gaseste("^(?:ce inseamna|tradu|traducerea lui) (.+?)(?: din (?:limba )?(\(limbi)))?(?: in (?:limba )?(?:romana|romaneste))$", t) ?? Calcul.gaseste("^(?:ce inseamna|tradu) (.+?) din (?:limba )?(\(limbi))$", t), scurt(g[1]) { return (.invers(g.count > 2 ? limbiDictionar[g[2]] : nil), original(g[1])) }
        // întrebarea pe dos: „cum se numește studiul păsărilor”, „cum îi zice aparatului care măsoară presiunea”
        if let g = Calcul.gaseste("^(?:cum (?:se (?:numeste|cheama)|ii (?:zice|spune)|se (?:zice|spune) la)|care (?:e|este) numele(?: pentru)?|ce nume are) (?:un |o |o |cel |cea )?(\(clase.map(\.cere).joined(separator: "|")))\\w* (.+)$", t) { return (.nume(g[1]), g[2]) }
        if let g = Calcul.gaseste("^(?:ce (?:inseamna|vrea sa (?:zica|spuna|insemne)|semnifica)|(?:definitia|sensul|intelesul|semnificatia)(?: (?:cuvantului|termenului|lui|pentru))+|explica cuvantul|ce e cuvantul)(?: cuvantul| termenul| ca)?(?: a| un| o| sa fii)? (.+)$", t), scurt(g[1]) { return (.inteles, original(g[1])) }
        return nil
    }

    /// Fișa cuvântului; o formă („casa”, „mergi”) duce la cuvântul de bază când se cer sinonime sau traduceri.
    private func fisaCuvant(_ w: String) -> [Pasaj]? {
        guard let d = dictionar else { return nil }
        let norm = Text.cuvinte(w).joined(separator: " "), id = (try? d.sql.unul("SELECT id FROM document WHERE cheie = ?", [.text("dex/" + w)]) { $0.int(0) }) ?? nil
        guard let doc = id ?? d.intocmai(norm).first ?? (norm.count > 4 ? d.numit(Text.radacina(norm)).first : nil), let p = try? d.pasaje(doc: doc), !p.isEmpty else { return nil }
        return p
    }
    private func deBaza(_ p: [Pasaj]) -> [Pasaj]? {
        guard let g = Calcul.gaseste(#"(?m)^1\. (?:.*\b)?form[aă]\b.* (?:pentru|al|a|lui|de la) (?:a )?([\p{L}-]+)\.?$"#, p[0].text) else { return nil }
        return fisaCuvant(g[1])
    }

    /// `doarSigur`: „ce înseamnă X” trece întâi prin lecții; aici ajunge ce nu e definit acolo.
    func cuvant(_ q: String) -> Raspuns? {
        guard dictionar != nil, let (cerere, w) = Cautare.despreCuvant(q) else { return nil }
        func gata(_ p: Pasaj, _ t: String) -> Raspuns { .gasit(Rezultat(gasite: [Gasit(pasaj: p, scor: 1.2, acoperire: 1)], aproape: [], apropiate: [], corecturi: [:], termeni: []), extras: t) }
        func nu(_ m: String) -> Raspuns { .necunoscut(apropiate: [], corecturi: [:], motiv: m) }
        func sectiune(_ p: [Pasaj], _ t: String) -> Pasaj? { p.first { $0.titlu == t } }
        switch cerere {
        case .inteles:
            guard let p = fisaCuvant(w) else { return nil }
            let l = p[0].text.split(separator: "\n").map(String.init), b = deBaza(p)
            var t = "„\(p[0].fisa.titlu)”: " + l.prefix(4).joined(separator: "\n")
            if let b, l.count <= 2 { t += "\n„\(b[0].fisa.titlu)”: " + b[0].text.split(separator: "\n").prefix(3).joined(separator: "\n") }
            return gata(b.map { $0[0] } ?? p[0], t)
        case .sinonime, .antonime:
            let nume = cerere == .sinonime ? "Sinonime" : "Antonime"
            guard let p = fisaCuvant(w) else { return nu("Cuvântul „\(w)” nu este în dicționar.") }
            if cerere == .antonime, sectiune(p, nume) == nil, let o = Cautare.opuse[Text.faraDiacritice(w).lowercased()] { return gata(p[0], "Antonime pentru „\(w)”: \(o).") }
            guard let s = sectiune(p, nume) ?? deBaza(p).flatMap({ sectiune($0, nume) }) else { return nu("Dicționarul nu dă \(nume.lowercased()) pentru „\(w)”.") }
            return gata(s, "\(nume) pentru „\(s.fisa.titlu)”: \(s.text)")
        case .plural:
            guard let p = fisaCuvant(w) else { return nu("Cuvântul „\(w)” nu este în dicționar.") }
            let b = p[0].text.contains("plural: ") ? p : deBaza(p) ?? p
            guard let g = Calcul.gaseste(#"plural: ([^.\n]+)\."#, b[0].text) else { return nu("Dicționarul nu dă pluralul pentru „\(w)”.") }
            return gata(b[0], "Pluralul de la „\(b[0].fisa.titlu)”: \(g[1]).")
        case .fel:
            guard let p = fisaCuvant(w) else { return nu("Cuvântul „\(w)” nu este în dicționar.") }
            let l = p[0].text.split(separator: "\n").map(String.init).filter { $0.range(of: #"^\d+\."#, options: .regularExpression) == nil }
            return gata(p[0], "„\(p[0].fisa.titlu)”: " + l.joined(separator: "\n"))
        case .traducere(let limba):
            guard let p = fisaCuvant(w), let s = sectiune(p, "Traduceri") ?? deBaza(p).flatMap({ sectiune($0, "Traduceri") }), let r = s.text.split(separator: "\n").first(where: { $0.hasPrefix(limba + ": ") }) else { return nu("Nu am traducerea cuvântului „\(w)” în \(limba).") }
            return gata(s, "„\(s.fisa.titlu)” în \(limba): \(r.dropFirst(limba.count + 2)).")
        case .nume(let fel): return dupaDescriere(fel, w).map { gata($0.0, $0.1) }
        case .invers(let limba):
            guard let d = dictionar else { return nil }
            var bun: [(Pasaj, String)] = []; let rad = Text.cuvinte(w).map { "\"\(Text.radacina($0))\"" }.joined(separator: " AND "), norm = Text.cuvinte(w).joined(separator: " ")
            try? d.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? LIMIT 400", [.text(rad)]) { r in
                if let y = try? d.pasaj(r.int(0)), y.titlu == "Traduceri" { for l in y.text.split(separator: "\n") {
                    let k = l.components(separatedBy: ": "); guard k.count == 2, limba == nil ? ["engleză", "franceză"].contains(k[0]) : k[0] == limba else { continue }
                    if let i = k[1].components(separatedBy: ", ").firstIndex(where: { Text.cuvinte($0).joined(separator: " ") == norm }) { if i == 0 { bun.insert((y, k[0]), at: 0) } else { bun.append((y, k[0])) } }
                } }
                return bun.count < 6
            }
            guard let x = bun.first else { return nu("Nu am cuvântul „\(w)” în dicționar.") }
            return gata(x.0, "„\(w)” (\(x.1)) înseamnă: " + bun.filter { $0.1 == x.1 }.map { $0.0.fisa.titlu }.prefix(4).joined(separator: ", ") + ".")
        }
    }
}
