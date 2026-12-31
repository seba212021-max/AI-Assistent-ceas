@testable import AsistentCore
import XCTest

final class CineTests: XCTestCase {
    func testFapta() {
        XCTAssertEqual(Text.fapta("cine a inventat becul"), Text.radacina("inventat"))
        XCTAssertNotNil(Text.fapta("De cine a fost descoperit radiul?"))
        for q in ["cine a fost Cuza", "cine l-a învins pe Decebal", "cine are voie să voteze", "ce a inventat Edison"] { XCTAssertNil(Text.fapta(q), q) }
    }
    func testSpuneCine() {
        let f = Text.radacina("inventat")
        XCTAssertFalse(Text.spuneCine(f, "Un bec de 10 W consumă puțin. Efectul Joule încălzește firul."))
        XCTAssertTrue(Text.spuneCine(f, "Becul a fost perfecționat de Thomas Edison."))
        XCTAssertTrue(Text.spuneCine(f, "Inventatorul telefonului este Bell."))
    }
}
