import XCTest
@testable import AsistentCore

final class SilogismTests: XCTestCase {
    func v(_ s: String) -> String? { Silogism.verifica(s)?.rezultat }
    func testValide() {
        for s in ["Toate metalele sunt conductoare. Cuprul este metal. Deci cuprul este conductor.", "Niciun pește nu este mamifer. Toate balenele sunt mamifere. Prin urmare nicio balenă nu este pește. Este valid?",
                  "Toți poeții sunt artiști, unii poeți sunt profesori, deci unii profesori sunt artiști".replacingOccurrences(of: "artiști, unii", with: "artiști. Unii"), "Toate pătratele sunt romburi. Toate romburile sunt paralelograme. Deci toate pătratele sunt paralelograme."] { XCTAssertEqual(v(s), "Valid", s) }
    }
    func testNevalide() {
        for s in ["Toți câinii sunt animale. Azor este animal. Deci Azor este câine.", "Unii elevi sunt sportivi. Unii sportivi sunt muzicieni. Deci unii elevi sunt muzicieni.", "Niciun rege nu este sclav. Niciun sclav nu este bogat. Deci niciun rege nu este bogat.",
                  "Toți medicii sunt absolvenți. Niciun avocat nu este medic. Deci niciun avocat nu este absolvent."] { XCTAssertEqual(v(s), "Nu este valid", s) }
        XCTAssertTrue(Silogism.verifica("Toți câinii sunt animale. Azor este animal. Deci Azor este câine.")!.pasi.last!.contains("nu este distribuit"))
    }
    func testAre() { XCTAssertEqual(v("Toate păsările au pene. Cocorul este pasăre. Deci cocorul are pene."), "Valid"); XCTAssertEqual(v("Toate păsările au ochi. Broasca are ochi. Deci broasca este pasăre."), "Nu este valid") }
    /// Text obișnuit, premise neclare sau prea puține: nu răspunde el.
    func testNuSeBaga() {
        for s in ["ce este un silogism", "Ana este elevă. Deci merge la școală.", "Toți elevii nu sunt sportivi. Ion este elev. Deci Ion este sportiv.", "Majoritatea păsărilor sunt zburătoare. Pinguinul este pasăre. Deci pinguinul este zburător.", "Plouă. Dacă plouă, strada este udă. Deci strada este udă."] { XCTAssertNil(v(s), s) }
    }
    /// Toate cele 256 de moduri: exact 24 sunt valide când termenii nu sunt vizi, rezultat cunoscut al logicii tradiționale.
    func testToateModurile() {
        var bune = 0
        for f in 0..<4 { for m in 0..<64 {
            func j(_ s: Int, _ p: Int, _ k: Int) -> Silogism.Judecata { .init(s: s, p: p, universala: k < 2, negativa: k % 2 == 1, text: "") }   // S = 0, P = 1, M = 2
            let maj = f == 0 || f == 2 ? j(2, 1, m & 3) : j(1, 2, m & 3), min = f == 0 || f == 1 ? j(0, 2, m >> 2 & 3) : j(2, 0, m >> 2 & 3)
            if !Silogism.existaContraexemplu([maj, min], j(0, 1, m >> 4), 3) { bune += 1 }
        } }
        XCTAssertEqual(bune, 24)
    }
}
