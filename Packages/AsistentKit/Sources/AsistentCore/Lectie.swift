import Foundation

/// Lecțiile originale se scriu ca text simplu. Un fișier = un capitol:
///
///     @materie Matematică
///     @clasa IX
///     @capitol Funcții
///     # Funcția de gradul I
///     @cuvinte dreaptă, pantă
///     ## Pe scurt
///     ...
///     ## Întrebări
///     ? Ce grafic are funcția de gradul I?
///     - o parabolă
///     + o dreaptă
///     = De aceea se numește și funcție liniară.
public enum Lectie {
    public struct Eroare: Error, CustomStringConvertible { public let description: String }
    public static let sectiuniCerute = ["Pe scurt", "Definiții", "Exemplu rezolvat", "Greșeli frecvente", "Întrebări"]
    public static let sursa = Sursa(nume: "Lecție originală Asistent", licenta: "CC BY-SA 4.0")

    /// „Mitoza și meioza” → „mitoza-si-meioza”
    public static func cheie(_ s: String) -> String { Text.cuvinte(s).joined(separator: "-") }

    public static func citeste(_ text: String, fisier: String, ordine: Int, data: String = "") throws -> [Document] {
        var r: [Document] = []
        var materie = "", clasa = "", capitol = ""
        var d: Document?, titlu: String?, corp: [String] = []
        var q: Intrebare?
        func eroare(_ n: Int, _ m: String) -> Eroare { Eroare(description: "\(fisier):\(n): \(m)") }
        func gataIntrebare(_ n: Int) throws {
            guard let x = q else { return }
            guard x.variante.count >= 2, x.corect >= 0 else { throw eroare(n, "întrebare fără variante sau fără răspuns corect: \(x.text)") }
            d?.intrebari.append(x); q = nil
        }
        func gataSectiune() {
            let t = corp.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if let titlu, !t.isEmpty { d?.sectiuni.append(Sectiune(titlu: titlu, text: t)) }
            corp = []; titlu = nil
        }
        func gataLectie(_ n: Int) throws {
            try gataIntrebare(n); gataSectiune()
            guard let x = d else { return }
            guard !x.sectiuni.isEmpty else { throw eroare(n, "lecție goală: \(x.titlu)") }
            r.append(x); d = nil
        }
        let linii = text.components(separatedBy: .newlines)
        for (i, bruta) in linii.enumerated() {
            let n = i + 1, l = bruta.trimmingCharacters(in: .whitespaces)
            func dupa(_ p: String) -> String? { l.hasPrefix(p) ? String(l.dropFirst(p.count)).trimmingCharacters(in: .whitespaces) : nil }
            if let v = dupa("@materie ") { materie = v }
            else if let v = dupa("@clasa ") { clasa = v }
            else if let v = dupa("@capitol ") { try gataLectie(n); capitol = v }
            else if let v = dupa("@cuvinte ") { d?.cuvinte = v }
            else if let v = dupa("## ") { try gataIntrebare(n); gataSectiune(); guard d != nil else { throw eroare(n, "secțiune în afara unei lecții") }; titlu = v }
            else if let v = dupa("# ") {
                try gataLectie(n)
                guard !materie.isEmpty, !capitol.isEmpty else { throw eroare(n, "lipsesc @materie sau @capitol") }
                d = Document(cheie: "lectie/\(cheie(materie))/\(cheie(clasa))/\(cheie(v))", titlu: v, tip: .lectie, materie: materie, clasa: clasa, capitol: capitol,
                             ordine: ordine * 1000 + r.count, data: data, sectiuni: [], sursa: sursa)
            }
            else if titlu == "Întrebări" {
                if let v = dupa("? ") { try gataIntrebare(n); q = Intrebare(text: v, variante: [], corect: -1, explicatie: "") }
                else if let v = dupa("+ ") { guard q != nil, q!.corect < 0 else { throw eroare(n, "două răspunsuri corecte") }; q!.corect = q!.variante.count; q!.variante.append(v) }
                else if let v = dupa("- ") { q?.variante.append(v) }
                else if let v = dupa("= ") { q?.explicatie = v }
                else if !l.isEmpty { throw eroare(n, "rând neînțeles în Întrebări: \(l)") }
            }
            else { corp.append(l) }
        }
        try gataLectie(linii.count)
        return r
    }

    /// Ce îi lipsește unei lecții ca să fie completă; gol = completă.
    public static func lipsuri(_ d: Document) -> [String] {
        var r = sectiuniCerute.filter { s in s != "Întrebări" && !d.sectiuni.contains { $0.titlu == s } }
        if d.intrebari.count < 5 { r.append("Întrebări (\(d.intrebari.count)/5)") }
        return r
    }
}
