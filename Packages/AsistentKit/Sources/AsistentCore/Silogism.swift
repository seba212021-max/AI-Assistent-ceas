import Foundation

/// Verifică dacă o concluzie decurge din premise de forma „toți / niciun / unii S sunt P”. Fără model și fără căutare.
/// Încearcă toate situațiile posibile cu termenii dați (fiecare termen se referă la cel puțin un obiect, ca în logica tradițională).
public enum Silogism {
    struct Judecata { var s: Int, p: Int, universala: Bool, negativa: Bool, text: String }

    static let concluzii = ["deci", "prin urmare", "asadar", "rezulta ca", "in concluzie", "de aici rezulta ca", "inseamna ca", "de aceea"]

    public static func verifica(_ intrebare: String) -> RezultatCalcul? {
        var t = intrebare
        for c in ["„", "”", "\"", "«", "»", "“"] { t = t.replacingOccurrences(of: c, with: " ") }
        // „…, deci …” este și ea o despărțire între premise și concluzie
        t = t.replacingOccurrences(of: #",\s*(?=(?:deci|prin urmare|așadar|asadar|rezultă că|rezulta ca)\b)"#, with: ". ", options: [.regularExpression, .caseInsensitive])
        let bucati = t.split(whereSeparator: { ".;:?!\n".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard bucati.count >= 3 else { return nil }
        var termeni: [(cheie: String, nume: String)] = [], premise: [Judecata] = [], concluzie: Judecata?
        for b in bucati {
            var c = b, eConcluzie = false
            let plat = Text.cuvinte(c).joined(separator: " ")
            if let k = concluzii.first(where: { plat.hasPrefix($0 + " ") }) { eConcluzie = true; c = c.split(separator: " ").dropFirst(k.split(separator: " ").count).joined(separator: " ") }
            // „Este valid?”, „Corect?”, „E logic raționamentul?” cer verificarea, nu sunt premise
            if !eConcluzie, plat.range(of: #"\b(?:valid\w*|corect\w*|logic\w*|rationament\w*|silogism\w*|concluzia)\b"#, options: .regularExpression) != nil { continue }
            guard let j = citeste(c, &termeni) else { return nil }
            if eConcluzie { guard concluzie == nil else { return nil }; concluzie = j } else { guard concluzie == nil else { return nil }; premise.append(j) }
        }
        guard let k = concluzie, premise.count >= 2, (3...4).contains(termeni.count), k.s != k.p, premise.contains(where: { $0.s == k.s || $0.p == k.s }), premise.contains(where: { $0.s == k.p || $0.p == k.p }) else { return nil }
        let valid = !existaContraexemplu(premise, k, termeni.count)
        var pasi = premise.enumerated().map { "Premisa \($0 + 1): \($1.text) (\(fel($1)))" } + ["Concluzia: \(k.text) (\(fel(k)))"]
        pasi.append(valid ? "Concluzia decurge din premise. Dacă premisele sunt adevărate, și ea este adevărată." : motiv(premise, k, termeni) + " Premisele pot fi adevărate, iar concluzia falsă.")
        return RezultatCalcul(rezultat: valid ? "Valid" : "Nu este valid", pasi: pasi)
    }

    static func fel(_ j: Judecata) -> String { (j.universala ? "universală " : "particulară ") + (j.negativa ? "negativă" : "afirmativă") }

    static func citeste(_ b: String, _ termeni: inout [(cheie: String, nume: String)]) -> Judecata? {
        let cuv = b.split(whereSeparator: { " ,".contains($0) }).map(String.init), plat = cuv.map(Text.faraDiacritice)
        guard let v = plat.firstIndex(where: { ["este", "e", "sunt", "nu-i", "nu-s", "are", "au", "n-are", "n-au"].contains($0) }), v > 0, v < cuv.count - 1 else { return nil }
        var negativa = plat[v].hasPrefix("nu-") || plat[v].hasPrefix("n-"), s = Array(cuv[..<v]), p = Array(cuv[(v + 1)...])
        if Text.faraDiacritice(s.last!) == "nu" { negativa = true; s.removeLast() }
        guard var q = s.first.map(Text.faraDiacritice) else { return nil }
        var universala = true
        if q == "exista" { universala = false; s.removeFirst(); if s.last.map(Text.faraDiacritice) == "care" { s.removeLast() } }
        else if ["unii", "unele", "cativa", "cateva", "anumiti", "anumite"].contains(q) { universala = false; s.removeFirst() }
        else if ["niciun", "nicio"].contains(q) { guard negativa else { return nil }; s.removeFirst() }
        else if q == "nici", s.count > 2, ["un", "o"].contains(Text.faraDiacritice(s[1])) { guard negativa else { return nil }; s.removeFirst(2) }
        else if ["toti", "toate", "orice", "fiecare", "oricare"].contains(q) {
            // „toți S nu sunt P” se poate înțelege în două feluri
            guard !negativa else { return nil }
            s.removeFirst()
        } else if ["majoritatea", "multi", "multe", "putini", "putine", "doar", "numai", "daca", "cei", "cele"].contains(q) { return nil }
        // „au permis” e o însușire ca oricare alta: cei care au permis
        let areCeva = plat[v].hasSuffix("are") || plat[v].hasSuffix("au")
        q = p.first.map(Text.faraDiacritice) ?? ""
        if ["un", "o", "niste"].contains(q), p.count > 1 { p.removeFirst() }
        if let a = s.first.map(Text.faraDiacritice), ["un", "o"].contains(a), s.count > 1 { s.removeFirst() }
        guard (1...4).contains(s.count), (1...4).contains(p.count), let a = termen(s, &termeni), let c = termen(areCeva ? ["cu"] + p : p, &termeni), a != c else { return nil }
        return Judecata(s: a, p: c, universala: universala, negativa: negativa, text: b)
    }
    static func termen(_ c: [String], _ termeni: inout [(cheie: String, nume: String)]) -> Int? {
        let nume = c.joined(separator: " "), k = Text.cuvinte(nume).map(Text.radacina).joined(separator: " ")
        guard !k.isEmpty else { return nil }
        if let i = termeni.firstIndex(where: { $0.cheie == k }) { return i }
        termeni.append((k, nume.lowercased())); return termeni.count - 1
    }

    /// O situație = ce combinații de termeni au cel puțin un obiect.
    static func existaContraexemplu(_ premise: [Judecata], _ k: Judecata, _ n: Int) -> Bool {
        let zone = 1 << n
        func masca(_ f: (Int) -> Bool) -> UInt32 { (0..<zone).reduce(0) { f($1) ? $0 | (1 << UInt32($1)) : $0 } }
        // zona care trebuie să fie goală (universale) sau locuită (particulare)
        func test(_ j: Judecata) -> (UInt32, Bool) { (masca { $0 >> j.s & 1 == 1 && ($0 >> j.p & 1 == 1) == (j.universala == j.negativa) }, j.universala) }
        func adevarata(_ x: (UInt32, Bool), _ w: UInt32) -> Bool { (w & x.0 == 0) == x.1 }
        let p = premise.map(test), c = test(k), nevid = (0..<n).map { i in masca { $0 >> i & 1 == 1 } }
        for w in 1..<(UInt64(1) << UInt64(zone)) {
            let w = UInt32(w)
            if !adevarata(c, w), p.allSatisfy({ adevarata($0, w) }), nevid.allSatisfy({ w & $0 != 0 }) { return true }
        }
        return false
    }

    /// Legea silogismului încălcată, în cuvinte.
    static func motiv(_ p: [Judecata], _ k: Judecata, _ termeni: [(cheie: String, nume: String)]) -> String {
        func distribuit(_ t: Int, _ j: Judecata) -> Bool { (j.s == t && j.universala) || (j.p == t && j.negativa) }
        guard p.count == 2, termeni.count == 3, let m = (0..<3).first(where: { $0 != k.s && $0 != k.p }) else { return "Premisele nu leagă destul termenii concluziei." }
        let M = termeni[m].nume
        if p.allSatisfy(\.negativa) { return "Din două premise negative nu rezultă nimic." }
        if !p.contains(where: { distribuit(m, $0) }) { return "Termenul mediu, „\(M)”, nu este distribuit în nicio premisă: amândouă pot vorbi despre părți diferite ale lui." }
        for t in [k.s, k.p] where distribuit(t, k) && !p.contains(where: { distribuit(t, $0) }) { return "„\(termeni[t].nume)” este luat în întregime în concluzie, dar nu și în premisă." }
        if p.contains(where: \.negativa) != k.negativa { return k.negativa ? "Din premise afirmative nu rezultă o concluzie negativă." : "Dacă o premisă este negativă, concluzia trebuie să fie negativă." }
        return "Premisele nu ajung pentru concluzia asta."
    }
}
