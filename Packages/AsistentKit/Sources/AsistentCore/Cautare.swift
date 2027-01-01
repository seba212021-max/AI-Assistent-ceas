import Foundation

public struct Gasit: Sendable, Identifiable {
    public var id: String { pasaj.id }
    public let pasaj: Pasaj
    public let scor: Double          // 0...~2; peste prag înseamnă relevant
    public let acoperire: Double     // cât din întrebare apare în pasaj și în titlu, ponderat după raritate
    var lipsa: [(String, Double)] = []   // cuvintele din întrebare care nu apar deloc în pasaj, cu greutatea lor
    public init(pasaj: Pasaj, scor: Double, acoperire: Double) { self.pasaj = pasaj; self.scor = scor; self.acoperire = acoperire }
}

public struct Rezultat: Sendable {
    public var gasite: [Gasit]               // relevante, în ordine
    public var aproape: [Gasit] = []         // sub prag, dar destul de aproape cât să fie arătate cu avertisment
    public var apropiate: [FisaDocument]     // subiecte de arătat când nu există răspuns
    public var corecturi: [String: String]   // cuvânt scris greșit → termenul folosit
    public var termeni: [String]
    var larg: [Gasit] = []   // și cele de sub primele cinci: propoziția care răspunde poate fi mai jos
    var ponderi: [(forme: Set<String>, pondere: Double, original: String)] = []   // cuvintele cu sens ale întrebării și cât cântăresc
    public var relevant: Bool { !gasite.isEmpty }
}

/// Caută în toate pachetele deschise și pune rezultatele pe aceeași scară.
public final class Cautare {
    public private(set) var pachete: [Pachet] = []
    /// Dicționarul nu intră în căutarea generală: 98.000 de cuvinte s-ar potrivi din întâmplare cu orice.
    public private(set) var dictionar: Pachet?
    var memoForme: [String: Forma?] = [:], memoPerechi: [String: Double] = [:], memoCandidati: [String: [(String, Double, Double)]] = [:]   // Tastare.swift
    public var toate: [Pachet] { pachete + (dictionar.map { [$0] } ?? []) }
    /// Sub acest scor aplicația spune „Nu am informația asta”. Ales pe setul de test (vezi Evaluare/).
    public var prag = 0.62
    /// Enciclopedia are de o mie de ori mai multe pasaje, deci mai multe potriviri din întâmplare.
    public var pragArticol = 0.72
    /// Lecțiile „Viața de zi cu zi” folosesc cuvinte obișnuite (telefon, sun, fac), deci cer o potrivire mai bună.
    public var pragPractic = 0.72

    /// Între aceste valori și prag, textul se arată cu „Nu am un răspuns sigur”.
    static let pragAproape = 0.42, acoperireAproape = 0.58
    static let enciclopedie = 0.7   // lecția bate articolul la potriviri apropiate
    static let minimExact = 0.35   // cât din întrebare trebuie să se potrivească exact ca vecinii să conteze
    static let gimnaziu = 0.96     // la subiecte predate de două ori, lecția de liceu e mai completă
    static let increderea = 0.9   // cât contează un cuvânt cu sens apropiat
    static let putereFundal = Float(1)

    public init(_ p: [Pachet] = []) { pune(p) }

    /// Pachetele de noutăți ascund în celelalte documentele pe care le înlocuiesc.
    public func pune(_ toate: [Pachet]) {
        let p = toate.filter { $0.id != "dictionar" }; dictionar = toate.first { $0.id == "dictionar" }
        pachete = p; memoForme = [:]; memoPerechi = [:]; memoCandidati = [:]
        for x in p { x.ascunse = [] }
        for nou in p where nou.id.hasPrefix("noutati") {
            guard let a = try? nou.chei(retrase: false), let b = try? nou.chei(retrase: true) else { continue }
            for vechi in p where vechi !== nou { try? vechi.ascunde(a + b) }
        }
    }

    struct Termen { var forme: [String]; var rude: [String] = []; var vecini: [(String, Double)] = []; var idf: Double; var df: Int; let original: String; var nume = false; var corectat = false }

