import Foundation

/// Sursa unui text: de unde vine și sub ce licență.
public struct Sursa: Hashable, Codable, Sendable {
    public var nume: String, licenta: String, url: String, data: String
    public init(nume: String, licenta: String, url: String = "", data: String = "") {
        self.nume = nume; self.licenta = licenta; self.url = url; self.data = data
    }
}

public enum TipDocument: String, Codable, Sendable {
    case lectie, lege, articol, fapt, formula
}

/// O secțiune de text, înainte de a fi pusă în bază.
public struct Sectiune: Codable, Sendable {
    public var titlu: String, text: String
    public init(titlu: String, text: String) { self.titlu = titlu; self.text = text }
}

public struct Intrebare: Codable, Hashable, Sendable {
    public var text: String, variante: [String], corect: Int, explicatie: String
    public init(text: String, variante: [String], corect: Int, explicatie: String) {
        self.text = text; self.variante = variante; self.corect = corect; self.explicatie = explicatie
    }
}

/// Un document întreg: lecție, articol de lege, articol de enciclopedie sau fapt.
public struct Document: Codable, Sendable {
    public var cheie: String            // stabilă între versiuni; o actualizare înlocuiește documentul cu aceeași cheie
    public var titlu: String
    public var tip: TipDocument
    public var materie: String, clasa: String, capitol: String
    public var ordine: Int
    public var url: String
    public var data: String             // data versiunii (la legi: data formei consolidate)
    public var cuvinte: String          // cuvinte după care se poate căuta, fără să apară în text
    public var sectiuni: [Sectiune]
    public var intrebari: [Intrebare]
    public var sursa: Sursa
    public init(cheie: String, titlu: String, tip: TipDocument, materie: String, clasa: String = "", capitol: String = "", ordine: Int = 0, url: String = "",
                data: String = "", cuvinte: String = "", sectiuni: [Sectiune], intrebari: [Intrebare] = [], sursa: Sursa) {
        self.cheie = cheie; self.titlu = titlu; self.tip = tip; self.materie = materie; self.clasa = clasa; self.capitol = capitol; self.ordine = ordine
        self.url = url; self.data = data; self.cuvinte = cuvinte; self.sectiuni = sectiuni; self.intrebari = intrebari; self.sursa = sursa
    }
}

/// Rândul de listă al unui document, fără textul lui.
public struct FisaDocument: Hashable, Sendable, Identifiable {
    public var id: String { "\(pachet)#\(doc)" }
    public let pachet: String, doc: Int, cheie: String, titlu: String, tip: TipDocument
    public let materie: String, clasa: String, capitol: String, url: String, data: String, sursa: Sursa
    public let cuvinte: String     // termeni de căutare care nu apar în text
    public init(pachet: String, doc: Int, cheie: String, titlu: String, tip: TipDocument, materie: String, clasa: String, capitol: String, url: String, data: String, sursa: Sursa, cuvinte: String) {
        self.pachet = pachet; self.doc = doc; self.cheie = cheie; self.titlu = titlu; self.tip = tip; self.materie = materie; self.clasa = clasa
        self.capitol = capitol; self.url = url; self.data = data; self.sursa = sursa; self.cuvinte = cuvinte
    }
}

/// Un pasaj găsit sau citit.
public struct Pasaj: Hashable, Sendable, Identifiable {
    public var id: String { "\(fisa.id)#\(nr)" }
    public let fisa: FisaDocument
    public let nr: Int, titlu: String, text: String
    public init(fisa: FisaDocument, nr: Int, titlu: String, text: String) { self.fisa = fisa; self.nr = nr; self.titlu = titlu; self.text = text }
}

