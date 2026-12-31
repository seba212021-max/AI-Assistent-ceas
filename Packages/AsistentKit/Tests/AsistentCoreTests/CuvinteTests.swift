import XCTest
@testable import AsistentCore

/// Probleme spuse în cuvinte de toată ziua. Datele sunt altele decât în seturile de întrebări.
final class CuvinteTests: XCTestCase {
    private func da(_ q: String, _ r: String, line: UInt = #line) {
        let x = Calcul.rezolva(q) ?? Probleme.rezolva(q)
        XCTAssertTrue(x?.rezultat.replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: "\u{00A0}", with: " ").contains(r) ?? false, "\(q) → \(x?.rezultat ?? "nimic")", line: line)
    }
    func testCumparaturi() {
        da("Motorina costă 8 lei litrul. Câți litri iau de 100 de lei?", "12,5")
        da("Am plătit 90 lei pentru 6 caiete. Cât a fost unul?", "15")
        da("Dau 100 de lei și am de plătit 63,50. Ce rest primesc?", "36,5")
        da("Am strâns 300 lei, adică 25% din cât îmi trebuie. Cât îmi trebuie în total?", "1200")
        da("Suntem 5 și am luat 3 pizza a 40 lei plus livrare 10 lei. Cât revine de persoană?", "26")
        da("Gazul e 90 lei, curentul 160 și apa 50. Câți bani se duc pe lună?", "300")
        da("Cât e TVA la 1000 lei?", "210")
    }
    func testCantitati() {
        da("Maria are 30 de timbre, iar Ion cu 12 mai mult. Câte au împreună?", "72")
        da("În clasă sunt 25 de elevi, 10 fete. Ce procent sunt băieți?", "60%")
        da("Un test are 50 de întrebări și am greșit 5. Ce procent am corect?", "90%")
        da("Câte poze de 5 MB încap pe un card de 10 GB?", "2000")
        da("Fac 45 de minute de sport de 3 ori pe săptămână. Cât timp fac pe săptămână?", "2 h 15")
        da("Orașul e la 200 km. Mașina consumă 5 litri la sută. Câtă benzină ard dus-întors?", "20")
        da("Am 6, 9 și 9 și media trebuie să fie 8,5. Ce notă îmi trebuie la a patra?", "10")
        da("Ce arie are o masă rotundă cu diametrul de 4 m?", "4π")
    }
    func testUnitati() {
        da("Care e unitatea de măsură a presiunii?", "Pa")
        da("Cu ce aparat se măsoară temperatura?", "termometrul")
    }
    /// O problemă care dă o informație pe care regula nu o folosește nu primește un număr greșit.
    func testDateNefolosite() {
        let r = RezultatCalcul(rezultat: "20 lei", pasi: ["4 · 5 = 20"])
        XCTAssertFalse(Probleme.nefolosite("4 caiete a 5 lei, cu reducere 13%. Cât plătesc?", r).isEmpty)
        XCTAssertTrue(Probleme.nefolosite("4 caiete a 5 lei. Cât plătesc?", r).isEmpty)
    }
    func testVerbul() {
        XCTAssertTrue(Gramatica.verb("La ce timp este verbul „mergeam”?")?.rezultat.lowercased().contains("imperfect") ?? false)
    }
    func testLiteraUitata() {
        XCTAssertTrue(Text.indreapta("cat e greutatea elefantulu").contains("elefantului"))
        XCTAssertTrue(Text.faraDiacritice(Text.indreapta("cand sa nascut Enescu")).contains("s-a nascut"))
    }
}
/// Continuări și definiții, pe lecțiile adevărate.
extension LectiiRealeTests {
    private func leg(_ q: String, _ baza: String) -> String { Dialog.legat(q, baza, in: Self.c) }
    func testFormulaCuDate() { let x = leg("cât e pentru m = 4 kg și v = 5 m/s?", "Care este formula energiei cinetice?"); XCTAssertTrue((Calcul.rezolva(x) ?? Probleme.rezolva(x))?.rezultat.contains("50") ?? false, x) }
    func testAceleasiDate() {
        for (q, b, r) in [("dar o zi?", "Câte minute are o oră?", "1440"), ("dar dacă latura e 6?", "Aria unui pătrat cu latura 5?", "36"), ("dar 30%?", "Cât e 10% din 400?", "120")] {
            let x = leg(q, b); XCTAssertEqual((Calcul.rezolva(x) ?? Probleme.rezolva(x))?.rezultat.replacingOccurrences(of: "\u{202F}", with: "").filter(\.isNumber), r, x)
        }
    }
    func testVerbFaraSubiect() { XCTAssertTrue(leg("ce produce?", "Ce este fotosinteza?").contains("fotosinteza")) }
    func testDespreOpera() { XCTAssertTrue(leg("ce curent literar?", "Cine a scris „Ion”?").contains("Ion")) }
    func testFormulaNuEDefinitie() {
        XCTAssertLessThan(Cautare.defineste("Forța de frecare: F_f = μ · N", ["fort", "frecar"].map { $0 }), 0.9)
        XCTAssertTrue(Cautare.insirare("HCl (acid clorhidric), H2SO4 (acid sulfuric), HNO3 (acid azotic)"))
        XCTAssertFalse(Cautare.insirare("două coordonate, x și y"))
    }
    func testPremisaFalsa() { let r = Asamblare.raspunde("De ce e București capitala Bulgariei?", in: Self.c); if case .mesaj(let m, _) = r { XCTAssertTrue(m.contains("Bulgari"), m) } else { XCTAssertFalse(r.sigur) } }
}
