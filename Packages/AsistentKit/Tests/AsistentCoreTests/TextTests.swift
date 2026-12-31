import XCTest
@testable import AsistentCore

final class TextTests: XCTestCase {
    func testDiacritice() {
        XCTAssertEqual(Text.cuvinte("Școala și ȚARA, înțeles; şcoală (sedilă)"), ["scoala", "si", "tara", "inteles", "scoala", "sedila"])
        XCTAssertEqual(Text.cuvinte("H₂SO₄ în C++ și C#, x²"), ["h2so4", "in", "cpp", "si", "csharp", "x2"])
        XCTAssertEqual(Text.cuvinte("a\u{0306}"), ["a"])   // diacritic compus
    }
    /// Formele aceluiași cuvânt ajung la aceeași rădăcină.
    func testFormeFlexionate() {
        for grup in ["ecuatie ecuatia ecuatii ecuatiile ecuatiilor ecuatiei", "celula celule celulele celulelor celulei", "atom atomul atomii atomilor atomului atomi", "drept dreptul drepturi drepturile drepturilor dreptului",
                     "lege legea legi legile legilor legii", "rege regele regelui regi regii regilor", "istorie istoria istoriei istorii", "razboi razboiul razboaie razboaiele razboaielor razboiului", "structura structuri structurile structurilor structurii",
                     "temperatura temperaturi temperaturile temperaturilor", "acid acizi acizii acizilor acidul", "scoala scoli scolile scolii scolilor", "carte carti cartea cartile cartilor cartii", "om oameni oamenii omul", "lucru lucruri lucrurile lucrurilor",
                     "teritoriu teritoriul teritorii teritoriului teritoriile", "functie functii functia functiile functiei", "integrala integrale integralei integralele", "bucuresti bucurestiului bucurestiul", "calcul calculul calcule calculele", "fractie fractii fractia",
                     "student studenti studentii studentului studentilor", "molecula molecule moleculele", "revolutie revolutia revolutiei revolutii", "stea stele stelele stelelor", "contract contractul contractului contracte contractele"] {
            let r = Set(grup.split(separator: " ").map { Text.radacina(String($0)) })
            XCTAssertEqual(r.count, 1, "\(grup) → \(r)")
        }
    }
    func testCuvinteDiferite() {
        for (a, b) in [("teorie", "teorema"), ("functie", "functional"), ("acid", "acida".uppercased()), ("mitoza", "meioza"), ("lege", "legatura"), ("istorie", "ist")] { XCTAssertNotEqual(Text.radacina(a), Text.radacina(b), "\(a) \(b)") }
    }
    /// „-ism” și „-ist” țin împreună, dar nu cu substantivul comun de la bază.
    func testFamilii() {
        func f(_ w: String) -> String { Text.familie(Text.radacina(w)) }
        XCTAssertEqual(f("comunismul"), f("comunist")); XCTAssertEqual(f("calculator"), f("calculez"))
        for (a, b) in [("comunism", "comun"), ("naționalism", "național"), ("capitalism", "capital")] { XCTAssertNotEqual(f(a), f(b), "\(a) \(b)") }
    }
    func testDinAfaraBazei() {
        XCTAssertEqual(Text.dinAfaraBazei("plouă mâine la Oradea?")?.contains("meteo"), true); XCTAssertEqual(Text.dinAfaraBazei("ce am visat aseară")?.contains("despre tine"), true)
        XCTAssertEqual(Text.dinAfaraBazei("cine a câștigat meciul de aseară")?.contains("acum"), true); XCTAssertNil(Text.dinAfaraBazei("cine a scris Iliada")); XCTAssertNil(Text.dinAfaraBazei("de ce plouă"))
    }
    func testNumeProprii() {
        XCTAssertEqual(Text.numeProprii("cine a fost Aurel Vlaicu").count, 2); XCTAssertEqual(Text.numeProprii("Cine a fost regele"), []); XCTAssertEqual(Text.numeProprii("CINE A FOST AUREL VLAICU"), [])
        let n = Text.numeProprii("Când s-a născut George Enescu?")
        XCTAssertTrue(Text.pomeneste(n, "Muzica lui George Enescu")); XCTAssertFalse(Text.pomeneste(n, "George Coșbuc s-a născut la Hordou"))
    }
    func testPropozitii() {
        XCTAssertEqual(Text.propozitii("Potrivit art. 5 alin. (2), dreptul există. Are 1.234 de cazuri. A. I. Cuza a domnit."), ["Potrivit art. 5 alin. (2), dreptul există.", "Are 1.234 de cazuri.", "A. I. Cuza a domnit."])
    }
}
