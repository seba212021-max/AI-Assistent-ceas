import XCTest
@testable import AsistentCore

/// Probleme scrise altfel decât cele din setul de test: verifică regula, nu întrebarea.
final class CotidianTests: XCTestCase {
    func r(_ q: String) -> String { ((Calcul.rezolva(q) ?? Probleme.rezolva(q))?.rezultat ?? "nil").replacingOccurrences(of: "\u{202F}", with: " ") }
    func contine(_ perechi: [(String, String)], line: UInt = #line) { for (q, x) in perechi { let a = r(q); XCTAssertTrue(a.contains(x), "\(q) → \(a), nu \(x)", line: line) } }
    func testBani() {
        contine([
            ("Am cumpărat 4 caiete a 7 lei și un pix de 5 lei. Cât am plătit?", "33 lei"),
            ("Iau 2 tricouri a 40 lei și unul de 70 lei, cu 20% reducere la total. Cât plătesc?", "120 lei"),
            ("Câștig 3800 lei pe lună, plătesc chirie 1400 și mâncare 900. Cât îmi rămâne?", "1500 lei"),
            ("O bicicletă de 600 lei are reducere 10%, apoi încă 20%. Cât plătesc?", "432 lei"),
            ("După o reducere de 25%, o carte costă 45 lei. Cât era inițial?", "60 lei"),
        ])
    }
    func testTimp() {
        contine([
            ("Azi e marți. Ce zi va fi peste 45 de zile?", "Vineri"),
            ("Un robinet umple o cadă în 12 minute, altul în 24. În cât timp o umplu împreună?", "8 min"),
        ])
    }
    func testScoala() {
        contine([
            ("Câte submulțimi are o mulțime cu 5 elemente?", "32"),
            ("Calculează 20% din 150 plus 10% din 90", "39"),
            ("Ce element are numărul atomic 79?", "Au"),
            ("Aria unui triunghi cu laturile 5, 12 și 13?", "30"),
            ("Volumul unui con cu raza 6 și înălțimea 7?", "84π"),
        ])
    }
    func testNuInventeaza() {
        for q in ["Cât costă un bilet la Paris?", "Ce buget are România?", "Câți lei au fost în circulație?", "Ce vârstă are Pământul?", "Cât face un om pe lună?"] { XCTAssertEqual(r(q), "nil", q) }
    }
    func testScrisulDeZiCuZi() {
        for (a, b) in [("ce este ADN-ul", "ADN"), ("cine o scris Baltagul", "cine a scris Baltagul"), ("cand ii ziua unirii", "cand e ziua unirii"), ("who painted Guernica", "cine a pictat Guernica")] {
            XCTAssertTrue(Text.indreapta(a).contains(b), "\(a) → \(Text.indreapta(a))")
        }
        XCTAssertEqual(Text.indreapta("când îi scriu mamei o scrisoare"), "când îi scriu mamei o scrisoare")
        XCTAssertEqual(Text.indreapta("cum o ajut pe bunica"), "cum o ajut pe bunica")
    }
    func testOraSiData() {
        let d = ISO8601DateFormatter().date(from: "2027-03-14T12:05:00Z")!
        XCTAssertTrue(Robot.raspunde("în ce an suntem?", acum: d)!.contains("2027"))
        XCTAssertTrue(Robot.raspunde("Ce zi e azi?", acum: d)!.contains("14 martie 2027"))
        XCTAssertNil(Robot.raspunde("ce zi e ziua națională a României", acum: d))
        XCTAssertNotNil(Robot.raspunde("cum te numești?", acum: d))
    }
}