/// Un pachet de date deschis (o materie, legislația, enciclopedia).
public final class Pachet {
    public static let schema = 1
    static let nrIntrebari = 10_000, titluIntrebare = "Întrebare și răspuns"
    public let id: String, nume: String, versiune: String, prioritate: Double
    public let pasaje: Int
    let sql: BazaSQL
    private let dictionar: Data
    /// Cât de rar e un cuvânt în limba obișnuită: 0 = în orice text, 1 = aproape nicăieri. Doar pachetul de lecții îl are.
    private(set) lazy var fundal: [String: Float] = {
        var r: [String: Float] = [:]
        try? sql.ruleaza("SELECT termen, raritate FROM fundal") { r[$0.text(0)] = Float($0.int(1)) / 1000; return true }
        return r
    }()
    /// Suma frecvențelor din tabelul `forme`; 0 dacă pachetul nu îl are.
    private(set) lazy var totalForme: Int = ((try? sql.unul("SELECT val FROM meta WHERE cheie='forme'") { $0.text(0) }) ?? nil).flatMap { Int($0) } ?? 0
    var enciclopedie: Bool { id.hasPrefix("wiki") || id.hasPrefix("noutati") }
    /// Cuvinte apropiate ca sens care apar în lecții, cu asemănarea lor (0...1).
    func vecini(_ rad: String) -> [(String, Double)] {
        guard areVecini, let l = try? sql.unul("SELECT lista FROM vecin WHERE termen=?", [.text(rad)], { $0.text(0) }) else { return [] }
        return l.split(separator: " ").compactMap { let p = $0.split(separator: ":"); return p.count == 2 ? Double(p[1]).map { v in (String(p[0]), v / 100) } : nil }
    }
    private lazy var areNume = ((try? sql.unul("SELECT count(*) FROM sqlite_master WHERE name='nume'") { $0.int(0) }) ?? 0) ?? 0 > 0
    /// Cuvintele din paranteza titlului după care se caută opera cerută, nu omonimul ei.
    static let feluri: Set<String> = ["film", "serial", "roman", "carte", "piesa", "poezie", "nuvela", "opera", "cantec", "album", "limbaj", "planeta", "element", "oras"]
    /// Articolul cu exact acest titlu sau cu o redirecționare așa. Cheia: rădăcinile, fără cuvintele de legătură.
    /// Un singur cuvânt poate fi și numele de familie al cuiva cunoscut; acela stă sub cheia cu „~”.
    /// Titlul scris întocmai (fără diacritice), pentru numele care au aceeași rădăcină cu altul.
    func intocmai(_ nume: String) -> [Int] {
        guard areNume else { return [] }
        return ((try? sql.unul("SELECT doc FROM nume WHERE cheie=?", [.text("=" + nume)]) { $0.int(0) }) ?? nil).map { [$0] } ?? []
    }
    func numit(_ cheie: String, feluri f: [String] = []) -> [Int] {
        guard areNume else { return [] }
        if !f.isEmpty { return f.compactMap { try? sql.unul("SELECT doc FROM nume WHERE cheie=?", [.text(cheie + " ~" + $0)]) { $0.int(0) } } }
        return (try? sql.toate("SELECT doc FROM nume WHERE cheie IN (?,?) ORDER BY cheie DESC", [.text(cheie), .text("~" + cheie)]) { $0.int(0) }) ?? []
    }
    private lazy var areVecini = ((try? sql.unul("SELECT count(*) FROM sqlite_master WHERE name='vecin'") { $0.int(0) }) ?? 0) ?? 0 > 0
    /// documente înlocuite de un pachet de noutăți; nu mai apar în rezultate
    var ascunse: Set<Int> = []

    public init(cale: String) throws {
        sql = try BazaSQL(cale)
        var m: [String: String] = [:]
        try sql.ruleaza("SELECT cheie, val FROM meta") { m[$0.text(0)] = $0.text(1); return true }
        if let s = Int(m["schema"] ?? ""), s > Pachet.schema { throw EroareDate.versiune(m["nume"] ?? "?") }
        guard m["schema"] == String(Pachet.schema), let id = m["id"] else { throw EroareSQL(cod: 0, text: "pachet necunoscut") }
        self.id = id
        nume = m["nume"] ?? id
        versiune = m["versiune"] ?? "?"
        prioritate = Double(m["prioritate"] ?? "") ?? 0
        pasaje = Int(m["pasaje"] ?? "") ?? 0
        dictionar = try sql.unul("SELECT val FROM dictionar") { $0.data(0) } ?? Data()
    }

    /// Cheile documentelor pe care acest pachet le înlocuiește sau le retrage din alte pachete.
    public func chei(retrase: Bool) throws -> [String] {
        try sql.toate(retrase ? "SELECT cheie FROM retras" : "SELECT cheie FROM document") { $0.text(0) }
    }
    public func ascunde(_ chei: [String]) throws {
        for c in chei { if let d = try sql.unul("SELECT id FROM document WHERE cheie=?", [.text(c)], { $0.int(0) }) { ascunse.insert(d) } }
    }

