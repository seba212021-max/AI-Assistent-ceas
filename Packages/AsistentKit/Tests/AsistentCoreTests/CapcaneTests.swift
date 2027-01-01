import XCTest
@testable import AsistentCore

/// Un cuvânt care schimbă tot calculul: „golește”, „gratis”, „sau”, „nu”, „alăturate”.
final class CapcaneTests: XCTestCase {
    /// Ce ar vedea utilizatorul: rezultatul, doar dacă trece de poartă.
    func r(_ q: String) -> String? { guard let x = Calcul.rezolva(q) ?? Probleme.rezolva(q), !Liceu.nepotrivit(q, x), Probleme.nefolosite(q, x).isEmpty else { return nil }; return x.rezultat.replacingOccurrences(of: "\u{202F}", with: " ") }
    func testRobinete() {
        XCTAssertEqual(r("Un robinet umple un bazin în 5 ore, altul îl golește în 10 ore. Împreună, în cât timp se umple?"), "10 h")
        XCTAssertEqual(r("O țeavă umple bazinul în 6 ore, iar alta îl golește în 3 ore. În cât timp se umple?"), "Nu se umple niciodată")
        XCTAssertEqual(r("Un robinet umple bazinul în 6 ore, altul în 3 ore. Împreună, în cât timp?"), "2 ore")
    }
    func testOferteSiPreturi() {
        XCTAssertEqual(r("Un burger costă 20 lei, la oferta 2+1 gratis. Cât plătesc pentru 9 burgeri?"), "120 lei")
        XCTAssertEqual(r("Oferta 3 la preț de 2, un săpun e 4 lei. Cât dau pe 7 săpunuri?"), "20 lei")
        XCTAssertEqual(r("Cumpăr 3 caiete. Unul costă 6 lei. Cât plătesc pentru 8 caiete?"), "48 lei")
        XCTAssertEqual(r("Am 400 lei, dau 90 pe o carte și 60 pe un tricou. Cât îmi rămâne?"), "250 lei")
        XCTAssertEqual(r("Un calculator de 200 W merge 5 ore pe zi. Cât plătesc în 30 de zile dacă un kWh costă 1,5 lei?"), "45 lei")
        XCTAssertNotEqual(r("Un tricou costă 200 lei și se ieftinește cu 10. Cât costă acum?"), "2 000 lei")
    }
    func testMedia() {
        XCTAssertEqual(r("Media mea la 3 note e 7. Ce notă îmi trebuie ca să am media 7,5?"), "Nota 9")
        XCTAssertEqual(r("Am media 8 din 4 note. Ce notă trebuie să iau ca media să devină 8,2?"), "Nota 9")
    }
    func testVitezaNuEsteProportie() {
        XCTAssertEqual(r("Un corp de 2 kg accelerează de la 1 m/s la 5 m/s. Cât lucru mecanic se face?"), "24 J")
    }
    func testNumarareSiProbabilitati() {
        XCTAssertEqual(r("În câte moduri pot așeza 4 cărți pe raft dacă două trebuie să fie alăturate?"), "12")
        XCTAssertEqual(r("Extrag o carte din 52. Care e probabilitatea să fie damă sau pică?")?.hasPrefix("4/13"), true)
        XCTAssertEqual(r("Extrag o carte din 52. Ce probabilitate am să nu fie rege?")?.hasPrefix("12/13"), true)
        XCTAssertEqual(r("Arunc un zar. Care e probabilitatea să iasă 1 sau 6?")?.hasPrefix("1/3"), true)
        XCTAssertEqual(r("Arunc 4 monede. Ce probabilitate e să nu iasă nicio stemă?")?.hasPrefix("1/16"), true)
        XCTAssertEqual(r("Vectorii (3,m) și (4,-6) sunt perpendiculari. Cât e m?"), "m = 2")
    }
    /// Întrebări care doar seamănă cu o problemă: nu primesc un număr calculat.
    func testNuPornescUndeNuTrebuie() {
        for q in ["Câte săptămâni de ploaie sunt la Cluj într-un an?", "Care este procentul de oxigen dizolvat în apa mării?", "Cât zahăr are 1 l de lapte cu 1,5% grăsime?", "Cât zahăr au 750 ml de vin de 11%?", "De câte ori bate inima în 24 de ore, dacă numeri în fiecare oră?", "Cine a demonstrat că suma unghiurilor unui triunghi este 180 de grade?"] { XCTAssertNil(r(q), q) }
        XCTAssertEqual(r("Câte săptămâni are un an?"), "52 de săptămâni și o zi"); XCTAssertEqual(r("Cât alcool e în 200 ml de vin de 12%?"), "24 ml")
    }
    func testCalificativPeTextulIntreg() {
        XCTAssertTrue(Cautare.altCalificativ("Câte grade are un unghi drept?", "Câte grade are un unghi alungit?", "Câte grade are un unghi alungit?\n180°. Laturile lui formează o dreaptă."))
    }
    func testPopulatieVeche() {
        XCTAssertTrue(Atribut.vechi("În 1498 avea 1,7 milioane de locuitori.")); XCTAssertFalse(Atribut.vechi("În 2021 avea 10 milioane de locuitori, față de 9 în 1890."))
    }
}
