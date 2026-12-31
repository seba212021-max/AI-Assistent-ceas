import Foundation

public enum Raspuns: Sendable {
    case calcul(RezultatCalcul)
    case gasit(Rezultat, extras: String)
    case necunoscut(apropiate: [FisaDocument], corecturi: [String: String], motiv: String)
}

public enum Stil: String, Sendable { case scurt, simplu, detalii }

/// De la întrebare la răspuns, fără model. Modelul poate doar să reformuleze ce s-a găsit aici.
public enum Asamblare {
    public static func raspunde(_ q: String, in c: Cautare) -> Raspuns {
        if let r = Calcul.rezolva(q) ?? Probleme.rezolva(q) ?? Silogism.verifica(q) { return .calcul(r) }
        var r = c.cauta(q)
        // o lecție care acoperă toată întrebarea rămâne prima, dacă articolul are doar o propoziție asemănătoare
        if let x = c.atribut(q), x.sigur || !(r.gasite.first.map { $0.pasaj.fisa.tip != .articol && $0.acoperire >= 0.95 } ?? false) {
            r.gasite = Array(([x.gasit] + r.gasite.filter { $0.pasaj.id != x.gasit.pasaj.id }).prefix(5))
            return .gasit(r, extras: x.text)
        }
        // „Când a fost Caragiale președinte?”: un pasaj despre președinți care nu pomenește numele nu e un răspuns
        let nume = Text.numeProprii(q)
        if !nume.isEmpty { r.gasite.removeAll { g in !Text.pomeneste(nume, [g.pasaj.fisa.titlu, g.pasaj.titlu, g.pasaj.text, g.pasaj.fisa.cuvinte].joined(separator: " ")) } }
        if let f = Text.fapta(q) { r.gasite.removeAll { !Text.spuneCine(f, $0.pasaj.fisa.titlu + "\n" + $0.pasaj.titlu + "\n" + $0.pasaj.text) } }
        guard let prim = r.gasite.first else {
            // la vreme sau la „ce am făcut ieri”, subiectele apropiate ar fi doar potriviri de cuvinte
            if let m = Text.dinAfaraBazei(q) { return .necunoscut(apropiate: [], corecturi: [:], motiv: m) }
            return .necunoscut(apropiate: r.apropiate, corecturi: r.corecturi, motiv: "")
        }
        return .gasit(r, extras: extras(q, prim.pasaj))
    }

    /// O continuare („dar în 1918?”, „și la plante?”) primește subiectul întrebării dinainte.
    public static func completeaza(_ q: String, dupa inainte: String?) -> String {
        guard let inainte else { return q }
        let t = Text.faraDiacritice(q).trimmingCharacters(in: .whitespaces)
        let cuv = Text.cuvinte(q), sens = cuv.filter { !Text.goale.contains($0) }
        let legatura = ["dar ", "si ", "iar ", "de ce", "cum asa", "cand", "unde", "cine", "cat ", "cati ", "cate "].contains { t.hasPrefix($0) }
        let trimitere = cuv.contains { ["el", "ea", "ei", "ele", "lui", "acesta", "aceasta", "acestia", "acestea", "asta", "acolo", "atunci", "lor"].contains($0) }
        guard sens.isEmpty || (sens.count <= 1 && legatura) || (sens.count <= 2 && trimitere) else { return q }
        let vechi = Text.cuvinte(inainte).filter { !Text.goale.contains($0) }
        return (vechi + sens).joined(separator: " ")
    }

    /// Propozițiile din pasaj care răspund cel mai bine, în ordinea din text. Nimic reformulat.
    public static func extras(_ q: String, _ p: Pasaj, maxim: Int = 280) -> String {
        if p.fisa.tip == .lege || p.nr >= Pachet.nrIntrebari { return p.text }
        let caut = Set(Text.cuvinte(q).filter { !Text.goale.contains($0) }.flatMap(Text.variante))
        let titlu = Set(Text.cuvinte(p.fisa.titlu).map(Text.radacina))
        let prop = Text.propozitii(p.text)
        guard prop.count > 1 else { return p.text }
        let nq = Text.faraDiacritice(q)
        let vreaNumar = ["cand", "in ce an", "cat ", "cati ", "cate ", "ce data"].contains { nq.contains($0) }
        var note: [(Int, Double)] = []
        for (i, s) in prop.enumerated() {
            let r = Set(Text.cuvinte(s).map(Text.radacina))
            var n = Double(r.intersection(caut).count) - 0.35 * Double(r.intersection(caut).intersection(titlu).count)
            if vreaNumar, s.contains(where: \.isNumber) { n += 0.8 }
            if i == 0 { n += 0.6 }
            n -= Double(s.count) / 900
            note.append((i, n))
        }
        var alese: [Int] = [], lung = 0
        for (i, _) in note.sorted(by: { $0.1 > $1.1 }) {
            if !alese.isEmpty, lung + prop[i].count > maxim { continue }
            alese.append(i); lung += prop[i].count
            if alese.count == 3 || lung > maxim * 2 / 3 { break }
        }
        return alese.sorted().map { prop[$0] }.joined(separator: " ")
    }

