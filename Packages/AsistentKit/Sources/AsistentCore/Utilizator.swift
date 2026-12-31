import Foundation

/// Istoricul, favoritele și progresul. Stau doar pe ceas, într-un fișier separat de date.
public final class Utilizator {
    let sql: BazaSQL
    public init(cale: String) throws {
        sql = try BazaSQL(cale, cale == ":memory:" ? .memorie : .scriere)
        try sql.executa("""
        PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL;
        CREATE TABLE IF NOT EXISTS istoric(id INTEGER PRIMARY KEY, moment REAL, intrebare TEXT, plat TEXT, raspuns TEXT, sursa TEXT, cheie TEXT, fel TEXT);
        CREATE TABLE IF NOT EXISTS favorit(cheie TEXT PRIMARY KEY, titlu TEXT, materie TEXT, moment REAL);
        CREATE TABLE IF NOT EXISTS card(id TEXT PRIMARY KEY, materie TEXT, usurinta REAL, interval REAL, repetari INTEGER, scadenta REAL);
        CREATE TABLE IF NOT EXISTS test(id INTEGER PRIMARY KEY, moment REAL, materie TEXT, corect INTEGER);
        CREATE INDEX IF NOT EXISTS card_scadenta ON card(scadenta);
        PRAGMA user_version=1;
        """)
    }

    // MARK: Istoric
    public struct Intrare: Identifiable, Hashable, Sendable { public let id: Int, moment: Date, intrebare: String, raspuns: String, sursa: String, cheie: String, fel: String }
    @discardableResult public func noteaza(intrebare: String, raspuns: String, sursa: String, cheie: String, fel: String, moment: Date = Date()) throws -> Int {
        try sql.ruleaza("INSERT INTO istoric(moment,intrebare,plat,raspuns,sursa,cheie,fel) VALUES(?,?,?,?,?,?,?)", [.real(moment.timeIntervalSince1970), .text(intrebare), .text(Text.faraDiacritice(intrebare + " " + raspuns)), .text(raspuns), .text(sursa), .text(cheie), .text(fel)])
        return sql.ultimulID
    }
    public func istoric(cauta: String = "", limita: Int = 100) throws -> [Intrare] {
        let t = Text.faraDiacritice(cauta).trimmingCharacters(in: .whitespaces)
        return try sql.toate("SELECT id,moment,intrebare,raspuns,sursa,cheie,fel FROM istoric WHERE ?='' OR instr(plat,?)>0 ORDER BY moment DESC, id DESC LIMIT ?", [.text(t), .text(t), .numar(limita)]) {
            Intrare(id: $0.int(0), moment: Date(timeIntervalSince1970: $0.real(1)), intrebare: $0.text(2), raspuns: $0.text(3), sursa: $0.text(4), cheie: $0.text(5), fel: $0.text(6)) }
    }
    public func stergeIstoric(_ id: Int) throws { try sql.ruleaza("DELETE FROM istoric WHERE id=?", [.numar(id)]) }

    // MARK: Favorite
    public struct Favorit: Identifiable, Hashable, Sendable { public var id: String { cheie }; public let cheie: String, titlu: String, materie: String }
    public func favorite() throws -> [Favorit] { try sql.toate("SELECT cheie,titlu,materie FROM favorit ORDER BY moment DESC") { Favorit(cheie: $0.text(0), titlu: $0.text(1), materie: $0.text(2)) } }
    public func eFavorit(_ cheie: String) -> Bool { ((try? sql.unul("SELECT 1 FROM favorit WHERE cheie=?", [.text(cheie)]) { $0.int(0) }) ?? nil) != nil }
    /// Întoarce starea nouă.
    @discardableResult public func comutaFavorit(cheie: String, titlu: String, materie: String) throws -> Bool {
        if eFavorit(cheie) { try sql.ruleaza("DELETE FROM favorit WHERE cheie=?", [.text(cheie)]); return false }
        try sql.ruleaza("INSERT INTO favorit VALUES(?,?,?,?)", [.text(cheie), .text(titlu), .text(materie), .real(Date().timeIntervalSince1970)]); return true
    }

    // MARK: Repetiție spațiată (SM-2, cu trei răspunsuri)
    public enum Nota: Int, CaseIterable, Sendable { case gresit, greu, usor }
    public struct Card: Equatable, Sendable { public var usurinta = 2.5, interval = 0.0, repetari = 0; public init() {}
        public init(usurinta: Double, interval: Double, repetari: Int) { self.usurinta = usurinta; self.interval = interval; self.repetari = repetari } }

