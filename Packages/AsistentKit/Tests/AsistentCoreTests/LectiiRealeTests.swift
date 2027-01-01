import XCTest
@testable import AsistentCore

/// Reguli de răspuns încercate pe lecțiile adevărate din Continut/lectii. Întrebările sunt altele decât cele din tests/.
final class LectiiRealeTests: XCTestCase {
    nonisolated(unsafe) static var c: Cautare!
    override class func setUp() {
        var r = URL(fileURLWithPath: #filePath); for _ in 0..<5 { r.deleteLastPathComponent() }
        let dir = r.appendingPathComponent("Continut/lectii"), f = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil)!.compactMap { $0 as? URL }.filter { $0.pathExtension == "txt" }.sorted { $0.path < $1.path }
        let docs = try! f.enumerated().flatMap { i, u in try Lectie.citeste(String(contentsOf: u, encoding: .utf8), fisier: u.lastPathComponent, ordine: i * 100) }
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("reale-\(UUID().uuidString).db")
        let k = try! Constructor(cale: u.path, id: "lectii", nume: "Lecții", versiune: "1", prioritate: 0, mostre: docs.prefix(300).flatMap(\.sectiuni).map(\.text))
        for d in docs { try! k.adauga(d) }; try! k.incheie(); c = Cautare([try! Pachet(cale: u.path)])
    }
    func text(_ q: String) -> String { switch Asamblare.raspunde(q, in: Self.c) { case .gasit(_, let e): e; case .calcul(let x): x.rezultat; default: "" } }
    func contine(_ l: [(String, [String])], linie: UInt = #line) { for (q, a) in l { let t = text(q); for x in a { XCTAssertTrue(t.localizedCaseInsensitiveContains(x), "\(q) → \(t)", line: linie) } } }

    func testFormaCorecta() { contine([("Corect: „mi-ar place” sau „mi-ar plăcea”?", ["plăcea"]), ("Cum e corect: „să aibe” sau „să aibă”?", ["să aibă"])]) }
    func testSubordonate() {
        contine([("Ce subordonată este în „Dorința mea este să plec”?", ["predicativă"]), ("Ce subordonată este în „Trebuie să înveți”?", ["subiectivă"]), ("Ce fel de subordonată este în „Cartea pe care o citesc e lungă”?", ["atributivă"]),
                 ("Ce subordonată apare în „Știu că ai dreptate”?", ["completivă directă"]), ("Ce subordonată apare în „Învăț ca să iau examenul”?", ["scop"]), ("Ce subordonată apare în „Deși plouă”?", [])])
    }
    /// Comparația ia ambii termeni din aceeași materie, nu „coada” animalelor.
    func testComparatii() { contine([("Care este diferența dintre coadă și stivă?", ["primul intrat", "ultimul intrat"]), ("Ce deosebire este între conducție și convecție?", ["conducție", "convecție"])]) }
    func testListaPeAni() { contine([("Ce teritorii a pierdut România în 1940?", ["Basarabia", "Transilvaniei", "Cadrilater"])]) }
    func testCatADomnit() { contine([("cati ani a domnit stefan cel mare", ["47"]), ("cum calculez aria rombului", ["d₁"])]) }
    func testDefinitiiScurteSiAcronime() { contine([("ce inseamna whether", ["dacă"]), ("ce inseamna although", ["deși"]), ("diferenta dintre ram si rom", ["RAM", "ROM", "opre"]), (Text.indreapta("ce este sql ul"), ["limbaj"]), ("ce viteza are lumina", ["299"])]) }
    /// La pericol răspund pașii practici, nu definiția fenomenului.
    func testCeFacLaPericol() {
        for (q, a) in [("ce fac daca e cutremur", "mas"), ("cum sa opresc sangerarea", "ape"), ("ce sa fac la o inundatie", ""), ("ce fac in caz de cutremur", "mas"), ("ce facem daca sangereaza", "ape")] { guard let r = Urgente.raspunde(q, in: Self.c), case .gasit(let g, let t) = r else { XCTFail(q); continue }
            XCTAssertEqual(g.gasite.first?.pasaj.fisa.materie, Urgente.materie, q); XCTAssertTrue(a.isEmpty || t.contains(a), "\(q) → \(t)") }
        contine([("ce este un graf", ["noduri"]), ("ce este mediana intr-un triunghi", ["mijloc"]), ("ce este mediana unui triunghi", ["mijloc"])])
    }
    func testVecini() { contine([("Cu ce state se învecinează România?", ["Ungaria", "Serbia", "Bulgaria"])]) }
    /// „Cine a descris operonul lac?” (quiz) nu răspunde la ce face operonul.
    func testQuizCineNuRaspundeLaCe() { for q in ["Ce face operonul lac?", "Ce descrie operonul lactozei?"] { XCTAssertFalse(text(q).contains("Cine a"), "\(q) → \(text(q))"); XCTAssertFalse(text(q).isEmpty, q) } }
    /// Explicația unui quiz pomenește imperativul, dar întrebarea lui este alta. Un verb general („produce”) nu alege subiectul.
    func testQuizCuAltaIntrebare() {
        XCTAssertFalse(text("Ce cere imperativul categoric al lui Kant?").contains("Ce spune Kant despre om"))
        contine([("Ce produce fotosinteza?", ["oxigen", "substanțe organice"])])
    }
    func testVarsta() { contine([("Pot să muncesc la 15 ani?", ["părin"])]) }
    func testNumeFaraMajuscula() { XCTAssertEqual(Text.indreapta("cand a intrat romania in ue"), "cand a intrat România in ue"); XCTAssertTrue(text(Text.indreapta("cand a fost revolutia din romania")).contains("1989")) }
    /// O carte cu titlul „Primii oameni în Lună” nu este un om.
    func testOpera() { XCTAssertTrue(Cautare.eOpera("Primii oameni în Lună este un roman științifico-fantastic din 1901.")); XCTAssertFalse(Cautare.eOpera("Neil Armstrong a fost un astronaut american, primul om pe Lună.")) }
    /// „Când a murit?” după „primul rege”: omul din răspuns, cu tot cu număr.
    func testContinuareDupaPrimul() { XCTAssertTrue((Dialog.urmare("Când a murit?", "Cine a fost primul rege al României?", in: Self.c) ?? "").contains("Carol I")) }
}
