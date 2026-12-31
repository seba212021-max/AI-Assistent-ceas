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
}

/// Un pasaj găsit sau citit.
public struct Pasaj: Hashable, Sendable, Identifiable {
    public var id: String { "\(fisa.id)#\(nr)" }
    public let fisa: FisaDocument
    public let nr: Int, titlu: String, text: String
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
    /// documente înlocuite de un pachet de noutăți; nu mai apar în rezultate
    var ascunse: Set<Int> = []

    public init(cale: String) throws {
        sql = try BazaSQL(cale)
        var m: [String: String] = [:]
        try sql.ruleaza("SELECT cheie, val FROM meta") { m[$0.text(0)] = $0.text(1); return true }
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
        try sql.toate("SELECT materie, count(*) FROM document GROUP BY materie ORDER BY materie") { ($0.text(0), $0.int(1)) }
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
            let corp = Text.cuvinte(bucata).map(Text.radacina)
            let cap = Text.cuvinte(titluSectiune + " " + (numar == 0 ? d.capitol + " " + d.cuvinte : d.cuvinte)).map(Text.radacina)
            try sql.ruleaza("INSERT INTO cauta(rowid,titlu,cap,corp) VALUES(?,?,?,?)", [.numar(rid), .text(titlu), .text(cap.joined(separator: " ")), .text(corp.joined(separator: " "))])
            for t in Set(corp).union(cap).union(titlu.split(separator: " ").map(String.init)) { termeni[t, default: 0] += 1 }
            pasaje += 1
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
    public func retrage(cheie: String) throws { try sql.ruleaza("INSERT OR IGNORE INTO retras VALUES(?)", [.text(cheie)]) }

    @discardableResult public func incheie() throws -> Int {
        for (t, n) in termeni.sorted(by: { $0.key < $1.key }) where n >= prag { try sql.ruleaza("INSERT INTO vocab VALUES(?,?)", [.text(t), .numar(n)]) }
        try sql.ruleaza("INSERT INTO meta VALUES('pasaje',?)", [.text(String(pasaje))])
        try sql.executa("INSERT INTO cauta(cauta) VALUES('optimize'); COMMIT; CREATE INDEX pasaj_doc ON pasaj(doc, nr); CREATE INDEX doc_loc ON document(materie, clasa, capitol, ordine); CREATE INDEX doc_tip ON document(tip); CREATE INDEX intrebare_doc ON intrebare(doc); ANALYZE; VACUUM;")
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
