@testable import AsistentCore
import XCTest

final class TastareTests: XCTestCase {
    private func cautare() throws -> Cautare {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("tastare-\(UUID()).db").path
        let s = Sursa(nume: "Lecții", licenta: "proprie", url: ""), t = "Radicalul unui număr. Ecuația de gradul al doilea. Triunghiul are trei unghiuri. Câte ore are o zi?"
        let d = Document(cheie: "a", titlu: "Lecție de probă", tip: .lectie, materie: "Matematică", sectiuni: [Sectiune(titlu: "Pe scurt", text: t)], sursa: s)
        let k = try Constructor(cale: f, id: "lectii", nume: "L", versiune: "1", prioritate: 0.1, mostre: [t]); try k.adauga(d)
        try k.forme("1000000\nce 9000\ncare 8000\neste 20000\nla 30000\nluni 500\nlui 9000\ncapitala 700\nromaniei 900\nromania 1500\nfranta 800\nfrantei 500\nviena 90\nvena 20\nmultumesc 30\n# 3000\n# luni 300\ncapitala romaniei 60\nce este 2000\n", uzuale: "# zi\nradical triunghi unghiuri ecuatia suma cate cat ore kilograme cumpar cumpara platesc vena numar numarul adauga", lectii: [d])
        _ = try k.incheie(); return Cautare([try Pachet(cale: f)])
    }
    func testGreseliDeTastare() throws {
        let c = try cautare()
        for (a, b) in [("Ce ese un tringhi?", "Ce este un triunghi?"), ("ecuatiaa de gradul doi", "ecuatia de gradul doi"), ("capiatla Romaniei", "capitala Romaniei"), ("care e capitala Frnatei", "care e capitala Frantei"), ("in 8 lni", "in 8 luni"), ("Cumapr 3 kiolgrame", "Cumpar 3 kilograme"), ("nuamrul", "numarul")] {
            XCTAssertEqual(c.indreptat(a), b)
        }
    }
    func testCuvinteleCorecteRaman() throws {
        let c = try cautare()
        for q in ["Ce este vena?", "Cat cumpar si cat platesc?", "sin x + cos x", "Ce înseamnă „ese”?", "Cum se scrie corect: ese sau este?", "Cine a fost Brăduț Zorlescu?", "x^2 - 3x = 0", "What is the capital of France?", "def suma(a, b): return a + b"] { XCTAssertEqual(c.indreptat(q), q) }
    }
}
