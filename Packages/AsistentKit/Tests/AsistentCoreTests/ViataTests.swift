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
    /// Ce aveam, ce vine, ce pleacă; în orice ordine, cu sau fără „mai”.
    func testAveamSiApoi() {
        for (q, a) in [("aveam 900 lei si scot 250 cat mai am", "650 lei"), ("scot 250 din cont si aveam 900 cat mai am", "650 lei"), ("am 9 creioane si cumpar inca 4 cate am in total", "13 creioane"), ("am 9 creioane si mai primesc 4 si pierd 2 cate am", "11 creioane"), ("derivata lui cosinus de x", "sin"), ("cati electroni are azotul", "7")] { XCTAssertTrue(r(q).contains(a), "\(q) → \(r(q))") }
        // lucruri diferite sau prețuri: nu se adună
        for q in ["am 9 creioane si cumpar 4 pixuri cate am", "am 9 creioane a 4 lei cate am"] { XCTAssertFalse(r(q).contains("13"), "\(q) → \(r(q))") }
    }
    /// La școală „sinus de 30” e în grade; „sin(2)” și „sin(pi/6)” rămân în radiani.
    func testSinusInGradeSiBucati() {
        for (q, a) in [("sinus de 30", "0,5"), ("tangenta de 45", "1"), ("cosinus de 90", "0"), ("sin(2)", "0,909"), ("6 covrigi a cate 3 lei cat fac", "18 lei"), ("integrala lui e la x", "e")] { XCTAssertTrue(r(q).contains(a), "\(q) → \(r(q))") }
    }
    /// „cât costă acum” cere prețul nou; „cât era înainte”, pe cel vechi.
    func testPretulDeAcumSiCelDinainte() {
        for (q, a) in [("o bluză de 120 lei are reducere de 25% cat costa acum", "90 lei"), ("acum costa 90 lei, redus cu 25%. cat costa inainte?", "120 lei"), ("o masa de 400 s-a scumpit cu 5% cat e acum", "420"),
                       ("peste 50 de minute cat e ceasul daca acum e 11:20", "La 12:10"), ("acum e 9:05, cat era ceasul acum 15 minute", "Era 8:50"), ("o carte de 50 s-a ieftinit cu 10% cat e acum", "45"), ("cat fac 3 la a patra", "81"), ("derivata lui x la a cincea", "5x⁴"), ("transforma 54 km pe ora in metri pe secunda", "15 m/s")] { XCTAssertTrue(r(q).contains(a), "\(q) → \(r(q))") }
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
