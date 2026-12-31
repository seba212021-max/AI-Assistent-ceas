import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif

// MARK: Manifest

/// Ce se poate descărca. Publicat în GitHub Releases, sub eticheta „date”.
public struct Manifest: Codable, Sendable, Equatable {
    public static let schema = 1
    public var schema: Int, data: String
    public var pachete: [PachetLa]
    public var noutati: [Noutate]
    public init(schema: Int = Manifest.schema, data: String, pachete: [PachetLa], noutati: [Noutate] = []) { self.schema = schema; self.data = data; self.pachete = pachete; self.noutati = noutati }
}
public struct Noutate: Codable, Sendable, Equatable, Identifiable {
    public var id: String { data + titlu }
    public var data: String, titlu: String, materie: String
    public init(data: String, titlu: String, materie: String) { self.data = data; self.titlu = titlu; self.materie = materie }
}
public struct PachetLa: Codable, Sendable, Equatable, Identifiable {
    public enum Fel: String, Codable, Sendable { case model, date, noutati }
    public var id: String, nume: String, fel: Fel, versiune: String, descriere: String
    public var octeti: Int, sha256: String
    public var recomandat: Bool
    public var parti: [Parte]
    /// Formatul bazei. Una mai nouă decât știe aplicația nici nu se descarcă.
    public var schema: Int?
    public var potrivit: Bool { (schema ?? 1) <= Pachet.schema }
    public var fisier: String { "\(id)@\(versiune).\(fel == .model ? "gguf" : "db")" }
    public init(id: String, nume: String, fel: Fel, versiune: String, descriere: String = "", octeti: Int, sha256: String, recomandat: Bool = true, parti: [Parte], schema: Int? = nil) {
        self.id = id; self.nume = nume; self.fel = fel; self.versiune = versiune; self.descriere = descriere; self.octeti = octeti; self.sha256 = sha256; self.recomandat = recomandat; self.parti = parti; self.schema = schema
    }
}
public struct Parte: Codable, Sendable, Equatable {
    public var url: String, octeti: Int, sha256: String
    public init(url: String, octeti: Int, sha256: String) { self.url = url; self.octeti = octeti; self.sha256 = sha256 }
}

public enum EroareDate: Error, Equatable, LocalizedError {
    case spatiu(lipsesc: Int), corupt(String), retea(String), manifest(String), versiune(String), faraRaspuns
    public var errorDescription: String? {
        switch self {
        case .spatiu(let n): "Not enough space on the watch. You need \(Marime.text(n)) more."
        case .corupt(let f): "The file \(f) arrived damaged. It will be downloaded again."
        case .retea(let m): "Connection interrupted. \(m)"
        case .manifest(let m): "The data list cannot be read. \(m)"
        case .faraRaspuns: "Connection interrupted. The server did not answer in time. Try again."
        case .versiune(let n): "“\(n)” needs a newer version of the app. Install the latest build, then update again."
        }
    }
}

public enum Marime {
    public static func text(_ n: Int) -> String {
        let d = Double(n)
        return (d >= 1e9 ? String(format: "%.2f GB", d / 1e9) : d >= 1e6 ? String(format: "%.0f MB", d / 1e6) : String(format: "%.0f kB", max(d / 1e3, n > 0 ? 1 : 0)))
    }
}

// MARK: SHA-256

