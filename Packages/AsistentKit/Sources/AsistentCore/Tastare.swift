import Foundation

/// Greșeli de tastare. Se îndreaptă numai cuvintele care nu există nici în lecții, nici în dicționar și aproape deloc în enciclopedie.
extension Cautare {
    /// Cuvintele cu care se pun întrebările: după ele se recunosc calculele și însușirile, deci o literă lipsă aici strică tot.
    static let comenzi: [String] = """
        cand cate cati care cine unde este sunt face calculeaza calculati rezolva transforma inseamna insemna formula aria volumul perimetrul viteza definitia explica descoperit inventat nascut murit scris compus pictat capitala populatia inaltimea lungimea
        suprafata numarul simbolul atomic molara invecineaza costa impart imparte reducere procent suta strang persoana persoane cercului cercul triunghi triunghiului patrat patratului dreptunghi radical ecuatia derivata integrala grade temperatura
        secunde minute saptamana diferenta dintre exemplu sinonim sinonimul antonim antonimul verbul pluralul plural subiectul predicatul autorul romanul poezia poetul scriitorul regele presedintele razboiul mondial independenta unirea teorema
        greutate greutatea masa densitatea presiunea intensitatea tensiunea rezistenta puterea energia forta probabilitatea media economisesc lung lunga mare mici inalt adanc cald vechi consuma dureaza ajung termin inmultit impartit adunat scazut jumatate sferturi treime
        """.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    private static let scheletul: [String: String] = Dictionary(comenzi.map { (schelet($0), $0) }, uniquingKeysWith: { a, _ in a })
    static func schelet(_ w: String) -> String { String(w.prefix(1)) + w.dropFirst().filter { !"aeiou".contains($0) } }

    /// O singură literă lipsă, în plus, schimbată, sau două inversate.
    static func laUnPas(_ a: String, _ b: String) -> Bool {
        let x = Array(a.utf8), y = Array(b.utf8); guard abs(x.count - y.count) <= 1, x != y else { return false }
        var i = 0; while i < min(x.count, y.count), x[i] == y[i] { i += 1 }
        var j = 0; while j < min(x.count, y.count) - i, x[x.count - 1 - j] == y[y.count - 1 - j] { j += 1 }
        let p = x.count - i - j, q = y.count - i - j
        return p <= 1 && q <= 1 || p == 2 && q == 2 && x[i] == y[i + 1] && x[i + 1] == y[i]
    }
    /// Cât de des apare un cuvânt: în lecții și dicționar contează de o sută de ori mai mult.
    func cunoscut(_ w: String) -> Int {
        let f = Set(Text.variante(w) + [Text.radacina(w)]); var n = 0
        for p in toate { for x in f { n += ((try? p.sql.unul("SELECT nr FROM vocab WHERE termen=?", [.text(x)]) { $0.int(0) }) ?? 0) * (p.enciclopedie ? 1 : 100) } }
        return n
    }
    func indreptat(_ q: String) -> String {
        guard !Text.inEngleza(q) else { return q }
        let nume = Cautare.numeProprii(q), prim = Text.cuvinte(q).first
        return Probleme.schimba(q, #"(?<![\p{L}\d_-])\p{L}{3,24}(?![\p{L}\d_-])"#) { g in
            let brut = g[0], w = Text.faraDiacritice(brut).lowercased()
            guard !brut.contains(where: \.isUppercase) || w == prim && !brut.dropFirst().contains(where: \.isUppercase), !nume.contains(w), !Text.goale.contains(w), !Cautare.comenzi.contains(w), w.utf8.count == w.count else { return nil }
            // „lng”, „cnd”: numai consoane, ca în mesaje
            if w.count == 3 { return w.contains(where: { "aeiouy".contains($0) }) || ["kwh", "max", "ph"].contains(w) ? nil : Cautare.scheletul[w] }
            let n = cunoscut(w); guard n < 40 else { return nil }
            if let x = Cautare.comenzi.first(where: { $0.first == w.first && Cautare.laUnPas(w, $0) }) { return x }
            let s = Cautare.schelet(w); if s.count >= 4, let x = Cautare.scheletul[s] { return x }
            guard let x = corecteaza(Text.radacina(w)), df(x) > 200 * max(1, n) else { return nil }
            return x
        }
    }
}
