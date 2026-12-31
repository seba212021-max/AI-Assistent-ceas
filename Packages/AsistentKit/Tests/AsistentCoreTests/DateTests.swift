#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import AsistentCore

/// Un „server” în memorie care poate cădea sau trimite fișiere stricate.
final class ServerFals: Transport, @unchecked Sendable {
    var fisiere: [String: Data] = [:]
    var stricate: [String: Int] = [:]     // de câte ori trimite fișierul stricat
    var cadeDupa: Int?                    // după câte cereri pică rețeaua
    var cereri: [String] = []
    let lacat = NSLock()
    func adu(_ url: URL) async throws -> URL {
        let d: Data = try lacat.withLock {
            let n = url.lastPathComponent
            if let c = cadeDupa, cereri.count >= c { throw URLError(.networkConnectionLost) }
            cereri.append(n)
            guard var d = fisiere[n] else { throw EroareDate.retea("404") }
            if let k = stricate[n], k > 0 { stricate[n] = k - 1; d[0] ^= 0xFF }
            return d
        }
        let t = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try d.write(to: t); return t
    }
}

final class DateTests: XCTestCase {
    var dir: URL!
    override func setUpWithError() throws { dir = FileManager.default.temporaryDirectory.appendingPathComponent("asistent-" + UUID().uuidString); try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    func suma(_ d: Data) -> String { var s = Suma(); s.adauga(d); return s.hex() }

    func baza(_ versiune: String, id: String = "biologie", titlu: String = "Mitoza", text: String = "Mitoza este diviziunea celulei.") throws -> Data {
        let c = dir.appendingPathComponent(UUID().uuidString + ".db").path
        let k = try Constructor(cale: c, id: id, nume: "Biologie", versiune: versiune, prioritate: 0, mostre: [text])
        try k.adauga(Document(cheie: "lectie/\(titlu)", titlu: titlu, tip: .lectie, materie: "Biologie", sectiuni: [Sectiune(titlu: "Pe scurt", text: text)], sursa: Lectie.sursa))
        try k.incheie()
        return try Data(contentsOf: URL(fileURLWithPath: c))
    }
    func publica(_ d: Data, _ v: String, pe s: ServerFals, id: String = "biologie", bucata: Int = 10_000) -> PachetLa {
        var parti: [Parte] = [], i = 0
        while i < d.count {
            let x = d.subdata(in: i..<min(i + bucata, d.count)), n = "\(id)-\(v)-\(parti.count)"
            s.fisiere[n] = x; parti.append(Parte(url: "https://exemplu.test/\(n)", octeti: x.count, sha256: suma(x))); i += bucata
        }
        return PachetLa(id: id, nume: "Biologie", fel: .date, versiune: v, octeti: d.count, sha256: suma(d), parti: parti)
    }
    func depozit() throws -> Depozit { let d = try Depozit(radacina: dir.appendingPathComponent("Date")); d.rezerva = 0; d.spatiuLiber = { 1 << 40 }; return d }
    func descarcator(_ d: Depozit, _ s: ServerFals) -> Descarcator { var x = Descarcator(d, s); x.pauzaIntreIncercari = 1000; return x }

    func testSuma() {
        XCTAssertEqual(suma(Data()), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        XCTAssertEqual(suma(Data("abc".utf8)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(suma(Data(repeating: 0x61, count: 1_000_000)), "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0")
    }
    func testDescarcareNormala() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p)
        let k = try Pachet(cale: d.cale("biologie")!.path)
        XCTAssertEqual(k.versiune, "1"); XCTAssertEqual(d.active["biologie"]?.versiune, "1")
        XCTAssertFalse(FileManager.default.fileExists(atPath: d.dosar(p).path), "bucățile se șterg după instalare")
    }
    /// Rețeaua pică la jumătate, aplicația se închide, apoi se reia fără să repete bucățile bune.
    func testIntrerupereSiReluare() async throws {
        let s = ServerFals(), p = publica(try baza("1"), "1", pe: s)
        XCTAssertGreaterThan(p.parti.count, 4)
        s.cadeDupa = 3
        do { try await descarcator(try depozit(), s).aduce(p); XCTFail("trebuia să pice") } catch let e as EroareDate { guard case .retea = e else { return XCTFail("\(e)") } }
        s.cadeDupa = nil; s.cereri = []
        let d2 = try depozit()   // aplicația repornită
        XCTAssertNil(d2.cale("biologie"), "un pachet neterminat nu se folosește")
        XCTAssertEqual(try d2.lipsa(p).count, p.parti.count - 3)
        try await descarcator(d2, s).aduce(p)
        XCTAssertEqual(s.cereri.count, p.parti.count - 3)
        XCTAssertNoThrow(try Pachet(cale: d2.cale("biologie")!.path))
    }
    /// Închidere bruscă în timp ce o bucată se lipea: octeții în plus sunt tăiați.
    func testInchidereInTimpulLipirii() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        s.cadeDupa = 2
        try? await descarcator(d, s).aduce(p)
        let f = d.dosar(p).appendingPathComponent("intreg"), h = try FileHandle(forWritingTo: f)
        try h.seekToEnd(); try h.write(contentsOf: Data(repeating: 7, count: 777)); try h.close()
        s.cadeDupa = nil
        try await descarcator(try depozit(), s).aduce(p)
        XCTAssertEqual(try Suma.fisier(d.cale("biologie")!), p.sha256)
    }
    func testBucataStricataSeCereDinNou() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        s.stricate["biologie-1-1"] = 2
        try await descarcator(d, s).aduce(p)
        XCTAssertEqual(s.cereri.filter { $0 == "biologie-1-1" }.count, 3)
        XCTAssertEqual(try Suma.fisier(d.cale("biologie")!), p.sha256)
    }
    /// O actualizare stricată sau întreruptă lasă versiunea veche în funcțiune.
    func testActualizareStricataPastreazaVechea() async throws {
        let s = ServerFals(), d = try depozit(), p1 = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p1)
        let p2 = publica(try baza("2", text: "Mitoza are patru faze."), "2", pe: s)
        s.stricate["biologie-2-0"] = 99
        do { try await descarcator(d, s).aduce(p2); XCTFail("trebuia să pice") } catch { XCTAssertEqual(error as? EroareDate, .corupt("Biologie, part 1")) }
        XCTAssertEqual(try Pachet(cale: try depozit().cale("biologie")!.path).versiune, "1")
        // suma totală greșită, deși bucățile sunt bune
        var p3 = p2; p3.sha256 = String(repeating: "0", count: 64); s.stricate = [:]
        do { try await descarcator(d, s).aduce(p3); XCTFail("trebuia să pice") } catch { XCTAssertEqual(error as? EroareDate, .corupt("Biologie")) }
        XCTAssertEqual(d.active["biologie"]?.versiune, "1")
        // un fișier întreg, dar care nu e o bază
        let rau = publica(Data(repeating: 1, count: 25_000), "4", pe: s)
        do { try await descarcator(d, s).aduce(rau); XCTFail("trebuia să pice") } catch { XCTAssertEqual(error as? EroareDate, .corupt("Biologie")) }
        XCTAssertEqual(try Pachet(cale: d.cale("biologie")!.path).versiune, "1")
        try await descarcator(d, s).aduce(p2)
        XCTAssertEqual(try Pachet(cale: d.cale("biologie")!.path).versiune, "2")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: d.pachete.path).count, 1, "versiunea veche dispare după comutare")
    }
    func testSpatiuInsuficient() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        d.spatiuLiber = { 5000 }
        do { try await descarcator(d, s).aduce(p); XCTFail("trebuia să refuze") } catch let e as EroareDate { guard case .spatiu(let n) = e else { return XCTFail() }; XCTAssertGreaterThan(n, 0) }
        XCTAssertTrue(s.cereri.isEmpty, "nu descarcă nimic dacă nu e loc")
    }
    /// Două pachete care încap separat, dar nu împreună.
    func testSpatiulSeVerificaPeTotal() throws {
        let s = ServerFals(), d = try depozit(), a = publica(try baza("1"), "1", pe: s), b = publica(try baza("1", id: "fizica"), "1", pe: s, id: "fizica")
        d.spatiuLiber = { a.octeti + 25_000 }
        XCTAssertNoThrow(try d.verificaSpatiul(a)); XCTAssertNoThrow(try d.verificaSpatiul(b))
        XCTAssertThrowsError(try d.verificaSpatiul([a, b])) { guard case .spatiu? = $0 as? EroareDate else { return XCTFail("\($0)") } }
    }
    /// O versiune depășită, descărcată pe jumătate, nu ocupă locul pentru totdeauna; cea din listă rămâne.
    func testResturileVersiunilorVechiDispar() async throws {
        let s = ServerFals(), d = try depozit(), p1 = publica(try baza("1"), "1", pe: s), p2 = publica(try baza("2"), "2", pe: s)
        s.cadeDupa = 2; try? await descarcator(d, s).aduce(p1); s.cadeDupa = 4; try? await descarcator(d, s).aduce(p2)
        d.curataDescarcari(pastreaza: [p2.fisier])
        XCTAssertFalse(FileManager.default.fileExists(atPath: d.dosar(p1).path)); XCTAssertGreaterThan(d.progres(p2), 0)
    }
    /// O bucată sosită după instalare nu reface dosarul de lucru.
    func testBucataIntarziata() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p)
        try d.primeste(p, 0, try await s.adu(URL(string: p.parti[0].url)!)); try d.instaleaza(p)
        XCTAssertFalse(FileManager.default.fileExists(atPath: d.dosar(p).path)); XCTAssertNotNil(d.cale("biologie"))
    }
    /// O bază făcută pentru o aplicație mai nouă: mesaj clar, nu „fișier stricat”, iar versiunea veche rămâne.
    func testVersiuneNouaIncompatibila() async throws {
        let s = ServerFals(), d = try depozit(), p1 = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p1)
        let f = dir.appendingPathComponent("nou.db"); try baza("2").write(to: f)
        do { let q = try BazaSQL(f.path, .scriere); try q.executa("PRAGMA journal_mode=DELETE; UPDATE meta SET val='2' WHERE cheie='schema'") }
        var p2 = publica(try Data(contentsOf: f), "2", pe: s)
        do { try await descarcator(d, s).aduce(p2); XCTFail("trebuia să refuze") } catch { XCTAssertEqual(error as? EroareDate, .versiune("Biologie")) }
        XCTAssertEqual(try Pachet(cale: d.cale("biologie")!.path).versiune, "1")
        p2.schema = 2
        XCTAssertTrue(d.deAdus(Manifest(data: "", pachete: [p2]), alese: ["biologie"]).isEmpty, "nici nu se descarcă")
    }
    func testStatisticiPeZile() throws {
        let u = try Utilizator(cale: ":memory:"), acum = Date(timeIntervalSince1970: 1_800_000_000); var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Bucharest")!
        for (z, bun) in [(0, true), (0, false), (2, true), (9, true)] { try u.noteazaTest(materie: "Fizică", corect: bun, moment: acum.addingTimeInterval(-86400 * Double(z))) }
        let r = try u.peZile(7, acum: acum, calendar: c); XCTAssertEqual(r.map(\.total), [0, 0, 0, 0, 1, 0, 2]); XCTAssertEqual(r.last?.corecte, 1)
        try u.raspundeCard("a", materie: "Fizică", .usor, acum: acum); try u.raspundeCard("b", materie: "Fizică", .gresit, acum: acum)
        XCTAssertTrue(try u.carduri(acum: acum.addingTimeInterval(3600)) == (1, 2))
    }
    func testAnulareSiReluare() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        let t = Task { try await descarcator(d, s).aduce(p) { n in if n > 20_000 { withUnsafeCurrentTask { $0?.cancel() } } } }
        do { try await t.value; XCTFail("trebuia oprit") } catch { XCTAssertTrue(error is CancellationError) }
        let inainte = d.progres(p); XCTAssertGreaterThan(inainte, 0)
        try await descarcator(d, s).aduce(p)
        XCTAssertNotNil(d.cale("biologie"))
    }
    /// Mod avion: fără rețea, datele instalate se deschid și se caută la fel.
    /// Găsit în simulator: prima cerere a rămas fără răspuns, iar butonul „Update information” părea mort.
    func testServerCareTace() async throws {
        let t = Date()
        do { _ = try await cuLimita(0.2) { () -> Int in Thread.sleep(forTimeInterval: 2); return 1 }; XCTFail("trebuia să renunțe") } catch { XCTAssertEqual(error as? EroareDate, .faraRaspuns) }
        XCTAssertLessThan(Date().timeIntervalSince(t), 1.5)
        let bun = try await cuLimita(5) { 7 }; XCTAssertEqual(bun, 7)
        do { _ = try await cuLimita(5) { () -> Int in throw EroareDate.retea("x") }; XCTFail("trebuia eroarea lui") } catch { XCTAssertEqual(error as? EroareDate, .retea("x")) }
    }
    func testModAvion() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p)
        s.cadeDupa = 0
        do { _ = try await descarcator(d, s).manifest(URL(string: "https://exemplu.test/manifest.json")!); XCTFail() } catch let e as EroareDate { guard case .retea = e else { return XCTFail() } }
        let c = Cautare([try Pachet(cale: try depozit().cale("biologie")!.path)])
        XCTAssertEqual(c.cauta("ce este mitoza?").gasite.first?.pasaj.fisa.titlu, "Mitoza")
    }
    /// Reinstalare peste: aplicația nouă găsește același folder și aceleași date, chiar dacă rădăcina absolută s-a schimbat.
    func testReinstalare() async throws {
        let s = ServerFals(), d = try depozit(), p = publica(try baza("1"), "1", pe: s)
        try await descarcator(d, s).aduce(p)
        let u = try Utilizator(cale: d.radacina.appendingPathComponent("utilizator.db").path)
        try u.noteaza(intrebare: "Ce este mitoza?", raspuns: "O diviziune", sursa: "", cheie: "", fel: "gasit")
        // iOS și watchOS pot muta containerul aplicației la o altă cale
        let nou = dir.appendingPathComponent("Container nou")
        try FileManager.default.moveItem(at: d.radacina, to: nou)
        let d2 = try Depozit(radacina: nou)
        XCTAssertEqual(try Pachet(cale: d2.cale("biologie")!.path).versiune, "1")
        XCTAssertEqual(try Utilizator(cale: nou.appendingPathComponent("utilizator.db").path).istoric(cauta: "mitoză").count, 1)
    }
    /// Pachetul de noutăți înlocuiește un document fără să atingă baza mare.
    func testNoutati() throws {
        func scrie(_ d: Data, _ n: String) throws -> Pachet { let u = dir.appendingPathComponent(n); try d.write(to: u); return try Pachet(cale: u.path) }
        let baza1 = try scrie(baza("1", text: "Mitoza este diviziunea celulei. Text vechi."), "a.db"), nou = try scrie(baza("2", id: "noutati", text: "Mitoza este diviziunea celulei. Text nou."), "b.db")
        let g = Cautare([baza1, nou]).cauta("mitoza").gasite
        XCTAssertEqual(g.count, 1); XCTAssertTrue(g[0].pasaj.text.contains("nou"))
    }
    func testRegulaCinciZile() {
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertTrue(Calendar5.trebuie(ultima: nil, acum: t)); XCTAssertFalse(Calendar5.trebuie(ultima: t.addingTimeInterval(-4.9 * 86400), acum: t)); XCTAssertTrue(Calendar5.trebuie(ultima: t.addingTimeInterval(-5 * 86400), acum: t))
    }
    func testManifestJSON() throws {
        let m = Manifest(data: "2027-01-01", pachete: [PachetLa(id: "a", nume: "A", fel: .model, versiune: "1", octeti: 3, sha256: "x", parti: [])], noutati: [Noutate(data: "2027-01-01", titlu: "T", materie: "M")])
        XCTAssertEqual(try JSONDecoder().decode(Manifest.self, from: JSONEncoder().encode(m)), m)
    }
}

