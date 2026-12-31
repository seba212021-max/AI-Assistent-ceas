import XCTest
@testable import AsistentCore

final class DictionarTests: XCTestCase {
    var c: Cautare!
    override func setUpWithError() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("dex-\(UUID().uuidString).db").path
        addTeardownBlock { try? FileManager.default.removeItem(atPath: f) }
        let s = Sursa(nume: "Wikționar", licenta: "CC BY-SA 4.0"), k = try Constructor(cale: f, id: "dictionar", nume: "Romanian dictionary", versiune: "1", prioritate: 0, mostre: ["x"])
        func w(_ t: String, _ sens: String, _ alte: [(String, String)] = []) -> Document {
            Document(cheie: "dex/" + t, titlu: t, tip: .articol, materie: "Dicționar", cuvinte: "", sectiuni: [Sectiune(titlu: "", text: sens)] + alte.map { Sectiune(titlu: $0.0, text: $0.1) }, sursa: s)
        }
        for d in [w("fagure", "substantiv masculin; plural: faguri.\n1. perete de ceară cu celule, făcut de albine.", [("Sinonime", "stup; rețea"), ("Traduceri", "engleză: honeycomb\nfranceză: rayon")]),
                  w("vesel", "adjectiv; feminin: veselă, plural: veseli, vesele.\n1. care are bună dispoziție.", [("Antonime", "trist, posomorât")]),
                  w("speologie", "substantiv feminin.\n1. știință care se ocupă cu studiul peșterilor."),
                  w("peșteră", "substantiv feminin; plural: peșteri.\n1. gol natural în scoarța pământului."),
                  w("grotă", "substantiv feminin; plural: grote.\n1. parte a unei peșteri folosită la studiul rocilor.")] { try k.adauga(d) }
        try k.incheie(); c = Cautare([try Pachet(cale: f)])
    }
    func r(_ q: String) -> String { if case .gasit(_, let e) = Asamblare.raspunde(q, in: c) { return e }; return "" }
    func testNuIntraInCautareaGenerala() { XCTAssertTrue(c.pachete.isEmpty); XCTAssertNotNil(c.dictionar) }
    func testInteles() { XCTAssertTrue(r("ce înseamnă fagure").contains("perete de ceară")); XCTAssertTrue(r("definiția cuvântului vesel").contains("bună dispoziție")) }
    func testSinonimeAntonimePlural() {
        XCTAssertTrue(r("sinonim pentru fagure").contains("stup")); XCTAssertTrue(r("care este opusul lui vesel").contains("trist"))
        XCTAssertTrue(r("care e pluralul de la fagure").contains("faguri")); XCTAssertTrue(r("ce gen are fagure").contains("masculin"))
        guard case .necunoscut(_, _, let m) = Asamblare.raspunde("sinonime pentru vesel", in: c) else { return XCTFail("nu are sinonime, deci nu răspunde") }; XCTAssertTrue(m.contains("vesel"))
    }
    func testTraducere() { XCTAssertTrue(r("cum se spune fagure în engleză").contains("honeycomb")); XCTAssertTrue(r("ce înseamnă honeycomb în română").contains("fagure")) }
    func testDupaDescriere() {
        XCTAssertTrue(r("cum se numește știința care studiază peșterile").hasPrefix("Speologie"))
        XCTAssertFalse(r("cum se numește studiul peșterilor").hasPrefix("Grotă"))
    }
    func testNumeleDescrisCuActiune() { XCTAssertEqual(Text.indreapta("cum se numește omul care a inventat becul"), "cine a inventat becul") }
}
