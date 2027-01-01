import Foundation

/// Formulele de școală aplicate pe numerele din întrebare: geometrie, numărare, șiruri, fizică, chimie, informatică.
extension Probleme {
    static func scoala(_ p: Problema) -> R? {
        for f in [infinit, unitateDe, izomeri, aditie, grupeSange, program, submultimi, divizori, progresie, polinom, dreapta, matrice, modulComplex, bazaNumeratie, grafuri, forme, presiune, unde, mecanica, caldura, concentratie, element, compara] { if let r = f(p) { return r } }
        return nil
    }
    /// „Cel mai mare număr natural/prim/par”: nu există, oricât de mare e unul, urmează altul.
    static func infinit(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(?:cel mai mare|ultimul) numar (natural|prim|par|impar|intreg|real|rational|pozitiv)\W*(?:din lume|posibil|care exista|existent)?\W*$"#) else { return nil }
        return R(rezultat: "Nu există: sunt o infinitate", pasi: [g[1] == "prim" ? "Dacă ar fi un număr finit de numere prime, produsul lor plus 1 nu s-ar împărți la niciunul (demonstrația lui Euclid)." : "Oricare ar fi numărul ales, dacă îi adaugi \(["par", "impar"].contains(g[1]) ? 2 : 1) obții unul mai mare, tot \(g[1])."])
    }
    /// Alchenă + HX, apă, halogen sau hidrogen: halogenul (ori OH) ajunge la carbonul cu mai puțini hidrogeni, iar HBr cu peroxizi invers.
    static func aditie(_ p: Problema) -> R? {
        guard let g = p.g(#"\b(eten[ae]|etilen[ae]|propen[ae]|propilen[ae]|1-?buten[ae]|2-?buten[ae]|izobuten[ae]|2-?metilpropen[ae])\w* ?(?:\+|si|cu|reactioneaza cu|reactia cu|aditia (?:de|cu)) ?(hcl|hbr|hi|cl2|br2|h2o|apa|h2|acid clorhidric|acid bromhidric|clor|brom|hidrogen)\b"#) else { return nil }
        let a = g[1].replacingOccurrences(of: "-", with: ""), perox = p.are("peroxi") && !p.are(#"\b(?:fara|nu|lipsa|absenta|lipseste|lipsesc)\b(?: \w+){0,2} peroxi"#)
        // catena, numele cu halogenul la mijloc (Markovnikov), la capăt și cu doi halogeni
        let k: (alcan: String, m: String, c: String, d: String) = a.hasPrefix("et") ? ("etan", "etan", "etan", "1,2-etan") : a.hasPrefix("prop") ? ("propan", "2-propan", "1-propan", "1,2-propan") : a.hasPrefix("1but") ? ("butan", "2-butan", "1-butan", "1,2-butan") : a.hasPrefix("2but") ? ("butan", "2-butan", "2-butan", "2,3-butan") : ("izobutan", "2-metil-2-propan", "2-metil-1-propan", "2-metil-1,2-propan")
        func hal(_ poz: String, _ h: String) -> String { // „2-propan” + „clor” → „2-cloropropan”; „2-metil-2-propan” → „2-cloro-2-metilpropan”
            if let m = Calcul.gaseste(#"^2-metil-([\d,]+)-propan$"#, poz) { return "\(m[1])-\(h)-2-metilpropan" }
            if let m = Calcul.gaseste(#"^([\d,]+)-(\w+)$"#, poz) { return "\(m[1])-\(h)\(m[2])" }; return h + poz }
        let r: String, dece: String
        switch g[2] {
        case "hcl", "acid clorhidric", "hbr", "acid bromhidric", "hi":
            let h = g[2] == "hi" ? "iodo" : g[2].contains("br") ? "bromo" : "cloro", inv = perox && h == "bromo"; r = hal(inv ? k.c : k.m, h)
            dece = a.hasPrefix("et") || a.hasPrefix("2but") ? "Alchena este simetrică: iese un singur produs." : inv ? "Cu peroxizi, HBr se adiționează anti-Markovnikov: bromul ajunge la carbonul cu mai mulți hidrogeni." : "Regula lui Markovnikov: hidrogenul se leagă la carbonul cu mai mulți hidrogeni, halogenul la celălalt."
        case "cl2", "clor", "br2", "brom": r = hal(k.d, g[2].hasPrefix("cl") ? "dicloro" : "dibromo"); dece = "Halogenul se adiționează la amândoi carbonii legăturii duble."
        case "h2o", "apa": r = a.hasPrefix("et") ? "etanol" : a.hasPrefix("prop") ? "2-propanol" : a.contains("1but") || a.contains("2but") ? "2-butanol" : "2-metil-2-propanol"; dece = "Se face în mediu acid; OH ajunge la carbonul cu mai puțini hidrogeni (Markovnikov)."
        default: r = k.alcan; dece = "Hidrogenarea, cu catalizator de nichel, rupe legătura dublă."
        }
        return R(rezultat: r, pasi: [dece])
    }
    /// Izomerii de catenă ai alcanilor: numere cunoscute, câte unul pentru fiecare număr de atomi de carbon.
    static func izomeri(_ p: Problema) -> R? {
        guard p.are("izomeri"), p.are("cati|numar"), !p.are("alchen|alchin|optic|geometric|pozitie|alcool") else { return nil }
        let nume = ["metan": 1, "etan": 2, "propan": 3, "butan": 4, "pentan": 5, "hexan": 6, "heptan": 7, "octan": 8, "nonan": 9, "decan": 10]
        let n: Int; if let g = p.g(#"\bc(\d+)h(\d+)\b"#), let c = Int(g[1]), Int(g[2]) == 2 * c + 2 { n = c } else if let g = p.g(#"\b(metan|etan|propan|butan|pentan|hexan|heptan|octan|nonan|decan)(?:ul|ului)?\b"#) { n = nume[g[1]]! } else { return nil }
        let cati = [1, 1, 1, 2, 3, 5, 9, 18, 35, 75]; guard (1...10).contains(n) else { return nil }
        let exemple = [4: "n-butan și izobutan", 5: "n-pentan, izopentan (2-metilbutan) și neopentan (2,2-dimetilpropan)", 6: "n-hexan, 2-metilpentan, 3-metilpentan, 2,2-dimetilbutan și 2,3-dimetilbutan"]
        return R(rezultat: "\(cati[n - 1])", pasi: ["Alcanul C\(n)H\(2 * n + 2), numărând și catena liniară."] + (exemple[n].map { [$0] } ?? []))
    }
    /// Cui poate dona și de la cine poate primi hematii o grupă de sânge: donatorul nu are voie să aducă antigene pe care primitorul nu le are.
    static func grupeSange(_ p: Problema) -> R? {
        guard p.are("sange|hemati|eritrocit|transfuz|grupa"), p.are("\\bprim(?:i|esc|este|i|it|eas)|\\bdon(?:a|ez|eaza|ator)"), !p.are("universal"), p.are("cui|cine|ce grup|care grup|pot|poate"),
              let g = Calcul.gaseste(#"\b(?:[Gg]rupa|[Gg]rupei|[Ss][aâ]nge(?:le)?|[Tt]ip(?:ul)?) (?:de s[aâ]nge )?(AB|A|B|0|O|I{1,3}|IV)(?:\s?([+-]|pozitiv|negativ))?(?![\p{L}\d])"#, p.brut) else { return nil }
        let a = ["0": "", "O": "", "I": "", "II": "A", "III": "B", "IV": "AB"][g[1]] ?? g[1], rh = g[2].isEmpty ? nil : g[2] == "+" || g[2] == "pozitiv", primeste = p.are("\\bprim(?:i|esc|este|it|eas)")
        func incape(_ d: String, _ r: String) -> Bool { d.allSatisfy(r.contains) }
        var l = ["", "A", "B", "AB"].filter { primeste ? incape($0, a) : incape(a, $0) }.map { $0.isEmpty ? "0" : $0 }
        if let rh { l = l.flatMap { x in [true, false].filter { primeste ? rh || !$0 : $0 || !rh }.map { x + ($0 ? " pozitiv" : " negativ") } } }
        let n = a.isEmpty ? "0" : a
        return R(rezultat: (primeste ? "De la: " : "La: ") + l.joined(separator: ", "), pasi: ["Grupa \(n): " + (a.isEmpty ? "hematii fără antigenele A și B" : "hematii cu antigen\(a.count > 1 ? "ele A și B" : "ul \(a)")") + ". Donatorul nu trebuie să aducă un antigen pe care primitorul nu îl are.", rh == nil ? "Pentru hematii. Rh negativ primește doar Rh negativ." : "Pentru hematii.", "La o transfuzie adevărată, spitalul verifică mereu compatibilitatea."])
    }
    /// „12π ≈ 37,699”
    static func cuPi(_ k: Double, _ u: String) -> String { let e = Analiza.exact(k) ?? s(k); return "\(e == "1" ? "" : e)π\(u.isEmpty ? "" : " \(u)") ≈ \(s(k * .pi))\(u.isEmpty ? "" : " \(u)")" }
    static func exactSauNu(_ d: Double, _ u: String) -> String { let e = Analiza.exact(d), z = s(d), c = u.isEmpty ? "" : " \(u)"; return e == nil || e == z || !e!.contains("√") ? z + c : "\(e!)\(c) ≈ \(z)\(c)" }

    // MARK: Geometrie

    static func forme(_ p: Problema) -> R? {
        let vreaV = p.are("volum"), vreaA = p.are(#"\bari[ae]|suprafat"#), vreaP = p.are("perimetr|lungimea (?:cercului|unui cerc)|circumferint"), vreaD = p.are("diagonal"), lat = p.are("lateral"), vreaI = p.are("ipotenuz"), vreaG = p.are("generatoare")
        guard !(vreaV && p.are(#"\b(?:ce|care (?:e|este)|cat (?:e|este)|afla|calculeaza|determina) (?:\w+ )?(?:raza|inaltime\w*|diametru\w*|generatoare\w*|latura|muchia)\b"#)) else { return nil }
        guard vreaV || vreaA || vreaP || vreaD || vreaI || vreaG else { return nil }
        let l = p.m.filter { $0.fel == "lungime" || $0.fel.isEmpty }, sim = l.first { $0.fel == "lungime" }?.simbol ?? "", x = l.map { m in sim.isEmpty || m.fel.isEmpty ? m.n : m.v / (dupaNume[sim]?.3 ?? 1) }
        guard !x.isEmpty, x.allSatisfy({ $0 > 0 }) else { return nil }
        let u2 = sim.isEmpty ? "" : sim + "²", u3 = sim.isEmpty ? "" : sim + "³"
        func v(_ n: String) -> Double? { (p.g(#"(?:\#(n))(?: (?:de|este|e|are|egala? cu|bazei|cercului|sferei))*(?: ?[=:])? ?(\#(N))"#) ?? p.g(#"(\#(N)) ?(?:cm|m|dm|mm|km)? (?:\#(n))"#)).map { nr($0[1]) } }
        let r = v("raza") ?? v("diametrul?|diametru").map { $0 / 2 }, h = v("inaltime\\w*|inalt|adancime\\w*")
        if p.are(#"\bsfer|\bbil[ae]\b|\bmingi?e?\b"#), let r = r ?? (x.count == 1 ? x[0] : nil) {
            return vreaV ? R(rezultat: cuPi(4 * r * r * r / 3, u3), pasi: ["V = 4πr³/3 = 4π · \(s(r))³ / 3"]) : vreaA ? R(rezultat: cuPi(4 * r * r, u2), pasi: ["A = 4πr² = 4π · \(s(r))²"]) : nil
        }
        if p.are(#"\bcon(?:ul|ului|uri)?\b"#), let r = r ?? x.first, let h = h ?? (x.count > 1 ? x[1] : nil) {
            let g = v("generato\\w+") ?? (r * r + h * h).squareRoot()
            if vreaV { return R(rezultat: cuPi(r * r * h / 3, u3), pasi: ["V = πr²h/3 = π · \(s(r))² · \(s(h)) / 3"]) }
            if vreaA { return R(rezultat: cuPi(lat ? r * g : r * (r + g), u2), pasi: ["Generatoarea: g = √(r² + h²) = \(s(g))", lat ? "A laterală = πrg" : "A totală = πr(r + g)"]) }
            return vreaG ? R(rezultat: exactSauNu(g, sim), pasi: ["g = √(r² + h²) = √(\(s(r))² + \(s(h))²)"]) : nil
        }
        if p.are("cilindr"), let r = r ?? x.first, let h = h ?? (x.count > 1 ? x[1] : nil) {
            if vreaV { return R(rezultat: cuPi(r * r * h, u3), pasi: ["V = πr²h = π · \(s(r))² · \(s(h))"]) }
            return vreaA ? R(rezultat: cuPi(lat ? 2 * r * h : 2 * r * (r + h), u2), pasi: [lat ? "A laterală = 2πrh" : "A totală = 2πr(r + h)"]) : nil
        }
        if p.are(#"\bcub(?:ul|ului)?\b"#), x.count == 1 {
            let a = x[0]; if vreaV { return R(rezultat: "\(s(a * a * a))\(u3.isEmpty ? "" : " " + u3)", pasi: ["V = l³ = \(s(a))³"]) }
            if vreaA { return R(rezultat: "\(s((lat ? 4 : 6) * a * a))\(u2.isEmpty ? "" : " " + u2)", pasi: [lat ? "A laterală = 4l²" : "A totală = 6l² = 6 · \(s(a))²"]) }
            return vreaD ? R(rezultat: exactSauNu(a * 3.0.squareRoot(), sim), pasi: ["d = l√3"]) : nil
        }
        if p.are("paralelipiped|cuboid|cutie") || x.count == 3 && vreaV && !p.are("triunghi|piramid|prism"), x.count == 3 {
            if vreaV { return R(rezultat: "\(s(x[0] * x[1] * x[2]))\(u3.isEmpty ? "" : " " + u3)", pasi: ["V = L · l · h = " + x.map { s($0) }.joined(separator: " · ")]) }
            if vreaA { return R(rezultat: "\(s(2 * (x[0] * x[1] + x[1] * x[2] + x[0] * x[2])))\(u2.isEmpty ? "" : " " + u2)", pasi: ["A totală = 2(Ll + lh + Lh)"]) }
            return vreaD ? R(rezultat: exactSauNu((x[0] * x[0] + x[1] * x[1] + x[2] * x[2]).squareRoot(), sim), pasi: ["d = √(L² + l² + h²)"]) : nil
        }
        if p.are("piramid"), vreaV, x.count == 2, p.are("patrulater|patrat"), let h = h ?? x.last, let a = v("latur\\w+(?: bazei)?|muchia(?: bazei)?") ?? x.first { return R(rezultat: "\(s(a * a * h / 3))\(u3.isEmpty ? "" : " " + u3)", pasi: ["V = aria bazei · h / 3 = \(s(a))² · \(s(h)) / 3"]) }
        guard !vreaV else { return nil }
        if p.are(#"\bcerc|\bdisc"#), let r = r ?? (x.count == 1 ? x[0] : nil) {
            if vreaA { return R(rezultat: cuPi(r * r, u2), pasi: ["A = πr² = π · \(s(r))²"]) }
            return vreaP ? R(rezultat: cuPi(2 * r, sim), pasi: ["L = 2πr = 2π · \(s(r))"]) : nil
        }
        if p.are("triunghi") {
            let dr = p.are("dreptunghic|catet"), a = p.are("echilateral")
            if a, let l = x.first, x.count == 1 { return vreaA ? R(rezultat: exactSauNu(l * l * 3.0.squareRoot() / 4, u2), pasi: ["A = l²√3/4"]) : vreaP ? R(rezultat: "\(s(3 * l))\(sim.isEmpty ? "" : " " + sim)", pasi: ["P = 3l"]) : nil }
            if x.count == 3, !dr, x[0] + x[1] > x[2], x[1] + x[2] > x[0], x[0] + x[2] > x[1], h == nil {
                let P = x.reduce(0, +), q = P / 2; if vreaP { return R(rezultat: "\(s(P))\(sim.isEmpty ? "" : " " + sim)", pasi: ["P = a + b + c"]) }
                return vreaA ? R(rezultat: exactSauNu((q * (q - x[0]) * (q - x[1]) * (q - x[2])).squareRoot(), u2), pasi: ["Formula lui Heron: p = \(s(q))", "A = √(p(p − a)(p − b)(p − c))"]) : nil
            }
            if x.count == 2, vreaI { return R(rezultat: exactSauNu((x[0] * x[0] + x[1] * x[1]).squareRoot(), sim), pasi: ["ip² = c₁² + c₂² = \(s(x[0]))² + \(s(x[1]))² = \(s(x[0] * x[0] + x[1] * x[1]))"]) }
            if x.count == 2, dr, vreaP, p.are("catet") { let i = (x[0] * x[0] + x[1] * x[1]).squareRoot(); return R(rezultat: exactSauNu(x[0] + x[1] + i, sim), pasi: ["Ipotenuza: \(exactSauNu(i, sim))", "P = c₁ + c₂ + ip"]) }
            if x.count == 2, vreaA, dr && !p.are("ipotenuz") || p.are("baza|inaltim") { return R(rezultat: "\(s(x[0] * x[1] / 2))\(u2.isEmpty ? "" : " " + u2)", pasi: [dr ? "A = c₁ · c₂ / 2" : "A = b · h / 2"]) }
            return nil
        }
        if vreaI, x.count == 2 { return R(rezultat: exactSauNu((x[0] * x[0] + x[1] * x[1]).squareRoot(), sim), pasi: ["ip² = c₁² + c₂²"]) }
        if p.are("trapez"), x.count == 3, vreaA { return R(rezultat: "\(s((x[0] + x[1]) * x[2] / 2))\(u2.isEmpty ? "" : " " + u2)", pasi: ["A = (B + b) · h / 2 = (\(s(x[0])) + \(s(x[1]))) · \(s(x[2])) / 2"]) }
        if p.are("romb"), x.count == 2, vreaA, vreaD { return R(rezultat: "\(s(x[0] * x[1] / 2))\(u2.isEmpty ? "" : " " + u2)", pasi: ["A = d₁ · d₂ / 2"]) }
        if p.are(#"\bpatrat(?:ul|ului)?\b"#), x.count == 1, !p.are("metri? patrat") {
            let a = x[0]; return vreaA ? R(rezultat: "\(s(a * a))\(u2.isEmpty ? "" : " " + u2)", pasi: ["A = l² = \(s(a))²"]) : vreaP ? R(rezultat: "\(s(4 * a))\(sim.isEmpty ? "" : " " + sim)", pasi: ["P = 4l = 4 · \(s(a))"]) : R(rezultat: exactSauNu(a * 2.0.squareRoot(), sim), pasi: ["d = l√2"])
        }
        if p.are("dreptunghi"), x.count == 2 {
            if vreaA { return R(rezultat: "\(s(x[0] * x[1]))\(u2.isEmpty ? "" : " " + u2)", pasi: ["A = L · l = \(s(x[0])) · \(s(x[1]))"]) }
            return vreaP ? R(rezultat: "\(s(2 * (x[0] + x[1])))\(sim.isEmpty ? "" : " " + sim)", pasi: ["P = 2(L + l) = 2 · (\(s(x[0])) + \(s(x[1])))"]) : R(rezultat: exactSauNu((x[0] * x[0] + x[1] * x[1]).squareRoot(), sim), pasi: ["d = √(L² + l²)"])
        }
        return nil
    }

    // MARK: Algebră

    static func submultimi(_ p: Problema) -> R? {
        guard p.are("submultimi"), p.are("cate|numarul"), let n = p.g(#"(\d+) (?:de )?elemente\W*$"#).map({ nr($0[1]) }) ?? p.g(#"multim\w+ (?:cu|de|are|avand) (\d+)"#).map({ nr($0[1]) }) ?? p.m.map(\.n).max(), n <= 60 else { return nil }
        if let k = p.g(#"submultimi (?:cu|de|avand|formate din) (?:exact |cate )?(\d+|doua|trei|patru)"#).map({ nl($0[1]) }), p.m.count > 1 || k != n { return R(rezultat: Calcul.scrie(comb(n, k)), pasi: ["Combinări de \(s(n)) luate câte \(s(k)) = \(Calcul.scrie(comb(n, k)))"]) }
        return R(rezultat: Calcul.scrie(pow(2, n)), pasi: ["Fiecare element este sau nu în submulțime: 2ⁿ = 2\(Calcul.sus(Int(n)))", "Numărul include mulțimea vidă și mulțimea întreagă."])
    }
    static func divizori(_ p: Problema) -> R? {
        let a = p.are(#"cel mai mare divizor|c\.?m\.?m\.?d\.?c"#), b = p.are(#"cel mai mic multiplu|c\.?m\.?m\.?m\.?c"#); guard a || b else {
            guard p.are(#"cati divizori|divizorii"#), !p.are("comuni"), p.m.count == 1, let n = Int(s(p.m[0].n).replacingOccurrences(of: "\u{202F}", with: "")), n > 0, n <= 1_000_000 else { return nil }
            let d = (1...n).filter { n % $0 == 0 }; guard d.count <= 60 else { return R(rezultat: "\(d.count) divizori naturali", pasi: []) }
            return R(rezultat: "\(d.count) divizori naturali", pasi: [d.map(String.init).joined(separator: ", ")])
        }
        let v = p.m.compactMap { $0.n == $0.n.rounded() && $0.n >= 1 && $0.n < 1e9 ? Int($0.n) : nil }; guard v.count >= 2, v.count == p.m.count else { return nil }
        let d = v.reduce(0, Calcul.cmmdc); var m = v[0]; for x in v.dropFirst() { let r = (m / Calcul.cmmdc(m, x)).multipliedReportingOverflow(by: x); guard !r.overflow else { return nil }; m = r.partialValue }
        func desc(_ n: Int) -> String { var n = n, r: [String] = []; while n > 1 { let q = Calcul.divizor(n) ?? n; r.append("\(q)"); n /= q }; return r.isEmpty ? "1" : r.joined(separator: "·") }
        return R(rezultat: a && b ? "Cmmdc = \(d), cmmmc = \(m)" : a ? "\(d)" : "\(m)", pasi: v.map { "\($0) = \(desc($0))" } + (a ? ["Factorii comuni: \(d) = \(desc(d))"] : []) + (b ? ["Toți factorii, la puterea cea mai mare: \(m)"] : []))
    }
    static func progresie(_ p: Problema) -> R? {
        guard p.are("progresi|sirul"), !p.are("ce este|ce e |defin") else { return nil }
        let geo = p.are("geometric"); guard geo || p.are("aritmetic|progresi") else { return nil }
        let lista = p.g(#"(-?\d+(?:[.,]\d+)?)\s*[,;]\s*(-?\d+(?:[.,]\d+)?)\s*[,;]\s*(-?\d+(?:[.,]\d+)?)"#).map { [$0[1], $0[2], $0[3]].map(nr) }
        let a1 = lista?[0] ?? p.g(#"a_?1 ?= ?(-?\#(N))|prim\w+ termen\D{0,8}(-?\#(N))"#).map { nr($0[1] + $0[2]) }, r = lista.map { geo ? $0[1] / $0[0] : $0[1] - $0[0] } ?? p.g(#"rati\w+\D{0,8}(-?\#(N))|\b[rq] ?= ?(-?\#(N))"#).map { nr($0[1] + $0[2]) }
        guard let a1, let r else { return nil }; if let l = lista, geo ? abs(l[2] - l[1] * r) > 1e-9 : abs(l[2] - l[1] - r) > 1e-9 { return nil }
        guard let n = (p.g(#"prim\w+ (\d+)(?: de)? termeni"#) ?? p.g(#"\ba_?(\d{2,}|[2-9])\b(?! ?=)"#) ?? p.g(#"al (\d+)-?lea"#) ?? p.g(#"termenul (?:de pe pozitia |cu numarul )?(\d+)"#)).map({ nr($0[1]) }), n >= 1 else { return nil }
        let an = geo ? a1 * pow(r, n - 1) : a1 + (n - 1) * r
        if p.are("suma") { let S = geo ? (r == 1 ? a1 * n : a1 * (pow(r, n) - 1) / (r - 1)) : n * (a1 + an) / 2
            return R(rezultat: "S = \(Calcul.scrie(S))", pasi: geo ? ["a₁ = \(s(a1)), q = \(s(r))", "S = a₁(qⁿ − 1)/(q − 1)"] : ["a₁ = \(s(a1)), r = \(s(r)), aₙ = \(s(an))", "S = n(a₁ + aₙ)/2 = \(s(n)) · (\(s(a1)) + \(s(an))) / 2"]) }
        return R(rezultat: Calcul.scrie(an), pasi: [geo ? "aₙ = a₁ · qⁿ⁻¹ = \(s(a1)) · \(s(r))\(Calcul.sus(Int(n) - 1))" : "aₙ = a₁ + (n − 1) · r = \(s(a1)) + \(s(n - 1)) · \(s(r))"])
    }
    static func polinom(_ p: Problema) -> R? {
        guard let g = p.g(#"(?<!catul si )restul impartirii(?: polinomului)?(?: (?:f|p) ?(?:\(x\))? ?=)?(?: lui)?\s+(.+?) (?:la|prin) \(?x ?([+\-]) ?(\#(N))\)?"#), let (e, v) = Analiza.citeste(Calcul.expresie(g[1])), v != nil || e.areX else { return nil }
        let a = (g[2] == "-" ? 1 : -1) * nr(g[3]), r = e.val(a); guard r.isFinite else { return nil }
        return R(rezultat: Analiza.valoare(r), pasi: ["Teorema restului: restul împărțirii la x − a este f(a)", "f(\(s(a))) = \(Analiza.valoare(r))"])
    }
    static func dreapta(_ p: Problema) -> R? {
        let v = toateGrupurile(#"\(\s*(-?\#(N))\s*[,;]\s*(-?\#(N))\s*\)"#, p.t).map { (nr($0[1]), nr($0[2])) }; guard v.count == 2 else { return nil }
        let (a, b) = (v[0], v[1]), dx = b.0 - a.0, dy = b.1 - a.1
        if p.are("mijloc") { return R(rezultat: "(\(s((a.0 + b.0) / 2)); \(s((a.1 + b.1) / 2)))", pasi: ["M = ((x₁ + x₂)/2; (y₁ + y₂)/2)"]) }
        guard p.are("dreapt|dreptei|panta"), dx != 0 || dy != 0 else { return nil }
        if dx == 0 { return R(rezultat: "x = \(s(a.0))", pasi: ["Punctele au aceeași abscisă: dreapta este verticală."]) }
        let m = dy / dx, n = a.1 - m * a.0; func c(_ d: Double) -> String { Analiza.exact(d) ?? s(d) }
        if p.are("panta"), !p.are("ecuati") { return R(rezultat: "m = \(c(m))", pasi: ["m = (y₂ − y₁)/(x₂ − x₁) = \(s(dy))/\(s(dx))"]) }
        let mx = m == 0 ? "" : m == 1 ? "x" : m == -1 ? "−x" : c(m).contains("/") ? "(\(c(m)))x" : c(m) + "x", ec = mx.isEmpty ? c(n) : n == 0 ? mx : mx + (n > 0 ? " + " : " − ") + c(abs(n))
        return R(rezultat: "y = \(ec)", pasi: ["Panta: m = (y₂ − y₁)/(x₂ − x₁) = \(s(dy))/\(s(dx)) = \(c(m))", "y − y₁ = m(x − x₁)"])
    }
    static func matrice(_ p: Problema) -> R? {
        guard p.are("valori\\w* propri|invers|polinom\\w* caracteristic|urma"), p.are("matric") else { return nil }
        let v = toateGrupurile(#"[(\[]\s*(-?\#(N))\s*[,; ]\s*(-?\#(N))\s*[)\]]"#, p.t.replacingOccurrences(of: #"\(\s*(-?\d+)\s*[,;]\s*(-?\d+)\s*;\s*(-?\d+)\s*[,;]\s*(-?\d+)\s*\)"#, with: "($1,$2),($3,$4)", options: .regularExpression)).map { [nr($0[1]), nr($0[2])] }; guard v.count == 2 else { return nil }
        let (a, b, c, d) = (v[0][0], v[0][1], v[1][0], v[1][1]), tr = a + d, det = a * d - b * c
        if p.are("propri|caracteristic") {
            let D = tr * tr - 4 * det, pas = ["λ² − (urma)λ + det = 0", "Urma = \(s(tr)), det = \(s(det)), deci λ² − \(s(tr))λ + \(s(det)) = 0"]
            if D < 0 { return R(rezultat: "λ = \(s(tr / 2)) ± \(s((-D).squareRoot() / 2))i", pasi: pas) }
            let x = (tr + D.squareRoot()) / 2, y = (tr - D.squareRoot()) / 2; return R(rezultat: "λ₁ = \(Analiza.valoare(x)), λ₂ = \(Analiza.valoare(y))", pasi: pas)
        }
        if p.are("urma") { return R(rezultat: s(tr), pasi: ["Suma elementelor de pe diagonala principală"]) }
        guard det != 0 else { return R(rezultat: "Nu are inversă", pasi: ["Determinantul este 0."]) }
        func f(_ x: Double) -> String { Analiza.exact(x / det) ?? s(x / det) }
        return R(rezultat: "A⁻¹ = (\(f(d)), \(f(-b)); \(f(-c)), \(f(a)))", pasi: ["det A = \(s(det))", "A⁻¹ = (1/det A) · (d, −b; −c, a)"])
    }
    static func modulComplex(_ p: Problema) -> R? {
        guard p.are("modul"), let g = p.g(#"(-?\#(N)|)\s*([+\-])\s*(\#(N)|)\s*\*?\s*i\b"#) else { return nil }
        let a = g[1].isEmpty ? 0 : nr(g[1]), b = g[3].isEmpty ? 1 : nr(g[3]); return R(rezultat: Analiza.valoare((a * a + b * b).squareRoot()), pasi: ["|a + bi| = √(a² + b²) = √(\(s(a * a)) + \(s(b * b)))"])
    }
    static func compara(_ p: Problema) -> R? {
        guard let g = p.g(#"(?:care|ce)\D{0,20}(?:e|este)?\s*mai (mare|mic\w*)\W+(?:numar\w*|dintre|intre|:)?\s*([\d(√][^a-z]*?|radical din \d+|sqrt.*?) (?:sau|si|ori) ([\d(√][^a-z?]*|radical din \d+)\W*$"#) else { return nil }
        func v(_ x: String) -> Double? { Analiza.citeste(Calcul.expresie(x.trimmingCharacters(in: .whitespaces))).flatMap { $0.0.areX ? nil : $0.0.val(0) } }
        guard let a = v(g[2]), let b = v(g[3]), a.isFinite, b.isFinite else { return nil }; let x = g[2].trimmingCharacters(in: .whitespaces), y = g[3].trimmingCharacters(in: .whitespaces)
        if a == b { return R(rezultat: "Sunt egale", pasi: ["\(x) = \(y) = \(s(a))"]) }
        return R(rezultat: (a > b) == (g[1] == "mare") ? x : y, pasi: ["\(x) ≈ \(s(a, 4)), \(y) ≈ \(s(b, 4))"])
    }

    // MARK: Informatică

    static func bazaNumeratie(_ p: Problema) -> R? {
        let B = #"(baza \d+|binar|octal|zecimal|hexazecimal|hexa)"#
        if let g = Calcul.gaseste(#"\b([0-9A-Fa-f]+) ?(?:din |in |scris in )?\#(B)\b.*?\b(?:in|la) \#(B)"#, p.t), let r = Calcul.baze("\(g[1]) din \(g[2]) in \(g[3])") { return r }
        if let g = Calcul.gaseste(#"\b(?:in )?\#(B)\D{0,10} ([01]+|[0-9a-f]*\d[0-9a-f]*)\b.*?\b(?:in|la) \#(B)"#, p.t), let r = Calcul.baze("\(g[2]) din \(g[1]) in \(g[3])") { return r }
        if let g = p.g(#"\b(\d+)\b\D{0,24}?\b(?:in|la) \#(B)\W*$"#) ?? p.g(#"(?:in|la) \#(B)\D{0,24}\b(\d+)\W*$"#).map({ [$0[0], $0[2], $0[1]] }), !p.are("din baza"), let r = Calcul.baze("\(g[1]) in \(g[2])") { return r }
        if p.are("cate (?:valori|numere|combinatii|coduri|culori|adrese)"), let n = p.g(#"(\d+) (?:de )?bi[tț]i"#).map({ nr($0[1]) }), n <= 128 { return R(rezultat: n <= 62 ? Calcul.scrie(Double(1 << Int(n))) : "2\(Calcul.sus(Int(n))) ≈ \(Calcul.scrie(pow(2, n)))", pasi: ["Fiecare bit are 2 valori: 2\(Calcul.sus(Int(n)))"]) }
        return nil
    }
    static func grafuri(_ p: Problema) -> R? {
        guard let n = p.g(#"(\d+) (?:de )?(?:noduri|varfuri)"#).map({ nr($0[1]) }), n >= 1 else { return nil }
        if p.are("complet"), p.are("graf"), p.are("muchii") { return R(rezultat: s(n * (n - 1) / 2), pasi: ["n(n − 1)/2 = \(s(n)) · \(s(n - 1)) / 2"]) }
        if p.are("arbore"), p.are("cate muchii|numarul de muchii") { return R(rezultat: "\(s(n - 1)) muchii", pasi: ["Un arbore cu n noduri are n − 1 muchii: \(s(n)) − 1 = \(s(n - 1))."]) }
        if p.are("cate grafuri neorientate"), n <= 20 { let m = n * (n - 1) / 2; return R(rezultat: "2\(Calcul.sus(Int(m)))" + (m <= 50 ? " = \(Calcul.scrie(pow(2, m)))" : ""), pasi: ["Fiecare dintre cele n(n − 1)/2 = \(s(m)) muchii poate să existe sau nu."]) }
        return nil
    }
    static func program(_ p: Problema) -> R? {
        guard p.are("print|cout"), let x = MiniProgram.ruleaza(p.brut) else { return nil }
        return R(rezultat: x.iesire, pasi: x.pasi)
    }

    // MARK: Fizică și chimie

    static let densitati: [(String, Double)] = [("mercur", 13600), ("apa de mare", 1025), ("apa sarata", 1025), ("ulei", 900), ("benzin", 750), ("alcool", 790), ("petrol", 800), ("apa", 1000), ("apei", 1000), ("lac", 1000), ("bazin", 1000), ("piscin", 1000), ("mare", 1025)]
    static func presiune(_ p: Problema) -> R? {
        guard p.are("presiun") else { return nil }
        if let f = p.una("forță") ?? p.una("masă").map({ Marime(n: $0.v * p.grav.0, fel: "forță", simbol: "N", factor: 1, loc: 0, cuvant: "") }), let a = p.una("arie") { let x = f.v / a.v; return R(rezultat: "\(s(x)) Pa", pasi: ["p = F / S = \(s(f.v)) N / \(Calcul.scrie(a.v)) m²"] + (x >= 1000 ? ["= \(s(x / 1000)) kPa"] : [])) }
        guard let h = p.una("lungime"), let d = p.g(#"densitat\w+\D{0,10}(\#(N))"#).map({ nr($0[1]) }) ?? densitati.first(where: { p.t.contains($0.0) })?.1 else { return nil }
        let (g, nume) = p.grav, x = d * g * h.v
        return R(rezultat: "≈ \(s(x / 1000, 2)) kPa", pasi: ["p = ρ·g·h = \(s(d)) · \(s(g)) · \(s(h.v)), cu \(nume)", "Este presiunea lichidului; cu cea atmosferică: \(s((x + 101325) / 1000, 1)) kPa."])
    }
    static func unde(_ p: Problema) -> R? {
        guard let fr = p.g(#"(\#(N)) ?(khz|mhz|ghz|hz)\b"#).map({ nr($0[1]) * ["hz": 1, "khz": 1e3, "mhz": 1e6, "ghz": 1e9][$0[2]]! }), fr > 0 else {
            guard p.are("frecvent"), let l = p.una("lungime"), let v = p.una("viteză"), p.are("unda|unde") else { return nil }; return R(rezultat: "\(s(v.v / l.v)) Hz", pasi: ["ν = v / λ = \(s(v.v)) / \(s(l.v))"])
        }
        if p.are("lungime\\w* de unda|lungimea undei") {
            let v = p.una("viteză")?.v ?? (p.are("sunet|aer") ? 340 : p.are("radio|lumin|electromagnet|wi-?fi|\\bfm\\b") ? 299_792_458 : nil); guard let v else { return nil }
            return R(rezultat: "\(s(v / fr)) m", pasi: ["λ = v / ν = \(s(v)) / \(s(fr))"])
        }
        if p.are("perioad") { return R(rezultat: "\(s(1 / fr)) s", pasi: ["T = 1 / ν = 1 / \(s(fr))"]) }
        if p.are("vitez"), let l = p.una("lungime") { return R(rezultat: "\(s(l.v * fr)) m/s", pasi: ["v = λ · ν = \(s(l.v)) · \(s(fr))"]) }
        return nil
    }
    static func mecanica(_ p: Problema) -> R? {
        let F = p.una("forță"), d = p.una("lungime"), t = p.una("timp"), m = p.una("masă"), v = p.toate("viteză")
        if p.are("lucrul? mecanic"), let F, let d { return R(rezultat: "\(s(F.v * d.v)) J", pasi: ["L = F · d = \(s(F.v)) · \(s(d.v))"]) }
        if p.are("\\bputere"), let e = p.una("energie"), let t { return R(rezultat: "\(s(e.v / t.v)) W", pasi: ["P = L / t = \(s(e.v)) / \(s(t.v))"]) }
        if p.are("\\bputere"), let u = p.una("tensiune"), let i = p.una("curent") { return R(rezultat: "\(s(u.v * i.v)) W", pasi: ["P = U · I = \(s(u.v)) · \(s(i.v))"]) }
        if p.are("greutat"), let m, !p.are("pe luna de|slab|kilogram") { let (g, nume) = p.are("pe luna\\b") ? (1.62, "g = 1,62 m/s² pe Lună") : p.are("pe marte") ? (3.71, "g = 3,71 m/s² pe Marte") : p.grav; return R(rezultat: "G = \(s(m.v * g)) N", pasi: ["G = m · g = \(s(m.v)) · \(s(g)), cu \(nume)"]) }
        if p.are("\\bimpuls"), let m, let x = v.first { return R(rezultat: "\(s(m.v * x.v)) kg·m/s", pasi: ["p = m · v = \(s(m.v)) · \(s(x.v))"]) }
        if p.are("densitat"), let m, let V = p.una("volum") { let r = m.v / V.v; return R(rezultat: "\(s(r * 1000)) kg/m³ = \(s(r)) g/cm³", pasi: ["ρ = m / V = \(s(m.v)) kg / \(Calcul.scrie(V.v / 1000)) m³"]) }
        if p.are("accelerati\\w+"), let t, let x = v.first ?? p.g(#"de la (?:0|\#(N)) la (\#(N)) ?km"#).map({ Marime(n: nr($0[1]), fel: "viteză", simbol: "km/h", factor: 1 / 3.6, loc: 0, cuvant: "") }) {
            let v0 = v.count > 1 ? v[0].v : p.g(#"de la (\#(N)) (?:km/h |m/s )?la"#).map { nr($0[1]) * x.factor } ?? 0, v1 = v.count > 1 ? v[1].v : x.v
            return R(rezultat: "a = \(s((v1 - v0) / t.v)) m/s²", pasi: ["a = Δv / Δt = (\(s(v1)) − \(s(v0))) / \(s(t.v))"])
        }
        return nil
    }
    static let calduri: [(String, Double)] = [("apa", 4186), ("apei", 4186), ("alumini", 900), ("fier", 450), ("cupru", 385), ("plumb", 130), ("gheat", 2100), ("ulei", 2000)]
    static func caldura(_ p: Problema) -> R? {
        guard p.are("cald|energi\\w+|incalz"), p.are("incalz|races|temperatur|grade"), !p.are("amestec"), let m = p.una("masă")?.v ?? (p.are("\\bap[ae]") ? p.una("volum")?.v : nil), let c = calduri.first(where: { p.t.contains($0.0) }) else { return nil }
        let g = p.m.filter { ["grade", "unghi", "temperatură"].contains($0.fel) }.map(\.n), l = p.g(#"de la (\#(N)) ?(?:°c|grade|°)?(?: c)? ?(?:la|pana la) (\#(N))"#).map { [nr($0[1]), nr($0[2])] } ?? g
        let dt = l.count >= 2 ? abs(l[1] - l[0]) : p.g(#"cu (\#(N)) ?(?:°|grade)"#).map { nr($0[1]) } ?? .nan; guard dt.isFinite, dt > 0 else { return nil }
        let Q = m * c.1 * dt; return R(rezultat: Q >= 1000 ? "≈ \(s(Q / 1000)) kJ" : "≈ \(s(Q)) J", pasi: ["Q = m·c·Δt = \(s(m)) · \(s(c.1)) · \(s(dt)) = \(s(Q)) J"])
    }
    static func concentratie(_ p: Problema) -> R? {
        guard p.are("concentrat|solutie|saramur"), !p.are("amestec|molar|\\bph\\b|dilu") else { return nil }
        let m = p.toate("masă"), c = p.una("procent")
        if let c, m.count == 1, p.are(#"cat[ae]?\b"#), p.are("solutie") { let x = m[0].n * c.v
            if p.are(#"\#(N) ?(?:g|kg|grame) (?:de )?solutie|solutie\D{0,20}\#(N) ?(?:g|kg)"#) { return R(rezultat: "\(s(x)) \(m[0].simbol) de substanță și \(s(m[0].n - x)) \(m[0].simbol) de apă", pasi: ["md = c · ms / 100 = \(s(c.n)) · \(s(m[0].n)) / 100 = \(s(x)) \(m[0].simbol)"]) }
            return nil }
        guard c == nil, m.count == 2, p.are("concentrat|procent") else { return nil }
        let inSolutie = p.are(#"\#(N) ?(?:g|kg|grame) (?:de )?solutie|solutie (?:de|cu masa) (?:de )?\#(N)"#), a = p.are(#"\#(N) ?(?:g|kg|grame) (?:de )?(?:apa|solutie)\D+\#(N)"#) ? (m[1].v, m[0].v) : (m[0].v, m[1].v)
        let ms = inSolutie ? a.1 : a.0 + a.1; guard ms > a.0 else { return nil }
        return R(rezultat: "\(s(a.0 / ms * 100, 2))%", pasi: [inSolutie ? "Masa soluției: \(s(ms * 1000)) g" : "Masa soluției: \(s(a.0 * 1000)) + \(s(a.1 * 1000)) = \(s(ms * 1000)) g", "c = md · 100 / ms = \(s(a.0 * 1000)) · 100 / \(s(ms * 1000))"])
    }
    /// Mărimile fizice cu unitatea lor din Sistemul Internațional și aparatul cu care se măsoară.
    static let marimi: [(nume: String, scris: String, unitate: String, aparat: String)] = """
    fort|Forța|newton (N), 1 N = 1 kg·m/s²|dinamometrul;greutat|Greutatea|newton (N)|dinamometrul;lucru|Lucrul mecanic|joule (J)|;energi|Energia|joule (J)|;caldur|Căldura|joule (J)|calorimetrul;puter|Puterea|watt (W), 1 W = 1 J/s|wattmetrul;presiun|Presiunea|pascal (Pa), 1 Pa = 1 N/m²|manometrul (la gaze și lichide) sau barometrul (la atmosferă);tensiun|Tensiunea electrică|volt (V)|voltmetrul, legat în paralel;intensitat|Intensitatea curentului electric|amper (A)|ampermetrul, legat în serie;rezisten|Rezistența electrică|ohm (Ω)|ohmmetrul;sarcin|Sarcina electrică|coulomb (C)|electrometrul;temperatur|Temperatura|kelvin (K), iar în viața de zi cu zi, gradul Celsius (°C)|termometrul;mas|Masa|kilogram (kg)|balanța;lungim|Lungimea|metru (m)|rigla sau ruleta;timp|Timpul|secundă (s)|ceasul sau cronometrul;durat|Durata|secundă (s)|cronometrul;vitez|Viteza|metru pe secundă (m/s)|vitezometrul;acceler|Accelerația|metru pe secundă la pătrat (m/s²)|accelerometrul;densitat|Densitatea|kilogram pe metru cub (kg/m³)|densimetrul (la lichide);volum|Volumul|metru cub (m³)|cilindrul gradat (la lichide);ari|Aria|metru pătrat (m²)|;suprafat|Suprafața|metru pătrat (m²)|;frecvent|Frecvența|hertz (Hz)|frecvențmetrul;perioad|Perioada|secundă (s)|cronometrul;capacitat|Capacitatea electrică|farad (F)|;flux|Fluxul magnetic|weber (Wb)|;inductant|Inductanța|henry (H)|;inductie|Inducția magnetică|tesla (T)|teslametrul;cantitatea de substant|Cantitatea de substanță|mol (mol)|;concentratia molar|Concentrația molară|mol pe litru (mol/l)|;impuls|Impulsul|kilogram-metru pe secundă (kg·m/s)|;moment|Momentul forței|newton-metru (N·m)|;radioactivit|Activitatea unei surse radioactive|becquerel (Bq)|contorul Geiger;convergent|Convergența unei lentile|dioptrie (δ)|;umiditat|Umiditatea aerului|procente (%)|higrometrul;sunet|Nivelul sunetului|decibel (dB)|sonometrul
    """.split(separator: ";").map { r in let c = r.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "|"); return c.count == 4 ? (c[0], c[1], c[2], c[3]) : nil }.reduce(into: []) { a, x in if let x { a.append(x) } }
    static func unitateDe(_ p: Problema) -> R? {
        guard !p.t.contains(where: \.isNumber), let g = p.g(#"\bunitat\w* de masura (?:a |al |pentru |la |din si a |in si a )?(?:lui )?(.+?)\W*$"#) ?? p.g(#"\bin ce (?:unitate |unitati )?(?:se )?(?:masoar\w*|exprim\w*)(?: este| e)? (.+?)\W*$"#) ?? p.g(#"\bcu ce (?:(?:aparat |instrument )(?:se )?(?:masoar\w* |masuram )?|(?:se )?(?:masoar\w*|masuram) )(.+?)\W*$"#) ?? p.g(#"\bce unitate de masura are (.+?)\W*$"#) else { return nil }
        let w = " " + g[1].replacingOccurrences(of: #"\bin (?:si|sistemul international)\b"#, with: "", options: .regularExpression)
        guard let m = marimi.filter({ w.contains(" " + $0.nume) }).max(by: { $0.nume.count < $1.nume.count }), w.split(separator: " ").count <= 4 else { return nil }
        if p.are(#"\bcu ce\b"#) { return m.aparat.isEmpty ? nil : R(rezultat: "Cu \(m.aparat)", pasi: ["\(m.scris) se măsoară în \(m.unitate)."]) }
        return R(rezultat: m.unitate.prefix(1).uppercased() + m.unitate.dropFirst(), pasi: ["\(m.scris) se măsoară în \(m.unitate)."] + (m.aparat.isEmpty ? [] : ["Aparatul: \(m.aparat)."]))
    }
    /// Simbolurile și numele elementelor, în ordinea numărului atomic.
    static let elemente: [(String, String)] = """
    H hidrogen,He heliu,Li litiu,Be beriliu,B bor,C carbon,N azot,O oxigen,F fluor,Ne neon,Na sodiu,Mg magneziu,Al aluminiu,Si siliciu,P fosfor,S sulf,Cl clor,Ar argon,K potasiu,Ca calciu,Sc scandiu,Ti titan,V vanadiu,Cr crom,Mn mangan,Fe fier,Co cobalt,Ni nichel,Cu cupru,Zn zinc,Ga galiu,Ge germaniu,As arsen,Se seleniu,Br brom,Kr kripton,Rb rubidiu,Sr stronțiu,Y ytriu,Zr zirconiu,Nb niobiu,Mo molibden,Tc tehnețiu,Ru ruteniu,Rh rodiu,Pd paladiu,Ag argint,Cd cadmiu,In indiu,Sn staniu,Sb stibiu,Te telur,I iod,Xe xenon,Cs cesiu,Ba bariu,La lantan,Ce ceriu,Pr praseodim,Nd neodim,Pm prometiu,Sm samariu,Eu europiu,Gd gadoliniu,Tb terbiu,Dy disprosiu,Ho holmiu,Er erbiu,Tm tuliu,Yb yterbiu,Lu lutețiu,Hf hafniu,Ta tantal,W wolfram,Re reniu,Os osmiu,Ir iridiu,Pt platină,Au aur,Hg mercur,Tl taliu,Pb plumb,Bi bismut,Po poloniu,At astatin,Rn radon,Fr franciu,Ra radiu,Ac actiniu,Th toriu,Pa protactiniu,U uraniu,Np neptuniu,Pu plutoniu,Am americiu,Cm curiu,Bk berkeliu,Cf californiu,Es einsteiniu,Fm fermiu,Md mendeleviu,No nobeliu,Lr lawrenciu,Rf rutherfordiu,Db dubniu,Sg seaborgiu,Bh bohriu,Hs hassiu,Mt meitneriu,Ds darmstadtiu,Rg roentgeniu,Cn coperniciu,Nh nihoniu,Fl fleroviu,Mc moscoviu,Lv livermoriu,Ts tennessin,Og oganesson
    """.split(separator: ",").map { let a = $0.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " "); return (String(a[0]), String(a[1])) }
    static func element(_ p: Problema) -> R? {
        func fisa(_ i: Int) -> String { "\(elemente[i].1.capitalized) (\(elemente[i].0))" }
        if p.are("element|atom"), let g = p.g(#"(?:numar\w* atomic|\bz)\D{0,8}(\d+)|(\d+) (?:de )?protoni"#), let z = Int(g[1] + g[2]), (1...118).contains(z) { return R(rezultat: fisa(z - 1), pasi: ["Z = \(z) înseamnă \(z) protoni în nucleu."]) }
        let cere = p.are(#"numar\w* atomic|cati (?:protoni|electroni)"#) && !p.are("strat|valent|cedeaz|primes|pierd|ion|izotop"), simbol = p.are("simbol\\w* chimic|ce simbol|simbolul"); guard cere || simbol && p.are("chimi|element|metal|gaz") || p.are("ce element (?:chimic|are|este|e|are simbol)") else { return nil }
        let c = Set(Text.cuvinte(p.brut).map(Text.radacina)), sim = p.brut.split(whereSeparator: { !$0.isLetter }).map(String.init)
        if let i = elemente.firstIndex(where: { c.contains(Text.radacina(Text.faraDiacritice($0.1))) }) ?? elemente.firstIndex(where: { e in e.0.count > 1 && sim.contains(e.0) }) ?? (p.are("simbol") ? elemente.firstIndex { e in sim.dropFirst().contains(e.0) } : nil) {
            return cere ? R(rezultat: "Z = \(i + 1)", pasi: ["\(fisa(i)): \(i + 1) protoni în nucleu și \(i + 1) electroni în atomul neutru"]) : R(rezultat: fisa(i), pasi: ["Numărul atomic Z = \(i + 1)"])
        }
        return nil
    }
}

/// Un singur `print(...)` din Python sau `cout << ...` din C++: numere, texte, liste și câteva funcții. Orice altceva întoarce nil.
struct MiniProgram {
    indirect enum V: Equatable { case i(Int), d(Double), t(String), b(Bool), l([V]) }
    struct Nu: Error {}
    var c: [Character], k = 0, cpp: Bool, pasi: [String] = []
    var nume: [String: Int] = [:], valori: [V] = []   // două nume pot arăta spre aceeași listă („b = a”)
    var intregi: Set<String> = []                     // variabile C++ declarate int: păstrează doar partea întreagă

    /// `int x = 7`, `a = [1, 2]`, `b = a`, `x += 3`, `x++`, `b.append(3)`: instrucțiunile dinaintea afișării.
    mutating func instructiuni(_ t: String) throws {
        for r in t.split(whereSeparator: { $0 == ";" || $0 == "\n" }).map({ $0.trimmingCharacters(in: .whitespaces) }) where !r.isEmpty {
            if r.range(of: #"^(?:#include.*|using namespace std|int main\(\)\s*\{?|import .*|from .*)$"#, options: .regularExpression) != nil { continue }
            if let g = Calcul.gaseste(#"^([A-Za-z_]\w*)\s*(\+\+|--)$|^(\+\+|--)([A-Za-z_]\w*)$"#, r), cpp { let n = g[1] + g[4]; guard let i = nume[n] else { throw Nu() }; valori[i] = .i(try intreg(valori[i]) + ((g[2] + g[3]).hasPrefix("+") ? 1 : -1)); continue }
            if let g = Calcul.gaseste(#"^([A-Za-z_]\w*)\.(append|pop|sort|reverse|extend|insert|remove|clear)\((.*)\)$"#, r), !cpp {
                guard let i = nume[g[1]], case .l(var l) = valori[i] else { throw Nu() }
                func arg() throws -> [V] { var m = self; m.c = Array(g[3] + ")"); m.k = 0; let a = try m.lista(")"); guard m.gata else { throw Nu() }; return a }
                let a = try arg()
                switch g[2] {
                case "append": guard a.count == 1 else { throw Nu() }; l.append(a[0])
                case "extend": guard a.count == 1, case .l(let x) = a[0] else { throw Nu() }; l += x
                case "pop": guard !l.isEmpty else { throw Nu() }; if let x = a.first { var j = try intreg(x); if j < 0 { j += l.count }; guard l.indices.contains(j) else { throw Nu() }; l.remove(at: j) } else { l.removeLast() }
                case "insert": guard a.count == 2 else { throw Nu() }; let j = try intreg(a[0]); l.insert(a[1], at: min(max(j < 0 ? j + l.count : j, 0), l.count))
                case "remove": guard let x = a.first, let j = l.firstIndex(of: x) else { throw Nu() }; l.remove(at: j)
                case "clear": l = []
                case "reverse": l.reverse()
                default: let n = try l.map(numar); l = zip(l, n).sorted { $0.1 < $1.1 }.map(\.0)
                }
                valori[i] = .l(l); continue
            }
            // `b[0] = 9`: se schimbă un element, deci și în celelalte nume ale aceleiași liste
            if let g = Calcul.gaseste(#"^([A-Za-z_]\w*)\[([^\]]+)\]\s*=(?!=)\s*(.+)$"#, r), !cpp {
                guard let i = nume[g[1]], case .l(var l) = valori[i] else { throw Nu() }
                func val(_ x: String) throws -> V { var m = self; m.c = Array(x); m.k = 0; let v = try m.sau(); guard m.gata else { throw Nu() }; return v }
                var j = try intreg(try val(g[2])); if j < 0 { j += l.count }; guard l.indices.contains(j) else { throw Nu() }
                l[j] = try val(g[3]); valori[i] = .l(l); continue
            }
            guard let g = Calcul.gaseste(cpp ? #"^(?:(int|long long|long|double|float|bool|string|auto) )?\s*([A-Za-z_]\w*)\s*([-+*/%]?)=(?!=)\s*(.+)$"# : #"^()([A-Za-z_]\w*)\s*(\+|-|\*\*|\*|//|/|%)?=(?!=)\s*(.+)$"#, r) else { throw Nu() }
            // „int a = 3, b = 4”
            if cpp, !g[1].isEmpty, let v = g[4].range(of: #",\s*(?=[A-Za-z_]\w*\s*=)"#, options: .regularExpression) { try instructiuni("\(g[1]) \(g[2]) = \(g[4][..<v.lowerBound]);\(g[1]) \(g[4][v.upperBound...])"); continue }
            // „b = a”: același obiect, nu o copie
            if !cpp, g[3].isEmpty, let i = nume[g[4].trimmingCharacters(in: .whitespaces)] { if case .l = valori[i] { nume[g[2]] = i; continue } }
            var m = self; m.c = Array(g[3].isEmpty ? g[4] : "\(g[2]) \(g[3]) (\(g[4]))"); m.k = 0; var v = try m.sau(); guard m.gata else { throw Nu() }
            if g[1] == "int" || g[1].hasPrefix("long") { intregi.insert(g[2]) }
            if intregi.contains(g[2]) { v = .i(Int(try numar(v))) } else if ["double", "float"].contains(g[1]) { v = .d(try numar(v)) }
            if !g[3].isEmpty, let i = nume[g[2]], case .l = valori[i] { valori[i] = v } else if cpp, let i = nume[g[2]] { valori[i] = v } else { nume[g[2]] = valori.count; valori.append(v) }
        }
    }
    static let explicatii = (liste: "„b = a” nu copiază lista: ambele nume arată spre aceeași listă.", text: "Textele se scriu fără ghilimele; „*” le repetă, „+” le lipește.")

    static func ruleaza(_ q: String) -> (iesire: String, pasi: [String])? {
        let t = q.replacingOccurrences(of: "“", with: "\"").replacingOccurrences(of: "”", with: "\"").replacingOccurrences(of: "„", with: "\"").replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")
        guard !t.contains("for"), !t.contains("while"), !t.contains("def ") else { return nil }
        // ce e înaintea codului („În Python:”, „Ce afișează”) nu face parte din program
        func cod(_ x: Substring, _ cpp: Bool) -> String { let y = String(x); guard let i = y.range(of: cpp ? #"(?:int|long|double|float|bool|string|auto|#include|using)\s+[A-Za-z_<]"# : #"(?<![\w.])[A-Za-z_]\w*\s*(?:[-+*/%]|//|\*\*)?=(?!=)"#, options: .regularExpression) else { return "" }; return String(y[i.lowerBound...]) }
        if let r = t.range(of: "print(") {
            var m = MiniProgram(c: [], cpp: false); let i = cod(t[..<r.lowerBound], false); guard (try? m.instructiuni(i)) != nil else { return nil }
            m.c = Array(t[r.upperBound...]); guard let a = try? m.lista(")") else { return nil }
            let comune = Dictionary(grouping: m.nume, by: \.value).contains { $0.value.count > 1 }
            return (a.map { m.scrie($0, sus: true) }.joined(separator: " "), comune ? [explicatii.liste] : a.contains { if case .t = $0 { true } else { false } } ? [explicatii.text] : a.contains { if case .l = $0 { true } else { false } } ? [] : ["// e câtul întreg, % e restul, / dă număr cu virgulă."])
        }
        guard let r = t.range(of: #"cout\s*<<"#, options: .regularExpression) else { return nil }
        var p = MiniProgram(c: [], cpp: true); guard (try? p.instructiuni(cod(t[..<r.lowerBound], true))) != nil else { return nil }
        let e = t[r.upperBound...].replacingOccurrences(of: #";[\s\S]*$|\?\s*$|<<\s*(?:std::)?endl[\s\S]*$"#, with: "", options: .regularExpression); var o = ""
        for x in e.components(separatedBy: "<<") { var m = p; m.c = Array(x); guard let v = try? m.sau(), m.gata else { return nil }; o += m.scrie(v, sus: true) }
        return (o, ["În C++, împărțirea a două numere întregi dă câtul întreg."])
    }
    var gata: Bool { mutating get { sari(); return k >= c.count } }
    mutating func sari() { while k < c.count, c[k].isWhitespace { k += 1 } }
    mutating func ia(_ s: String) -> Bool { sari(); let a = Array(s); guard k + a.count <= c.count, Array(c[k..<(k + a.count)]) == a else { return false }; if a.last!.isLetter, k + a.count < c.count, c[k + a.count].isLetter { return false }; k += a.count; return true }
    mutating func lista(_ f: String) throws -> [V] { var r: [V] = []; if ia(f) { return r }; repeat { r.append(try sau()) } while ia(","); guard ia(f) else { throw Nu() }; return r }
    static func adev(_ v: V) -> Bool { switch v { case .i(let x): x != 0; case .d(let x): x != 0; case .t(let x): !x.isEmpty; case .b(let x): x; case .l(let x): !x.isEmpty } }
    mutating func sau() throws -> V { var a = try si(); while ia("or") || ia("||") { let b = try si(); a = cpp ? .b(Self.adev(a) || Self.adev(b)) : Self.adev(a) ? a : b }; return a }
    mutating func si() throws -> V { var a = try nu(); while ia("and") || ia("&&") { let b = try nu(); a = cpp ? .b(Self.adev(a) && Self.adev(b)) : Self.adev(a) ? b : a }; return a }
    mutating func nu() throws -> V { if ia("not") { return .b(!Self.adev(try nu())) }; return try comp() }
    mutating func comp() throws -> V {
        let a = try suma()
        for o in ["==", "!=", "<=", ">=", "<", ">"] where ia(o) {
            let b = try suma(); if o == "==" { return .b(try egal(a, b)) }; if o == "!=" { return .b(!(try egal(a, b))) }
            if case .t(let x) = a, case .t(let y) = b { return .b(o == "<" ? x < y : o == ">" ? x > y : o == "<=" ? x <= y : x >= y) }
            let x = try numar(a), y = try numar(b); return .b(o == "<" ? x < y : o == ">" ? x > y : o == "<=" ? x <= y : x >= y)
        }
        if !cpp, ia("in") { let b = try suma(); if case .l(let l) = b { return .b(l.contains(a)) }; if case .t(let t) = b, case .t(let x) = a { return .b(t.contains(x)) }; throw Nu() }
        return a
    }
    func egal(_ a: V, _ b: V) throws -> Bool { if case .t = a { return a == b }; if case .l = a { return a == b }; if case .t = b { return false }; return try numar(a) == numar(b) }
    func numar(_ v: V) throws -> Double { switch v { case .i(let x): return Double(x); case .d(let x): return x; case .b(let x): return x ? 1 : 0; default: throw Nu() } }
    func intreg(_ v: V) throws -> Int { switch v { case .i(let x): return x; case .b(let x): return x ? 1 : 0; default: throw Nu() } }
    func e(_ v: V) -> Bool { switch v { case .i, .b: true; default: false } }
    mutating func suma() throws -> V {
        var a = try produs()
        while true {
            if ia("+") { let b = try produs()
                if case .t(let x) = a, case .t(let y) = b { a = .t(x + y) } else if case .l(let x) = a, case .l(let y) = b { a = .l(x + y) }
                else if e(a), e(b) { let r = try intreg(a).addingReportingOverflow(intreg(b)); guard !r.overflow else { throw Nu() }; a = .i(r.partialValue) } else { a = .d(try numar(a) + numar(b)) }
            } else if ia("-") { let b = try produs(); if e(a), e(b) { let r = try intreg(a).subtractingReportingOverflow(intreg(b)); guard !r.overflow else { throw Nu() }; a = .i(r.partialValue) } else { a = .d(try numar(a) - numar(b)) } } else { return a }
        }
    }
    mutating func produs() throws -> V {
        var a = try semn()
        while true {
            if !cpp, ia("//") { let b = try semn(); if e(a), e(b) { let y = try intreg(b); guard y != 0 else { throw Nu() }; a = .i(Int(floor(Double(try intreg(a)) / Double(y)))) } else { a = .d(floor(try numar(a) / numar(b))) } }
            else if ia("/") { let b = try semn(); guard try numar(b) != 0 else { throw Nu() }; if cpp, e(a), e(b) { a = .i(try intreg(a) / intreg(b)) } else { a = .d(try numar(a) / numar(b)) } }
            else if ia("%") { let x = try intreg(a), y = try intreg(try semn()); guard y != 0 else { throw Nu() }; let r = x % y; a = .i(!cpp && r != 0 && (r < 0) != (y < 0) ? r + y : r) }
            else if k + 1 < c.count, !ia("**"), ia("*") { let b = try semn()
                if e(b), case .t(let x) = a { let n = try intreg(b); guard n * x.count < 500 else { throw Nu() }; a = .t(String(repeating: x, count: max(0, n))) } else if e(a), case .t(let x) = b { let n = try intreg(a); guard n * x.count < 500 else { throw Nu() }; a = .t(String(repeating: x, count: max(0, n))) }
                else if e(b), case .l(let x) = a { let n = try intreg(b); guard n * x.count < 200 else { throw Nu() }; a = .l((0..<max(0, n)).flatMap { _ in x }) }
                else if e(a), e(b) { let r = try intreg(a).multipliedReportingOverflow(by: intreg(b)); guard !r.overflow else { throw Nu() }; a = .i(r.partialValue) } else { a = .d(try numar(a) * numar(b)) }
            } else { return a }
        }
    }
    mutating func semn() throws -> V { if ia("-") { let v = try semn(); return e(v) ? .i(-(try intreg(v))) : .d(-(try numar(v))) }; return try putere() }
    mutating func putere() throws -> V {
        let a = try postfix(); guard !cpp, ia("**") else { return a }; let b = try semn()
        if e(a), e(b), try intreg(b) >= 0 { var r = 1; for _ in 0..<(try intreg(b)) { let m = r.multipliedReportingOverflow(by: try intreg(a)); guard !m.overflow else { throw Nu() }; r = m.partialValue }; return .i(r) }
        return .d(pow(try numar(a), try numar(b)))
    }
    mutating func postfix() throws -> V {
        var a = try atom()
        while true {
            if ia("[") {
                var de: Int?, pana: Int?, pas = 1, felie = false
                sari(); if k < c.count, c[k] != ":" { de = try intreg(try suma()) }
                if ia(":") { felie = true; sari(); if k < c.count, c[k] != "]", c[k] != ":" { pana = try intreg(try suma()) }; if ia(":") { pas = try intreg(try suma()) } }
                guard ia("]"), pas != 0 else { throw Nu() }
                func elem(_ n: Int) throws -> [Int] {
                    guard felie else { guard var i = de else { throw Nu() }; if i < 0 { i += n }; guard i >= 0, i < n else { throw Nu() }; return [i] }
                    func cap(_ x: Int) -> Int { min(max(x < 0 ? x + n : x, pas < 0 ? -1 : 0), pas < 0 ? n - 1 : n) }
                    return Array(stride(from: de.map(cap) ?? (pas < 0 ? n - 1 : 0), to: pana.map(cap) ?? (pas < 0 ? -1 : n), by: pas))
                }
                if case .t(let x) = a { let u = Array(x); a = .t(String(try elem(u.count).map { u[$0] })) } else if case .l(let x) = a { let r = try elem(x.count).map { x[$0] }; a = felie ? .l(r) : r[0] } else { throw Nu() }
            } else if !cpp, ia(".upper()") { guard case .t(let x) = a else { throw Nu() }; a = .t(x.uppercased()) } else if !cpp, ia(".lower()") { guard case .t(let x) = a else { throw Nu() }; a = .t(x.lowercased()) } else { return a }
        }
    }
    mutating func atom() throws -> V {
        sari(); guard k < c.count else { throw Nu() }
        if ia("(") { let v = try sau(); guard ia(")") else { throw Nu() }; return v }
        if !cpp, ia("[") { return .l(try lista("]")) }
        if c[k] == "\"" || c[k] == "'" { let g = c[k]; var r = ""; k += 1; while k < c.count, c[k] != g { guard c[k] != "\\" else { throw Nu() }; r.append(c[k]); k += 1 }; guard k < c.count else { throw Nu() }; k += 1; return .t(r) }
        if c[k].isNumber { var r = ""; while k < c.count, c[k].isNumber || c[k] == "." { r.append(c[k]); k += 1 }; if let i = Int(r) { return .i(i) }; guard let d = Double(r) else { throw Nu() }; return .d(d) }
        if ia("True") || ia("true") { return .b(true) }; if ia("False") || ia("false") { return .b(false) }
        for f in ["len", "sum", "max", "min", "abs", "int", "str", "float", "round", "sorted", "sqrt", "pow", "list", "range"] {
            let inainte = k; guard ia(f) else { continue }; guard ia("(") else { k = inainte; continue }
            let a = try lista(")"); guard let x = a.first else { throw Nu() }
            switch f {
            case "len": if case .t(let t) = x { return .i(t.count) }; if case .l(let l) = x { return .i(l.count) }; throw Nu()
            case "sum": guard case .l(let l) = x else { throw Nu() }; return l.allSatisfy(e) ? .i(try l.reduce(0) { $0 + (try intreg($1)) }) : .d(try l.reduce(0) { $0 + (try numar($1)) })
            case "max", "min": var l = a; if case .l(let y) = x { l = y }; let n = try l.map(numar); guard let m = f == "max" ? n.max() : n.min(), let i = n.firstIndex(of: m) else { throw Nu() }; return l[i]
            case "abs": return e(x) ? .i(abs(try intreg(x))) : .d(abs(try numar(x)))
            case "int": if case .t(let t) = x { guard let i = Int(t) else { throw Nu() }; return .i(i) }; return .i(Int(try numar(x)))
            case "float": return .d(try numar(x))
            case "str": return .t(scrie(x, sus: true))
            case "round": let n = a.count > 1 ? try intreg(a[1]) : 0, m = pow(10, Double(n)), r = (try numar(x) * m).rounded(.toNearestOrEven) / m; return a.count > 1 ? .d(r) : .i(Int(r))
            case "sorted": guard case .l(let l) = x else { throw Nu() }; let n = try l.map(numar); return .l(zip(l, n).sorted { $0.1 < $1.1 }.map(\.0))
            case "sqrt": return .d(try numar(x).squareRoot())
            case "pow": guard a.count == 2 else { throw Nu() }; return cpp || !e(x) ? .d(pow(try numar(x), try numar(a[1]))) : .i(Int(pow(try numar(x), try numar(a[1]))))
            case "list": guard case .l = x else { if case .t(let t) = x { return .l(t.map { .t(String($0)) }) }; throw Nu() }; return x
            default: let n = try a.map(intreg), de = n.count > 1 ? n[0] : 0, la = n.count > 1 ? n[1] : n[0], p = n.count > 2 ? n[2] : 1; guard p != 0, abs((la - de) / p) <= 1000 else { throw Nu() }; return .l(stride(from: de, to: la, by: p).map { .i($0) })
            }
        }
        if c[k].isLetter || c[k] == "_" { var n = ""; while k < c.count, c[k].isLetter || c[k].isNumber || c[k] == "_" { n.append(c[k]); k += 1 }; if let i = nume[n] { return valori[i] } }
        throw Nu()
    }
    func scrie(_ v: V, sus: Bool) -> String {
        switch v {
        case .i(let x): return String(x)
        case .d(let x): return cpp ? String(format: "%g", x) : x == x.rounded() && abs(x) < 1e15 ? "\(Int(x)).0" : "\(x)"
        case .t(let x): return sus ? x : "'\(x)'"
        case .b(let x): return cpp ? (x ? "1" : "0") : x ? "True" : "False"
        case .l(let x): return "[" + x.map { scrie($0, sus: false) }.joined(separator: ", ") + "]"
        }
    }
}