    /// Răspunsul e deja o valoare scoasă din „Date principale”: modelul nu are ce să adauge.
    public static func eValoare(_ g: Gasit) -> Bool { g.pasaj.titlu == Atribut.sectiune }

    // MARK: Modelul

    public static let sistem = "Răspunzi în limba română, scurt și corect, doar din textul dat."

    /// Mesajul pentru model: pasajele cele mai bune, tăiate ca să încapă în contextul scurt.
    public static func mesaj(_ q: String, _ g: [Gasit], stil: Stil = .scurt, litere: Int = 1100) -> String {
        var text = ""
        for x in g.prefix(2) where !(x.pasaj.fisa.tip == .lege) {
            let loc = litere - text.count
            guard loc > 200 else { break }
            let p = x.pasaj.text.count <= loc ? x.pasaj.text : extras(q, x.pasaj, maxim: loc)
            text += (text.isEmpty ? "" : "\n\n") + String(p.prefix(loc))
        }
        let cerere = switch stil {
        case .scurt: ""   // cele mai mici modele recopiază orice cerere în plus (Evaluare/model)
        case .simplu: "Explică foarte simplu, ca pentru un copil de 10 ani, folosind doar textul."
        case .detalii: "Răspunde pe larg, în 4-5 propoziții, folosind doar textul."
        }
        return "\(text)\n\n\(q)" + (cerere.isEmpty ? "" : "\n\(cerere)")
    }

    /// Verifică răspunsul modelului: orice număr și orice nume propriu trebuie să existe în pasaje sau în întrebare.
    /// Întoarce ce nu are acoperire; gol = se poate arăta.
    public static func neacoperite(_ raspuns: String, _ q: String, _ g: [Gasit]) -> [String] {
        let sursa = q + " " + g.prefix(2).map { "\($0.pasaj.fisa.titlu) \($0.pasaj.titlu) \($0.pasaj.text)" }.joined(separator: " ")
        let cuv = Set(Text.cuvinte(sursa)), rad = Set(cuv.map(Text.radacina))
        var r: [String] = []
        for prop in Text.propozitii(raspuns) {
            for (i, w) in prop.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).enumerated() {
                let s = Text.cuvinte(String(w)).first ?? ""
                guard !s.isEmpty else { continue }
                if w.contains(where: \.isNumber) { if !cuv.contains(s) { r.append(String(w)) } }
                else if i > 0, w.first!.isUppercase, w.count > 2, !rad.contains(Text.radacina(s)), !Text.goale.contains(s) { r.append(String(w)) }
            }
        }
        return r
    }

    /// Se poate arăta răspunsul modelului? Aproape toate cuvintele vin din sursă, iar răspunsul spune ceva în plus față de întrebare.
    /// Pragul e ales pe Evaluare/model: modelele care încap pe ceas greșesc des, iar textul original e mereu la îndemână.
    public static func seArata(_ raspuns: String, _ q: String, _ g: [Gasit]) -> Bool {
        let rq = Set(Text.cuvinte(q).map(Text.radacina)), w = Text.cuvinte(raspuns).filter { !Text.goale.contains($0) }
        return w.contains { !rq.contains(Text.radacina($0)) } && neacoperite(raspuns, q, g).isEmpty && fidelitate(raspuns, q, g) >= 0.85
    }

    /// Cât din cuvintele cu sens ale răspunsului se regăsesc în sursă (0...1).
    public static func fidelitate(_ raspuns: String, _ q: String, _ g: [Gasit]) -> Double {
        let rad = Set(Text.cuvinte(q + " " + g.prefix(2).map { "\($0.pasaj.fisa.titlu) \($0.pasaj.text)" }.joined(separator: " ")).map(Text.radacina))
        let w = Text.cuvinte(raspuns).filter { !Text.goale.contains($0) && $0.count > 2 }
        guard !w.isEmpty else { return 0 }
        return Double(w.filter { rad.contains(Text.radacina($0)) }.count) / Double(w.count)
    }
}
