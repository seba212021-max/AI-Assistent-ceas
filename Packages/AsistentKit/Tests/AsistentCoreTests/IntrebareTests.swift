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

    func testIntrebarileDeMoment() {
        for q in ["câți bani am în cont", "ce mesaj am primit", "Cum mă cheamă?", "ce temperatură e afară", "cine câștigă alegerile anul viitor", "cum ajung la gară", "cât costă benzina", "ce notă o să iau la bac"] { XCTAssertTrue(Text.deMoment(q), q) }
        for q in ["câte zile de concediu am pe an", "ce drepturi am la muncă", "de ce e frig afară iarna", "am 3 mere și mănânc unul", "ce este un amper", "când a murit Cuza"] { XCTAssertFalse(Text.deMoment(q), q) }
    }

    /// „nu” nu se caută, dar „nu respiră” cere primul ajutor, nu lecția despre plămâni.
    func testUrgentele() throws {
        let c = Cautare([])
        for q in ["ce fac dacă cineva nu respiră", "nu mai respira"] { XCTAssertTrue(c.pregateste(q).termeni.contains { $0.original == "resuscitare" }, q) }
        for q in ["cum respiră peștii", "respirația la om"] { XCTAssertFalse(c.pregateste(q).termeni.contains { $0.original == "resuscitare" }, q) }
        XCTAssertNotEqual(Text.radacina("transformator"), Text.radacina("transformare"))
    }

    func testIntrebarileInEngleza() {
        XCTAssertEqual(Cautare([]).pregateste("when did the french revolution start").termeni.map(\.original), ["french", "revolution", "start"])
        for q in ["diferența dintre who și which", "când folosesc do și does", "who whom"] { XCTAssertFalse(Text.inEngleza(q), q) }
        XCTAssertTrue(Cautare.cereDefinitie("What is photosynthesis?"))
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

    /// Pe baza întreagă, căutarea numelor fără index nu se mai termina: indexul se face înaintea lor, chiar dacă lipsește.
    func testNumeleAuIndex() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("index-\(UUID().uuidString).db").path
        defer { try? FileManager.default.removeItem(atPath: f) }
        let k = try Constructor(cale: f, id: "wiki", nume: "Test", versiune: "1", prioritate: 0, mostre: ["x"])
        try k.adauga(Document(cheie: "a", titlu: "Albert Einstein", tip: .articol, materie: "Cultură generală", sectiuni: [Sectiune(titlu: "", text: "Fizician.")], sursa: Sursa(nume: "Test", licenta: "CC BY-SA 4.0")))
        try k.incheie()
        let s = try BazaSQL(f, .scriere)
        try s.executa("DROP TABLE nume; DROP INDEX pasaj_doc")
        try Constructor.nume(s)
        XCTAssertEqual(try s.unul("SELECT group_concat(name) FROM pragma_index_info('pasaj_doc')") { $0.text(0) }, "doc,nr")
    }

    /// Valoarea cerută vine din câmpul cu acel nume, nu din pasajul cel mai asemănător.
    func testInsusirile() throws {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("insusiri-\(UUID().uuidString).db").path
        defer { try? FileManager.default.removeItem(atPath: f) }
        let s = Sursa(nume: "Test", licenta: "CC BY-SA 4.0")
        func articol(_ t: String, _ text: String, _ date: String) -> Document {
            Document(cheie: t, titlu: t, tip: .articol, materie: "Cultură generală", cuvinte: "", sectiuni: [Sectiune(titlu: "", text: text)] + (date.isEmpty ? [] : [Sectiune(titlu: "Date principale", text: date)]), sursa: s)
        }
        let k = try Constructor(cale: f, id: "wiki", nume: "Test", versiune: "1", prioritate: 0, mostre: ["x"])
        for d in [articol("Cluj-Napoca", "Oraș din Transilvania.", "Recensământ: 2021.\nPopulație: 286.598."), articol("Titanic", "Un transatlantic scufundat în 1912.", ""),
                  articol("Titanic (film din 1997)", "Un film despre naufragiu.", "Regizor: James Cameron."), articol("Turnul Eiffel", "Turn din Paris. Are o înălțime de 330 m.", "")] { try k.adauga(d) }
        try k.incheie()
        let c = Cautare([try Pachet(cale: f)])
        func text(_ q: String) -> String { if case .gasit(_, let e) = Asamblare.raspunde(q, in: c) { return e }; return "" }
        XCTAssertEqual(text("Ce populație are Cluj-Napoca?"), "Cluj-Napoca\nPopulație: 286.598.\nRecensământ: 2021.")
        XCTAssertEqual(text("cine a regizat titanic"), "Titanic (film din 1997)\nRegizor: James Cameron.")
        XCTAssertEqual(text("cât de înalt este turnul eiffel"), "Turnul Eiffel: Are o înălțime de 330 m.")   // propoziția ruptă din context primește numele articolului
        XCTAssertNil(c.atribut("ce populație are Atlantida")?.text)
        XCTAssertNil(c.atribut("ce este populația")?.text)
    }

    /// Un articol venit cu noutățile îl înlocuiește pe cel vechi, dar se găsește și după redirecționarea din baza veche.
    func testNoutatilePastreazaRedirectionarile() throws {
        let d = FileManager.default.temporaryDirectory, s = Sursa(nume: "Test", licenta: "CC BY-SA 4.0")
        func pachet(_ id: String, _ cuvinte: String, _ text: String) throws -> Pachet {
            let f = d.appendingPathComponent("\(id)-\(UUID().uuidString).db").path
            let k = try Constructor(cale: f, id: id, nume: id, versiune: "1", prioritate: 0, mostre: ["x"])
            try k.adauga(Document(cheie: "wiki-ro/7", titlu: "RMS Olympic", tip: .articol, materie: "Cultură generală", cuvinte: cuvinte, sectiuni: [Sectiune(titlu: "", text: text)], sursa: s))
            try k.incheie(); return try Pachet(cale: f)
        }
        let c = Cautare([try pachet("wiki-ro", "Vaporul Zefir", "Text vechi despre vapor."), try pachet("noutati-ro", "", "Text nou despre vapor.")])
        let r = c.cauta("ce este vaporul Zefir")
        XCTAssertEqual(r.gasite.first?.pasaj.text, "Text nou despre vapor.")
        XCTAssertFalse(r.gasite.contains { $0.pasaj.text.contains("vechi") })
    }
}
