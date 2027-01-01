@testable import AsistentCore
import XCTest

final class ViataTests: XCTestCase {
    private func r(_ q: String) -> String { (Calcul.rezolva(q) ?? Probleme.rezolva(q)).map { $0.rezultat.replacingOccurrences(of: "\u{202F}", with: "") } ?? "-" }
    func testFormulariDeZiCuZi() {
        for (q, a) in [("Am luat 2 covrigi la 3 lei și un suc de 6 lei și am dat 20. Cât primesc înapoi?", "8 lei"), ("Mi-au rămas 80 de lei după ce am cheltuit 3/4 din bani. Cât aveam la început?", "320 lei"), ("Mă trezesc la 7:10 și vreau să dorm 9 ore. La ce oră mă culc?", "La 22:10"),
                       ("Un tort are 12 felii și am mâncat 3. Cât la sută a rămas?", "75%"), ("Am 200 de lei și pun deoparte 30 pe lună. Cât am peste un an?", "560 lei"), ("Cât mă costă 600 g de brânză la 45 lei kilogramul?", "27 lei"), ("Am plătit 90 de lei pe ceva redus cu 10%. Cât era înainte?", "100 lei"),
                       ("Un număr înmulțit cu 4 și scăzut cu 3 dă 25. Ce număr e?", "7"), ("Perimetrul unui pătrat e 20. Cât e aria?", "25"), ("5 oameni sapă un șanț în 8 zile. Cât durează cu 10 oameni?", "4 zile"), ("Un copac face umbra de 8 m când un băț de 1 m are umbra de 2 m. Cât e copacul de înalt?", "4 m"),
                       ("Un avion are 30 de rânduri cu 6 locuri. 100 de locuri sunt ocupate. Câte sunt libere?", "80"), ("Trei frați împart 200 de lei în raport 1, 3 și 6.", "20 lei și 60 lei și 120 lei"), ("Fac 4 min 30 s pe km. Cât fac 10 km?", "45 min")] { XCTAssertEqual(r(q), a, q) }
    }
    /// Un număr de lucruri nefolosit oprește rezultatul: mai bine „nu știu” decât greșit.
    func testNumarNefolosit() {
        let x = RezultatCalcul(rezultat: "24 lei", pasi: ["3 · 8 = 24"]); XCTAssertFalse(Probleme.nefolosite("Cumpăr 3 caiete la 8 lei și le împart la 5 prieteni. Cât dă fiecare dintre ei?", x).isEmpty)
    }
    func testRelatii() {
        for (q, a) in [("Tramvaiul vine din 15 în 15 minute. Câte vin într-o oră?", "4"), ("La o petrecere sunt 50 de invitați și mesele au 6 locuri. Câte mese trebuie?", "9"), ("Un dreptunghi are lungimea 10 și lățimea cu 3 mai mică. Cât e aria?", "70"), ("7x minus 5 egal 3x plus 11", "x = 4"),
                       ("O geacă de 200 a ajuns la 150. Cât la sută e reducerea?", "25% scădere"), ("Cu 60 la oră, în cât timp fac 150 km?", "2 h 30 min"), ("Suma a două numere e 40 și unul e triplul celuilalt. Care sunt?", "10 și 30"), ("Bunicul are 70 de ani și e de 5 ori mai în vârstă ca mine. Câți ani am?", "14 ani"),
                       ("Câți termeni are progresia 2, 5, 8, ..., 50?", "17"), ("Aveam 60 kg și am pierdut 10%. Cât am acum?", "54 kg")] { XCTAssertEqual(r(q), a, q) }
    }
    func testVorbire() {
        for (a, b) in [("care-i treaba cu logaritmii", "ce este logaritmii"), ("ce-i cu gaurile negre", "ce este gaurile negre"), ("explica-mi si mie ce-i aia matrice", "ce este matrice"), ("cine e omul care a inventat radioul", "cine a inventat radioul"), ("cum se spune in engleza la scaun", "cum se spune scaun in engleza")] { XCTAssertEqual(Text.indreapta(a), b) }
        XCTAssertEqual(Cautare.despreCuvant("alt cuvânt pentru vesel")?.cuvant, "vesel"); XCTAssertEqual(Cautare.opuse["generos"], "zgârcit")
    }
}
