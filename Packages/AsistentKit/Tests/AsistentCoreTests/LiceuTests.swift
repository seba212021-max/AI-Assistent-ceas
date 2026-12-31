import XCTest
@testable import AsistentCore

/// Exerciții de liceu, continuări și poarta care oprește rezultatele de alt fel decât s-a cerut. Datele sunt altele decât în seturile de întrebări.
final class LiceuTests: XCTestCase {
    private func rez(_ q: String) -> String? { (Calcul.rezolva(q) ?? Probleme.rezolva(q))?.rezultat.replacingOccurrences(of: "\u{202F}", with: "").replacingOccurrences(of: "\u{00A0}", with: " ") }
    private func da(_ q: String, _ r: String, line: UInt = #line) { let x = rez(q); XCTAssertTrue(x?.contains(r) ?? false, "\(q) → \(x ?? "nimic")", line: line) }
    func testAlgebra() {
        da("Rezolvă ecuația 2 cos x = 1", "π/3"); da("Rezolvă ecuația sin 3x = 0", "kπ/3")
        da("Suma și produsul rădăcinilor ecuației x² - 9x + 14 = 0", "S = 9, P = 14")
        da("Dacă x1 și x2 sunt soluțiile ecuației x² - 6x + 4 = 0, cât e x1² + x2²?", "28")
        da("Simplifică (x² - 9)/(x² - 6x + 9)", "(x + 3)/(x − 3)"); da("Descompune x² + x - 12", "(x + 4)(x − 3)")
        da("Raționalizează 6/(√5 - √2)", "2(√5 + √2)"); da("Calculează √75 + √12", "7√3")
        da("Câtul și restul împărțirii polinomului x³ - 4x + 1 la x - 2", "câtul x² + 2x, restul 1")
        da("Produsul matricelor (2,0;1,1) și (1,3;4,2)", "(2, 6; 5, 5)"); da("Rangul matricei (1,2;3,7)", "2")
        da("Câte echipe de 4 se pot face din 9 elevi?", "126"); da("Câte anagrame are cuvântul CARACATIȚA?", "75600")
        da("Rezolvă în numere complexe x² - 4x + 13 = 0", "2 ± 3i")
    }
    func testAnaliza() {
        da("Ecuația tangentei la graficul lui f(x) = x² + 1 în x = 2", "y = 4x − 3")
        da("Domeniul maxim al funcției f(x) = √(6-2x)", "(−∞; 3]"); da("Vârful parabolei y = x² + 4x + 7", "V(−2; 3)")
        da("Imaginea funcției f(x) = -x² + 2x", "(−∞; 1]"); da("Este funcția f(x) = x⁴ + 2x² pară?", "Este pară")
        da("Integrala de la 0 la π/2 din cos x", "1"); da("Integrala din 3x²·e^(x³)", "e^(x³)")
        da("Intervalele de monotonie ale funcției f(x) = x² - 6x", "crescătoare pe (3; ∞)")
        da("Punctele de inflexiune ale funcției x³ - 6x² + 1", "x = 2"); da("Derivata a doua a lui x⁵", "20x³")
    }
    func testGeometrie() {
        da("Lungimea unui dreptunghi e cu 6 cm mai mare decât lățimea, iar perimetrul e 44 cm. Cât e aria?", "112")
        da("Raza cercului înscris în triunghiul cu laturile 5, 12, 13", "r = 2"); da("Un pătrat are diagonala 8. Cât e aria?", "32")
        da("Aria unui sector de cerc cu raza 4 și unghiul de 90°", "4π"); da("Ecuația cercului cu centrul (-2,1) și raza 5", "(x + 2)² + (y − 1)² = 25")
        da("Dreapta paralelă cu y = 3x - 2 prin punctul (1,7)", "y = 3x + 4"); da("Vectorii (1,2) și (3,1) sunt perpendiculari?", "Nu sunt")
    }
    func testFizicaChimie() {
        da("O baterie cu 9 V și rezistența internă 0,5 ohmi alimentează un rezistor de 4 ohmi. Ce curent trece?", "2 A")
        da("Un corp de 2 kg se rotește cu 3 m/s pe un cerc de rază 1,5 m. Ce forță centripetă are?", "12 N")
        da("Ce rezistență are un bec de 40 W la 200 V?", "1000 Ω"); da("O mașină frânează de la 30 m/s cu 5 m/s². Ce distanță parcurge până se oprește?", "90 m")
        da("Un corp cu volumul 0,03 m³ e scufundat în apă. Ce forță arhimedică are? g = 10", "300 N")
        da("Ce număr de oxidare are Cr în K2Cr2O7?", "+6"); da("Ce volum ocupă 8 g de O2 în condiții normale?", "5,6"); da("Câți electroni are ionul Mg2+?", "10")
        da("Procentul de oxigen în H2O", "88,89%")
    }
    func testViata() {
        da("Dau 100 lei pentru 4 cafele de 12,50 lei. Ce rest primesc?", "50"); da("Un pachet de 10 caiete e 38 lei, iar unul singur 4,50 lei. Cât economisesc la pachet?", "7")
        da("În clasă sunt 9 fete și 16 băieți. Ce procent sunt fete?", "36%"); da("O carte are 270 de pagini și citesc 30 pe zi. În cât timp o termin?", "9 zile")
        da("Un biciclist pleacă cu 20 km/h, iar după 1 oră pleacă după el o mașină cu 70 km/h. După cât timp îl ajunge?", "24 min")
        da("Din 40 de elevi, 3/8 au lipsit. Câți nu au lipsit?", "25"); da("Un număr mărit cu 25% dă 250. Care e numărul?", "200")
        da("Un magazin reduce prețul cu 30%, apoi cu încă 20%. Cât e reducerea totală?", "44%")
    }
    /// „ce rezistență?” nu primește amperi, iar unitatea cerută trebuie să fie cea dată.
    func testPoarta() {
        let r = { (t: String) in RezultatCalcul(rezultat: t, pasi: ["x"]) }
        XCTAssertTrue(Liceu.nepotrivit("Ce rezistență are firul?", r("2 A"))); XCTAssertFalse(Liceu.nepotrivit("Ce rezistență are firul?", r("2 Ω")))
        XCTAssertTrue(Liceu.nepotrivit("Cu ce viteză merge?", r("36 km"))); XCTAssertTrue(Liceu.nepotrivit("Împart 100 lei invers proporțional cu 2 și 3", r("40 lei, 60 lei")))
        XCTAssertFalse(Liceu.nepotrivit("Câți metri pătrați are camera?", r("12 m²")))
    }
    /// Un exemplu din lecție cu alte numere nu e răspunsul la problema pusă.
    func testAltExemplu() {
        XCTAssertTrue(Liceu.altExemplu("Cât e forța pentru un corp de 7 kg cu 9 m/s²?", "O ladă de 2 kg are 3 m/s². F = 6 N."))
        XCTAssertFalse(Liceu.altExemplu("Cât e forța pentru un corp de 2 kg cu 3 m/s²?", "O ladă de 2 kg are 3 m/s². F = 6 N."))
        XCTAssertFalse(Liceu.altExemplu("Ce s-a întâmplat în 1848?", "Revoluția de la 1848 a cuprins trei țări în 2 luni."))
        XCTAssertFalse(Liceu.altExemplu("Ce este forța?", "O ladă de 2 kg are 3 m/s²."))
    }
    func testCalificativ() {
        XCTAssertTrue(Cautare.altCalificativ("Câte grade are un unghi drept?", "Câte grade are un unghi alungit?", "Câte grade are un unghi alungit?\n180 de grade."))
        XCTAssertFalse(Cautare.altCalificativ("Cărui curent îi aparține George Bacovia?", "Cărui curent îi aparține „Plumb”?", "Cărui curent îi aparține „Plumb”?\nSimbolismului."))
    }
    /// Loturile de exerciții din audit: rezultatul rămâne exact cel verificat.
    func testLoturile() throws {
        var u = URL(fileURLWithPath: #filePath); for _ in 0..<5 { u.deleteLastPathComponent() }
        var n = 0
        for l in try String(contentsOf: u.appendingPathComponent("tests/exercitii.tsv"), encoding: .utf8).split(separator: "\n") where !l.hasPrefix("#") {
            let c = l.components(separatedBy: "\t"); n += 1; XCTAssertEqual(rez(c[0]), c[1], c[0])
        }
        XCTAssertGreaterThan(n, 300)
    }
}
