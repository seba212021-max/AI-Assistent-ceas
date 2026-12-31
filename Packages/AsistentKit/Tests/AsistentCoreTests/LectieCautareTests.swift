import XCTest
@testable import AsistentCore

final class LectieCautareTests: XCTestCase {
    static let text = """
    @materie Istorie
    @clasa XII
    @capitol Evul Mediu
    # Ștefan cel Mare
    @cuvinte Vaslui, Moldova, Putna
    ## Pe scurt
    Ștefan cel Mare a domnit în Moldova între 1457 și 1504.
    ## Definiții
    Domnitorul este conducătorul țării.
    ## Exemplu rezolvat
    Bătălia de la Vaslui a avut loc în 1475.
    ## Greșeli frecvente
    Data morții nu este 1505.
    ## Întrebări
    ? Unde a învins în 1475?
    + la Vaslui
    - la Rovine
    = Se mai numește Podul Înalt.
    # Fotosinteza
    @cuvinte clorofilă
    ## Pe scurt
    Fotosinteza este procesul prin care plantele produc glucoză folosind lumina. Lunile anului nu contează aici.
    """
    func baza(_ t: String = text) throws -> (Cautare, URL) {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("c-\(UUID().uuidString).db")
        let docs = try Lectie.citeste(t, fisier: "proba.txt", ordine: 1)
        let c = try Constructor(cale: u.path, id: "proba", nume: "Probă", versiune: "1", prioritate: 0, mostre: docs.flatMap(\.sectiuni).map(\.text))
        for d in docs { try c.adauga(d) }
        try c.incheie()
        return (Cautare([try Pachet(cale: u.path)]), u)
    }

    func testCitire() throws {
        let d = try Lectie.citeste(Self.text, fisier: "proba.txt", ordine: 1)
        XCTAssertEqual(d.map(\.titlu), ["Ștefan cel Mare", "Fotosinteza"])
        XCTAssertEqual(d[0].cheie, "lectie/istorie/xii/stefan-cel-mare")
        XCTAssertEqual(d[0].intrebari.first?.corect, 0)
        XCTAssertEqual(Lectie.lipsuri(d[0]), ["Întrebări (1/5)"])
        XCTAssertFalse(Lectie.lipsuri(d[1]).isEmpty)
    }
    func testErori() {
        for rau in ["# Fără materie\n## Pe scurt\nx", "@materie A\n@capitol B\n# C\n## Pe scurt\nx\n## Întrebări\n? q\n- a\n- b",
                    "@materie A\n@capitol B\n# C\n## Întrebări\n? q\n+ a\n+ b"] {
            XCTAssertThrowsError(try Lectie.citeste(rau, fisier: "x", ordine: 0))
        }
    }
    func testGaseste() throws {
        let (c, u) = try baza(); defer { try? FileManager.default.removeItem(at: u) }
        for q in ["Ștefan cel Mare", "stefan cel mare", "bătălia de la Vaslui", "batalia de la vaslui", "cand a domnit stefan", "ștefn cel mare moldova"] {
            XCTAssertEqual(c.cauta(q).gasite.first?.pasaj.fisa.titlu, "Ștefan cel Mare", q)
        }
        XCTAssertEqual(c.cauta("ce este fotosinteza").gasite.first?.pasaj.fisa.titlu, "Fotosinteza")
    }
    func testNuInventeaza() throws {
        let (c, u) = try baza(); defer { try? FileManager.default.removeItem(at: u) }
        for q in ["cine a câștigat meciul de aseară", "unde este telefonul meu", "ce teme am pentru luni", "cel mai bun telefon"] { XCTAssertTrue(c.cauta(q).gasite.isEmpty, q) }
        XCTAssertEqual(c.cauta("ce dușmani avea la Vaslui vărul lui Ștefan").apropiate.first?.titlu, "Ștefan cel Mare")
    }
}
