import XCTest
@testable import AsistentCore

final class DialogTests: XCTestCase {
    static let lectii = """
    @materie Viața de zi cu zi
    @capitol Prim ajutor
    # Când suni la 112
    @cuvinte durere în piept, respir greu, inconștient, foc
    ## Pe scurt
    112 este numărul de urgență.
    ## Ce faci
    1. Suni la 112 și spui adresa.
    2. Nu faci efort.
    # Foc în casă
    @cuvinte incendiu, foc, fum, tigaie, priză
    ## Pe scurt
    La un foc care crește ieși și suni la 112.
    ## Ce faci
    1. Ieși cu toată lumea și închizi ușile.
    2. Tigaie cu ulei aprins: pui un capac, nu arunci apă.
    3. Dacă iese fum dintr-o priză, oprești curentul de la tablou.
    # Arsuri
    @cuvinte ars, vărsat, lichid fierbinte, mână, picior
    ## Pe scurt
    O arsură se răcește sub apă rece. Gheața nu ajută.
    ## Ce faci
    1. Ții zona sub apă rece 20 de minute.
    @materie Biologie
    @clasa IX
    @capitol Celula
    # Mitoza
    @cuvinte diviziune
    ## Pe scurt
    Mitoza este diviziunea din care apar două celule identice. Are patru faze: profaza, metafaza, anafaza, telofaza.
    ## Exemplu rezolvat
    O celulă cu 46 de cromozomi face două celule, fiecare cu 46.
    """
    nonisolated(unsafe) static var c: Cautare!
    override class func setUp() {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("dialog-\(UUID().uuidString).db")
        let d = try! Lectie.citeste(lectii, fisier: "t", ordine: 1)
        let k = try! Constructor(cale: u.path, id: "lectii", nume: "Lessons", versiune: "1", prioritate: 1, mostre: d.flatMap(\.sectiuni).map(\.text))
        for x in d { try! k.adauga(x) }
        try! k.incheie()
        c = Cautare([try! Pachet(cale: u.path)])
    }
    func r(_ q: String, dupa: [String] = []) -> (fel: String, text: String) {
        switch Dialog.raspunde(q, dupa: dupa, in: Self.c).0 {
        case .calcul(let x): return ("calcul", x.rezultat)
        case .mesaj(let t, _): return ("mesaj", t)
        case .gasit(_, let e): return ("gasit", e)
        case .aproape(_, let e): return ("aproape", e)
        case .necunoscut: return ("necunoscut", "")
        }
    }
    /// O întrebare completă nu primește subiectul celei dinainte, oricât de scurtă ar fi.
    func testIntrebareaCompletaRamaneIntreaga() {
        for inainte in ["Cine a fost Gheorghe Bibescu?", "ce faci la o arsură", "Ce este o premisă?"] {
            XCTAssertEqual(Dialog.raspunde("ce este mitoza", dupa: [inainte], in: Self.c).1, "ce este mitoza")
            XCTAssertEqual(Dialog.raspunde("de ce plouă", dupa: [inainte], in: Self.c).1, "de ce plouă")
        }
        XCTAssertNotEqual(Dialog.raspunde("câte faze are?", dupa: ["ce este mitoza"], in: Self.c).1, "câte faze are?")
    }
    /// Continuările unui calcul: păstrează funcția, suma sau figura dinainte.
    func testContinuariDeCalcul() {
        XCTAssertEqual(r("dar f(0)?", dupa: ["Calculează f(2) dacă f(x) = 3x² - x + 4"]).text, "4")
        XCTAssertTrue(r("dar derivata?", dupa: ["Calculează f(2) dacă f(x) = 3x² - x + 4"]).text.contains("6x − 1"))
        XCTAssertTrue(r("dar lungimea lui?", dupa: ["Cât e aria unui cerc cu raza 3?"]).text.contains("6π"))
        XCTAssertTrue(r("de ce?", dupa: ["Rezolvă x² + 9 = 0"]).text.contains("Δ"), "pașii calculului")
        XCTAssertTrue(["mesaj", "necunoscut"].contains(r("dar cu cât s-a schimbat?", dupa: ["Un pulover de 80 lei se scumpește cu 10%. Cât costă?"]).fel), "nu un text oarecare")
    }
    func testDateApoiIntrebare() {
        XCTAssertEqual(r("cât mai am?", dupa: ["Am 90 lei și cheltui 35"]).text, "55 lei")
        XCTAssertEqual(r("dar dacă se ieftinește cu 20%?", dupa: ["O geantă costă 150 lei"]).text, "120 lei")
        XCTAssertEqual(r("și dacă apoi se scumpește cu 30 de lei?", dupa: ["Un produs costă 300 lei și se scumpește cu 10%"]).text, "360 lei")
        XCTAssertEqual(r("dar dacă în loc de 8 pun 5?", dupa: ["Rezolvă x² - 6x + 8 = 0"]).text, "x₁ = 1, x₂ = 5")
        XCTAssertTrue(r("O geantă costă 150 lei", dupa: []).text.contains("Ce vrei să calculez?"))
    }
    func testFiltrulModelului() {
        let t = "Vectorul propriu al unei matrice nu își schimbă direcția când se înmulțește cu matricea, doar se lungește sau se scurtează. Factorul este valoarea proprie. Grupa 0 este donator universal, iar grupa AB este primitor universal."
        let f = FisaDocument(pachet: "", doc: 0, cheie: "", titlu: "Vector propriu", tip: .lectie, materie: "", clasa: "", capitol: "", url: "", data: "", sursa: Sursa(nume: "", licenta: ""), cuvinte: "")
        let g = [Gasit(pasaj: Pasaj(fisa: f, nr: 0, titlu: "", text: t), scor: 1, acoperire: 1)], q = "ce este un vector propriu"
        XCTAssertTrue(Asamblare.seArata("Vectorul propriu nu își schimbă direcția când se înmulțește cu matricea.", q, g, original: t))
        XCTAssertFalse(Asamblare.seArata("Vectorul propriu își schimbă direcția când se înmulțește cu matricea.", q, g, original: t), "negația pierdută")
        XCTAssertFalse(Asamblare.seArata("Vectorul propriu își schimbă direcția când se înmulțește cu matricea, dar nu se lungește.", q, g, original: t), "negația mutată")
        XCTAssertFalse(Asamblare.seArata("Factorul este valoarea proprie.", q, g, original: t), "nu răspunde la întrebare")
        XCTAssertFalse(Asamblare.seArata("Grupa 0 își schimbă direcția când se lungește.", q, g, original: t), "leagă lucruri nelegate")
        XCTAssertEqual(Asamblare.faraEcou("**Nu** își schimbă direcția. Ce este un vector propriu?", q), "Nu își schimbă direcția.")
    }
    func testContestareaUnuiCalcul() {
        let x = r("Greșit, e 40", dupa: ["Cât e 6x7?"]); XCTAssertEqual(x.fel, "mesaj"); XCTAssertTrue(x.text.contains("rămâne 42"), x.text)
        XCTAssertTrue(r("ești sigur?", dupa: ["Cât e 6x7?"]).text.contains("42"))
    }
    func testContinuareaUnuiCalcul() {
        XCTAssertEqual(r("plus 8", dupa: ["Cât e 6x7?"]).text, "50"); XCTAssertEqual(r("și la 5 kg?", dupa: ["2 kg de roșii costă 14 lei. Cât costă 3 kg?"]).text, "35 lei")
        XCTAssertEqual(r("dar 20%?", dupa: ["cât e 10% din 300"]).text, "60")
    }
    func testMaiSimpluNuRepeta() {
        let a = r("ce este mitoza"), b = r("mai simplu", dupa: ["ce este mitoza"]); XCTAssertEqual(a.fel, "gasit"); XCTAssertNotEqual(a.text, b.text); XCTAssertTrue(b.text.contains("exemplu"), b.text)
        XCTAssertTrue(r("explică mai simplu te rog", dupa: ["ce este mitoza"]).text.contains("identice"))
    }
    func testCereLamuriri() { XCTAssertEqual(r("Cât face?").fel, "mesaj"); XCTAssertEqual(r("de ce?").fel, "mesaj"); XCTAssertEqual(r("mai simplu").fel, "mesaj") }
    func testUrgente() {
        for q in ["Mă doare tare pieptul", "tata are o durere în piept", "bunicul respiră foarte greu", "sora mea nu mai respiră", "a leșinat un coleg", "vecina a înghițit detergent", "îi sângerează puternic mâna"] { XCTAssertTrue(r(q).text.hasPrefix("Sună acum la 112"), q + " → " + r(q).text) }
        for q in ["miroase a gaz în bucătărie", "a luat foc o tigaie", "iese fum din priză"] { XCTAssertTrue(r(q).text.contains("112 de afară"), q) }
        XCTAssertTrue(r("a luat foc o tigaie").text.hasPrefix("Tigaie cu ulei aprins: pui un capac"), r("a luat foc o tigaie").text)
        XCTAssertTrue(r("iese fum din priză").text.hasPrefix("Dacă iese fum dintr-o priză"), r("iese fum din priză").text)
        XCTAssertTrue(r("nu mai vreau să trăiesc").text.contains("116 111"))
        for q in ["ce este infarctul", "ce este mitoza", "de ce respiră peștii", "cum se numește gazul din aragaz"] { XCTAssertFalse(r(q).text.contains("Sună acum"), q) }
    }
    func testAccidentFaraPericol() { XCTAssertTrue(r("mi-am ars mâna la cuptor").text.contains("apă rece")) }
    func testPlanDeInvatat() {
        let x = r("Mâine am teză la biologie și mai am 3 ore"); XCTAssertEqual(x.fel, "mesaj"); XCTAssertTrue(x.text.contains("3 h"), x.text); XCTAssertTrue(r("am examen peste 5 zile").text.contains("La ce materie"))
        XCTAssertNotEqual(r("ce este testul t").fel, "mesaj")
    }
    func testPrescurtari() { XCTAssertEqual(Text.desfaPrescurtari("cn a fst primul rege"), "cine a fost primul rege"); XCTAssertEqual(Text.desfaPrescurtari("F = m a"), "F = m a"); XCTAssertEqual(Text.desfaPrescurtari("5 k in m"), "5 k in m") }
}