    // MARK: Citire

    static let campuriFisa = "d.id, d.cheie, d.titlu, d.tip, d.materie, d.clasa, d.capitol, d.url, d.data, s.nume, s.licenta, s.url, s.data, d.cuvinte"
    func fisa(_ r: BazaSQL.Rand, _ k: Int32 = 0) -> FisaDocument {
        FisaDocument(pachet: id, doc: r.int(k), cheie: r.text(k + 1), titlu: r.text(k + 2), tip: TipDocument(rawValue: r.text(k + 3)) ?? .articol,
                     materie: r.text(k + 4), clasa: r.text(k + 5), capitol: r.text(k + 6), url: r.text(k + 7), data: r.text(k + 8),
                     sursa: Sursa(nume: r.text(k + 9), licenta: r.text(k + 10), url: r.text(k + 11), data: r.text(k + 12)), cuvinte: r.text(k + 13))
    }
    func text(_ d: Data, _ marime: Int) -> String {
        Zip.desface(d, dictionar: dictionar, marime: marime).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    public func fisa(doc: Int) throws -> FisaDocument? {
        try sql.unul("SELECT \(Pachet.campuriFisa) FROM document d JOIN sursa s ON s.id=d.sursa WHERE d.id=?", [.numar(doc)]) { fisa($0) }
    }
    public func fisa(cheie: String) throws -> FisaDocument? {
        try sql.unul("SELECT \(Pachet.campuriFisa) FROM document d JOIN sursa s ON s.id=d.sursa WHERE d.cheie=?", [.text(cheie)]) { fisa($0) }
    }
    public func pasaj(_ rowid: Int) throws -> Pasaj? {
        try sql.unul("SELECT p.nr, p.titlu, p.marime, p.text, \(Pachet.campuriFisa) FROM pasaj p JOIN document d ON d.id=p.doc JOIN sursa s ON s.id=d.sursa WHERE p.id=?", [.numar(rowid)]) {
            Pasaj(fisa: fisa($0, 4), nr: $0.int(0), titlu: $0.text(1), text: text($0.data(3), $0.int(2)))
        }
    }
    /// Toate pasajele unui document, în ordine.
    public func pasaje(doc: Int) throws -> [Pasaj] {
        guard let f = try fisa(doc: doc) else { return [] }
        return try sql.toate("SELECT nr, titlu, marime, text FROM pasaj WHERE doc=? AND nr<\(Pachet.nrIntrebari) ORDER BY nr", [.numar(doc)]) {
            Pasaj(fisa: f, nr: $0.int(0), titlu: $0.text(1), text: text($0.data(3), $0.int(2)))
        }
    }
    public func intrebari(doc: Int) throws -> [Intrebare] {
        try sql.toate("SELECT text, variante, corect, explicatie FROM intrebare WHERE doc=? ORDER BY id", [.numar(doc)]) {
            Intrebare(text: $0.text(0), variante: $0.text(1).components(separatedBy: "\u{1F}"), corect: $0.int(2), explicatie: $0.text(3))
        }
    }

    // MARK: Răsfoire

    public func materii() throws -> [(materie: String, documente: Int)] {
        try sql.toate("SELECT materie, count(*) FROM document WHERE materie<>'Fapte interesante' GROUP BY materie ORDER BY materie") { ($0.text(0), $0.int(1)) }
    }
    public func clase(materie: String) throws -> [String] {
        try sql.toate("SELECT clasa FROM document WHERE materie=? GROUP BY clasa ORDER BY min(ordine)", [.text(materie)]) { $0.text(0) }
    }
    public func capitole(materie: String, clasa: String) throws -> [String] {
        try sql.toate("SELECT capitol FROM document WHERE materie=? AND clasa=? GROUP BY capitol ORDER BY min(ordine)", [.text(materie), .text(clasa)]) { $0.text(0) }
    }
    public func documente(materie: String, clasa: String, capitol: String, limita: Int = 500) throws -> [FisaDocument] {
        try sql.toate("SELECT \(Pachet.campuriFisa) FROM document d JOIN sursa s ON s.id=d.sursa WHERE d.materie=? AND d.clasa=? AND d.capitol=? ORDER BY d.ordine, d.id LIMIT ?",
                      [.text(materie), .text(clasa), .text(capitol), .numar(limita)]) { fisa($0) }.filter { !ascunse.contains($0.doc) }
    }
    public func numar(materie: String, clasa: String, capitol: String) throws -> Int {
        try sql.unul("SELECT count(*) FROM document WHERE materie=? AND clasa=? AND capitol=?", [.text(materie), .text(clasa), .text(capitol)]) { $0.int(0) } ?? 0
    }
    public func alTip(_ tip: TipDocument, index: Int) throws -> FisaDocument? {
        let n = try sql.unul("SELECT count(*) FROM document WHERE tip=?", [.text(tip.rawValue)]) { $0.int(0) } ?? 0
        guard n > 0 else { return nil }
        return try sql.unul("SELECT \(Pachet.campuriFisa) FROM document d JOIN sursa s ON s.id=d.sursa WHERE d.tip=? ORDER BY d.id LIMIT 1 OFFSET ?",
                            [.text(tip.rawValue), .numar(((index % n) + n) % n)]) { fisa($0) }
    }
}

/// Construiește un pachet. Rulează la build, pe Linux; ceasul doar citește.
public final class Constructor {
    let sql: BazaSQL
    let cale: String
    let prag: Int
    private var dictionar = Data()
    private var surse: [Sursa: Int] = [:]
    private var pasaje = 0
    private var termeni: [String: Int] = [:]