public struct Suma {
    #if canImport(CryptoKit)
    private var h = CryptoKit.SHA256()
    public init() {}
    public mutating func adauga(_ d: Data) { h.update(data: d) }
    public mutating func hex() -> String { h.finalize().map { String(format: "%02x", $0) }.joined() }
    #else
    private var h: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
    private var rest: [UInt8] = [], total: UInt64 = 0
    private static let k: [UInt32] = {
        // părțile fracționare ale rădăcinilor cubice ale primelor 64 de numere prime
        var p: [UInt32] = [], n = 2
        while p.count < 64 { if (2..<n).allSatisfy({ n % $0 != 0 }) { let r = cbrtl(Float80(n)); p.append(UInt32((r - r.rounded(.down)) * 4294967296)) }; n += 1 }
        return p
    }()
    public init() {}
    private mutating func bloc(_ p: UnsafePointer<UInt8>) {
        withUnsafeTemporaryAllocation(of: UInt32.self, capacity: 64) { w in
            for i in 0..<16 { w[i] = UInt32(p[4 * i]) << 24 | UInt32(p[4 * i + 1]) << 16 | UInt32(p[4 * i + 2]) << 8 | UInt32(p[4 * i + 3]) }
            @inline(__always) func r(_ x: UInt32, _ n: UInt32) -> UInt32 { x >> n | x << (32 - n) }
            for i in 16..<64 {
                let a = w[i - 15], b = w[i - 2]
                w[i] = w[i - 16] &+ (r(a, 7) ^ r(a, 18) ^ a >> 3) &+ w[i - 7] &+ (r(b, 17) ^ r(b, 19) ^ b >> 10)
            }
            var (a, b, c, d) = (h[0], h[1], h[2], h[3]), (e, f, g, z) = (h[4], h[5], h[6], h[7])
            Suma.k.withUnsafeBufferPointer { k in
                for i in 0..<64 {
                    let t1 = z &+ (r(e, 6) ^ r(e, 11) ^ r(e, 25)) &+ (e & f ^ ~e & g) &+ k[i] &+ w[i]
                    let t2 = (r(a, 2) ^ r(a, 13) ^ r(a, 22)) &+ (a & b ^ a & c ^ b & c)
                    z = g; g = f; f = e; e = d &+ t1; d = c; c = b; b = a; a = t1 &+ t2
                }
            }
            h[0] &+= a; h[1] &+= b; h[2] &+= c; h[3] &+= d; h[4] &+= e; h[5] &+= f; h[6] &+= g; h[7] &+= z
        }
    }
    public mutating func adauga(_ d: Data) {
        total += UInt64(d.count)
        let v = rest + [UInt8](d)
        var i = 0
        v.withUnsafeBufferPointer { p in while i + 64 <= v.count { bloc(p.baseAddress! + i); i += 64 } }
        rest = Array(v[i...])
    }
    public mutating func hex() -> String {
        let biti = total * 8
        var u: [UInt8] = [0x80]; while (rest.count + u.count) % 64 != 56 { u.append(0) }
        for i in (0..<8).reversed() { u.append(UInt8(truncatingIfNeeded: biti >> UInt64(8 * i))) }
        adauga(Data(u))
        return h.map { String(format: "%08x", $0) }.joined()
    }
    #endif

    public static func fisier(_ u: URL) throws -> String {
        let f = try FileHandle(forReadingFrom: u); defer { try? f.close() }
        var s = Suma()
        while try autoreleasepoolCompat({ guard let d = try f.read(upToCount: 1 << 18), !d.isEmpty else { return false }; s.adauga(d); return true }) {}
        return s.hex()
    }
}
@inline(__always) func autoreleasepoolCompat<T>(_ f: () throws -> T) rethrows -> T {
    #if canImport(ObjectiveC)
    return try autoreleasepool(invoking: f)
    #else
    return try f()
    #endif
}

// MARK: Depozitul de pe ceas

/// Ține datele descărcate. Un pachet devine activ abia după ce a fost verificat complet;
/// până atunci, și dacă ceva se întrerupe, rămâne activ cel vechi.
///
///     <radacina>/activ.json            ce versiune e folosită
///     <radacina>/Pachete/<fișiere>     doar fișiere verificate
///     <radacina>/Descarcari/<fișier>/  bucăți în lucru
public final class Depozit: @unchecked Sendable {
    public struct Activ: Codable, Equatable, Sendable { public var versiune: String, fisier: String, octeti: Int, sha256: String, fel: PachetLa.Fel, nume: String }

    public let radacina: URL
    private let fm = FileManager.default
    private let lacat = NSRecursiveLock()
    var pachete: URL { radacina.appendingPathComponent("Pachete") }
    var descarcari: URL { radacina.appendingPathComponent("Descarcari") }
    var fisierActiv: URL { radacina.appendingPathComponent("activ.json") }
    /// Rezerva lăsată liberă pe ceas, ca sistemul să nu rămână fără loc.
    public var rezerva = 300_000_000
    public var spatiuLiber: () -> Int = { 0 }

    public init(radacina: URL) throws {
        self.radacina = radacina
        for u in [radacina, pachete, descarcari] { try fm.createDirectory(at: u, withIntermediateDirectories: true) }
        #if !os(Linux)
        var r = radacina, v = URLResourceValues(); v.isExcludedFromBackup = true; try? r.setResourceValues(v)
        #endif
        spatiuLiber = { [radacina] in
            ((try? FileManager.default.attributesOfFileSystem(forPath: radacina.path))?[.systemFreeSize] as? NSNumber)?.intValue ?? 0
        }
        curata()
    }

