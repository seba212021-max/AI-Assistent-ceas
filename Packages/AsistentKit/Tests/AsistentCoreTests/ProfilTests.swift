@testable import AsistentCore
import XCTest

final class ProfilTests: XCTestCase {
    func testOrdine() {
        let m = ["Biologie", "Drept", "Fizică", "Informatică", "Istorie", "Matematică"]
        XCTAssertEqual(Profil.mateInfo.ordoneaza(m) { $0 }, ["Matematică", "Informatică", "Fizică", "Biologie", "Drept", "Istorie"])
        XCTAssertEqual(Profil.toate.ordoneaza(m) { $0 }, m)
    }
    func testProbe() {
        XCTAssertEqual(Profil.mateInfo.probe.flatMap(\.materii), ["Limba și literatura română", "Matematică", "Informatică", "Fizică", "Chimie", "Biologie"])
        XCTAssertEqual(Profil.mateInfo.deExersat, ["Matematică", "Informatică", "Fizică", "Limba și literatura română"])
        for p in Profil.allCases { XCTAssertEqual(Set(p.materii).count, p.materii.count) }
    }
}