final class UtilizatorTests: XCTestCase {
    func testRepetitie() throws {
        var c = Utilizator.Card(); var zile: [Double] = []
        for _ in 0..<5 { c = Utilizator.urmatorul(c, .usor); zile.append(c.interval) }
        XCTAssertEqual(zile[0], 1); XCTAssertEqual(zile[1], 4); XCTAssertEqual(zile, zile.sorted())
        XCTAssertLessThan(Utilizator.urmatorul(c, .gresit).interval, 0.01)
    }
    func testScadenteSiStatistici() throws {
        let u = try Utilizator(cale: ":memory:"), t = Date(timeIntervalSince1970: 1_800_000_000)
        try u.raspundeCard("a#0", materie: "Fizică", .usor, acum: t); try u.raspundeCard("a#1", materie: "Fizică", .gresit, acum: t)
        XCTAssertEqual(try u.scadente(acum: t.addingTimeInterval(3600)), ["a#1"]); XCTAssertEqual(try u.scadente(acum: t.addingTimeInterval(2 * 86400)).count, 2)
        XCTAssertEqual(try u.statistici().first?.corecte, 1)
        XCTAssertTrue(try u.comutaFavorit(cheie: "k", titlu: "K", materie: "M")); XCTAssertFalse(try u.comutaFavorit(cheie: "k", titlu: "K", materie: "M"))
        try u.stergeTot(); XCTAssertTrue(try u.statistici().isEmpty)
    }
}
