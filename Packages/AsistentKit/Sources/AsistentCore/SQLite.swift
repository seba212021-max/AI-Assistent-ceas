import CSQLite
import CZlib
import Foundation

public struct EroareSQL: Error, CustomStringConvertible {
    public let cod: Int32, text: String
    public var description: String { "SQLite \(cod): \(text)" }
}

private let copiaza = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// O conexiune SQLite. Se folosește de pe un singur fir odată.
public final class BazaSQL {
    let db: OpaquePointer
    private var pregatite: [String: OpaquePointer] = [:]
    public let cale: String

    public enum Mod { case citire, scriere, memorie }

    public init(_ cale: String, _ mod: Mod = .citire) throws {
        var p: OpaquePointer?
        let steaguri: Int32
        switch mod {
        case .citire: steaguri = SQLITE_OPEN_READONLY
        case .scriere: steaguri = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
        case .memorie: steaguri = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_MEMORY
        }
        let r = sqlite3_open_v2(cale, &p, steaguri | SQLITE_OPEN_NOMUTEX, nil)
        guard r == SQLITE_OK, let p else {
            let t = p.map { String(cString: sqlite3_errmsg($0)) } ?? "nu se deschide"
            sqlite3_close_v2(p)
            throw EroareSQL(cod: r, text: t)
        }
        db = p
        self.cale = cale
        sqlite3_busy_timeout(db, 3000)
        // memorie puțină: 512 KB de pagini, restul vine din fișierul mapat
        try executa("PRAGMA cache_size=-512")
        if mod == .citire { try executa("PRAGMA mmap_size=268435456; PRAGMA query_only=1") }
    }

    deinit {
        for s in pregatite.values { sqlite3_finalize(s) }
        sqlite3_close_v2(db)
    }

    func eroare(_ r: Int32) -> EroareSQL { EroareSQL(cod: r, text: String(cString: sqlite3_errmsg(db))) }

    public func executa(_ sql: String) throws {
        let r = sqlite3_exec(db, sql, nil, nil, nil)
        guard r == SQLITE_OK else { throw eroare(r) }
    }

    public enum Valoare: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral, ExpressibleByNilLiteral {
        case text(String), numar(Int), real(Double), date(Data), nimic
        public init(stringLiteral v: String) { self = .text(v) }
        public init(integerLiteral v: Int) { self = .numar(v) }
        public init(floatLiteral v: Double) { self = .real(v) }
        public init(nilLiteral: ()) { self = .nimic }
    }

    public struct Rand {
        let s: OpaquePointer
        public func int(_ i: Int32) -> Int { Int(sqlite3_column_int64(s, i)) }
        public func real(_ i: Int32) -> Double { sqlite3_column_double(s, i) }
        public func text(_ i: Int32) -> String { sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" }
        public func data(_ i: Int32) -> Data {
            guard let p = sqlite3_column_blob(s, i) else { return Data() }
            return Data(bytes: p, count: Int(sqlite3_column_bytes(s, i)))
        }
        public func gol(_ i: Int32) -> Bool { sqlite3_column_type(s, i) == SQLITE_NULL }
    }

    /// Rulează o comandă cu parametri; `rand` e chemat pentru fiecare rezultat și întoarce false ca să se oprească.
    public func ruleaza(_ sql: String, _ v: [Valoare] = [], _ rand: (Rand) throws -> Bool = { _ in true }) throws {
        let s: OpaquePointer
        if let e = pregatite[sql] { s = e } else {
            var p: OpaquePointer?
            let r = sqlite3_prepare_v3(db, sql, -1, UInt32(SQLITE_PREPARE_PERSISTENT), &p, nil)
            guard r == SQLITE_OK, let p else { throw eroare(r) }
            pregatite[sql] = p; s = p
        }
        defer { sqlite3_reset(s); sqlite3_clear_bindings(s) }
        for (k, x) in v.enumerated() {
            let i = Int32(k + 1)
            switch x {
            case .text(let t): sqlite3_bind_text(s, i, t, -1, copiaza)
            case .numar(let n): sqlite3_bind_int64(s, i, Int64(n))
            case .real(let d): sqlite3_bind_double(s, i, d)
            case .date(let d): _ = d.withUnsafeBytes { sqlite3_bind_blob64(s, i, $0.baseAddress, sqlite3_uint64(d.count), copiaza) }
            case .nimic: sqlite3_bind_null(s, i)
            }
        }
        while true {
            let r = sqlite3_step(s)
            if r == SQLITE_DONE { return }
            guard r == SQLITE_ROW else { throw eroare(r) }
            if try !rand(Rand(s: s)) { return }
        }
    }

