import Foundation

/// Greșeli de tastare. Fiecare cuvânt se compară cu formele din `forme` (Wikipedia, lecțiile, cuvintele de zi cu zi):
/// se alege cel care e cel mai probabil să fi fost scris așa, ținând cont și de cuvintele de lângă el.
/// Cuvântul scris rămâne neschimbat dacă nu există unul mult mai probabil.
extension Cautare {
    struct Forma { var nr: Double; var treapta: Int; var bun: Bool { treapta > 0 } }
    /// Cât costă o greșeală, față de frecvența cuvântului (logaritm natural).
    static let pretGreseala = 5.0, minimNecunoscut = 0.2, bonus = [1.5, 2.7, 5.0]   // alt cuvânt, din lecții, din vorbirea de zi cu zi
    static let taste: [UInt8: [UInt8]] = Dictionary(uniqueKeysWithValues: ["asqwz", "bvngh", "cxvdf", "dsfecx", "ewrds", "fdgrcv", "gfhtvb", "hgjybn", "iuojk", "jhkunm", "kjlim", "lkop", "mnjk", "nbmhj", "oipkl", "pol", "qwa", "retdf", "sadwzx", "tryfg", "uyihj", "vcbfg", "wqeas", "xzcsd", "ytugh", "zxas"].map { let u = Array($0.utf8); return (u[0], Array(u.dropFirst())) })
    /// Simboluri, funcții și unități: nu sunt cuvinte greșite.
    static let semne: Set<String> = ["sin", "cos", "tg", "ctg", "tan", "lim", "log", "arctg", "arcsin", "arccos", "sqrt", "mod", "div", "kwh", "max", "min", "cmmdc", "cmmmc", "nacl", "hcl", "naoh", "koh", "kcl", "nahco", "caco", "ohm", "mol", "atm", "bar", "ppm", "adn", "arn", "atp", "pib", "tva", "html", "css", "sql", "cpu", "gpu", "ram", "usb", "php", "python", "java", "int", "float", "string", "for", "while", "print", "input", "pop", "push", "append", "def", "len", "stl", "bfs", "dfs", "ascii", "http", "https", "www", "gps", "led", "xor", "and", "not", "abc", "abcd", "mnp", "ron", "eur", "usd", "gbp", "pdf", "cas", "cass", "ong", "onu", "ue", "sua", "urss", "nato", "ipa", "imc", "dna", "rna", "ok"]