    /// `prag`: în câte pasaje trebuie să apară un termen ca să intre în vocabularul de corectare
    public init(cale: String, id: String, nume: String, versiune: String, prioritate: Double, prag: Int = 1, mostre: [String]) throws {
        try? FileManager.default.removeItem(atPath: cale)
        self.cale = cale; self.prag = prag
        sql = try BazaSQL(cale, .scriere)
        try sql.executa("""
        PRAGMA page_size=4096; PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA cache_size=-200000;
        CREATE TABLE meta(cheie TEXT PRIMARY KEY, val TEXT) WITHOUT ROWID;
        CREATE TABLE dictionar(val BLOB);
        CREATE TABLE sursa(id INTEGER PRIMARY KEY, nume TEXT, licenta TEXT, url TEXT, data TEXT);
        CREATE TABLE document(id INTEGER PRIMARY KEY, cheie TEXT UNIQUE, titlu TEXT, tip TEXT, materie TEXT, clasa TEXT, capitol TEXT, ordine INTEGER, url TEXT, data TEXT, sursa INTEGER, cuvinte TEXT);
        CREATE TABLE pasaj(id INTEGER PRIMARY KEY, doc INTEGER, nr INTEGER, titlu TEXT, marime INTEGER, text BLOB);
        CREATE TABLE intrebare(id INTEGER PRIMARY KEY, doc INTEGER, text TEXT, variante TEXT, corect INTEGER, explicatie TEXT);
        CREATE TABLE retras(cheie TEXT PRIMARY KEY) WITHOUT ROWID;
        CREATE TABLE vocab(termen TEXT PRIMARY KEY, nr INTEGER) WITHOUT ROWID;
        CREATE VIRTUAL TABLE cauta USING fts5(titlu, cap, corp, content='', detail=column, columnsize=1, tokenize='ascii');
        BEGIN;
        """)
        for (c, v) in ["schema": String(Pachet.schema), "id": id, "nume": nume, "versiune": versiune, "prioritate": String(prioritate)] {
            try sql.ruleaza("INSERT INTO meta VALUES(?,?)", [.text(c), .text(v)])
        }
        // dicționarul comun: bucăți din mostre, până la 32 KB (limita deflate)
        var d = Data()
        for m in mostre { d.append(Data(m.utf8).prefix(1200)); if d.count > 32000 { break } }
        dictionar = d.prefix(32000)
        try sql.ruleaza("INSERT INTO dictionar VALUES(?)", [.date(dictionar)])
    }

