import XCTest
@testable import AsistentCore

/// Felul în care e pusă întrebarea: rugăminți, „ce este”, „cine a fost”, nume de familie, redirecționări.
final class IntrebareTests: XCTestCase {
    func testRugamintile() {
        XCTAssertEqual(Text.faraRugaminte("Spune-mi cine a fost Einstein"), "cine a fost Einstein")
        XCTAssertEqual(Text.cuvinte(Text.faraRugaminte("poți să-mi explici ce este o gaură neagră")), Text.cuvinte("ce este o gaură neagră"))
        XCTAssertEqual(Text.faraRugaminte("unde mi-am lăsat cheile"), "unde mi-am lăsat cheile")
        XCTAssertEqual(Text.faraRugaminte("explică-mi"), "explică-mi")   // nu rămâne nimic: întrebarea stă cum e
    }

    func testDefinitiile() {
        for q in ["Ce este jazzul?", "cine a fost Eminescu", "ce înseamnă metaforă", "ce-i un atom", "ceva despre Mozart"] { XCTAssertTrue(Cautare.cereDefinitie(q), q) }
        for q in ["când s-a născut Mozart", "de ce plouă", "câte inimi are caracatița"] { XCTAssertFalse(Cautare.cereDefinitie(q), q) }
    }

    func testNumele() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("nume-\(UUID().uuidString).db").path
        defer { try? FileManager.default.removeItem(atPath: f) }
        let s = Sursa(nume: "Test", licenta: "CC BY-SA 4.0")
        func articol(_ t: String, _ cuvinte: String, _ sectiuni: Int) -> Document {
            Document(cheie: t, titlu: t, tip: .articol, materie: "Cultură generală", cuvinte: cuvinte,
                     sectiuni: (0..<sectiuni).map { Sectiune(titlu: $0 == 0 ? "" : "Partea \($0)", text: "\(t) (n. 1879) este subiectul acestei părți, numărul \($0).") }, sursa: s)
        }
        let k = try Constructor(cale: f, id: "wiki", nume: "Test", versiune: "1", prioritate: 0, mostre: ["x"])
        for d in [articol("Albert Einstein", "", 9), articol("Elsa Einstein", "", 8), articol("RMS Titanic", "Titanic", 3), articol("Titanic (film)", "", 3), articol("Titanic (dezambiguizare)", "", 1)] { try k.adauga(d) }
        try k.incheie()
        let p = try Pachet(cale: f), c = Cautare([p])
        XCTAssertEqual(try p.numit("einstein").map { try p.fisa(doc: $0)?.titlu }, ["Albert Einstein"])
        XCTAssertEqual(try p.numit(Text.radacina("titanic")).map { try p.fisa(doc: $0)?.titlu }, ["RMS Titanic"])
        let r = c.cauta("Spune-mi cine a fost Einstein")
        XCTAssertEqual(r.gasite.first?.pasaj.fisa.titlu, "Albert Einstein")
        XCTAssertEqual(r.gasite.first?.pasaj.nr, 0)
    }
}