    func df(_ t: String) -> Int {
        pachete.reduce(0) { $0 + ((try? $1.sql.unul("SELECT nr FROM vocab WHERE termen=?", [.text(t)]) { $0.int(0) }) ?? 0) }
    }

    /// Caută cel mai răspândit termen aflat la o greșeală distanță (literă lipsă, în plus, schimbată sau inversată).
    func corecteaza(_ t: String) -> String? {
        let c = Array(t.utf8)
        guard c.count >= 4, c.count <= 24, c.allSatisfy({ $0 >= 97 && $0 <= 122 }) else { return nil }
        var incercari = Set<[UInt8]>()
        for i in 0..<c.count { var x = c; x.remove(at: i); incercari.insert(x) }
        for i in 0..<(c.count - 1) { var x = c; x.swapAt(i, i + 1); incercari.insert(x) }
        for i in 0..<c.count { for l in UInt8(97)...122 { var x = c; x[i] = l; incercari.insert(x) } }
        for i in 0...c.count { for l in UInt8(97)...122 { var x = c; x.insert(l, at: i); incercari.insert(x) } }
        incercari.remove(c)
        var bun: (String, Double)?
        for x in incercari {
            let s = String(decoding: x, as: UTF8.self)
            let n = df(s)
            guard n > 0 else { continue }
            // prima literă e rar greșită
            guard x.first == c.first || c.count >= 8 else { continue }
            let v = Double(n) * (x.first == c.first ? 1 : 0.05)
            if v > (bun?.1 ?? 0) { bun = (s, v) }
        }
        return bun?.0
    }

    /// Cuvintele scrise cu majusculă în interiorul propoziției, fără diacritice.
    static func numeProprii(_ s: String) -> Set<String> {
        var r = Set<String>(), inceput = true
        for w in s.split(whereSeparator: { $0 == " " || $0.isNewline }) {
            if !inceput, let c = w.first(where: \.isLetter), c.isUppercase { r.formUnion(Text.cuvinte(String(w))) }
            inceput = w.last.map { ".!?:".contains($0) } ?? false
        }
        return r
    }

    /// Termenii din aceeași familie de cuvinte: raționalizez → raționalizare.
    func rude(_ rad: String, _ forme: [String]) -> [(String, Int)] {
        let f = Text.familie(rad)
        guard f.utf8.count >= 4 else { return [] }
        var r: [String: Int] = [:]
        for p in pachete {
            try? p.sql.ruleaza("SELECT termen, nr FROM vocab WHERE termen>=? AND termen<? LIMIT 400", [.text(f), .text(f + "{")]) {
                let t = $0.text(0)
                if t.utf8.count <= f.utf8.count + 6, !forme.contains(t), Text.familie(t) == f { r[t, default: 0] += $0.int(1) }
                return true
            }
        }
        return r.sorted { $0.value > $1.value }.prefix(8).map { ($0.key, $0.value) }
    }