    /// Pașii de la ce s-a scris la ce s-a vrut: literă schimbată (mai ieftin dacă e alături pe tastatură), lipsă, în plus, dublată sau inversată cu vecina.
    static func pret(_ a: [UInt8], _ b: [UInt8], _ limita: Double) -> Double {
        let n = a.count, m = b.count; guard abs(n - m) <= 2 else { return 9 }
        func voc(_ x: UInt8) -> Bool { x == 97 || x == 101 || x == 105 || x == 111 || x == 117 }
        var p0 = [Double](repeating: 9, count: m + 1), p1 = p0, p2 = p0   // p1: rândul dinainte, p0: cel de acum
        for i in 0...n {
            var mic = 9.0
            for j in 0...m {
                if i == 0 && j == 0 { p0[0] = 0; mic = 0; continue }
                var v = 9.0
                if i > 0, j > 0 { let x = a[i - 1], y = b[j - 1]; v = p1[j - 1] + (x == y ? 0 : taste[x]?.contains(y) ?? false ? 0.85 : voc(x) && voc(y) ? 1 : 1.25) }
                if i > 0 { v = min(v, p1[j] + (i > 1 && a[i - 1] == a[i - 2] ? 0.7 : 1.05)) }
                if j > 0 { v = min(v, p0[j - 1] + (j > 1 && b[j - 1] == b[j - 2] ? 0.7 : voc(b[j - 1]) ? 0.85 : 0.95)) }
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1], a[i - 1] != a[i - 2] { v = min(v, p2[j - 2] + 0.8) }
                p0[j] = v; mic = min(mic, v)
            }
            if mic > limita { return 9 }
            (p2, p1, p0) = (p1, p0, p2)
        }
        return p1[m]
    }
    private var lexic: Pachet? { toate.first { $0.totalForme > 0 } }
    private func forma(_ w: String, _ p: Pachet) -> Forma? {
        if let x = memoForme[w] { return x }
        let r = (try? p.sql.unul("SELECT nr, bun FROM forme WHERE cuvant=?", [.text(w)]) { Forma(nr: Double($0.int(0)), treapta: min(2, max(0, $0.int(1)))) }) ?? nil; memoForme[w] = .some(r); return r
    }
    /// Logaritmul frecvenței, corectat după cât de des stă lângă cuvântul dinainte și cel de după.
    private func sansa(_ w: String, _ f: Double, _ inainte: String?, _ dupa: String?, _ p: Pachet) -> Double {
        let n = Double(p.totalForme), a = f / n + 1e-9; var s = log(a)
        func cu(_ x: String, _ y: String, _ z: String, _ fy: Double) {
            guard let t = forma(z, p)?.nr, t > 0 else { return }
            let k = x + " " + y, c: Double; if let m = memoPerechi[k] { c = m } else { c = Double(((try? p.sql.unul("SELECT nr FROM pereche WHERE cuvinte=?", [.text(k)]) { $0.int(0) }) ?? nil) ?? 0); memoPerechi[k] = c }
            s += log(0.75 * min(1, c / t) / fy + 0.25)
        }
        if let i = inainte { cu(i, w, i, a) }; if let d = dupa { cu(w, d, d, a) }
        return s
    }
    private func candidati(_ w: String, _ p: Pachet) -> [(String, Double, Double)] {
        if let x = memoCandidati[w] { return x }
        let a = Array(w.utf8), limita = a.count <= 5 ? 1.3 : 2.1, dif = a.count <= 5 ? 1 : 2; var r: [(String, Double, Double)] = []
        func semn(_ b: [UInt8]) -> UInt32 { b.reduce(0) { $0 | 1 << UInt32($1 & 31) } }; let sa = semn(a), prim = String(w.prefix(1))
        try? p.sql.ruleaza("SELECT cuvant, nr FROM forme WHERE cuvant>=? AND cuvant<? AND length(cuvant) BETWEEN ? AND ?", [.text(prim), .text(prim + "{"), .numar(a.count - dif), .numar(a.count + dif)]) {
            let c = $0.text(0), b = Array(c.utf8)
            if c != w, (sa ^ semn(b)).nonzeroBitCount <= (dif == 1 ? 3 : 4) { let k = Cautare.pret(a, b, limita); if k <= limita { r.append((c, k, Double($0.int(1)))) } }
            return true
        }
        // prima literă greșită: doar la cuvintele lungi și doar cu o literă schimbată
        if a.count >= 6, r.isEmpty || forma(w, p) == nil {
            for l in UInt8(97)...122 where l != a[0] { var b = a; b[0] = l; let c = String(decoding: b, as: UTF8.self); if let f = forma(c, p) { r.append((c, Cautare.taste[a[0]]?.contains(l) ?? false ? 1.1 : 1.5, f.nr)) } }
            let b = [a[1], a[0]] + a.dropFirst(2), c = String(decoding: b, as: UTF8.self); if let f = forma(c, p) { r.append((c, 1, f.nr)) }
        }
        if memoCandidati.count > 400 { memoCandidati = [:] }; memoCandidati[w] = r; return r
    }
    /// Cât de des apare un cuvânt: în lecții și dicționar contează de o sută de ori mai mult.
    func cunoscut(_ w: String) -> Int {
        let f = Set(Text.variante(w) + [Text.radacina(w)]); var n = 0
        for p in toate { for x in f { n += ((try? p.sql.unul("SELECT nr FROM vocab WHERE termen=?", [.text(x)]) { $0.int(0) }) ?? 0) * (p.enciclopedie ? 1 : 100) } }
        return n
    }
    public func indreptat(_ q: String) -> String {
        guard let p = lexic, !Text.inEngleza(q), q.count < 400 else { return q }
        let plat = Text.faraDiacritice(q).lowercased()
        // întrebările despre cum se scrie un cuvânt vorbesc chiar despre forma lui
        if plat.range(of: #"\b(?:se scrie|scriem|corect|ortograf\w*|cratima|diacritic\w*|sau ?\?)|[„"][a-z]+[”"] sau"#, options: .regularExpression) != nil { return q }
        let ns = q as NSString, G = try! NSRegularExpression(pattern: #"(?<![\p{L}\d_^])\p{L}+(?![\p{L}\d_^(])"#), m = G.matches(in: q, range: NSRange(location: 0, length: ns.length)); guard !m.isEmpty else { return q }
        let brute = m.map { ns.substring(with: $0.range) }; var cuv = brute.map { Text.faraDiacritice($0).lowercased() }; let ghilimele = Set(q.indices.isEmpty ? [] : Calcul.toateIntre(q))
        func lipite(_ i: Int, _ j: Int) -> Bool { let a = m[i].range.location + m[i].range.length; return a < m[j].range.location && ns.substring(with: NSRange(location: a, length: m[j].range.location - a)).allSatisfy { $0 == " " } }
        func dupaNumar(_ l: Int) -> Bool { l > 1 && ns.substring(with: NSRange(location: l - 1, length: 1)) == " " && ns.substring(with: NSRange(location: l - 2, length: 1)).first!.isNumber }
        var r = q, mutat = 0
        for i in cuv.indices {
            let w = cuv[i], b = brute[i], mare = b.first!.isUppercase, cuDiacritice = b.lowercased() != w
            guard (3...24).contains(w.count), w.utf8.allSatisfy({ $0 >= 97 && $0 <= 122 }), !Cautare.semne.contains(w), b.filter(\.isUppercase).count <= 1, !ghilimele.contains(w) else { continue }
            let f = forma(w, p), nume = mare && i > 0
            let stiut = nume ? cunoscut(w) : 0; if nume, f != nil || stiut > 15 { continue }   // și Wikipedia are greșeli: „Romnaia” apare de câteva ori
            if f != nil, cuDiacritice { continue }   // scris cu diacritice și există: așa l-a vrut
            // un cuvânt rar, dar din dicționar, se schimbă mai greu decât unul care nu există
            // la fel unul scris cu diacritice, sau o altă formă a unui cuvânt din lecții („capitalele”)
            let rar = f != nil ? 0 : !(dictionar?.intocmai(w).isEmpty ?? true) || cuDiacritice ? 20 : cunoscut(w) >= 200 ? 2 : Cautare.minimNecunoscut
            let inainte = i > 0 && lipite(i - 1, i) ? cuv[i - 1] : dupaNumar(m[i].range.location) ? "#" : nil, dupa = i + 1 < cuv.count && lipite(i, i + 1) ? cuv[i + 1] : nil
            var bun = (f.map { sansa(w, $0.nr, inainte, dupa, p) + Cautare.bonus[$0.treapta] } ?? log(rar / Double(p.totalForme)), w)
            for (c, k, n) in candidati(w, p) where !nume || k <= 1.1 && n >= Double(max(20, 300 * stiut)) { let s = sansa(c, n, inainte, dupa, p) - Cautare.pretGreseala * k; if s > bun.0 { bun = (s, c) } }
            // „cateore”: două cuvinte lipite
            if bun.1 == w, f == nil, !mare, w.count >= 6 { for k in 2...(w.count - 2) { let x = String(w.prefix(k)), y = String(w.dropFirst(k)); if let a = forma(x, p), let z = forma(y, p), a.bun, z.bun, a.nr > 2000, z.nr > 900, x.count > 2 || ["de", "ce", "la", "in", "cu", "pe", "se", "sa", "nu", "am", "un", "mi"].contains(x) { bun = (0, x + " " + y); break } } }
            guard bun.1 != w else { continue }
            cuv[i] = bun.1.contains(" ") ? w : bun.1; let nou = mare ? bun.1.prefix(1).uppercased() + bun.1.dropFirst() : bun.1
            r = (r as NSString).replacingCharacters(in: NSRange(location: m[i].range.location + mutat, length: m[i].range.length), with: nou); mutat += (nou as NSString).length - m[i].range.length
        }
        return r.replacingOccurrences(of: #"(?i)\b(când|cand|unde|cum|cine|ce|an) sa ([a-zăâîșț]{2,}(?:scut|rit|mplat|cut|put|dus|ris|cris|mat|nat|tat|zut))\b"#, with: "$1 s-a $2", options: .regularExpression)
    }
}
extension Calcul {
    /// Cuvintele singure dintre ghilimele: „crte”, „go”. Despre ele se întreabă, deci nu se îndreaptă.
    static func toateIntre(_ q: String) -> [String] { Probleme.toateGrupurile(#"[„"«'‘]([a-z]+)[”"»'’“]"#, Text.faraDiacritice(q).lowercased()).map { $0[1] } }
}