    private func blocat<T>(_ f: () throws -> T) rethrows -> T { lacat.lock(); defer { lacat.unlock() }; return try f() }

    public var active: [String: Activ] {
        blocat {
            guard let d = try? Data(contentsOf: fisierActiv), let r = try? JSONDecoder().decode([String: Activ].self, from: d) else { return [:] }
            return r.filter { fm.fileExists(atPath: pachete.appendingPathComponent($0.value.fisier).path) }
        }
    }
    private func scrie(_ a: [String: Activ]) throws { try JSONEncoder().encode(a).write(to: fisierActiv, options: .atomic) }
    public func cale(_ id: String) -> URL? { active[id].map { pachete.appendingPathComponent($0.fisier) } }

    /// La pornire: șterge fișierele pe care nu le mai folosește nimeni (rămase după o închidere bruscă).
    public func curata() {
        blocat {
            let bune = Set(active.values.map(\.fisier))
            // fără activ.json citibil nu ștergem nimic: mai bine loc ocupat decât date pierdute
            guard !bune.isEmpty else { return }
            for f in (try? fm.contentsOfDirectory(atPath: pachete.path)) ?? [] where !bune.contains(f) && !f.hasSuffix("-wal") && !f.hasSuffix("-shm") { try? fm.removeItem(at: pachete.appendingPathComponent(f)) }
        }
    }
    public func sterge(_ id: String) throws {
        try blocat {
            var a = active
            guard let x = a.removeValue(forKey: id) else { return }
            try scrie(a)
            try? fm.removeItem(at: pachete.appendingPathComponent(x.fisier))
        }
    }

    // MARK: Descărcarea pe bucăți

    struct Stare: Codable { var sha256: String; var lipite: Int }
    func dosar(_ p: PachetLa) -> URL { descarcari.appendingPathComponent(p.fisier) }
    private func intreg(_ p: PachetLa) -> URL { dosar(p).appendingPathComponent("intreg") }
    private func bucata(_ p: PachetLa, _ i: Int) -> URL { dosar(p).appendingPathComponent("p\(i)") }
    private func marime(_ u: URL) -> Int { ((try? fm.attributesOfItem(atPath: u.path))?[.size] as? NSNumber)?.intValue ?? 0 }

    /// Câte bucăți sunt deja lipite și verificate. Repară resturile unei închideri bruște.
    private func stare(_ p: PachetLa) throws -> Int {
        let f = dosar(p).appendingPathComponent("stare.json")
        guard let d = try? Data(contentsOf: f), let s = try? JSONDecoder().decode(Stare.self, from: d), s.sha256 == p.sha256, s.lipite <= p.parti.count else {
            try? fm.removeItem(at: dosar(p))
            try fm.createDirectory(at: dosar(p), withIntermediateDirectories: true)
            fm.createFile(atPath: intreg(p).path, contents: nil)
            try JSONEncoder().encode(Stare(sha256: p.sha256, lipite: 0)).write(to: f, options: .atomic)
            return 0
        }
        let asteptat = p.parti.prefix(s.lipite).reduce(0) { $0 + $1.octeti }, are = marime(intreg(p))
        if are < asteptat { try? fm.removeItem(at: dosar(p)); return try stare(p) }
        if are > asteptat { let h = try FileHandle(forWritingTo: intreg(p)); try h.truncate(atOffset: UInt64(asteptat)); try h.close() }   // bucată lipită doar pe jumătate
        return s.lipite
    }

    /// Bucățile care mai trebuie descărcate, în ordine.
    public func lipsa(_ p: PachetLa) throws -> [Int] {
        try blocat { let n = try stare(p); return (n..<p.parti.count).filter { !fm.fileExists(atPath: bucata(p, $0).path) } }
    }
    public func progres(_ p: PachetLa) -> Int {
        blocat { (try? lipsa(p)).map { l in p.parti.enumerated().reduce(0) { $0 + (l.contains($1.offset) ? 0 : $1.element.octeti) } } ?? 0 }
    }
    public func verificaSpatiul(_ p: PachetLa) throws { try verificaSpatiul([p]) }
    /// Locul pentru toată coada. Versiunile vechi se șterg abia după instalare, deci nu se scad.
    public func verificaSpatiul(_ l: [PachetLa]) throws {
        let ramas = l.reduce(0) { $0 + $1.octeti - progres($1) } + (l.flatMap(\.parti).map(\.octeti).max() ?? 0) * 2 + rezerva
        let liber = spatiuLiber()
        if liber < ramas { throw EroareDate.spatiu(lipsesc: ramas - liber) }
    }