    /// Termenii cu sens ai întrebării, corectați și ponderați după raritate.
    func pregateste(_ q: String) -> (termeni: [Termen], corecturi: [String: String]) {
        let nume = Cautare.numeProprii(q)
        // „un copil de 13 ani”: vârsta e un caz anume, lecția spune regula pe intervale
        // la fel clasa: „fracțiile pentru clasa a V-a”; iar „să fii cetățean” nu e o întrebare despre „fii”
        var faraVarsta = q.replacingOccurrences(of: #"(?i)\b(?:de|la|are|am|avea) \d{1,2} (?:de )?ani\b|\b(?:unul|una|altul|alta) de \d{1,2}\b|\b(?:pentru|la|de|din|în|in) (?:un elev (?:de|din) )?clasa a? ?(?:[ivx]+|\d{1,2})(?:-?a)?\b"#, with: " ", options: .regularExpression)
        if !q.contains("„"), !q.contains("\"") { faraVarsta = faraVarsta.replacingOccurrences(of: #"(?i)\b(?:să|sa) fii\b"#, with: " ", options: .regularExpression) }
        var cuv = Text.cuvinte(Text.cuFormule(faraVarsta.contains(where: \.isLetter) ? faraVarsta : q)).filter { !Text.goale.contains($0) }
        if Text.inEngleza(q) { cuv.removeAll(where: Text.goaleEngleza.contains) }
        if cuv.isEmpty { cuv = Text.cuvinte(q) }
        // „se scrie sau sau s-au?”: întrebarea e despre cratimă, iar cuvintele în sine sunt de legătură
        func are(_ r: String) -> Bool { q.range(of: r, options: [.regularExpression, .caseInsensitive]) != nil }
        let scriere = are(#"\b(?:scrie|scriu|corect)\b"#), parere = are(#"\bmai bun(?:[aăie])?\b"#)   // „cel mai bun telefon” cere o părere
        if scriere, are(#"\p{L}-\p{L}"#) { cuv.append("cratima") }
        if parere { cuv.append("bun") }
        // „niciun sau nici un”, „se spune mi-ar place”: întrebări despre cum e corect, făcute numai din cuvinte de legătură
        if are(#"^\W*(?:nici ?un|nici ?o)\W+(?:sau|ori)\b"#) { cuv = ["scrierea", "corecta", "niciun"] }
        else if are(#"\bse (?:spune|zice)\b.*\bsau\b"#) { cuv = ["greseli", "frecvente", "exprimare"] }
        // „cineva nu respiră”: „nu” nu se caută, dar aici schimbă tot; răspunsul trebuie să fie primul ajutor
        if are(#"\bnu (?:mai )?(?:respir|are puls|isi revine|își revine)"#) { cuv += ["prim", "ajutor", "resuscitare"] }
        let n = Double(max(1, pachete.reduce(0) { $0 + $1.pasaje }))
        // „pentru luni”, „de marți”: o zi anume, nu lunile anului
        let norm = Text.cuvinte(q), zile = Set(zip(norm, norm.dropFirst()).filter { ["pentru", "pe", "de"].contains($0.0) && Text.zile.contains($0.1) }.map(\.1))
        // „oprește la 90 km pe oră”: cifra e un caz anume, lecția explică regula
        let masurate = Set(zip(norm, norm.dropFirst()).filter { $0.0.allSatisfy(\.isNumber) && Text.unitati.contains($0.1) }.map(\.0))
        let fundal = pachete.first { !$0.fundal.isEmpty }?.fundal ?? [:]
        var r: [Termen] = [], corecturi: [String: String] = [:], vazute = Set<String>()
        for w in cuv.prefix(16) {
            let forme = Text.variante(w)
            guard vazute.insert(forme[0]).inserted else { continue }
            var cu = forme.map { ($0, df($0)) }
            if !cu.contains(where: { $0.1 > 0 }), !forme.contains(where: { fundal[$0] != nil }), rude(forme[0], forme).isEmpty, let c = corecteaza(forme[0]) { cu = [(c, df(c))]; corecturi[w] = c }
            let total = cu.reduce(0) { $0 + $1.1 }
            if (Text.momente.contains(w) && !scriere) || zile.contains(w) || parere && ["bun", "buna", "buni", "bune"].contains(w) { r.append(Termen(forme: ["\u{1}"], idf: 0.75 * log(1 + n), df: 0, original: w)); continue }
            let ru = rude(forme[0], forme) + (Text.sinonime[forme[0]] ?? []).filter { !forme.contains($0) }.map { ($0, df($0)) }.filter { $0.1 > 0 }
            let tot = total + ru.reduce(0) { $0 + $1.1 }
            var idf = log(1 + (n - min(Double(tot), n) + 0.5) / (Double(tot) + 0.5))
            // un cuvânt obișnuit în limbă („se întâmplă”) nu e un termen rar doar pentru că lecțiile nu îl folosesc
            if let f = forme.compactMap({ fundal[$0] }).min() { idf = min(idf, Double(pow(f, Cautare.putereFundal)) * log(1 + n)) }
            if Text.usoare.contains(w) || masurate.contains(w) { idf *= 0.35 }
            if nume.contains(w) { idf = max(idf, 0.6 * log(1 + n)) }
            let vec = nume.contains(w) || Text.usoare.contains(w) || w.contains(where: \.isNumber) ? [] : pachete.first { !$0.fundal.isEmpty }?.vecini(forme[0]) ?? []
            r.append(Termen(forme: cu.map(\.0), rude: ru.map(\.0), vecini: vec, idf: idf, df: tot, original: w, nume: nume.contains(w), corectat: corecturi[w] != nil))
        }
        if Text.deMoment(q), !r.contains(where: { $0.forme == ["\u{1}"] }) { r.append(Termen(forme: ["\u{1}"], idf: 0.75 * log(1 + n), df: 0, original: "")) }
        return (r, corecturi)
    }

    /// „Ce este X?”, „Cine a fost X?”: răspunsul e la începutul articolului sau în definițiile lecției.
    static func cereDefinitie(_ q: String) -> Bool {
        Text.faraDiacritice(q).range(of: #"^\W*(?:ce|cine)\s+(?:e|i|este|sunt|era|erau|a fost|au fost|inseamna)\b|^\W*ce-i\b|\bce inseamna\b|^\W*(?:defineste|definitia)\b|\bdespre\b|^\W*(?:what|who) (?:is|was|are|were)\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    public func cauta(_ intrebare: String, limita: Int = 5, materie: String? = nil, praguri: Double? = nil) -> Rezultat {
        let q = Text.faraRugaminte(intrebare), definitie = Cautare.cereDefinitie(q), cine = q.range(of: #"^\W*(?:[Cc]ine|[Ww]ho)\b"#, options: .regularExpression) != nil
        var (termeni, corecturi) = pregateste(q)
        var rez = Rezultat(gasite: [], apropiate: [], corecturi: corecturi, termeni: termeni.map(\.original))
        guard !termeni.isEmpty else { return rez }
        let total = termeni.reduce(0) { $0 + $1.idf }
        rez.ponderi = termeni.map { (Set($0.forme + $0.rude), $0.idf / max(total, 1e-9), $0.original) }
        let cunoscuti = termeni.filter { $0.df > 0 || !$0.vecini.isEmpty }
        guard !cunoscuti.isEmpty, total > 0 else { return rez }

        let cuv = Text.cuvinte(q), practica = cuv.contains(where: Text.practice.contains)
        let personala = practica || cuv.contains(where: Text.personale.contains) || termeni.contains { $0.forme == ["\u{1}"] }
        if personala { for i in termeni.indices { termeni[i].vecini = [] } }
        // un articol înlocuit de noutăți se găsește mai departe după numele și redirecționările din baza veche
        var numitePe = pachete.map { personala && $0.enciclopedie ? [:] : numite($0, q) }
        for (i, p) in pachete.enumerated() {
            for (d, r) in numitePe[i] where p.ascunse.contains(d) {
                numitePe[i][d] = nil
                guard let cheie = (try? p.fisa(doc: d))??.cheie else { continue }
                for (j, alt) in pachete.enumerated() where j != i {
                    if let f = (try? alt.fisa(cheie: cheie)) ?? nil, !alt.ascunse.contains(f.doc) { numitePe[j][f.doc] = (numitePe[j][f.doc] ?? []).union(r) }
                }
            }
        }
        var toate: [Gasit] = []
        for (i, p) in pachete.enumerated() {
            if personala, p.enciclopedie { continue }
            let numite = numitePe[i]
            for id in candidati(p, cunoscuti.filter { $0.df > 0 }, cuVecini: p.id == "lectii" && !personala ? cunoscuti : [], numite: Array(numite.keys)) {
                guard let pas = try? p.pasaj(id), !p.ascunse.contains(pas.fisa.doc) else { continue }
                if let materie, pas.fisa.materie != materie { continue }
                toate.append(noteaza(pas, termeni, total: total, prioritate: p.prioritate, numit: numite[pas.fisa.doc] ?? [], definitie: definitie, cine: cine))
            }
        }
        toate.sort { $0.scor > $1.scor }
        // cel mult două pasaje din același document, ca rezultatele să fie variate
        var peDoc: [String: Int] = [:], bune: [Gasit] = []
        for g in toate {
            let n = peDoc[g.pasaj.fisa.id, default: 0]
            guard n < 2 else { continue }
            peDoc[g.pasaj.fisa.id] = n + 1
            bune.append(g)
            if bune.count >= max(limita, 16) { break }
        }
        func pragul(_ g: Gasit) -> Double { praguri ?? (g.pasaj.fisa.materie == Urgente.materie ? pragPractic : practica ? 2 * prag : g.pasaj.fisa.tip == .articol ? pragArticol : prag) }
        rez.gasite = Array(bune.filter { $0.scor >= pragul($0) }.prefix(limita))
        if rez.gasite.isEmpty, !personala { rez.aproape = Array(bune.prefix(8).filter { $0.scor >= Cautare.pragAproape && $0.acoperire >= Cautare.acoperireAproape }.prefix(limita)) }
        rez.larg = personala ? [] : bune.filter { $0.scor >= 0.5 }
        var vazute = Set<String>()
        rez.apropiate = bune.prefix(8).map(\.pasaj.fisa).filter { vazute.insert($0.id).inserted }.prefix(4).map { $0 }
        return rez
    }

    /// Toate pasajele documentului din care vine pasajul.
    public func document(_ p: Pasaj) -> [Pasaj] { pachete.first { $0.id == p.fisa.pachet }.flatMap { try? $0.pasaje(doc: p.fisa.doc) } ?? [p] }

    /// Articolele al căror nume întreg apare în întrebare, cu rădăcinile numelui. Numele lung îl înlocuiește pe cel cuprins în el.
    private func numite(_ p: Pachet, _ q: String) -> [Int: Set<String>] {
        let c = Text.cuvinte(q).filter { !Text.goale.contains($0) }, r = c.map(Text.radacina)
        var gasite: [(Range<Int>, Int)] = []
        for n in stride(from: min(5, r.count), through: 1, by: -1) {
            for i in 0...(r.count - n) where !gasite.contains(where: { $0.0.count > n && $0.0.contains(i) && $0.0.contains(i + n - 1) }) {
                if n == 1, Text.usoare.contains(c[i]) { continue }
                for d in p.numit(r[i..<(i + n)].joined(separator: " ")) { gasite.append((i..<(i + n), d)) }
            }
        }
        // titlurile cu aceeași rădăcină cu altul se recunosc doar scrise întocmai
        let tot = Text.cuvinte(q)
        for n in stride(from: min(6, tot.count), through: 1, by: -1) {
            for i in 0...(tot.count - n) {
                let f = Array(tot[i..<(i + n)]), sens = f.filter { !Text.goale.contains($0) }
                guard let prim = sens.first, !(sens.count == 1 && Text.usoare.contains(prim)), !Text.goale.contains(f[0]), !Text.goale.contains(f[n - 1]) else { continue }
                guard let d = p.intocmai(f.joined(separator: " ")).first, let a = c.firstIndex(of: prim), a + sens.count <= c.count else { continue }
                gasite.insert((a..<(a + sens.count), d), at: 0)
            }
        }
        return Dictionary(gasite.prefix(6).map { ($0.1, Set(r[$0.0])) }, uniquingKeysWith: { $0.union($1) })
    }

    /// Primele pasaje după bm25: întâi cu toți termenii, apoi renunțând la cei mai comuni.
    private func candidati(_ p: Pachet, _ termeni: [Termen], cuVecini: [Termen], numite: [Int]) -> [Int] {
        var ids: [Int] = [], vazute = Set<Int>()
        // pachetul de lecții e mic: liste mai lungi costă puțin și nu lasă pe dinafară lecția potrivită
        let ori = p.enciclopedie ? 1 : 2
        func ruleaza(_ m: String, _ n: Int) {
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT ?", [.text(m), .numar(n * ori)]) {
                if vazute.insert($0.int(0)).inserted { ids.append($0.int(0)) }
                return true
            }
        }
        func grup(_ t: Termen) -> String { let f = t.forme + t.rude; return f.count == 1 ? "\"\(f[0])\"" : "(" + f.map { "\"\($0)\"" }.joined(separator: " OR ") + ")" }
        // articolul numit în întrebare: începutul lui și pasajele cu cei mai mulți termeni
        let oricare = termeni.map(grup).joined(separator: " OR ")
        for d in numite where !termeni.isEmpty {
            let l = (try? p.sql.unul("SELECT min(id), max(id) FROM pasaj WHERE doc=?", [.numar(d)]) { ($0.int(0), $0.int(1)) }) ?? nil
            guard let (a, b) = l else { continue }
            if vazute.insert(a).inserted { ids.append(a) }
            try? p.sql.ruleaza("SELECT rowid FROM cauta WHERE cauta MATCH ? AND rowid BETWEEN ? AND ? ORDER BY bm25(cauta, 6.0, 3.0, 1.0) LIMIT 6", [.text(oricare), .numar(a), .numar(b)]) {
                if vazute.insert($0.int(0)).inserted { ids.append($0.int(0)) }
                return true
            }
        }
        if !cuVecini.isEmpty {
            func larg(_ t: Termen) -> String { "(" + (t.forme + t.rude + t.vecini.prefix(5).map(\.0)).map { "\"\($0)\"" }.joined(separator: " OR ") + ")" }
            ruleaza(cuVecini.map(larg).joined(separator: " AND "), 20)
            ruleaza(cuVecini.map(larg).joined(separator: " OR "), 30)
        }
        guard !termeni.isEmpty else { return ids }
        let rari = termeni.sorted { $0.idf > $1.idf }
        ruleaza(rari.map(grup).joined(separator: " AND "), 25)
        if rari.count > 2 {   // fără câte unul dintre termeni, de la cel mai comun
            for k in stride(from: rari.count - 1, through: 0, by: -1) where ids.count < 40 * ori {
                ruleaza(rari.enumerated().filter { $0.offset != k }.map { grup($0.element) }.joined(separator: " AND "), 12)
            }
        }
        // cel mai rar termen singur: un nume scris o singură dată e adesea chiar răspunsul
        if rari.count > 1 { ruleaza(grup(rari[0]), 12) }
        if ids.count < 25 * ori {
            // un termen aflat în peste 4% din pasaje nu ajută singur și ar citi tot indexul
            let utili = rari.filter { Double($0.df) < max(400, Double(p.pasaje) * 0.04) }
            ruleaza((utili.isEmpty ? Array(rari.prefix(1)) : utili).map(grup).joined(separator: " OR "), 25)
        }
        // titlul singur: „Mihai Viteazul”, „mitoza”
        ruleaza("titlu : (" + rari.prefix(4).map(grup).joined(separator: " OR ") + ")", 15)
        return ids
    }

    private func noteaza(_ p: Pasaj, _ termeni: [Termen], total: Double, prioritate: Double, numit: Set<String>, definitie: Bool, cine: Bool) -> Gasit {
        let corp = Text.cuvinte(p.text).map(Text.radacina)
        let titluLista = Text.cuvinte(p.fisa.titlu).filter { !Text.goale.contains($0) }.map(Text.radacina)
        let titlu = numit.isEmpty ? Set(titluLista) : numit   // o redirecționare valorează cât titlul
        // „Definiții”, „Formule” sunt titluri în orice lecție, deci spun puțin despre subiect
        let general = Lectie.sectiuniCerute.contains(p.titlu) || ["Formule", "Întrebare și răspuns", "Ce faci", "Mai simplu", "De reținut"].contains(p.titlu)
        let cap = Set(Text.cuvinte((general ? "" : p.titlu) + " " + p.fisa.capitol + " " + p.fisa.cuvinte).map(Text.radacina))
        let materie = Set(Text.cuvinte(p.fisa.materie + (general ? " " + p.titlu : "")).map(Text.radacina))
        var poz: [String: [Int]] = [:]
        let cuVecini = p.fisa.tip == .lectie && Cautare.increderea > 0
        let cautate = Set(termeni.flatMap { $0.forme + $0.rude + (cuVecini ? $0.vecini.map(\.0) : []) })
        for (i, w) in corp.enumerated() where cautate.contains(w) { poz[w, default: []].append(i) }

        // un nume propriu din întrebare trebuie să fie nume și în pasaj: „Mariei” nu e „mare”
        let proprii: Set<String> = termeni.contains(where: \.nume)
            ? Set((p.fisa.titlu + " " + p.titlu + " " + p.fisa.capitol + " " + p.fisa.cuvinte + " " + p.fisa.materie + " " + p.text).split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .filter { $0.first!.isUppercase || $0.first!.isNumber }.flatMap { Text.cuvinte(String($0)) }.map(Text.radacina)).union(numit) : []
        // Dacă lecția e chiar despre un cuvânt rar din întrebare („Vaslui”), un verb pe care baza nu îl cunoaște contează pe jumătate.
        let maxim = termeni.filter { $0.df > 0 }.map(\.idf).max() ?? 0
        let subiect = maxim > 0 && termeni.contains { t in t.df > 0 && !t.corectat && t.idf > 0.8 * maxim && t.forme.contains { titlu.contains($0) || cap.contains($0) } }
        let total = subiect ? total - 0.5 * termeni.reduce(0) { $0 + ($1.df == 0 && !$1.nume && $1.forme != ["\u{1}"] ? $1.idf : 0) } : total
        // Un pasaj de enciclopedie adună ușor cuvinte fără legătură între ele (enumerări, liste de evenimente),
        // așa că acolo contează doar cele aflate în aceeași fereastră scurtă, plus titlul.
        let articol = p.fisa.tip == .articol
        if articol { poz = Cautare.fereastra(poz, termeni, 28) }
        var acop = 0.0, putere = 0.0, inTitlu = 0.0, inCap = 0.0
        var pozitii: [(Int, Int)] = [], lipsa: [(String, Double)] = []
        let lung = Double(corp.count)
        // un vecin de sens contează doar lângă o potrivire adevărată
        let exact = !cuVecini ? 0 : termeni.reduce(0.0) { s, t in s + (t.forme.contains { poz[$0] != nil || titlu.contains($0) || cap.contains($0) } ? t.idf : 0) } / total
        for (k, t) in termeni.enumerated() {
            if t.nume, !t.forme.contains(where: { proprii.contains($0) }) { lipsa.append((t.original, t.idf / total)); continue }
            var aparitii = t.forme.flatMap { poz[$0] ?? [] }
            var laTitlu = t.forme.contains { titlu.contains($0) }, laCap = t.forme.contains { cap.contains($0) }
            var siguranta = t.corectat ? 0.92 : 1.0
            if aparitii.isEmpty, !laTitlu, !laCap {   // doar o rudă a cuvântului
                aparitii = t.rude.flatMap { poz[$0] ?? [] }
                laTitlu = t.rude.contains { titlu.contains($0) }; laCap = t.rude.contains { cap.contains($0) }
                siguranta = 0.88
            }
            if aparitii.isEmpty, !laTitlu, !laCap, exact >= Cautare.minimExact, let v = t.vecini.first(where: { poz[$0.0] != nil || titlu.contains($0.0) || cap.contains($0.0) }) {   // alt cuvânt, sens apropiat
                aparitii = poz[v.0] ?? []; laTitlu = titlu.contains(v.0); laCap = cap.contains(v.0)
                siguranta = v.1 * Cautare.increderea
            }
            for i in aparitii { pozitii.append((i, k)) }
            let prezent = !aparitii.isEmpty ? 1.0 : laTitlu ? 0.95 : laCap ? 0.88 : t.forme.contains(where: materie.contains) ? 0.7 : 0
            acop += t.idf * prezent * siguranta
            if prezent == 0 { lipsa.append((t.original, t.idf / total)) }
            let tf = Double(aparitii.count)
            putere += t.idf * (tf * 2.2 / (tf + 1.2 * (0.4 + 0.6 * lung / 130)))
            if laTitlu { inTitlu += t.idf }
            if laCap { inCap += t.idf }
        }
        // titlul e chiar subiectul întrebării
        let titluAcoperit = titlu.isEmpty ? 0 : Double(titlu.filter { cautate.contains($0) }.count) / Double(titlu.count)
        // „ce produce fotosinteza?”: în lecția „Fotosinteza”, un verb general care lipsește nu o face mai puțin potrivită
        let usoare = titluAcoperit == 1 && p.fisa.tip == .lectie && p.nr == 0 ? termeni.reduce(0) { s, t in s + (Text.usoare.contains(t.original) && lipsa.contains { $0.0 == t.original } ? t.idf : 0) } : 0
        acop /= total - usoare; putere /= total * 2.2; inTitlu /= total
        // termenii apropiați între ei
        var apropiere = 0.0
        if termeni.count > 1 {
            pozitii.sort { $0.0 < $1.0 }
            var cel = 0.0
            for (a, x) in pozitii.enumerated() {
                var vazut: Set<Int> = [x.1], s = termeni[x.1].idf, b = a + 1
                while b < pozitii.count, pozitii[b].0 - x.0 <= 14 { if vazut.insert(pozitii[b].1).inserted { s += termeni[pozitii[b].1].idf }; b += 1 }
                cel = max(cel, s)
            }
            apropiere = cel / total
        } else { apropiere = acop }
        apropiere = max(apropiere, 0.9 * inCap / total)   // cuvintele-cheie ale lecției sunt alese de autor
        // începutul documentului definește de obicei subiectul
        let defineste = definitie && titluAcoperit == 1 && acop > 0.85 && (p.nr == 0 || p.titlu == "Definiții")
        // „cine a fost Eminescu” cere viața lui, nu lecția despre un poem
        let biografie = defineste && cine && articol && !numit.isEmpty
            && p.text.prefix(400).range(of: #"\bn\. |[Nn]ăscut|\d{3,4}\s*[–-]|a fost (?:un|o|al|a|cel|cea|prim\w+)\b"#, options: .regularExpression) != nil
        let inceput = biografie ? 0.6 : defineste ? 0.3 : p.nr == 0 ? 0.05 : 0
        // acoperirea decide relevanța; restul doar ordonează
        var masura = ["V", "VI", "VII", "VIII"].contains(p.fisa.clasa) ? Cautare.gimnaziu : 1.0
        if articol {
            // paginile de ani și de zile („1973”, „4 septembrie”) răspund doar când sunt cerute
            let calendar = titluLista.first.map { $0.allSatisfy(\.isNumber) } ?? false
            masura = Cautare.enciclopedie
            if calendar { masura = titluAcoperit == 1 ? 1 : 0.6 }
            else if biografie { masura = 1 }
            else if !subiect && inTitlu < 0.3 { masura = acop >= 0.93 && apropiere >= 0.85 ? 0.62 : 0.5 }   // articolul e despre altceva
        }
        let scor = masura * acop * (0.70 + 0.22 * apropiere + 0.16 * putere + 0.20 * inTitlu * titluAcoperit + 0.10 * titluAcoperit + inceput + prioritate)
        var g = Gasit(pasaj: p, scor: scor, acoperire: acop); g.lipsa = lipsa; return g
    }

    /// Păstrează doar aparițiile din fereastra de `n` cuvinte care acoperă cel mai mult din întrebare.
    static func fereastra(_ poz: [String: [Int]], _ termeni: [Termen], _ n: Int) -> [String: [Int]] {
        var toate: [(Int, Int)] = []
        for (k, t) in termeni.enumerated() { for f in t.forme + t.rude { for i in poz[f] ?? [] { toate.append((i, k)) } } }
        toate.sort { $0.0 < $1.0 }
        var cel = -1.0, de = 0
        for (a, x) in toate.enumerated() {
            var vazut: Set<Int> = [], s = 0.0, b = a
            while b < toate.count, toate[b].0 - x.0 < n { if vazut.insert(toate[b].1).inserted { s += termeni[toate[b].1].idf }; b += 1 }
            if s > cel { cel = s; de = x.0 }
        }
        return poz.mapValues { $0.filter { $0 >= de && $0 < de + n } }
    }
}
