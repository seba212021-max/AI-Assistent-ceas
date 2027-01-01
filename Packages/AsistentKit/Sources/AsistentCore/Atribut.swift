import Foundation

/// „Ce populație are Clujul”, „cine a regizat Titanic”: o întrebare despre o singură însușire a unui subiect cu articol propriu.
/// Valoarea se ia întocmai din secțiunea „Date principale” a articolului; dacă lipsește, din propoziția care o spune.
struct Atribut {
    static let sectiune = "Date principale"
    let cere: String          // expresie regulată pe întrebarea fără diacritice; ce acoperă nu face parte din subiect
    let campuri: [String]     // în ordinea preferinței
    var alaturi: [String] = []   // însoțesc valoarea când există
    var propozitie: String? = nil   // rezerva: propoziția din articol care conține așa ceva
    var feluri: [String] = []   // ce fel de operă se caută întâi: „Titanic (film din 1997)”

    var inainte: [String] = []   // „Mureșul” poate fi și județ: întâi articolul „Râul Mureș”

    static let toate: [Atribut] = [
        .init(cere: #"\bdensitat\w+( populatiei)?"#, campuri: ["Densitate"]),
        .init(cere: #"\bpopulati\w+|\bcati (?:locuitori|oameni)( (?:are|traiesc|locuiesc|sunt))?|\bnumarul de locuitori"#, campuri: ["Populație", "Populație (estimare)"], alaturi: ["Recensământ"], propozitie: #"\d[\d.,]* (?:de )?(?:(?:milioane|mii) (?:de )?)?(?:locuitori|oameni|persoane)|populați[^.]*?\d[\d,.]* (?:de )?(?:milioane|mii)|populați[^.]*?\d{1,3}(?:[. ]\d{3})+"#),
        .init(cere: #"\bsuprafat\w+|\bcat de (?:mare|intins\w*)\b"#, campuri: ["Suprafață (km²)", "Suprafață", "Diametru", "Rază"], propozitie: #"suprafaț.*\d"#),
        .init(cere: #"\b(?:la ce )?altitudin\w+|\bla ce inaltime\b"#, campuri: ["Altitudine (m)", "Înălțime"], propozitie: #"altitudin.*\d"#),
        .init(cere: #"\binaltime\w*|\bcat de inalt\w*"#, campuri: ["Înălțime", "Altitudine (m)"], propozitie: #"(?:înălțime|altitudine|înalt).*\d+.{0,12}\bm|\d+.{0,12}\bm.*(?:înălțime|înalt)"#),
        .init(cere: #"\blungim\w+|\bcat de lung\w*|\bcat (?:e|este) (?:de )?lung\w*|\bcati (?:km|kilometri)( are)?"#, campuri: ["Lungime (km)"], propozitie: #"(?:lungime|lung).*\d"#, inainte: ["raul"]),
        .init(cere: #"\badancim\w+|\bcat de adanc\w*"#, campuri: ["Adâncime maximă"], propozitie: #"adânc.*\d"#),
        .init(cere: #"\b(?:de )?unde izvora\w+|\bizvorul\b"#, campuri: ["Izvor"], alaturi: ["Altitudinea izvorului (m)"], propozitie: #"izvor(?:ăște|ul|ește|asc)"#, inainte: ["raul"]),
        .init(cere: #"\b(?:in ce|unde) se varsa\b"#, campuri: ["Vărsare"], propozitie: #"se varsă|vărsare"#, inainte: ["raul"]),
        .init(cere: #"\bmoned\w+"#, campuri: ["Moneda"], propozitie: #"moned"#),
        .init(cere: #"\b(?:in )?ce limb[ai] (?:oficial\w+|se vorbe\w+|vorbe\w+(?: oamenii| lumea)?)(?: acolo)?|\blimb\w+ oficial\w+"#, campuri: ["Limbi oficiale"], propozitie: #"limb[aăi]\w* oficial"#),
        .init(cere: #"\bcapital[ae]\b"#, campuri: ["Capitala"], propozitie: #"capital[aă]"#),
        .init(cere: #"\bimnul\b"#, campuri: ["Imn"]),
        .init(cere: Atribut.functie("presedint(?:e|ele)"), campuri: ["Președinte"], inainte: ["republica"]),
        .init(cere: Atribut.functie("(?:prim[ -]ministrul?|premierul?|cancelarul?|seful guvernului)"), campuri: ["Prim-ministru", "Cancelar", "Șef de guvern"], inainte: ["republica"]),
        .init(cere: Atribut.functie("(?:regele|rege|regina|monarhul|suveranul|imparatul)"), campuri: ["Rege", "Regină", "Monarh", "Împărat"]),
        .init(cere: #"^\W*cine (?:conduce|guverneaza)(?: acum| azi| in prezent)?\b"#, campuri: ["Președinte", "Rege", "Regină", "Monarh", "Cancelar", "Prim-ministru"], alaturi: ["Prim-ministru"], inainte: ["republica"]),
        .init(cere: #"\bunde (?:s-a|s a|a fost) nascut\w*|\blocul nasterii|\bunde e(?:ste)? nascut\w*"#, campuri: ["Locul nașterii"], propozitie: #"\bn\. |născut"#),
        .init(cere: #"\b(?:cand|in ce an|in ce data) (?:s-a|s a|a fost|e|este) nascut\w*|\bdata nasterii"#, campuri: ["Data nașterii"], alaturi: ["Locul nașterii"], propozitie: #"(?:\bn\. |născut).*\d{3,4}"#),
        .init(cere: #"\bunde a (?:murit|decedat)|\blocul (?:mortii|decesului)"#, campuri: ["Locul decesului"], propozitie: #"\bd\. |murit|decedat|încetat din viață"#),
        .init(cere: #"\b(?:cand|in ce an) a (?:murit|decedat)|\bdata (?:mortii|decesului)"#, campuri: ["Data decesului"], alaturi: ["Locul decesului"], propozitie: #"(?:\bd\. |a murit|decedat|încetat din viață|asasinat|ucis).*\d{3,4}|\d{4}.*(?:a murit|decedat|încetat din viață|asasinat|ucis)"#),
        .init(cere: #"\b(?:pana cand|de cand|cand|in ce ani|cat timp|cat) a (?:domnit|condus)|\bdomni\w+"#, campuri: ["Domnie"], propozitie: #"(?:domn|domnit|domnie|domnitor)\b.*\b\d{4}\b.*(?:–|-|și|până).*\b\d{4}\b|domn(?:it|ie)\b.*\d{4}.*\d{4}"#),
        .init(cere: #"\bcine (?:a|e|este) (?:regizat|regizor\w*)|\bregizorul\b"#, campuri: ["Regizor"], propozitie: #"regiz"#, feluri: ["film", "serial"]),
        .init(cere: #"\bcine (?:joaca|a jucat) in\b|\bactorii (?:din)?"#, campuri: ["Distribuție"], feluri: ["film", "serial"]),
        .init(cere: #"\bcine (?:a scris|e autorul|este autorul)|\bautorul\b"#, campuri: ["Autor"], propozitie: #"scris[aăe]? de|autor"#, feluri: ["roman", "carte", "piesa", "nuvela", "poezie"]),
        .init(cere: #"\bcine a compus\b|\bcompozitorul\b"#, campuri: ["Compozitor", "Autor"], propozitie: #"compus|compoziți"#, feluri: ["opera", "cantec", "album"]),
        .init(cere: #"\bcine a (?:creat|dezvoltat|proiectat)\b"#, campuri: ["Creat de", "Arhitect", "Fondatori", "Autor"], propozitie: #"creat|dezvoltat|proiectat"#),
        .init(cere: #"\bcine a (?:fondat|infiintat)\b|\bfondatori\w*"#, campuri: ["Fondatori"], propozitie: #"(?:fondat|înființat).* de "#),
        .init(cere: #"\b(?:cand|in ce an) a fost (?:fondat|infiintat|creat)\w*( compania| firma| echipa| clubul)?"#, campuri: ["Fondat", "Data apariției"], propozitie: #"(?:fondat|înființat|creat|constituit).*\d{4}|\d{4}.*(?:fondat|înființat|creat)"#),
        .init(cere: #"\b(?:cand|in ce an) (?:s-a|s a|a fost) (?:construit|terminat|ridicat)\w*"#, campuri: ["Terminat", "Construit"], alaturi: ["Început"], propozitie: #"(?:constru|ridicat|terminat).*\d{4}"#),
        .init(cere: #"\b(?:cand|in ce an) (?:a aparut|s-a lansat|a fost lansat\w*|a avut premiera)"#, campuri: ["Premieră", "Data apariției"], propozitie: #"(?:lansat|apărut|premier).*\d{4}"#, feluri: ["film", "serial", "album"]),
        .init(cere: #"\b(?:unde (?:are|e|este|se afla) )?sediul\b"#, campuri: ["Sediu"], propozitie: #"sediu"#),
        .init(cere: #"\bmas\w+ atomic\w+"#, campuri: ["Masă atomică"], propozitie: #"mas[aă] atomică.*\d"#),
        .init(cere: #"\bnumarul? atomic\w*"#, campuri: ["Număr atomic"], propozitie: #"număr(?:ul)? atomic.*\d"#),
        .init(cere: #"\bsimbolul(?: chimic)?\b"#, campuri: ["Simbol"], propozitie: #"simbol"#),
        .init(cere: #"\b(?:la ce temperatura )?se topeste\b|\bpunct\w* de topire"#, campuri: ["Punct de topire"], propozitie: #"top(?:ește|ire).*\d"#),
        .init(cere: #"\b(?:la ce temperatura )?fierbe\b|\bpunct\w* de fierbere"#, campuri: ["Punct de fierbere"], propozitie: #"fierb.*\d"#),
        .init(cere: #"\bdiametr\w+"#, campuri: ["Diametru"], propozitie: #"diametr.*\d.{0,14}\b(?:km|m|cm|mm)\b"#),
        .init(cere: #"\braza\b"#, campuri: ["Rază"], propozitie: #"raz[aă].*\d.{0,14}\b(?:km|m)\b"#),
        .init(cere: #"\bcati sateliti( are)?"#, campuri: ["Sateliți"], propozitie: #"\d+.{0,20}(?:sateliți|luni)"#),
        .init(cere: #"\b(?:prima )?atestare\w*|\bcand a fost atestat\w*"#, campuri: ["Prima atestare"], propozitie: #"atest.*\d{3,4}"#),
        .init(cere: #"^\W*(?:in ce (?:tara|continent|munti|judet|parte a lumii|ocean) |pe unde |unde )(?:e|este|se afla|se gaseste|e situat\w*|este situat\w*|vine|cade)\b"#, campuri: ["Localizare", "Țară", "Țara", "Județ", "Continent"], alaturi: ["Județ"], propozitie: #"\b(?:situat|se află|aflat|localizat|se găsește|se întinde|din (?:nord|sud|est|vest|centr)|munți)"#),
    ]
    /// Cuvinte care pot sta între însușire și subiect fără să facă parte din numele lui.
    static let trecatoare: Set<String> = ["are", "oraș", "oras", "orasul", "orasului", "tara", "tarii", "raul", "raului", "fluviul", "fluviului", "lacul", "lacului", "muntele", "varful", "varfului", "planeta", "planetei", "filmul", "filmului", "cartea", "cartii", "romanul", "romanului", "seria", "compania", "firma", "limbajul", "metalul", "elementul", "chimic", "chimica", "oficiala", "oficial", "totala", "total", "cate", "cat", "cum", "care", "ce", "la", "care", "km", "metri", "locuitori"]

    /// Cine ocupă acum o funcție: valoarea vine numai din caseta țării, cu data ei.
    static func functie(_ f: String) -> String { #"^\W*(?:cine|cum se numeste|cum il cheama pe|care)(?: e| este)?(?: acum| azi| in prezent)?(?: actualul| noul)? "# + f + #"(?: actual\w*| de acum)?\b"# }
    var inPrezent: Bool { cere.hasPrefix(#"^\W*cine (?:conduce"#) || cere.hasPrefix(#"^\W*(?:cine|cum se numeste"#) }

    static func potrivit(_ q: String) -> (Atribut, String)? {
        let p = Text.faraDiacritice(q).lowercased()
        for a in toate { if let r = p.range(of: a.cere, options: .regularExpression) { return (a, p.replacingCharacters(in: r, with: " ")) } }
        return nil
    }

    /// Un număr de oameni din 1498 nu e cel de azi: propoziția are doar ani vechi.
    static func vechi(_ s: String) -> Bool { s.range(of: #"\b1[0-8]\d\d\b"#, options: .regularExpression) != nil && s.range(of: #"\b(?:19|20)\d\d\b"#, options: .regularExpression) == nil || s.range(of: #"\bsecolul(?:ui)? (?:al )?[XVI]+\b"#, options: .regularExpression) != nil }

    /// Valorile din „Date principale”: câte un „Nume: valoare.” pe rând.
    static func valori(_ text: String) -> [String: String] {
        var r: [String: String] = [:]
        for l in text.split(separator: "\n") {
            guard let i = l.range(of: ": ") else { continue }
            r[String(l[..<i.lowerBound])] = String(l[i.upperBound...])
        }
        return r
    }
}

extension Cautare {
    /// Răspunsul la o întrebare despre o însușire. `sigur`: valoarea vine din câmpul cu acel nume, nu dintr-o propoziție asemănătoare.
    func atribut(_ intrebare: String) -> (gasit: Gasit, text: String, sigur: Bool)? {
        let q = Text.faraRugaminte(intrebare)
        guard let (a, rest) = Atribut.potrivit(q) else { return nil }
        let tot = Text.cuvinte(rest), w = tot.filter { !Text.goale.contains($0) }
        // „cel bun” face parte din nume, „e” și „lui” de la început nu
        let intreg = tot.drop { Text.goale.contains($0) || Atribut.trecatoare.contains($0) }.joined(separator: " ")
        guard !w.isEmpty, w.count <= 6 else { return nil }
        // întâi numele cu tot cu „lacul”, „turnul”, apoi fără ele
        let scurt = w.filter { !Atribut.trecatoare.contains($0) }
        for nume in w == scurt || scurt.isEmpty ? [w] : [w, scurt] {
            let cheie = nume.map(Text.radacina).joined(separator: " ")
            var rezerva: (Gasit, String, Bool)?
            for p in pachete where p.enciclopedie {
                let fluviu = !a.inainte.isEmpty && (p.intocmai(intreg) + p.numit(cheie)).contains { (try? p.pasaje(doc: $0))?.first?.text.prefix(300).contains("fluvi") ?? false }   // „Dunărea” e fluviul, nu pârâul „Râul Dunărea”
                for d in (a.feluri.isEmpty ? [] : p.numit(cheie, feluri: a.feluri)) + p.intocmai(intreg) + (fluviu ? [] : a.inainte).flatMap { p.numit(Text.radacina($0) + " " + cheie) } + p.numit(cheie).reversed() where !p.ascunse.contains(d) {
                    guard let pas = try? p.pasaje(doc: d), let titlu = pas.first?.fisa.titlu else { continue }
                    if let x = pas.first(where: { $0.titlu == Atribut.sectiune }) {
                        let v = Atribut.valori(pas.filter { $0.titlu == Atribut.sectiune }.map(\.text).joined(separator: "\n"))
                        if let c = a.campuri.first(where: { v[$0] != nil }) {
                            let linii = [c] + a.alaturi.filter { v[$0] != nil }
                            return (Gasit(pasaj: x, scor: 1.5, acoperire: 1), titlu + "\n" + linii.map { "\($0): \(v[$0]!)" }.joined(separator: "\n") + (a.inPrezent ? "\nAșa era la \(x.fisa.data); între timp se poate schimba." : ""), true)
                        }
                    }
                    guard rezerva == nil, let e = a.propozitie else { continue }
                    for x in pas.prefix(40) where x.titlu != Atribut.sectiune {
                        if let s = Text.propozitii(x.text).first(where: { $0.count < 420 && $0.range(of: e, options: [.regularExpression, .caseInsensitive]) != nil && !(e.contains("locuitori") && Atribut.vechi($0)) }) {
                            rezerva = (Gasit(pasaj: x, scor: 1, acoperire: 1), Cautare.cuTitlu(s, x), false); break
                        }
                    }
                }
            }
            if let rezerva { return rezerva }
        }
        return nil
    }
}