    /// Primește o bucată descărcată: o verifică și o lipește. Fișierul e mutat, nu copiat.
    public func primeste(_ p: PachetLa, _ i: Int, _ fisier: URL) throws {
        let q = p.parti[i]
        // suma se face în afara lacătului: durează, iar interfața citește și ea starea
        guard marime(fisier) == q.octeti, try Suma.fisier(fisier) == q.sha256 else { try? fm.removeItem(at: fisier); throw EroareDate.corupt("\(p.nume), part \(i + 1)") }
        try blocat {
            // o bucată întârziată a unui pachet deja instalat nu mai deschide un dosar de lucru
            guard active[p.id]?.fisier != p.fisier else { try? fm.removeItem(at: fisier); return }
            var n = try stare(p)
            guard i >= n else { try? fm.removeItem(at: fisier); return }
            try? fm.removeItem(at: bucata(p, i))
            try fm.moveItem(at: fisier, to: bucata(p, i))
            while n < p.parti.count, fm.fileExists(atPath: bucata(p, n).path) {
                let h = try FileHandle(forWritingTo: intreg(p)), s = try FileHandle(forReadingFrom: bucata(p, n))
                try h.seekToEnd()
                while try autoreleasepoolCompat({ guard let d = try s.read(upToCount: 1 << 18), !d.isEmpty else { return false }; try h.write(contentsOf: d); return true }) {}
                try h.synchronize(); try h.close(); try s.close()
                n += 1
                try JSONEncoder().encode(Stare(sha256: p.sha256, lipite: n)).write(to: dosar(p).appendingPathComponent("stare.json"), options: .atomic)
                try fm.removeItem(at: bucata(p, n - 1))
            }
        }
    }

    /// Ultimul pas: suma întregului fișier, deschiderea lui de probă, apoi comutarea. Versiunea veche dispare doar la sfârșit.
    public func instaleaza(_ p: PachetLa, proba: (URL) throws -> Bool = Depozit.proba) throws {
        guard active[p.id]?.fisier != p.fisier else { return }
        guard try lipsa(p).isEmpty else { throw EroareDate.retea("Download not finished.") }
        let f = intreg(p)
        do {
            guard marime(f) == p.octeti, try Suma.fisier(f) == p.sha256 else { throw EroareDate.corupt(p.nume) }
            do { guard try proba(f) else { throw EroareDate.corupt(p.nume) } } catch let e as EroareDate { if case .versiune = e { throw EroareDate.versiune(p.nume) }; throw e }
        } catch { renunta(p); throw error }
        try blocat {
            let tinta = pachete.appendingPathComponent(p.fisier)
            var a = active
            let vechi = a[p.id]
            if fm.fileExists(atPath: tinta.path) { try fm.removeItem(at: tinta) }
            try fm.moveItem(at: f, to: tinta)
            a[p.id] = Activ(versiune: p.versiune, fisier: p.fisier, octeti: p.octeti, sha256: p.sha256, fel: p.fel, nume: p.nume)
            try scrie(a)   // de aici înainte versiunea nouă e cea folosită
            try? fm.removeItem(at: dosar(p))
            if let vechi, vechi.fisier != p.fisier { try? fm.removeItem(at: pachete.appendingPathComponent(vechi.fisier)) }
        }
    }
    /// Se deschide? Modelul începe cu „GGUF”, o bază trece verificarea SQLite.
    public static func proba(_ u: URL) throws -> Bool {
        let h = try FileHandle(forReadingFrom: u); defer { try? h.close() }
        let cap = try h.read(upToCount: 16) ?? Data()
        if cap.prefix(4) == Data("GGUF".utf8) { return true }
        guard cap == Data("SQLite format 3\0".utf8) else { return false }
        do { return try Pachet(cale: u.path).pasaje >= 0 } catch let e as EroareDate { throw e } catch { return false }
    }
    public func renunta(_ p: PachetLa) { blocat { try? fm.removeItem(at: dosar(p)) } }
    /// Șterge dosarele de lucru ale versiunilor care nu mai sunt în listă: altfel ar ocupa locul degeaba, pentru totdeauna.
    public func curataDescarcari(pastreaza: Set<String>) {
        blocat { for f in (try? fm.contentsOfDirectory(atPath: descarcari.path)) ?? [] where !pastreaza.contains(f) { try? fm.removeItem(at: descarcari.appendingPathComponent(f)) } }
    }

