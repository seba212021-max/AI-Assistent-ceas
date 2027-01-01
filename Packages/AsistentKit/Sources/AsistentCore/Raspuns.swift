import Foundation

public enum Raspuns: Sendable {
    case calcul(RezultatCalcul)
    case gasit(Rezultat, extras: String)
    /// Nimic sigur, dar un text apropiat: se arată cu avertisment, nu ca răspuns.
    case aproape(Rezultat, extras: String)
    /// Ce spune robotul singur: cere lămuriri, verifică un calcul, face un plan.
    case mesaj(String, apropiate: [FisaDocument])
    case necunoscut(apropiate: [FisaDocument], corecturi: [String: String], motiv: String)
}

extension Raspuns {
    var sigur: Bool { switch self { case .calcul, .gasit, .mesaj: true; default: false } }
}

public enum Stil: String, Sendable { case scurt, simplu, detalii }

/// De la întrebare la răspuns, fără model. Modelul poate doar să reformuleze ce s-a găsit aici.
public enum Asamblare {
    public static func raspunde(_ q: String, in c: Cautare) -> Raspuns {
        var r = unaSingura(q, in: c)
        // „câți locuitori are X?”: un text fără niciun număr de oameni nu e răspunsul, oricât ar vorbi despre populație
        if case .gasit(let x, let e) = r, let (a, _) = Atribut.potrivit(Text.faraRugaminte(q)), let m = a.propozitie, m.contains("locuitori"), e.range(of: #"\d"#, options: .regularExpression) != nil,
           e.range(of: m, options: .regularExpression) == nil, e.range(of: #"(?i)populați|locuitori|recensăm"#, options: .regularExpression) != nil, e.range(of: #"\d{1,3}(?:[. ]\d{3})+|\d[\d,]* (?:de )?(?:milioane|mii)|:\s*\d"#, options: .regularExpression) == nil || r.sigur && Atribut.potrivit(Text.faraRugaminte(q))?.0.propozitie?.contains("locuitori") ?? false && Calcul.gaseste(#"\b1[0-8]\d\d\b"#, e) != nil && Calcul.gaseste(#"\b(?:19|20)\d\d\b"#, e) == nil { r = .aproape(x, extras: e) }
        // „ce e bullyingul și ce fac dacă pățește cineva”: două întrebări într-una; fiecare își are răspunsul
        if !r.sigur, let g = Calcul.gaseste(#"(?i)^(.{8,}?)[,;]? (?:și|si) ((?:ce|cine|când|cand|unde|cum|de ce|cât|cat|câți|câte|cati|cate|care)\b.{5,})$"#, q) {
            // „de ce e lent X și cum îl repari?”: „îl” trimite la prima parte, deci amândouă se caută în aceeași lecție
            if Text.cuvinte(g[2]).contains(where: { ["il", "o", "le", "ii", "l", "i"].contains($0) }), case .gasit(let x, let e) = unaSingura(g[1], in: c), let y = x.gasite.first {
                let tot = complet(q, y, in: c); return .gasit(x, extras: tot.count > e.count ? tot : e)
            }
            let a = unaSingura(g[1], in: c); var b = unaSingura(completeaza(g[2], dupa: g[1]), in: c)
            // „ce fac dacă pățește cineva” cere un sfat: un articol de enciclopedie (satul „Pătești”) nu e unul
            if Text.faraDiacritice(g[2]).range(of: #"^(?:ce|cum) (?:sa )?(?:fac|facem|face)\b"#, options: .regularExpression) != nil, case .gasit(let y, _) = b, y.gasite.first?.pasaj.fisa.tip == .articol { b = .necunoscut(apropiate: [], corecturi: [:], motiv: "") }
            if case .gasit(var x, let e) = a { if case .gasit(let y, let f) = b, f != e { x.gasite = Array((x.gasite.prefix(1) + y.gasite.prefix(1) + x.gasite.dropFirst()).prefix(5)); r = .gasit(x, extras: e + "\n\n" + f) } else { r = .gasit(x, extras: e + "\n\nLa partea a doua a întrebării nu am un răspuns sigur.") } }
        }
        // „legea a treia a lui Newton”: un text despre legea lui Kepler nu răspunde; se ia lecția care are numele în titlu
        if case .gasit(var x, let e) = r, let n = Calcul.gaseste(#"\blui (\p{Lu}\p{Ll}{2,})\W*$"#, q)?[1], let alt = Calcul.gaseste(#"\blui (\p{Lu}\p{Ll}{2,})"#, e)?[1], alt != n, !e.contains(n) {
            func are(_ s: String) -> Bool { Text.cuvinte(s).contains { Text.radacina($0) == Text.radacina(Text.faraDiacritice(n).lowercased()) } }
            let y = x.gasite.filter { are($0.pasaj.fisa.titlu) && !($0.pasaj.titlu == "Formule") }.sorted { $0.pasaj.fisa.tip == .lectie && $1.pasaj.fisa.tip != .lectie }
            if let z = y.first { let d = c.document(z.pasaj).first { $0.titlu == "Pe scurt" } ?? z.pasaj; x.gasite = [Gasit(pasaj: d, scor: z.scor, acoperire: z.acoperire)] + x.gasite.filter { $0.pasaj.fisa.cheie != d.fisa.cheie }; r = .gasit(x, extras: d.text) } else { r = .aproape(x, extras: e) }
        }
        // un exemplu din lecție cu alte numere decât cele din întrebare nu e răspunsul ei
        if case .gasit(let x, let e) = r, let p = x.gasite.first?.pasaj, p.fisa.tip == .lectie || p.nr >= Pachet.nrIntrebari, Liceu.altExemplu(q, e) { r = .aproape(x, extras: e) }
        // „descoprit”, „romna”: dacă nu s-a găsit nimic sigur, se încearcă o dată întrebarea cu literele îndreptate
        let greseli = switch r { case .aproape(let x, _): x.corecturi; case .necunoscut(_, let x, _): x; default: [String: String]() }
        guard !greseli.isEmpty else { return r }
        let nou = Text.cuvinte(q).map { greseli[$0] ?? $0 }.joined(separator: " ")
        guard nou != Text.cuvinte(q).joined(separator: " "), case .gasit(var x, let e) = unaSingura(nou, in: c) else { return r }
        x.corecturi = greseli; return .gasit(x, extras: e)
    }
    static func unaSingura(_ q: String, in c: Cautare) -> Raspuns {
        var oprit = false   // un rezultat de alt fel decât cel cerut nu se arată; se încearcă regula următoare
        func potrivit(_ r: RezultatCalcul?) -> RezultatCalcul? { guard let r else { return nil }; if Liceu.nepotrivit(q, r) { oprit = oprit || !Liceu.nuCereNumar(Text.faraDiacritice(q).lowercased()); return nil }; return r }
        if let r = Gramatica.verb(q) ?? potrivit(Calcul.rezolva(q)) ?? potrivit(Probleme.rezolva(q)) ?? Silogism.verifica(q) {
            let n = Probleme.nefolosite(q, r); if n.isEmpty { return .calcul(r) }
            return .mesaj("Nu sunt sigur că pot rezolva problema asta: nu am știut ce să fac cu \(n.joined(separator: " și ")). Împarte-o în pași mai scurți și întreabă-mă pe rând.", apropiate: [])
        }
        if oprit { return .mesaj("Nu sunt sigur că pot rezolva problema asta fără greșeală. Împarte-o în pași mai scurți și întreabă-mă pe rând.", apropiate: []) }
        // „Un tricou costă 200 lei”: sunt doar date, încă nu s-a întrebat nimic; o problemă asemănătoare din lecții n-ar fi răspunsul
        if !q.contains("?"), Text.faraDiacritice(q).lowercased().range(of: #"^\W*(?:eu )?(?:am|aveam|un|o|doi|doua|primesc|castig) (?!cum|cand|voie|dreptul).*\b\d+(?:[.,]\d+)? ?(?:de )?(?:lei|euro|kg|km|km/h|m/s|litri|ore)\b[^.]*\W*$"#, options: .regularExpression) != nil,
           Text.faraDiacritice(q).lowercased().range(of: #"\b(?:cat|cata|cati|cate|ce|care|cand|cum|cine|unde|calculeaza|afla|spune|vreau|explica|rezolva|ajuta\w*|afle|determina)\b"#, options: .regularExpression) == nil { return .mesaj("Am reținut datele. Ce vrei să calculez?", apropiate: []) }
        if let x = c.capitalaGresita(q) { return .gasit(Rezultat(gasite: [x.gasit], aproape: [], apropiate: [], corecturi: [:], termeni: []), extras: x.text) }
        // cuvinte: sinonime, plural, traduceri; „ce înseamnă X” întâi din lecții
        if let x = Cautare.despreCuvant(q), !(x.cuvant.count > 1 && q.contains(x.cuvant.uppercased()) && x.cerere == .inteles) {
            if x.cerere != .inteles { if let y = c.traducere(q) { return .gasit(Rezultat(gasite: [y.gasit], aproape: [], apropiate: [], corecturi: [:], termeni: []), extras: y.text) }; if let y = c.cuvant(q) { return y } }
            else if !(c.definitie(q).map { $0.gasit.pasaj.fisa.tip == .lectie } ?? false), let y = c.cuvant(q) { return y }
        }
        var r = c.cauta(q)
        r.gasite.removeAll { !Cautare.quizPotrivit(q, $0.pasaj, r.ponderi) }; r.aproape.removeAll { !Cautare.quizPotrivit(q, $0.pasaj, r.ponderi) }
        if let d = Cautare.definitieNumita(r) { r.gasite = [d] + r.gasite.filter { $0.pasaj.id != d.pasaj.id } }
        // „cine e premierul României”: fără numele din caseta țării, un text despre funcție nu spune cine o ocupă acum
        if let (a, _) = Atribut.potrivit(Text.faraRugaminte(q)), a.inPrezent {
            if let x = c.atribut(q), x.sigur { r.gasite = [x.gasit]; return .gasit(r, extras: x.text) }
            return .necunoscut(apropiate: r.apropiate, corecturi: r.corecturi, motiv: "Nu am salvat cine ocupă funcția acum. Astfel de lucruri se schimbă, iar eu merg fără internet.")
        }
        if let x = c.direct(q) {
            r.gasite = Array(([x.gasit] + r.gasite.filter { $0.pasaj.id != x.gasit.pasaj.id }).prefix(5)); return .gasit(r, extras: x.text)
        }
        // o lecție care acoperă toată întrebarea rămâne prima, dacă articolul are doar o propoziție asemănătoare
        let unde = Atribut.potrivit(q)?.0.campuri.first == "Localizare"
        if let x = c.atribut(q), x.sigur || unde || !(r.gasite.first.map { $0.pasaj.fisa.tip != .articol && $0.acoperire >= 0.95 } ?? false) {
            r.gasite = Array(([x.gasit] + r.gasite.filter { $0.pasaj.id != x.gasit.pasaj.id }).prefix(5))
            return .gasit(r, extras: x.text)
        }
        // „mă doare…”: numai textele de sănătate pot răspunde
        if Text.boala(q) {
            func bun(_ g: Gasit) -> Bool { [Urgente.materie, "Medicină", "Biologie"].contains(g.pasaj.fisa.materie) }
            r.gasite.removeAll { !bun($0) }; r.aproape.removeAll { !bun($0) }
            if r.gasite.isEmpty { return .necunoscut(apropiate: r.apropiate.filter { $0.materie == Urgente.materie }, corecturi: r.corecturi, motiv: "Nu am un sfat sigur pentru asta. Spune-i unui părinte sau întreabă medicul ori farmacistul; dacă e grav, sună la 112.") }
        }
        // „pot munci la 15 ani?”: vârsta se poate ignora la căutare, dar un text care o pomenește răspunde mai bine
        func nuStrain(_ x: Gasit) -> Bool { let t = Set(Text.cuvinte(x.pasaj.text + " " + x.pasaj.fisa.titlu).map(Text.radacina)); return r.ponderi.contains { !$0.forme.isDisjoint(with: t) } }
        if let v = Calcul.gaseste(#"\b(?:la|de|are|am) (\d{1,2}) (?:de )?ani\b"#, Text.faraDiacritice(q)), let g = r.gasite.first, g.pasaj.fisa.tip != .lege, g.pasaj.text.range(of: "\\b\(v[1])\\b", options: .regularExpression) == nil,
           let x = (r.gasite + r.larg).first(where: { $0.pasaj.fisa.tip == .lectie && $0.scor >= 0.5 && $0.pasaj.text.range(of: "\\b\(v[1]) (?:de )?(?:ani|și)", options: .regularExpression) != nil && nuStrain($0) }) {
            r.gasite = [x] + r.gasite.filter { $0.pasaj.id != x.pasaj.id }.prefix(4)
        }
        // un quiz din aceeași lecție despre altceva („merge sort” la o întrebare despre „quicksort”): rezumatul, dacă îl are
        if let g = r.gasite.first, g.pasaj.fisa.tip == .lectie, g.pasaj.nr >= Pachet.nrIntrebari, let w = r.ponderi.max(by: { $0.pondere < $1.pondere }), w.forme.isDisjoint(with: Text.cuvinte(g.pasaj.text).map(Text.radacina)),
           let y = c.document(g.pasaj).first(where: { $0.titlu == "Pe scurt" && !w.forme.isDisjoint(with: Text.cuvinte($0.text).map(Text.radacina)) }) {
            r.gasite.insert(Gasit(pasaj: y, scor: g.scor, acoperire: g.acoperire), at: 0)
        }
        // între articole de lege apropiate contează titlul; iar un articol care doar pomenește cuvintele nu trece înaintea unei lecții despre ele
        if let g = r.gasite.first, g.pasaj.fisa.tip == .lege {
            func titlul(_ x: Gasit) -> Double { let t = Set(Text.cuvinte(x.pasaj.fisa.titlu + " " + x.pasaj.titlu).map(Text.radacina)); return r.ponderi.reduce(0) { $0 + ($1.forme.isDisjoint(with: t) ? 0 : $1.pondere) } }
            if let i = r.gasite.indices.filter({ r.gasite[$0].pasaj.fisa.tip == .lege && r.gasite[$0].scor >= g.scor - 0.12 }).max(by: { r.gasite[$0].scor + 0.2 * titlul(r.gasite[$0]) < r.gasite[$1].scor + 0.2 * titlul(r.gasite[$1]) }), i > 0 { r.gasite.insert(r.gasite.remove(at: i), at: 0) }
            else if titlul(g) < 0.3, Text.faraDiacritice(q).range(of: #"\b(?:constituti|articol|art\.|lege[ai])"#, options: .regularExpression) == nil, let i = r.gasite.firstIndex(where: { $0.pasaj.fisa.tip == .lectie && $0.scor >= g.scor - 0.12 && titlul($0) >= 0.3 }) { r.gasite.insert(r.gasite.remove(at: i), at: 0) }
        }
        // exemplul lucrat dintr-o lecție nu trece înaintea rezumatului ei, dacă și rezumatul are tot ce s-a întrebat; la „de ce”, nici definițiile
        if let g = r.gasite.first, g.pasaj.fisa.tip == .lectie, !Text.cuvinte(q).contains("exemplu") {
            let cauza = Cautare.asteptat(q) == .cauza
            if g.pasaj.titlu == "Exemplu rezolvat" || cauza && ["Definiții", "Cronologie", "Greșeli frecvente"].contains(g.pasaj.titlu) && !Cautare.areRaspuns(extras(q, g.pasaj), .cauza, q) {
                if let i = r.gasite.firstIndex(where: { $0.pasaj.fisa.cheie == g.pasaj.fisa.cheie && ($0.pasaj.titlu == "Pe scurt" || !cauza && $0.pasaj.titlu == "Definiții") && $0.acoperire >= g.acoperire - 0.05 }) { r.gasite.insert(r.gasite.remove(at: i), at: 0) }
                else if cauza, let y = c.document(g.pasaj).first(where: { $0.titlu == "Pe scurt" }), g.acoperire >= 0.6 { r.gasite.insert(Gasit(pasaj: y, scor: g.scor, acoperire: g.acoperire), at: 0) }
            }
        }
        // „Când a fost Caragiale președinte?”: un pasaj despre președinți care nu pomenește numele nu e un răspuns
        let nume = Text.numeProprii(q), fapta = Text.fapta(q)
        func nuRaspunde(_ g: Gasit) -> Bool {
            !nume.isEmpty && !Text.pomeneste(nume, [g.pasaj.fisa.titlu, g.pasaj.titlu, g.pasaj.text, g.pasaj.fisa.cuvinte].joined(separator: " "))
                || fapta.map { !Text.spuneCine($0, g.pasaj.fisa.titlu + "\n" + g.pasaj.titlu + "\n" + g.pasaj.text) } ?? false
        }
        r.gasite.removeAll(where: nuRaspunde); r.aproape.removeAll(where: nuRaspunde)
        // la „cine”, „când”, „cât” contează propoziția care chiar răspunde, nu pasajul cu cele mai multe cuvinte comune
        if let x = c.propozitie(q, r), x.acoperire > 0.8, x.acoperire > x.prima + 0.12, !Cautare.perecheLipsa(q, x.gasit.pasaj) {
            r.gasite = [x.gasit] + r.gasite.filter { $0.pasaj.id != x.gasit.pasaj.id }; return .gasit(r, extras: x.text)
        }
        // pasajul ales trebuie să vorbească despre întrebare într-un singur loc; altfel se ia altul sau se spune că nu e sigur
        if let g = r.gasite.first, g.pasaj.fisa.tip != .lege, g.pasaj.fisa.materie != Urgente.materie, r.ponderi.count > 1 || Cautare.termenDefinit(q) != nil {
            // „memoria de lucru”: cuvintele unui termen stau unul lângă altul
            let termen = Cautare.termenDefinit(q).map { Text.cuvinte($0.termen).filter { !Text.goale.contains($0) }.count } ?? 0, n = (2...3).contains(termen) && r.ponderi.count <= 3 ? termen + 3 : nil
            let cauza = Cautare.asteptat(q) == .cauza
            func nota(_ x: Gasit) -> Double {
                Cautare.strans(x.pasaj, r.ponderi, fereastra: n) - (["Exemplu rezolvat", "Greșeli frecvente"].contains(x.pasaj.titlu) ? (termen > 0 ? 0.3 : 0.12) : 0) - (cauza && !Cautare.areRaspuns(x.pasaj.text, .cauza, q) ? 0.25 : 0)
            }
            let s = nota(g); var bun = (g, s)
            if s < 0.62 { for x in r.larg where (x.pasaj.fisa.tip != .articol || g.pasaj.fisa.tip == .articol || s < 0.45) && x.pasaj.fisa.tip != .lege && x.scor >= 0.62 && !nuRaspunde(x) && Cautare.quizPotrivit(q, x.pasaj, r.ponderi) { let v = nota(x); if v > bun.1 + 0.1 { bun = (x, v) } } }
            if bun.0.pasaj.id != g.pasaj.id { r.gasite = [bun.0] + r.gasite.filter { $0.pasaj.id != bun.0.pasaj.id }.prefix(4) }
            if bun.1 < 0.55 { return .aproape(r, extras: complet(q, bun.0, in: c)) }
        }
        if let g = r.gasite.first {
            if let m = Cautare.anacronism(q, g.pasaj) { return .mesaj(m, apropiate: r.apropiate) }
            if Cautare.perecheLipsa(q, g.pasaj) { return .aproape(r, extras: complet(q, g, in: c)) }
        }
        // un nume, un an sau un articol de lege din întrebare care nu apare nicăieri: textul e despre altceva
        if let g = r.gasite.first, let l = lipsaGrava(q, g) {
            if l.allSatisfy(\.isNumber), Text.faraDiacritice(q).range(of: #"\b(?:articolul|art\.?|legea) \#(l)\b"#, options: .regularExpression) != nil { return .necunoscut(apropiate: r.apropiate, corecturi: r.corecturi, motiv: "Nu găsesc „\(l)” în legile salvate aici.") }
            var x = r; x.gasite = r.gasite; return .aproape(x, extras: complet(q, g, in: c))
        }
        // „Cel mai mare oraș după București?”: textul care îl numește pe primul nu răspunde
        if let x = Cautare.dupaPrimul(q) {
            let d = c.cauta(x); if let g = d.gasite.first(where: { $0.pasaj.text.range(of: #"(?i)\b(?:al doilea|a doua)\b"#, options: .regularExpression) != nil }), let s = Text.propozitii(g.pasaj.text).first(where: { $0.range(of: #"(?i)\b(?:al doilea|a doua)\b"#, options: .regularExpression) != nil }), Cautare.strans(g.pasaj, d.ponderi) > 0.6 { return .gasit(d, extras: Cautare.cuTitlu(s, g.pasaj)) }
            if let g = r.gasite.first { return .aproape(r, extras: complet(q, g, in: c)) }
        }
        // „câte luni are Mercur?”, „cine a descoperit America?”: un text fără număr sau fără niciun nume nu e un răspuns
        if let g = r.gasite.first, g.pasaj.fisa.tip != .lege {
            let e = complet(q, g, in: c), a = Cautare.asteptat(q), nr = Cautare.numarat(q)
            // „telefonul cu aburi”: textul despre mașina cu abur nu spune nimic despre telefon
            if Text.fapta(q) != nil, r.ponderi.contains(where: { w in w.pondere >= 0.25 && !Text.usoare.contains(w.original) && w.forme.isDisjoint(with: Text.cuvinte(e + " " + g.pasaj.fisa.titlu).map(Text.radacina)) }) { return .aproape(r, extras: e) }
            if [.om, .an, .numar].contains(a), !Cautare.areRaspuns(e, a, q) || nr.map({ !Cautare.numara(e, $0) }) ?? false {
                if let x = c.propozitie(q, r), x.acoperire > 0.62, !Cautare.perecheLipsa(q, x.gasit.pasaj) { r.gasite = [x.gasit] + r.gasite.filter { $0.pasaj.id != x.gasit.pasaj.id }; return .gasit(r, extras: x.text) }
                return .aproape(r, extras: e)
            }
        }
        guard let prim = r.gasite.first else {
            // la vreme sau la „ce am făcut ieri”, subiectele apropiate ar fi doar potriviri de cuvinte
            if let m = Text.dinAfaraBazei(q) { return .necunoscut(apropiate: [], corecturi: [:], motiv: m) }
            if let a = r.aproape.first { var x = r; x.gasite = r.aproape; return .aproape(x, extras: complet(q, a, in: c)) }
            return .necunoscut(apropiate: r.apropiate, corecturi: r.corecturi, motiv: "")
        }
        return .gasit(r, extras: complet(q, prim, in: c))
    }
    /// Cuvântul important din întrebare pe care pasajul nu îl conține deloc, dacă întrebarea e despre ceva anume (un nume sau un an).
    static func lipsaGrava(_ q: String, _ g: Gasit) -> String? {
        if let an = g.lipsa.first(where: { $0.0.count >= 3 && $0.0.allSatisfy(\.isNumber) }) { return an.0 }
        guard !Text.numeProprii(q).isEmpty, Text.fapta(q) == nil else { return nil }
        return g.lipsa.first { $0.1 >= 0.2 && !Text.usoare.contains($0.0) }?.0
    }
    public static let nesigur = "Nu am un răspuns sigur. Cel mai apropiat text pe care îl am spune:"

    /// Extrasul din pasajul cel mai bun, întregit cu propoziții din același document pentru părțile de întrebare rămase fără răspuns.
    static func complet(_ q: String, _ g: Gasit, in c: Cautare) -> String {
        let p = g.pasaj; var prim = extras(q, p); guard p.fisa.tip == .lectie else { return prim }
        // la o situație practică contează pașii, nu definiția
        if p.fisa.materie == Urgente.materie, !Cautare.cereDefinitie(q), Text.faraDiacritice(q).range(of: #"^\W*(?:pot|se poate|de ce|cat|in cat|cand|e adevarat|trebuie)\b"#, options: .regularExpression) == nil {
            let d = c.document(p); if let pasi = d.first(where: { $0.titlu == "Ce faci" }), let s = d.first(where: { $0.titlu == "Pe scurt" }).flatMap({ Text.propozitii($0.text).first }) { return s + "\n" + pasi.text }
        }
        let titlu = Set(Text.cuvinte(p.fisa.titlu).map(Text.radacina)), nq = " " + Text.cuvinte(q).joined(separator: " ") + " "
        var cer: [Set<String>] = []
        for w in Text.cuvinte(q) where !Text.goale.contains(w) && !w.allSatisfy({ $0.isNumber }) {
            let f = Set(Text.variante(w)).union(Text.sinonime[Text.radacina(w)] ?? []); if f.isDisjoint(with: titlu) || nq.contains(" si ") && f.isDisjoint(with: Text.cuvinte(prim).map(Text.radacina)) { cer.append(f) }
        }
        func acopera(_ s: String) -> Set<Int> { let r = Set(Text.cuvinte(s).map(Text.radacina)); return Set(cer.indices.filter { !cer[$0].isDisjoint(with: r) }) }
        let vreaNumar = [" cand ", " an ", " anul ", " anii ", " data ", " datele ", " cat ", " cati ", " cate ", " altitudinea "].contains(where: nq.contains)
        var lipsa = Set(cer.indices).subtracting(acopera(prim)), text = prim, areNumar = !vreaNumar || prim.contains(where: \.isNumber)
        guard !lipsa.isEmpty || !areNumar else { return prim }
        // un răspuns de quiz acoperă un singur lucru; la „autorul, anul și tipul” e mai bun rezumatul
        if p.nr >= Pachet.nrIntrebari, cer.count > 1, lipsa.count * 2 >= cer.count, let s = c.document(p).first(where: { $0.titlu == "Pe scurt" }) { prim = extras(q, s); text = prim; lipsa = Set(cer.indices).subtracting(acopera(prim)); areNumar = !vreaNumar || prim.contains(where: { $0.isNumber }) }
        var prop: [String] = []
        for x in c.document(p) where x.nr != p.nr && x.titlu != "Exemplu rezolvat" {
            let l = x.nr >= Pachet.nrIntrebari ? [x.text] : Text.propozitii(x.text).flatMap { $0.split(separator: "\n").map { String($0) } }
            prop += l.filter { $0.count < 260 && !prim.contains($0) }
        }
        func nota(_ s: String) -> Double {
            let a = acopera(s), noi = Double(a.intersection(lipsa).count)
            let numar: Double = !areNumar && !(a.isEmpty && !cer.isEmpty) && s.contains(where: { $0.isNumber }) ? 0.9 : 0
            return noi + numar + 0.2 * Double(a.count) - Double(s.count) / 800
        }
        for _ in 0..<2 {
            guard !lipsa.isEmpty || !areNumar else { break }
            var bun: (String, Double) = ("", 0.95)
            for s in prop where !text.contains(s) { let n = nota(s); if n > bun.1 { bun = (s, n) } }
            guard !bun.0.isEmpty, text.count + bun.0.count < 520 else { break }
            text = acopera(bun.0).count > acopera(prim).count && text == prim ? bun.0 + "\n" + prim : text + "\n" + bun.0; lipsa.subtract(acopera(bun.0)); if bun.0.contains(where: { $0.isNumber }) { areNumar = true }
        }
        return text
    }

    /// Ce se propune sub răspuns: aceeași materie sau un titlu cu un cuvânt din întrebare, nu orice text care îl pomenește.
    public static func inrudite(_ q: String, _ g: [Gasit]) -> [Gasit] {
        guard let prim = g.first?.pasaj.fisa else { return [] }
        let w = Set(Text.cuvinte(q).filter { !Text.goale.contains($0) }.map(Text.radacina)); var vazute: Set<String> = [prim.cheie]
        return g.dropFirst().filter { x in (x.pasaj.fisa.materie == prim.materie || !w.isDisjoint(with: Text.cuvinte(x.pasaj.fisa.titlu).map(Text.radacina))) && vazute.insert(x.pasaj.fisa.cheie).inserted }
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
        let vreaLista = nq.range(of: #"(?i)\b(?:cele|care sunt) (?:doua|trei|patru|cinci|sase|sapte|opt|noua|zece|\d+)\b"#, options: .regularExpression) != nil
        var note: [(Int, Double)] = [], potriviri: [Int] = []
        for (i, s) in prop.enumerated() {
            let r = Set(Text.cuvinte(s).map(Text.radacina))
            var n = Double(r.intersection(caut).count) - 0.35 * Double(r.intersection(caut).intersection(titlu).count)
            if vreaNumar, s.contains(where: \.isNumber) { n += 0.8 }
            if i == 0 { n += 0.6 }
            if vreaLista, s.range(of: #"[^,.;:()]{3,45}, [^,.;:()]{3,45},? și [^,.;:()]{3,}"#, options: .regularExpression) != nil { n += 1.2 }
            n -= Double(s.count) / 900
            note.append((i, n)); potriviri.append(r.intersection(caut).count)
        }
        // în liste („Greșeli frecvente”, cronologii) rândurile vecine nu au legătură între ele
        let lista = ["Greșeli frecvente", "Cronologie", "Definiții", "Formule", "De reținut"].contains(p.titlu) || p.text.split(separator: "\n").count > 2 && !p.text.contains("? ")
        if lista, let m = potriviri.max(), m > 0 { let b = note.filter { potriviri[$0.0] * 2 >= m }; if !b.isEmpty { note = b } }
        var alese: [Int] = [], lung = 0
        for (i, _) in note.sorted(by: { $0.1 > $1.1 }) {
            if !alese.isEmpty, lung + prop[i].count > maxim { continue }
            alese.append(i); lung += prop[i].count
            if alese.count == 3 || lung > maxim * 2 / 3 { break }
        }
        // „Încadrăm poezia…”: numai începutul unui exemplu nu spune nimic; răspunsul e la sfârșitul lui
        if p.titlu == "Exemplu rezolvat", alese == [0], p.text.count <= 420, !vreaNumar, nq.range(of: #"(?i)^\W*(?:care (?:e|este|sunt) )?dat[ae]"#, options: .regularExpression) == nil { return p.text }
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
    /// Fiecare propoziție trebuie să semene cu o singură propoziție din sursă (altfel leagă lucruri nelegate) și răspunsul să păstreze miezul textului original.
    /// Un răspuns deja scurt nu are ce câștiga din reformulare.
    public static let preaScurt = 90
    public static func seArata(_ raspuns: String, _ q: String, _ g: [Gasit], original: String = "") -> Bool {
        func rad(_ s: String) -> Set<String> { Set(Text.cuvinte(s).filter { !Text.goale.contains($0) && ($0.count > 2 || $0.first!.isNumber) }.map(Text.radacina)) }
        let rq = rad(q), nou = rad(raspuns).subtracting(rq)
        guard !nou.isEmpty, original.isEmpty || original.count >= preaScurt, neacoperite(raspuns, q, g).isEmpty, fidelitate(raspuns, q, g) >= 0.85 else { return false }
        // ce anume e negat: „nu își schimbă” și „nu se lungește” nu spun același lucru
        func neg(_ s: String) -> Set<String> {
            let w = Text.cuvinte(s)
            return Set(w.indices.filter { ["nu", "n", "fara", "nici", "niciun", "nicio"].contains(w[$0]) }.compactMap { i in w[(i + 1)...].first { !Text.goale.contains($0) }.map(Text.radacina) })
        }
        let sursa = g.prefix(2).flatMap { x in Text.propozitii(x.pasaj.text.replacingOccurrences(of: "\n", with: ". ")).map { (rad($0), neg($0)) } }
        for p in Text.propozitii(raspuns) {
            let w = rad(p).subtracting(rq); if w.isEmpty { continue }
            let n = neg(p); guard sursa.contains(where: { $0.1 == n && Double(w.intersection($0.0).count) >= 0.8 * Double(w.count) }) else { return false }
        }
        let miez = rad(Text.propozitii(original).first ?? "").subtracting(rq)
        return miez.isEmpty || Double(miez.intersection(nou).count) >= 0.5 * Double(miez.count)
    }
    /// Modelele mici repetă întrebarea; repetarea nu e răspuns.
    public static func faraEcou(_ raspuns: String, _ q: String) -> String {
        let rq = Set(Text.cuvinte(q))
        return Text.propozitii(raspuns.replacingOccurrences(of: "**", with: "")).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?") || !Set(Text.cuvinte($0)).subtracting(rq).isEmpty && Set(Text.cuvinte($0)).subtracting(rq).count > 2 }.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Cât din cuvintele cu sens ale răspunsului se regăsesc în sursă (0...1).
    public static func fidelitate(_ raspuns: String, _ q: String, _ g: [Gasit]) -> Double {
        let rad = Set(Text.cuvinte(q + " " + g.prefix(2).map { "\($0.pasaj.fisa.titlu) \($0.pasaj.text)" }.joined(separator: " ")).map(Text.radacina))
        let w = Text.cuvinte(raspuns).filter { !Text.goale.contains($0) && $0.count > 2 }
        guard !w.isEmpty else { return 0 }
        return Double(w.filter { rad.contains(Text.radacina($0)) }.count) / Double(w.count)
    }
}