    /// Taie o secțiune lungă în pasaje de ~900 de caractere, la margine de propoziție sau de rând.
    public static func taie(_ text: String, tinta: Int = 900) -> [String] {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count <= tinta + 300 { return t.isEmpty ? [] : [t] }
        var r: [String] = [], cur = ""
        for linie in t.components(separatedBy: "\n") {
            let bucati = linie.count > tinta ? Text.propozitii(linie) : [linie]
            for (i, b) in bucati.enumerated() {
                if cur.count + b.count > tinta, cur.count > tinta / 3 { r.append(cur); cur = "" }
                if !cur.isEmpty { cur += i == 0 ? "\n" : " " }
                cur += b
            }
        }
        if !cur.isEmpty {
            if cur.count < 160, let u = r.popLast() { r.append(u + "\n" + cur) } else { r.append(cur) }
        }
        return r.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    public func adauga(_ d: Document) throws {
        let sid: Int
        if let s = surse[d.sursa] { sid = s } else {
            try sql.ruleaza("INSERT INTO sursa(nume,licenta,url,data) VALUES(?,?,?,?)", [.text(d.sursa.nume), .text(d.sursa.licenta), .text(d.sursa.url), .text(d.sursa.data)])
            sid = sql.ultimulID; surse[d.sursa] = sid
        }
        try sql.ruleaza("INSERT INTO document(cheie,titlu,tip,materie,clasa,capitol,ordine,url,data,sursa,cuvinte) VALUES(?,?,?,?,?,?,?,?,?,?,?)",
                        [.text(d.cheie), .text(d.titlu), .text(d.tip.rawValue), .text(d.materie), .text(d.clasa), .text(d.capitol), .numar(d.ordine), .text(d.url), .text(d.data), .numar(sid), .text(d.cuvinte)])
        let doc = sql.ultimulID
        let titlu = Text.pentruIndex(d.titlu)
        var nr = 0
        func pune(_ bucata: String, _ titluSectiune: String, _ numar: Int) throws {
            let brut = Data(bucata.utf8)
            guard let z = Zip.strange(brut, dictionar: dictionar) else { throw EroareSQL(cod: 0, text: "comprimare") }
            try sql.ruleaza("INSERT INTO pasaj(doc,nr,titlu,marime,text) VALUES(?,?,?,?,?)", [.numar(doc), .numar(numar), .text(titluSectiune), .numar(brut.count), .date(z)])
            let rid = sql.ultimulID
            pasaje += d.tip == .fapt ? 0 : 1
            if d.tip == .fapt { return }   // faptele se arată zilnic; în căutare ar acoperi lecțiile
            let corp = Text.cuvinte(bucata).map(Text.radacina)
            let cap = Text.cuvinte(titluSectiune + " " + (numar == 0 ? d.capitol + " " + d.cuvinte : d.cuvinte)).map(Text.radacina)
            try sql.ruleaza("INSERT INTO cauta(rowid,titlu,cap,corp) VALUES(?,?,?,?)", [.numar(rid), .text(titlu), .text(cap.joined(separator: " ")), .text(corp.joined(separator: " "))])
            for t in Set(corp).union(cap).union(titlu.split(separator: " ").map(String.init)) { termeni[t, default: 0] += 1 }
        }
        for s in d.sectiuni {
            for bucata in Constructor.taie(s.text, tinta: d.tip == .lege ? 4000 : 900) { try pune(bucata, s.titlu, nr); nr += 1 }
        }
        // întrebările verificate sunt și răspunsuri directe: se caută, dar nu apar în textul lecției
        for (i, q) in d.intrebari.enumerated() where q.corect < q.variante.count {
            try pune("\(q.text)\n\(q.variante[q.corect].prefix(1).uppercased() + q.variante[q.corect].dropFirst()). \(q.explicatie)", Pachet.titluIntrebare, Pachet.nrIntrebari + i)
        }
        for q in d.intrebari {
            try sql.ruleaza("INSERT INTO intrebare(doc,text,variante,corect,explicatie) VALUES(?,?,?,?,?)",
                            [.numar(doc), .text(q.text), .text(q.variante.joined(separator: "\u{1F}")), .numar(q.corect), .text(q.explicatie)])
        }
    }

    /// `text`: prima linie e numărul de pasaje, apoi „rădăcină de-câte-ori”.
    public func fundal(_ text: String) throws {
        let l = text.split(separator: "\n"); guard let n = l.first.flatMap({ Double($0) }), n > 1 else { return }
        try sql.executa("CREATE TABLE fundal(termen TEXT PRIMARY KEY, raritate INTEGER) WITHOUT ROWID")
        for x in l.dropFirst() {
            let p = x.split(separator: " "); guard p.count == 2, let k = Double(p[1]) else { continue }
            try sql.ruleaza("INSERT OR IGNORE INTO fundal VALUES(?,?)", [.text(String(p[0])), .numar(Int(1000 * log((n + 1) / (k + 0.5)) / log(n + 1)))])
        }
    }
    /// Formele întregi ale cuvintelor și perechile de cuvinte alăturate, pentru greșelile de tastare. `text`: scripts/date/forme.py; `uzuale`: cuvintele de zi cu zi.
    public func forme(_ text: String, uzuale: String, lectii: [Document]) throws {
        try sql.executa("CREATE TABLE forme(cuvant TEXT PRIMARY KEY, nr INTEGER, bun INTEGER) WITHOUT ROWID; CREATE TABLE pereche(cuvinte TEXT PRIMARY KEY, nr INTEGER) WITHOUT ROWID")
        var f: [String: Int] = [:], g: [String: Int] = [:], lf: [String: Int] = [:], lg: [String: Int] = [:]
        for x in text.split(separator: "\n").dropFirst() { let p = x.split(separator: " "); if p.count == 2 { f[String(p[0])] = Int(p[1]) } else if p.count == 3 { g[p[0] + " " + p[1]] = Int(p[2]) } }
        // în lecții un cuvânt contează de 40 de ori mai mult decât în enciclopedie; lecțiile de limbi străine nu intră
        for d in lectii where !["Limba engleză", "Limba franceză", "Limba latină"].contains(d.materie) {
            let t = [d.titlu, d.cuvinte] + d.sectiuni.map(\.text) + d.intrebari.flatMap { [$0.text] + $0.variante + [$0.explicatie] }
            for s in t.flatMap({ $0.split(whereSeparator: { ".,;:!?()„”\"=+\n".contains($0) }) }) { let w = Text.cuvinte(String(s)).compactMap { w -> String? in w.allSatisfy { $0 >= "a" && $0 <= "z" } ? w : w.allSatisfy(\.isNumber) ? "#" : nil }; for x in w { lf[x, default: 0] += 1 }; for (a, b) in zip(w, w.dropFirst()) { lg[a + " " + b, default: 0] += 1 } }
        }
        for (w, n) in lf { f[w, default: 0] += 40 * n }; for (w, n) in lg where n > 1 || g[w] != nil { g[w, default: 0] += 40 * n }
        let uz = Set(uzuale.split(separator: "\n").filter { !$0.hasPrefix("#") }.flatMap { Text.cuvinte(String($0)) }); for w in uz { f[w] = max(f[w] ?? 0, 1000) }
        for (w, n) in f.sorted(by: { $0.key < $1.key }) { try sql.ruleaza("INSERT INTO forme VALUES(?,?,?)", [.text(w), .numar(n), .numar(uz.contains(w) ? 2 : lf[w] ?? 0 > 2 ? 1 : 0)]) }
        for (w, n) in g.sorted(by: { $0.key < $1.key }) { try sql.ruleaza("INSERT INTO pereche VALUES(?,?)", [.text(w), .numar(n)]) }
        try sql.ruleaza("INSERT OR REPLACE INTO meta VALUES('forme',?)", [.text(String(f.values.reduce(0, +)))])
    }
    /// Liste „rădăcină vecin:asemănare ...” (scripts/date/vecini.py).
    public func vecini(_ text: String) throws {
        try sql.executa("CREATE TABLE vecin(termen TEXT PRIMARY KEY, lista TEXT) WITHOUT ROWID")
        for x in text.split(separator: "\n") { let p = x.split(separator: " ", maxSplits: 1); if p.count == 2 { try sql.ruleaza("INSERT OR IGNORE INTO vecin VALUES(?,?)", [.text(String(p[0])), .text(String(p[1]))]) } }
    }
    public func retrage(cheie: String) throws { try sql.ruleaza("INSERT OR IGNORE INTO retras VALUES(?)", [.text(cheie)]) }

    /// Tabelul titlu → articol. Titlurile exacte au întâietate, apoi redirecționările, apoi titlurile cu paranteză.
    public static func nume(_ sql: BazaSQL) throws {
        // indexul stă înaintea numelor: fără el, fiecare nume de familie ar citi toată baza
        try sql.executa("CREATE INDEX IF NOT EXISTS pasaj_doc ON pasaj(doc, nr); CREATE TABLE nume(cheie TEXT PRIMARY KEY, doc INTEGER) WITHOUT ROWID")
        var alese: [String: Int] = [:], forma: [String: String] = [:]
        func cheie(_ s: String) -> String { let c = Text.cuvinte(s).filter { !Text.goale.contains($0) }.map(Text.radacina); return c.count > 6 ? "" : c.joined(separator: " ") }
        func pune(_ s: String, _ doc: Int) {
            let c = cheie(s)
            let f = Text.cuvinte(s).joined(separator: " ")
            guard let alt = alese[c] else { if c.utf8.count > 1 { alese[c] = doc; forma[c] = f }; return }
            // „Luna” și „Luni” au aceeași rădăcină: al doilea rămâne găsibil după forma întocmai
            if alt != doc, forma[c] != f { let e = "=" + f; if e.utf8.count > 3, e.utf8.count < 60, alese[e] == nil { alese[e] = doc } }
        }
        for trecere in 0..<3 {
            try sql.ruleaza(trecere == 1 ? "SELECT id, titlu, cuvinte FROM document WHERE tip='articol' AND cuvinte<>''" : "SELECT id, titlu FROM document WHERE tip='articol'") {
                let t = $0.text(1), d = $0.int(0)
                if t.contains("(dezambiguizare)") { return true }
                let i = t.firstIndex(of: "(")
                switch trecere {
                case 0: if i == nil { pune(t, d) }
                case 1: for x in $0.text(2).components(separatedBy: ", ") where !x.contains("(") { pune(x, d) }
                default: if let i { pune(String(t[..<i]), d) }
                }
                return true
            }
        }
        // numele de familie duce la persoana cu articolul cel mai lung; cuvintele obișnuite („Ștefan cel Mare”) nu sunt nume
        let toate = try sql.unul("SELECT count(*) FROM pasaj") { $0.int(0) } ?? 0
        var familie: [String: (Int, Int)] = [:], comun: [String: Bool] = [:]
        try sql.ruleaza("SELECT d.titlu, p.doc, count(*) FROM pasaj p JOIN document d ON d.id=p.doc WHERE d.tip='articol' GROUP BY p.doc HAVING count(*)>=8") {
            let c = $0.text(0).split(separator: " "), n = $0.int(2)
            guard (2...4).contains(c.count), c.allSatisfy({ $0.first!.isUppercase && $0.allSatisfy { $0.isLetter || $0 == "-" || $0 == "." } }) else { return true }
            let k = Text.radacina(Text.cuvinte(String(c.last!)).last ?? "")
            if k.utf8.count > 3, n > familie[k]?.1 ?? 0 { familie[k] = ($0.int(1), n) }
            return true
        }
        for (k, v) in familie {
            comun[k] = (try sql.unul("SELECT nr FROM vocab WHERE termen=?", [.text(k)]) { $0.int(0) } ?? 0) > max(20, toate / 500)
            // „Napoleon”: articolul numit chiar așa, dacă e mai lung, nu omonimul cu același nume de familie
            if let d = alese[k], d != v.0, (try sql.unul("SELECT count(*) FROM pasaj WHERE doc=?", [.numar(d)]) { $0.int(0) } ?? 0) > v.1 { continue }
            if comun[k] == false { alese["~" + k] = v.0 }
        }
        // „Titanic (film din 1997)”: și sub „titanic ~film”; dintre mai multe, articolul cel mai lung
        var feluri: [String: (Int, Int)] = [:]
        try sql.ruleaza("SELECT d.titlu, p.doc, count(*) FROM pasaj p JOIN document d ON d.id=p.doc WHERE d.tip='articol' AND d.titlu LIKE '% (%' GROUP BY p.doc") {
            let t = $0.text(0), i = t.firstIndex(of: "(")!, c = cheie(String(t[..<i]))
            guard !c.isEmpty, let f = Text.cuvinte(String(t[i...])).first(where: Pachet.feluri.contains) else { return true }
            let k = c + " ~" + f
            if $0.int(2) > feluri[k]?.1 ?? 0 { feluri[k] = ($0.int(1), $0.int(2)) }
            return true
        }
        for (k, v) in feluri { alese[k] = v.0 }
        for (c, d) in alese.sorted(by: { $0.key < $1.key }) { try sql.ruleaza("INSERT INTO nume VALUES(?,?)", [.text(c), .numar(d)]) }
    }

    @discardableResult public func incheie() throws -> Int {
        for (t, n) in termeni.sorted(by: { $0.key < $1.key }) where n >= prag { try sql.ruleaza("INSERT INTO vocab VALUES(?,?)", [.text(t), .numar(n)]) }
        try Constructor.nume(sql)
        try sql.ruleaza("INSERT INTO meta VALUES('pasaje',?)", [.text(String(pasaje))])
        try sql.executa("INSERT INTO cauta(cauta) VALUES('optimize'); COMMIT; CREATE INDEX doc_loc ON document(materie, clasa, capitol, ordine); CREATE INDEX doc_tip ON document(tip); CREATE INDEX intrebare_doc ON intrebare(doc); ANALYZE; VACUUM;")
        return pasaje
    }
}

/// O întrebare de quiz cu locul ei în bază.
public struct IntrebareQuiz: Identifiable, Hashable, Sendable {
    public let id: String            // cheia lecției + „#” + numărul întrebării
    public let intrebare: Intrebare, fisa: FisaDocument
    public init(id: String, intrebare: Intrebare, fisa: FisaDocument) { self.id = id; self.intrebare = intrebare; self.fisa = fisa }
}

extension Pachet {
    /// Secțiunile cu un anumit titlu („Formule”, „Cronologie”), pentru ecranele care le adună.
    public func sectiuni(titlu: String, materie: String? = nil) throws -> [Pasaj] {
        try sql.toate("SELECT p.nr, p.titlu, p.marime, p.text, \(Pachet.campuriFisa) FROM pasaj p JOIN document d ON d.id=p.doc JOIN sursa s ON s.id=d.sursa WHERE p.titlu=? AND d.tip='lectie' AND (?='' OR d.materie=?) ORDER BY d.materie, d.ordine, p.nr",
                      [.text(titlu), .text(materie ?? ""), .text(materie ?? "")]) {
            Pasaj(fisa: fisa($0, 4), nr: $0.int(0), titlu: $0.text(1), text: text($0.data(3), $0.int(2)))
        }.filter { !ascunse.contains($0.fisa.doc) }
    }
    private func quiz(_ conditie: String, _ v: [BazaSQL.Valoare]) throws -> [IntrebareQuiz] {
        try sql.toate("SELECT q.text, q.variante, q.corect, q.explicatie, (SELECT count(*) FROM intrebare x WHERE x.doc=q.doc AND x.id<q.id), \(Pachet.campuriFisa) FROM intrebare q JOIN document d ON d.id=q.doc JOIN sursa s ON s.id=d.sursa \(conditie)", v) {
            let f = fisa($0, 5)
            return IntrebareQuiz(id: "\(f.cheie)#\($0.int(4))", intrebare: Intrebare(text: $0.text(0), variante: $0.text(1).components(separatedBy: "\u{1F}"), corect: $0.int(2), explicatie: $0.text(3)), fisa: f)
        }.filter { !ascunse.contains($0.fisa.doc) }
    }
    public func quiz(materie: String?, clase: [String], limita: Int) throws -> [IntrebareQuiz] {
        let c = clase.isEmpty ? "" : " AND d.clasa IN (" + clase.map { _ in "?" }.joined(separator: ",") + ")"
        return try quiz("WHERE (?='' OR d.materie=?)\(c) ORDER BY random() LIMIT ?", [.text(materie ?? ""), .text(materie ?? "")] + clase.map { .text($0) } + [.numar(limita)])
    }
    public func quiz(id: String) throws -> IntrebareQuiz? {
        let p = id.components(separatedBy: "#")
        guard p.count == 2, let n = Int(p[1]) else { return nil }
        return try quiz("WHERE d.cheie=? ORDER BY q.id LIMIT 1 OFFSET ?", [.text(p[0]), .numar(n)]).first
    }
    public func materiiCuQuiz() throws -> [(materie: String, intrebari: Int)] {
        try sql.toate("SELECT d.materie, count(*) FROM intrebare q JOIN document d ON d.id=q.doc GROUP BY d.materie ORDER BY d.materie") { ($0.text(0), $0.int(1)) }
    }
}
