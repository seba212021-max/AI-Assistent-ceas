import XCTest
@testable import AsistentCore

final class CalculTests: XCTestCase {
    func r(_ q: String) -> String? { Calcul.rezolva(q)?.rezultat.replacingOccurrences(of: "\u{202F}", with: " ") }

    func testAritmetica() {
        for (q, a) in [("cât face 2+2*3?", "8"), ("(1/3)+(1/6)", "0,5"), ("1/3", "1/3 ≈ 0,333333"), ("0,1+0,2", "0,3"), ("2^10", "1024"), ("-3^2", "−9"), ("10:4", "2,5"), ("12345*1000", "12 345 000"),
                       ("Cât este radical din 144?", "12"), ("radical din 2", "1,414214"), ("5!", "120"), ("7 ori 8", "56"), ("100 împărțit la 8", "12,5"), ("2 la puterea 5", "32"), ("sin 30 de grade", "0,5"), ("cos(60°)", "0,5"), ("tg 45°", "1"),
                       ("cmmdc(12, 18)", "6"), ("cmmmc dintre 4 și 6", "12"), ("combinări de 5 luate câte 2", "10"), ("restul împărțirii lui 17 la 5", "2"), ("log în baza 2 din 8", "3"), ("lg 1000", "3"), ("3 x 4", "12"), ("2(3+4)", "14"), ("20!", "2,4329 · 10¹⁸"),
                       ("5/0", "Nu se poate"), ("radical din -4", "Nu se poate")] { XCTAssertEqual(r(q), a, q) }
    }
    func testProcente() {
        for (q, a) in [("cât e 12% din 350", "42"), ("15 la sută din 80", "12"), ("200 redus cu 25%", "150"), ("80 lei scumpit cu 10%", "88"), ("ce procent reprezintă 30 din 120", "25%"), ("7,5% din 1 200", "90")] { XCTAssertEqual(r(q), a, q) }
    }
    func testEcuatii() {
        for (q, a) in [("rezolvă x^2-5x+6=0", "x₁ = 2, x₂ = 3"), ("2x+3=7", "x = 2"), ("3x = 1", "x = 1/3 ≈ 0,333333"), ("x²+1=0", "Fără soluții reale"), ("x²-4x+4=0", "x₁ = x₂ = 2"), ("2(y-1)=y+5", "y = 7"), ("x+1=x+2", "Fără soluție"), ("x+1=1+x", "Orice x real"),
                       ("2x²-3x-2=0", "x₁ = −0,5, x₂ = 2"), ("2+2=5", "Fals")] { XCTAssertEqual(r(q), a, q) }
    }
    func testUnitati() {
        for (q, a) in [("transformă 5 km în m", "5000 m"), ("100 km/h în m/s", "27,7778 m/s"), ("25 grade celsius în fahrenheit", "77 °F"), ("0 K în °C", "−273,15 °C"), ("câți metri sunt în 2,5 km", "2500 m"), ("3 ore în minute", "180 min"), ("câte minute are o oră", "60 min"), ("câte secunde sunt într-un minut", "60 s"), ("câte minute are o zi?", "1440 min"),
                       ("1 ha în m2", "10 000 m²"), ("2 kg în m", "Nu se poate"), ("180 grade în radiani", "3,1416 rad"), ("1 kWh în J", "3 600 000 J")] { XCTAssertEqual(r(q), a, q) }
    }
    func testBaze() {
        for (q, a) in [("255 în binar", "11111111"), ("255 în hexazecimal", "FF"), ("1010 din baza 2 în baza 10", "10"), ("FF din baza 16 în baza 2", "11111111"), ("102 din baza 2 în baza 10", "Nu se poate"), ("100 în baza 3", "10201")] { XCTAssertEqual(r(q), a, q) }
    }
    func testIntregi() {
        for (q, a) in [("e 97 prim?", "Da, 97 e prim"), ("este 91 număr prim", "Nu, 91 nu e prim"), ("descompune 360 în factori primi", "2³ · 3² · 5")] { XCTAssertEqual(r(q), a, q) }
    }
    func testSecol() {
        for (q, a) in [("În ce secol e anul 1702?", "secolul al XVIII-lea"), ("in ce secol este 1500", "secolul al XV-lea"), ("ce secol e anul 2001", "secolul al XXI-lea"), ("în ce secol e anul 44 î.Hr.", "secolul I î.Hr."), ("anul 1900 e in ce secol", "secolul al XIX-lea")] { XCTAssertEqual(r(q), a, q) }
        XCTAssertNil(r("în ce secol a trăit Eminescu")); XCTAssertNil(r("ce s-a întâmplat în secolul 19"))
    }
    /// Întrebările obișnuite cu cifre nu sunt calcule.
    func testNuECalcul() {
        for q in ["Ce s-a întâmplat în 1918?", "articolul 15 din Constituție", "Când a fost Unirea din 1859?", "Ce este H2O?", "Revoluția din 1989", "Al Doilea Război Mondial 1939-1945 cauze", "24 ianuarie 1859", "ce e o ecuație de gradul 2", "cât trăiește un elefant", "câți ani are o broască", "e adevărat că în 1877 România și-a câștigat independența"] {
            XCTAssertNil(r(q), q)
        }
    }
}