    public func toate<T>(_ sql: String, _ v: [Valoare] = [], _ f: (Rand) throws -> T) throws -> [T] {
        var r: [T] = []
        try ruleaza(sql, v) { r.append(try f($0)); return true }
        return r
    }
    public func unul<T>(_ sql: String, _ v: [Valoare] = [], _ f: (Rand) throws -> T) throws -> T? {
        var r: T?
        try ruleaza(sql, v) { r = try f($0); return false }
        return r
    }
    public func tranzactie(_ f: () throws -> Void) throws {
        try executa("BEGIN IMMEDIATE")
        do { try f(); try executa("COMMIT") } catch { try? executa("ROLLBACK"); throw error }
    }
    public var ultimulID: Int { Int(sqlite3_last_insert_rowid(db)) }

    /// Verificarea rapidă a unui pachet proaspăt descărcat.
    public func intreaga() -> Bool { (try? unul("PRAGMA quick_check(1)") { $0.text(0) }) == "ok" }
}

/// Comprimare deflate cu dicționar comun: pasajele scurte se strâng mult mai bine așa.
public enum Zip {
    public static func strange(_ d: Data, dictionar: Data, nivel: Int32 = 9) -> Data? {
        var z = z_stream()
        guard cz_deflate(&z, nivel) == Z_OK else { return nil }
        defer { deflateEnd(&z) }
        if !dictionar.isEmpty { _ = dictionar.withUnsafeBytes { deflateSetDictionary(&z, $0.bindMemory(to: Bytef.self).baseAddress, uInt(dictionar.count)) } }
        var r = Data(count: Int(deflateBound(&z, uLong(d.count))))
        let marime = r.count
        let cod = d.withUnsafeBytes { a in
            r.withUnsafeMutableBytes { b -> Int32 in
                z.next_in = UnsafeMutablePointer(mutating: a.bindMemory(to: Bytef.self).baseAddress)
                z.avail_in = uInt(d.count)
                z.next_out = b.bindMemory(to: Bytef.self).baseAddress
                z.avail_out = uInt(marime)
                return deflate(&z, Z_FINISH)
            }
        }
        guard cod == Z_STREAM_END else { return nil }
        r.count = Int(z.total_out)
        return r
    }

    public static func desface(_ d: Data, dictionar: Data, marime: Int) -> Data? {
        guard marime > 0 else { return Data() }
        guard marime < 32 << 20 else { return nil }
        var z = z_stream()
        guard cz_inflate(&z) == Z_OK else { return nil }
        defer { inflateEnd(&z) }
        if !dictionar.isEmpty { _ = dictionar.withUnsafeBytes { inflateSetDictionary(&z, $0.bindMemory(to: Bytef.self).baseAddress, uInt(dictionar.count)) } }
        var r = Data(count: marime)
        let cod = d.withUnsafeBytes { a in
            r.withUnsafeMutableBytes { b -> Int32 in
                z.next_in = UnsafeMutablePointer(mutating: a.bindMemory(to: Bytef.self).baseAddress)
                z.avail_in = uInt(d.count)
                z.next_out = b.bindMemory(to: Bytef.self).baseAddress
                z.avail_out = uInt(marime)
                return inflate(&z, Z_FINISH)
            }
        }
        guard cod == Z_STREAM_END, Int(z.total_out) == marime else { return nil }
        return r
    }
}
