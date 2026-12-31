import XCTest
@testable import AsistentCore

/// Exemple proprii, diferite de cele din tests/: acolo se măsoară, aici se apără regulile.
final class ProblemeTests: XCTestCase {
    func r(_ q: String) -> String? { (Calcul.rezolva(q) ?? Probleme.rezolva(q))?.rezultat.replacingOccurrences(of: "\u{202F}", with: " ") }
    func verifica(_ l: [(String, String?)], linie: UInt = #line) { for (q, a) in l { XCTAssertEqual(r(q), a, q, line: linie) } }

    func testAnaliza() {
        verifica([("integrala din x^2 de la 0 la 3", "9"), ("∫ sin x dx de la 0 la π", "2"), ("integrala definită din 1/(1+x^2) pe [0,1]", "π/4 ≈ 0,785398"), ("integrala din x^2*e^x de la 0 la 1", "e − 2 ≈ 0,718282"),
                  ("integrala nedefinită din x*sin(x)", "−x·cos(x) + sin(x) + C"), ("primitivele lui ln x", "x·ln(x) − x + C"), ("limita (1-cos x)/x^2 când x tinde la 0", "1/2 ≈ 0,5"), ("limita (1+1/x)^x când x tinde la infinit", "e ≈ 2,718282"),
                  ("limita 1/x când x tinde la 0", "Limita nu există"), ("derivata lui x^3*sin(x)", "3x²·sin(x) + x³·cos(x)"), ("derivata a doua a lui x^4", "12x²"), ("derivata lui x*ln(x) în x = e", "2"),
                  ("aria dintre y = x^3 și y = x", "1/2 ≈ 0,5"), ("aria dintre y = sin x și axa ox între 0 și π", "2"), ("limita (3x^2+1)/(2x^2-x) când x tinde la infinit", "3/2 ≈ 1,5")])
    }
    /// O funcție care nu e definită pe interval nu are voie să primească o valoare.
    func testIntegralaDivergenta() { XCTAssertNil(r("integrala din 1/x de la -1 la 1")); XCTAssertNil(r("integrala din 1/x^2 de la 0 la 1")) }
    /// „log2(x)” era citit ca log(2)·x.
    func testLogaritmi() {
        verifica([("log3(x) + log3(x+6) = 3", "x = 3"), ("log2(x) = 5", "x = 32"), ("log2(64)", "6"), ("lg(x) = 2", "x = 100"), ("ln x = 1", "x = e ≈ 2,718282"), ("log 100", "2"), ("log5(x) + log5(x-4) = 1", "x = 5")])
    }
    func testEcuatii() {
        verifica([("x^3 - 6x^2 + 11x - 6 = 0", "x₁ = 1, x₂ = 2, x₃ = 3"), ("sqrt(x+5) = x - 1", "x = 4"), ("5^(x-1)=125", "x = 4"), ("|x-3| = 5", "x₁ = −2, x₂ = 8"), ("sin x = 0", "x = kπ, k întreg"), ("x^2 - 5x + 6 > 0", "x ∈ (−∞; 2) ∪ (3; ∞)"),
                  ("(x-1)/(x+2) <= 0", "x ∈ (−2; 1]"), ("x+y=10, x-y=2", "x = 6, y = 4"), ("(1-i)^8", "16"), ("(2+3i)(1-i)", "5 + i")])
    }
    func testAlgebra() {
        verifica([("determinantul matricei (2,1;3,4)", "5"), ("determinantul matricei cu liniile (2,0,1), (1,3,2), (1,1,1)", "0"), ("restul împărțirii lui 3^200 la 13", "9"), ("ultima cifră a lui 7^2027", "3"),
                  ("suma pătratelor rădăcinilor ecuației x^2-6x+4=0", "28"), ("produsul rădăcinilor ecuației 2x^2-3x-8=0", "−4"), ("distanța de la punctul (3,-1) la dreapta 5x - 12y + 2 = 0", "29/13 ≈ 2,230769"), ("distanța dintre punctele (1,2) și (4,6)", "5")])
    }
    func testAditie() {
        verifica([("propenă + HBr", "2-bromopropan"), ("propena cu HBr în prezența peroxizilor", "1-bromopropan"), ("propenă + HBr, fără peroxizi", "2-bromopropan"), ("propenă + HBr în absența peroxizilor", "2-bromopropan"), ("etenă + Br2", "1,2-dibromoetan"), ("1-butenă + HCl", "2-clorobutan"), ("propenă + H2O", "2-propanol"), ("izobutenă + HBr", "2-bromo-2-metilpropan"), ("etenă + HCl", "cloroetan"), ("propenă + HCl cu peroxizi", "2-cloropropan")])
    }
    func testIzomeri() { verifica([("Câți izomeri are C5H12?", "3"), ("câți izomeri are heptanul", "9"), ("câți izomeri are C4H8", nil)]) }
    func testGrupeDeSange() {
        verifica([("Un om cu grupa A cui poate dona sânge?", "La: A, AB"), ("De la cine poate primi hematii grupa 0?", "De la: 0"), ("Cu grupa AB de la ce grupe pot primi sânge?", "De la: 0, A, B, AB"), ("Grupa B negativ de la cine poate primi sânge?", "De la: 0 negativ, B negativ")])
    }
    func testListaSchimbataInProgram() {
        verifica([("a = [4, 5, 6]\nb = a\nb[1] = 0\nprint(a)", "[4, 0, 6]"), ("a = [4, 5, 6]; b = a[:]; b[-1] = 0; print(a, b)", "[4, 5, 6] [4, 5, 0]")])
    }
    func testBani() {
        verifica([("3 kg de mere costă 13,50 lei. Cât costă 5 kg?", "22,50 lei"), ("O geacă de 480 lei are reducere 25%, apoi încă 10%. Cât plătesc?", "324 lei"), ("După o reducere de 20%, un joc costă 160 lei. Cât era inițial?", "200 lei"),
                  ("Un laptop costă 3500 lei sau 24 de rate a 165 lei. Cu cât plătesc mai mult?", "460 lei în plus"), ("Un produs costă 238 lei cu TVA de 19% inclus. Cât e fără TVA?", "200 lei fără TVA"), ("Depun 5000 lei cu dobândă compusă 6% pe an, 4 ani. Cât am la final?", "6312,38 lei"),
                  ("Salariul crește cu 9%, dar inflația e 6%. Cu cât crește real?", "Crește real cu ≈ 2,83%"), ("Prețul scade cu 5%, cererea crește cu 15%. Care este elasticitatea?", "−3"), ("Nota de plată e 240 lei plus 12% bacșiș, împărțită la 4 persoane", "67,20 lei de persoană"),
                  ("Merg 520 km cu o mașină care consumă 5,8 l/100 km, benzina e 7,20 lei/l. Cât mă costă?", "217,15 lei"), ("Un aer condiționat de 900 W merge 6 ore pe zi, 30 de zile, la 1,40 lei/kWh. Cât plătesc?", "226,80 lei")])
    }
    func testViata() {
        verifica([("6 muncitori termină un gard în 10 zile. În câte zile îl termină 4 muncitori?", "15 zile"), ("Filmul începe la 21:50 și durează 2 h 35 min. La ce oră se termină?", "La 0:25, a doua zi"), ("Plec din New York la 18:00, iarna, zborul are 9 ore până la București. La ce oră ajung?", "10:00, a doua zi"),
                  ("La Londra e 10:00 vara. Cât e la Sydney?", "19:00"), ("media notelor 7, 8, 9, 10", "8,5"), ("Am notele 6, 9 și 10. Ce notă îmi trebuie ca să am media 9?", "Nu ajunge o singură notă"), ("În cât timp descarc 50 GB la 300 Mbps?", "≈ 22 min 13 s"),
                  ("Pe o hartă la scara 1:200.000 două orașe sunt la 7 cm. Distanța reală?", "14 km"), ("ce zi a fost 1 decembrie 1918", "Duminică"), ("câte zile sunt de la 10 martie la 1 iunie", "83 de zile"), ("Un tren merge 300 km cu 120 km/h. Cât timp face?", "2 h 30 min")])
    }
    func testFizicaChimie() {
        verifica([("O piatră cade liber de la 45 m, g=10. Cât timp cade și cu ce viteză ajunge jos?", "t = 3 s, v = 30 m/s"), ("Rezistențele de 12 ohmi și 4 ohmi sunt în paralel, în serie cu 5 ohmi, la 16 V. Ce curent trece?", "I = 2 A, R = 8 Ω"), ("unghiul limită apă (n=1,33) - aer", "≈ 48,8°"),
                  ("Timpul de înjumătățire e 5 ani. Cât rămâne după 20 de ani?", "1/16 (6,25%)"), ("Energia unui foton cu lungimea de undă de 400 nm", "≈ 3,1 eV"), ("Egalează Fe + O2 -> Fe2O3", "4 Fe + 3 O₂ → 2 Fe₂O₃"), ("Echilibrează K2Cr2O7 + HCl -> KCl + CrCl3 + Cl2 + H2O", "K₂Cr₂O₇ + 14 HCl → 2 KCl + 2 CrCl₃ + 3 Cl₂ + 7 H₂O"),
                  ("Ce masă de apă rezultă din arderea a 44 g de propan?", "72 g H₂O"), ("masa molară a Ca(OH)2", "74 g/mol"), ("pH NaOH 0,1 M", "pH = 13"), ("Volumul a 3 moli de gaz ideal la 27 °C și 2 atm", "≈ 36,9 l")])
    }
    func testBiologieInformatica() {
        verifica([("AaBb x AaBb, probabilitatea AABB", "1/16 (6,25%)"), ("Secvența ADN matriță 3'-TACCCG-5', scrie ARNm și aminoacizii", "ARNm 5′-AUGGGC-3′; Met-Gly"), ("-12 în complement față de 2 pe 8 biți", "11110100"), ("câte numere de 4 cifre distincte există", "4536"),
                  ("probabilitatea ca suma a trei zaruri să fie cel mult 4", "1/54 ≈ 1,85%"), ("câte anagrame are cuvântul mama", "6"), ("câte comparații face căutarea binară pentru 1000 de elemente", "Cel mult 10")])
    }
    /// Întrebările de cunoștințe care conțin numere trebuie să ajungă la căutare.
    func testNuSeAmesteca() {
        for q in ["Cine a fost Ștefan cel Mare în 1457?", "Constituția articolul 16", "Când a început al doilea război mondial, în 1939 sau 1941?", "Câte cromozomi are omul, 46 sau 48?", "Ce este apa grea D2O?", "Câți ani a domnit Carol I, 48 sau 50 de ani?", "Ce înseamnă 5G?", "Ce proprietăți are NaCl?",
                  "Ce este o integrală?", "e = mc^2", "Legea lui Ohm I = U/R", "Ce s-a întâmplat la 1 decembrie 1918?", "Cum se calculează media la bac cu 3 probe?", "Care este limita de viteză în oraș?", "Ce este derivata?"] { XCTAssertNil(r(q), q) }
    }
}