    /// Intervalul următor, în zile. Greșit: peste 10 minute.
    public static func urmatorul(_ c: Card, _ n: Nota) -> Card {
        var r = c
        switch n {
        case .gresit: r.repetari = 0; r.interval = 10.0 / 1440; r.usurinta = max(1.3, c.usurinta - 0.2)
        case .greu: r.repetari += 1; r.interval = c.repetari == 0 ? 1 : max(c.interval * 1.2, c.interval + 1); r.usurinta = max(1.3, c.usurinta - 0.15)
        case .usor: r.repetari += 1; r.interval = c.repetari == 0 ? 1 : c.repetari == 1 ? 4 : c.interval * c.usurinta; r.usurinta = min(3, c.usurinta + 0.05)
        }
        r.interval = min(r.interval, 365)
        return r
    }
    public func card(_ id: String) throws -> Card? { try sql.unul("SELECT usurinta,interval,repetari FROM card WHERE id=?", [.text(id)]) { Card(usurinta: $0.real(0), interval: $0.real(1), repetari: $0.int(2)) } }
    public func raspundeCard(_ id: String, materie: String, _ n: Nota, acum: Date = Date()) throws {
        let c = Utilizator.urmatorul(try card(id) ?? Card(), n)
        try sql.ruleaza("INSERT OR REPLACE INTO card VALUES(?,?,?,?,?,?)", [.text(id), .text(materie), .real(c.usurinta), .real(c.interval), .numar(c.repetari), .real(acum.timeIntervalSince1970 + c.interval * 86400)])
        try noteazaTest(materie: materie, corect: n != .gresit, moment: acum)
    }
    public func scadente(acum: Date = Date(), limita: Int = 30) throws -> [String] { try sql.toate("SELECT id FROM card WHERE scadenta<=? ORDER BY scadenta LIMIT ?", [.real(acum.timeIntervalSince1970), .numar(limita)]) { $0.text(0) } }

    // MARK: Statistici
    public func noteazaTest(materie: String, corect: Bool, moment: Date = Date()) throws { try sql.ruleaza("INSERT INTO test(moment,materie,corect) VALUES(?,?,?)", [.real(moment.timeIntervalSince1970), .text(materie), .numar(corect ? 1 : 0)]) }
    public struct Statistica: Identifiable, Hashable, Sendable { public var id: String { materie }; public let materie: String, corecte: Int, total: Int }
    public func statistici() throws -> [Statistica] { try sql.toate("SELECT materie,sum(corect),count(*) FROM test GROUP BY materie ORDER BY count(*) DESC") { Statistica(materie: $0.text(0), corecte: $0.int(1), total: $0.int(2)) } }

    /// Răspunsurile din ultimele `n` zile, de la cea mai veche la azi. Zilele se numără în fusul ceasului.
    public func peZile(_ n: Int = 7, acum: Date = Date(), calendar: Calendar = .current) throws -> [(zi: Date, corecte: Int, total: Int)] {
        let azi = calendar.startOfDay(for: acum), zile = (0..<n).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: azi) }
        guard let prima = zile.first else { return [] }
        var r = zile.map { (zi: $0, corecte: 0, total: 0) }
        try sql.ruleaza("SELECT moment,corect FROM test WHERE moment>=?", [.real(prima.timeIntervalSince1970)]) {
            let z = calendar.startOfDay(for: Date(timeIntervalSince1970: $0.real(0))); if let i = zile.firstIndex(of: z) { r[i].total += 1; r[i].corecte += $0.int(1) }
            return true
        }
        return r
    }
    public func carduri(acum: Date = Date()) throws -> (scadente: Int, total: Int) { try sql.unul("SELECT coalesce(sum(scadenta<=?),0),count(*) FROM card", [.real(acum.timeIntervalSince1970)]) { ($0.int(0), $0.int(1)) } ?? (0, 0) }

    /// Șterge tot ce ține de utilizator. Datele descărcate rămân.
    public func stergeTot() throws { try sql.executa("DELETE FROM istoric; DELETE FROM favorit; DELETE FROM card; DELETE FROM test; VACUUM;") }
}
