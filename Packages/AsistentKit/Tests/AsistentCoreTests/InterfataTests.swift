import XCTest
@testable import AsistentCore

final class InterfataTests: XCTestCase {
    static let radacina = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    func testFiecareMaterieDinLectiiAreNumeInEngleza() throws {
        let folder = Self.radacina.appendingPathComponent("Continut/lectii")
        var materii = Set<String>(), clase = Set<String>()
        for case let u as URL in FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)! where u.pathExtension == "txt" {
            for l in try String(contentsOf: u, encoding: .utf8).split(separator: "\n") {
                if l.hasPrefix("@materie ") { materii.insert(String(l.dropFirst(9))) }
                if l.hasPrefix("@clasa ") { clase.insert(String(l.dropFirst(7))) }
            }
        }
        XCTAssertGreaterThan(materii.count, 15); XCTAssertGreaterThan(clase.count, 8)
        for m in materii { XCTAssertNotNil(Interfata.materii[m], m) }
        for c in clase { XCTAssertNotEqual(Interfata.clasa(c), c) }
    }

    /// Diacriticele românești au voie doar în textele spuse de robot, în cheile din bază și în scenele de probă.
    func testEcraneleNuAuTexteInRomana() throws {
        let permise: Set<String> = ["Greșeli frecvente", "Nu am informația asta.", "Nu am informația asta. ", "Am oprit căutarea."]
        let folder = Self.radacina.appendingPathComponent("App/Watch"), text = try NSRegularExpression(pattern: #""((?:[^"\\]|\\.)*)""#)
        for case let u as URL in FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)! where u.pathExtension == "swift" && !["Demo.swift", "Proba.swift", "Tema.swift"].contains(u.lastPathComponent) {
            for (i, l) in try String(contentsOf: u, encoding: .utf8).components(separatedBy: "\n").enumerated() where !l.contains("\"Ce este") && !l.contains("Mitoza este") && !l.contains("fazele mitozei") {   // sugestiile și textul testului de memorie
                let cod = l.components(separatedBy: " //")[0]
                for m in text.matches(in: cod, range: NSRange(cod.startIndex..., in: cod)) {
                    let s = String(cod[Range(m.range(at: 1), in: cod)!])
                    XCTAssertFalse(s.rangeOfCharacter(from: CharacterSet(charactersIn: "ăâîșțĂÂÎȘȚ„")) != nil && !permise.contains(s), "\(u.lastPathComponent):\(i + 1): \(s)")
                }
            }
        }
    }
}