    /// Ce e de adus: pachetele alese care lipsesc sau au altă versiune.
    public func deAdus(_ m: Manifest, alese: Set<String>) -> [PachetLa] {
        let a = active
        return m.pachete.filter { $0.potrivit && (alese.contains($0.id) || $0.fel == .noutati) && a[$0.id]?.versiune != $0.versiune }
    }
}

// MARK: Descărcarea în prim-plan

/// Cum ajunge un fișier de la o adresă pe disc. Pe ceas: URLSession; în teste: orice.
public protocol Transport: Sendable { func adu(_ url: URL) async throws -> URL }

public struct TransportURL: Transport {
    let sesiune: URLSession
    public init(_ s: URLSession = .shared) { sesiune = s }
    public func adu(_ url: URL) async throws -> URL {
        let t = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let (d, r): (Data, URLResponse) = try await sesiune.data(from: url)
        try d.write(to: t)
        if let c = (r as? HTTPURLResponse)?.statusCode, c != 200 { try? FileManager.default.removeItem(at: t); throw EroareDate.retea("The server answered \(c).") }
        return t
    }
}

/// Rulează `f` în afara firului interfeței și renunță după `secunde`, chiar dacă `f` nu se mai întoarce niciodată.
/// Prima cerere din viața unei instalări a rămas uneori fără răspuns și fără eroare; ecranul trebuie să spună ceva oricum.
public func cuLimita<T: Sendable>(_ secunde: Double, _ f: @escaping @Sendable () async throws -> T) async throws -> T {
    let (flux, gata) = AsyncThrowingStream<T, Error>.makeStream()
    let t = Task.detached { do { gata.yield(try await f()); gata.finish() } catch { gata.finish(throwing: error) } }
    let ceas = Task.detached { try await Task.sleep(nanoseconds: UInt64(secunde * 1e9)); gata.finish(throwing: EroareDate.faraRaspuns); t.cancel() }
    defer { ceas.cancel() }
    for try await x in flux { return x }
    throw CancellationError()
}

public struct Descarcator: Sendable {
    public let depozit: Depozit, transport: Transport
    public var incercari = 3
    public var pauzaIntreIncercari: UInt64 = 2_000_000_000
    public init(_ d: Depozit, _ t: Transport) { depozit = d; transport = t }

    public func manifest(_ u: URL) async throws -> Manifest {
        let f: URL
        do { f = try await transport.adu(u) } catch let e as EroareDate { throw e } catch { throw EroareDate.retea(error.localizedDescription) }
        defer { try? FileManager.default.removeItem(at: f) }
        guard let m = try? JSONDecoder().decode(Manifest.self, from: Data(contentsOf: f)) else { throw EroareDate.manifest("Wrong format.") }
        guard m.schema <= Manifest.schema else { throw EroareDate.manifest("Install the new version of the app.") }
        return m
    }

    /// Descarcă și instalează un pachet. Se poate opri oricând (Task.cancel) și reia de unde a rămas.
    public func aduce(_ p: PachetLa, progres: @Sendable (Int) -> Void = { _ in }) async throws {
        try depozit.verificaSpatiul(p)
        progres(depozit.progres(p))
        for i in try depozit.lipsa(p) {
            var k = 0
            while true {
                try Task.checkCancellation()
                do {
                    guard let u = URL(string: p.parti[i].url) else { throw EroareDate.manifest(p.parti[i].url) }
                    try depozit.primeste(p, i, try await transport.adu(u))
                    break
                } catch is CancellationError { throw CancellationError() } catch {
                    if (error as? URLError)?.code == .cancelled { throw CancellationError() }
                    k += 1
                    if k >= incercari { throw (error as? EroareDate) ?? EroareDate.retea(error.localizedDescription) }
                    try await Task.sleep(nanoseconds: pauzaIntreIncercari * UInt64(k))
                }
            }
            progres(depozit.progres(p))
        }
        try depozit.instaleaza(p)
    }
}

/// Regula celor 5 zile.
public enum Calendar5 {
    public static func trebuie(ultima: Date?, acum: Date = Date(), zile: Double = 5) -> Bool {
        guard let ultima else { return true }
        return acum.timeIntervalSince(ultima) >= zile * 86400 || acum < ultima.addingTimeInterval(-86400)   // ceas dat înapoi
    }
}
