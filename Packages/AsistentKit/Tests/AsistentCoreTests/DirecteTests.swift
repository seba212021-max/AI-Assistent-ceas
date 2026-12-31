import XCTest
@testable import AsistentCore

/// Răspunsurile scurte luate direct din text. Exemplele nu sunt din seturile de întrebări: se verifică regula.
final class DirecteTests: XCTestCase {
    var c: Cautare!
    override func setUpWithError() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("directe-\(UUID().uuidString).db").path, g = f + "2"
        addTeardownBlock { for x in [f, g] { try? FileManager.default.removeItem(atPath: x) } }
        let s = Sursa(nume: "Test", licenta: "CC BY-SA 4.0")
        func doc(_ t: String, _ tip: TipDocument, _ materie: String, _ sect: [(String, String)]) -> Document {
            Document(cheie: t, titlu: t, tip: tip, materie: materie, cuvinte: "", sectiuni: sect.map { Sectiune(titlu: $0.0, text: $0.1) }, sursa: s)
        }
        let k = try Constructor(cale: f, id: "wiki", nume: "Test", versiune: "1", prioritate: 0, mostre: ["x"])
        for d in [doc("Sărutul", .articol, "Cultură generală", [("", "Sărutul este o sculptură în marmură realizată de Constantin Brâncuși. Are mai multe variante.")]),
                  doc("Aida", .articol, "Cultură generală", [("", "Aida este o operă în patru acte compusă de Giuseppe Verdi. Premiera a fost la Cairo.")]),
                  doc("Motorul Diesel", .articol, "Cultură generală", [("", "Motorul Diesel a fost inventat de Rudolf Diesel în 1893. Se folosește la camioane.")]),
                  doc("Alexandru Lăpușneanu", .articol, "Cultură generală", [("", "Alexandru Lăpușneanu (n. 1499, Lăpușna – d. 5 mai 1568, Iași) a fost domn al Moldovei.")])] { try k.adauga(d) }
        try k.incheie()
        let l = try Constructor(cale: g, id: "lectii", nume: "Lecții", versiune: "1", prioritate: 5, mostre: ["x"])
        for d in [doc("Fișă", .lectie, "Matematică", [("Pe scurt", "Formule de arii."), ("Formule", "Aria trapezului: A = (B + b) · h / 2\nAria rombului: A = d₁ · d₂ / 2")]),
                  doc("Haine: vocabular francez", .lectie, "Limba franceză", [("Pe scurt", "Cuvinte despre haine."), ("Formule", "pantof = chaussure; pălărie = chapeau; fustă = jupe")])] { try l.adauga(d) }
        try l.incheie()
        c = Cautare([try Pachet(cale: g), try Pachet(cale: f)])
    }
    func text(_ q: String) -> String { if case .gasit(_, let e) = Asamblare.raspunde(q, in: c) { return e }; return "" }
    func testCineAFacut() {
        XCTAssertTrue(text("Cine a sculptat Sărutul?").contains("Brâncuși"), text("Cine a sculptat Sărutul?"))
        XCTAssertTrue(text("Cine a compus Aida?").contains("Verdi"))
        XCTAssertTrue(text("Cine a inventat motorul Diesel?").contains("Rudolf Diesel"))
        XCTAssertNil(c.autorul("Cine a inventat motorul cu lapte?")?.text)
        XCTAssertNil(c.autorul("Cine a pictat Aida?")?.text)
    }
    func testViata() {
        XCTAssertTrue(text("Când a murit Alexandru Lăpușneanu?").contains("5 mai 1568"), text("Când a murit Alexandru Lăpușneanu?"))
    }
    func testFormule() {
        XCTAssertEqual(text("care este formula ariei trapezului"), "Aria trapezului: A = (B + b) · h / 2")
        XCTAssertEqual(text("formula pentru aria rombului"), "Aria rombului: A = d₁ · d₂ / 2")
    }
    func testTraducere() {
        XCTAssertTrue(text("Cum se spune pălărie în franceză?").contains("chapeau"), text("Cum se spune pălărie în franceză?"))
        XCTAssertFalse(text("Cum se spune elicopter în franceză?").contains("chapeau"))
    }
    func testFractii() {
        for (q, r) in [("două treimi din 60", "40"), ("un sfert din 50", "12,5"), ("5/8 din 400 lei", "250 lei"), ("cât înseamnă trei cincimi din 35", "21")] {
            XCTAssertEqual(Calcul.rezolva(q)?.rezultat, r, q)
        }
    }
    func testRaspunsulNuVorbesteDespreAltceva() {
        if case .gasit(_, let e) = Asamblare.raspunde("Cine a inventat trapezul zburător?", in: c) { XCTFail("sigur pe altceva: \(e)") }
    }
}
