import Foundation

/// Prelucrarea textului românesc. Același cod pregătește și indexul, și întrebarea,
/// deci diacriticele și formele flexionate se potrivesc fără reguli în două locuri.
public enum Text {
    // MARK: Diacritice

    @inline(__always)
    static func plat(_ s: Unicode.Scalar) -> Unicode.Scalar? {
        switch s.value {
        case 0x41...0x5A: return Unicode.Scalar(s.value + 32)
        case 0x61...0x7A, 0x30...0x39: return s
        case 0x103, 0x102, 0xE2, 0xC2, 0xE0, 0xC0, 0xE1, 0xC1, 0xE4, 0xC4, 0xE3, 0xC3, 0xE5, 0xC5, 0x101, 0x105: return "a"
        case 0xEE, 0xCE, 0xED, 0xCD, 0xEC, 0xCC, 0xEF, 0xCF, 0x12B: return "i"
        case 0x219, 0x218, 0x15F, 0x15E, 0x161, 0x160, 0x15B: return "s"
        case 0x21B, 0x21A, 0x163, 0x162, 0x165: return "t"
        case 0xE9, 0xC9, 0xE8, 0xC8, 0xEA, 0xCA, 0xEB, 0xCB, 0x119, 0x11B, 0x113: return "e"
        case 0xF3, 0xD3, 0xF2, 0xD2, 0xF4, 0xD4, 0xF6, 0xD6, 0xF5, 0xD5, 0x151, 0x150, 0xF8: return "o"
        case 0xFA, 0xDA, 0xF9, 0xD9, 0xFB, 0xDB, 0xFC, 0xDC, 0x171, 0x16B: return "u"
        case 0xE7, 0xC7, 0x10D, 0x10C, 0x107: return "c"
        case 0xF1, 0xD1, 0x144: return "n"
        case 0x17E, 0x17D, 0x17C, 0x17A: return "z"
        case 0xFD, 0xDD: return "y"
        case 0x142, 0x141: return "l"
        case 0x2080...0x2089: return Unicode.Scalar(s.value - 0x2080 + 0x30)   // H₂O → h2o
        case 0xB2: return "2"
        case 0xB3: return "3"
        case 0xB9: return "1"
        default: return nil
        }
    }

    /// Litere mici, fără diacritice; restul caracterelor rămân.
    public static func faraDiacritice(_ s: String) -> String {
        var r = String.UnicodeScalarView()
        for u in s.precomposedStringWithCanonicalMapping.unicodeScalars { r.append(plat(u) ?? u) }
        return String(r).lowercased()
    }

    // MARK: Cuvinte

    /// Cuvintele textului, fără diacritice, în ordinea lor.
    public static func cuvinte(_ s: String) -> [String] {
        var r: [String] = []
        var cur = String.UnicodeScalarView()
        func gata() { if !cur.isEmpty { r.append(String(cur)); cur = String.UnicodeScalarView() } }
        let u = Array(s.precomposedStringWithCanonicalMapping.unicodeScalars)
        var i = 0
        while i < u.count {
            let c = u[i]
            if let p = plat(c) { cur.append(p) }
            else if (c == "+" || c == "#"), cur.count == 1, cur.first == "c", i + 1 <= u.count {   // C++, C#
                if c == "+", i + 1 < u.count, u[i + 1] == "+" { cur.append(contentsOf: "pp".unicodeScalars); i += 1; gata() }
                else if c == "#" { cur.append(contentsOf: "sharp".unicodeScalars); gata() }
                else { gata() }
            }
            else if c.value == 0xAD { }                              // cratimă opțională
            else if c.value > 0x7F, c.properties.isAlphabetic {      // greacă, chirilică
                cur.append(contentsOf: String(c).lowercased().unicodeScalars)
            }
            else { gata() }
            i += 1
        }
        gata()
        return r
    }

    /// Cuvinte fără greutate într-o întrebare.
    public static let goale: Set<String> = Set("""
    a ai al ale am ar are as asa asta astea ati atat atunci au avea avem aveti avut aia ala alt alta alte altii ba ca cam care carei caror carora caruia cat cata cate cati ce cea ceea cei cel cele celor \
    cere ceva chiar ci cine cineva cu cui cum cumva da daca dar dau de deci deja deoarece desi despre din dintr dintre doar dupa e ea ei el ele era erau este esti eu face fac faci facut fara fi fie fiind fiecare fost \
    iar ii il imi in inca insa intr intre isi iti iata la le li lor lui l m ma mai mi mie mod multa multe multi mult ne nici nimic niste noi nostru noastra nu o ori orice \
    pana pe pentru peste poate pot poti prea prin printr printre putea s sa sale sau se si sunt sub suntem sunteti ta tale tau te ti tot toata toate toti totusi tu un una unde unei unele uneia unii unor unui unul \
    va vei veti vom vor voi vrea vreau vreo vrei v x i d n zi zice zici spune spuneti explica explicami arata aratami descrie defineste inseamna numeste numesc numeau intelege intelegi stii stiu afla rog mersi salut seama buna bun bine corect corecta \
    care anume oare ocupa trebuie exact simplu pascurt scurt detalii exemplu aia aceasta acest acesta acestea acestei acestui aceste acestia acel acela acele acelea acolo aici cand folosit folosesc foloseste functioneaza reprezinta intrebare raspunde ajuta
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    // MARK: Rădăcina cuvântului

    static let exceptii: [String: String] = {
        var r: [String: String] = [:]
        func p(_ rad: String, _ forme: String) { for f in forme.split(separator: " ") { r[String(f)] = rad } }
        p("om", "om omul omului oameni oamenii oamenilor")
        p("stel", "stea steaua stele stelei stelele stelelor")
        p("calcul", "calcul"); p("vehicul", "vehicul"); p("modul", "modul"); p("triunghi", "triunghi triunghiul triunghiului triunghiuri triunghiurile triunghiurilor")
        p("mas", "masa mese masei mesele meselor mase masele maselor")
        p("fat", "fata fete fetei fetele fetelor")
        p("baiat", "baiat baiatul baieti baietii baiatului baietilor")
        p("tar", "tara tari tarii tarile tarilor")
        p("mar", "mare marea marii mari marile marilor")
        p("sang", "sange sangele sangelui"); p("ou", "ou oul oua ouale oului oualor")
        p("cap", "cap capul capului capete capetele"); p("rad", "raza raze razei razele razelor")
        p("trafo", "transformator transformatorul transformatorului transformatoare transformatoarele transformatoarelor")   // nu e o transformare
        p("sar", "sare sarea saruri sarurile sarurilor sarii")
        for n in "drept raport port sport transport cost lant vant export import gest gust rost post venit profit front cont text punct aport vot stat regat impozit".split(separator: " ") {
            for f in ["", "ul", "ului", "uri", "urile", "urilor"] { r[n + f] = String(n) }
        }
        return r
    }()

    @inline(__always) static func vocala(_ b: UInt8) -> Bool { b == 97 || b == 101 || b == 105 || b == 111 || b == 117 }

    /// Reduce un cuvânt (deja fără diacritice) la o rădăcină stabilă.
    public static func radacina(_ w: String) -> String {
        if let e = exceptii[w] { return e }
        var b = Array(w.utf8)
        guard b.count > 3, b.allSatisfy({ $0 >= 97 && $0 <= 122 }) else {
            if b.count == 3, let u = b.last, vocala(u), !vocala(b[1]), b.allSatisfy({ $0 >= 97 && $0 <= 122 }) { return String(w.dropLast()) }
            return w
        }
        func are(_ s: StaticString, _ minim: Int) -> Bool {
            let n = s.utf8CodeUnitCount
            guard b.count - n >= minim else { return false }
            return s.withUTF8Buffer { p in
                let start = b.count - n
                for i in 0..<n where b[start + i] != p[i] { return false }
                return true
            }
        }
        // 1. articol hotărât și plural
        if are("urilor", 3) { b.removeLast(are("turilor", 3) ? 4 : 6) }
        else if are("urile", 3) { b.removeLast(are("turile", 3) ? 3 : 5) }
        else if are("ului", 2) { b.removeLast(4) }
        else if are("uri", 3) { b.removeLast(are("turi", 3) ? 1 : 3) }
        else if are("ilor", 2) || are("elor", 2) || are("alor", 2) { b.removeLast(3) }
        else if are("elui", 2) || are("alui", 3) { b.removeLast(3) }
        else if are("ile", 2) || are("ele", 2) { b.removeLast(2) }
        else if are("ul", 2) { b.removeLast(2) }
        else if are("eaza", 3) { b.removeLast(4) }
        else if are("easca", 3) || are("esc", 4) { b.removeLast(are("esc", 4) ? 3 : 5) }
        // 2. vocalele de la sfârșit
        let i = b.last == 105
        while let u = b.last, vocala(u), b.count > 2 { b.removeLast() }
        // 3. alternanțe: acizi → acid, școală → școl
        let n = b.count
        if i, n >= 3, b[n - 1] == 122, [105, 97, 110, 114].contains(b[n - 2]) { b[n - 1] = 100 }
        if n >= 4 {
            for k in stride(from: n - 2, through: max(1, n - 4), by: -1) where b[k] == 97 && (b[k - 1] == 111 || b[k - 1] == 101) { b.remove(at: k); break }
        }
        return String(decoding: b, as: UTF8.self)
    }

    /// Rădăcini posibile pentru un cuvânt din întrebare; prima e cea folosită și în index.
    public static func variante(_ w: String) -> [String] {
        var r = [radacina(w)]
        func pune(_ s: String) { if s.count >= 3, !r.contains(s) { r.append(s) } }
        if exceptii[w] == nil {
            if w.hasSuffix("ele"), w.count >= 6 { pune(String(w.dropLast())) }      // modele → model
            if w.hasSuffix("el"), w.count >= 5 { pune(String(w.dropLast(2))) }      // model → mod(ele)
            if w.hasSuffix("ul"), w.count >= 6 { pune(w) }
        }
        return r
    }

    /// Terminații de verbe și de substantive făcute din verbe: înmulțesc, înmulțirea, înmulțit → înmult
    static let derivari = ["izator", "izat", "izar", "izam", "izez", "iz", "ulu", "atoar", "itoar", "ator", "itor", "ament", "iment", "and", "ind", "ast", "est", "ist", "ism", "esc", "eaz", "ez", "am", "em", "im",
                           "at", "ut", "it", "ar", "er", "ir", "iv", "al", "ic", "os", "t", "s"].map { Array($0.utf8) }
    /// Rădăcina fără terminațiile de derivare; leagă „calculez”, „calculul” și „calculator”. Mai puțin sigură decât `radacina`.
    public static func familie(_ rad: String) -> String {
        var b = Array(rad.utf8)
        guard b.count >= 6, b.allSatisfy({ $0 >= 97 && $0 <= 122 }) else { return rad }
        // „-ism” și „-ist” numesc altceva decât cuvântul de la bază: simbolism nu e simbol, comunist nu e comun
        if b.count >= 7, rad.hasSuffix("ism") || rad.hasSuffix("ist") { return rad.dropLast(3) + "ism" }
        for _ in 0..<3 {
            guard b.count >= 6, let d = derivari.first(where: { b.count - $0.count >= 4 && b.suffix($0.count).elementsEqual($0) }) else { break }
            b.removeLast(d.count)
        }
        return String(decoding: b, as: UTF8.self)
    }
    /// „What is…”, „when did…”: cuvintele de legătură englezești se scot doar când întrebarea chiar e în engleză,
    /// fiindcă altfel pot fi chiar subiectul („diferența dintre who și which”).
    static func inEngleza(_ q: String) -> Bool {
        let c = cuvinte(q)
        return c.count > 2 && ["what", "who", "when", "where", "why", "how", "which", "is", "are", "does", "did", "do"].contains(c[0]) && c.dropFirst().contains(where: goaleEngleza.contains)
    }
    static let goaleEngleza: Set<String> = Set("what who when where why how which is are was were be been do does did the a an of to in on for and by with from it its i we you they use many much there that this can could has have had".split(separator: " ").map(String.init))

    /// Cuvinte care spun ce fel de răspuns se cere, nu despre ce; cântăresc puțin.
    static let usoare: Set<String> = Set("rezolv rezolva calculez calculeaza calcula transform transforma demonstrez demonstreaza demonstra formula formule teorema proprietati proprietatile regula reguli regulile legea legile fac scriu scrie afla gasesc tipuri tipurile feluri cauze cauzele caracteristici caracteristicile rol rolul importanta exemple lista principalele principale definitia notiunea intalnesc verific verifica structura alcatuirea alcatuit inventat descoperit introdus diferenta diferentele deosebirea asemanari rezumat recunosc masoara masor aflu definitie determin determina loc apare an anul ani data perioada chestia chestie treaba autorul autoarea tipul datele ordinea legatura rezultatul maxim maxima maximum minim minima minimum principal principala opera operele numarul aparatul instrumentul dispozitivul numeste cheama produce functioneaza functiona".split(separator: " ").map(String.init))

    /// Formulele chimice obișnuite au și nume; lecțiile folosesc când una, când alta.
    static let formule: [String: String] = ["NH3": "amoniac", "HCl": "acid clorhidric", "H2SO4": "acid sulfuric", "HNO3": "acid azotic", "NaOH": "hidroxid de sodiu", "KOH": "hidroxid de potasiu", "NaCl": "clorură de sodiu", "CO2": "dioxid de carbon", "CO": "monoxid de carbon", "H2O": "apă", "H2O2": "apă oxigenată", "O2": "oxigen", "O3": "ozon", "N2": "azot", "H2": "hidrogen", "CH4": "metan", "C2H4": "etenă", "C2H2": "acetilenă", "C6H6": "benzen", "C2H5OH": "etanol", "CaCO3": "carbonat de calciu", "CaO": "oxid de calciu", "SO2": "dioxid de sulf", "HBr": "acid bromhidric", "H2S": "hidrogen sulfurat", "KMnO4": "permanganat de potasiu", "Fe2O3": "oxid de fier", "NaHCO3": "bicarbonat de sodiu"]
    static func cuFormule(_ q: String) -> String {
        guard q.contains(where: { $0.isUppercase }) else { return q }
        let subscris: [Character: Character] = ["₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4", "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"]
        let drept = String(q.map { subscris[$0] ?? $0 }), gasite = drept.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).compactMap { formule[String($0)] }
        return gasite.isEmpty ? q : q + " " + gasite.joined(separator: " ")
    }

    /// Cuvinte cu același înțeles într-o întrebare.
    static let unitati: Set<String> = ["km", "kilometri", "m", "metri", "cm", "centimetri", "mm", "kg", "kilograme", "g", "grame", "l", "litri", "ml", "grade", "secunde", "minute", "newtoni", "n", "volti", "v", "amperi", "wati", "w"]
    /// Prescurtările din mesaje, scrise întreg înainte de orice altceva.
    static let slang: [String: String] = ["juma": "jumătate", "calculeza": "calculează", "calculaza": "calculează", "ct": "cât", "cte": "câte", "cti": "câți", "cta": "câtă", "kile": "kg", "kilu": "kg", "kilul": "kg", "pers": "persoana", "pl": "plural", "sg": "singular", "feb": "februarie", "ian": "ianuarie", "apr": "aprilie", "sept": "septembrie", "oct": "octombrie", "ro": "România", "jumate": "jumătate", "probl": "problema", "mld": "miliarde", "mil": "milioane", "pop": "populația", "supr": "suprafața", "primu": "primul", "ultimu": "ultimul", "cn": "cine", "cnd": "când", "cînd": "când", "cat'ii": "cât e", "calc": "calculează", "temp": "temperatură", "anu": "anul", "dif": "diferența", "def": "definiția", "mat": "matematică", "ist": "istorie", "geo": "geografie", "pr": "pentru", "ca-i": "că e", "ce-i": "ce e", "cine-i": "cine e", "care-i": "care e", "cum-i": "cum e", "unde-i": "unde e", "cat-i": "cât e", "cât-i": "cât e", "whats": "what is", "what's": "what is", "who's": "who is", "fst": "fost", "pt": "pentru", "ptr": "pentru", "ptc": "pentru că", "dc": "de ce", "k": "ca", "kre": "care", "cr": "care", "csf": "ce faci", "f": "foarte", "ff": "foarte", "bn": "bine", "tre": "trebuie", "tb": "trebuie", "vb": "vorbești", "nush": "nu știu", "nustiu": "nu știu", "cv": "ceva", "cnv": "cineva", "sal": "salut", "ms": "mulțumesc", "mersi": "mulțumesc", "dak": "dacă", "dk": "dacă", "cum": "cum", "inv": "învăț", "lb": "limba", "rom": "română", "cls": "clasa", "nr": "număr", "sec": "secolul", "ex": "exemplu"]
    public static func desfaPrescurtari(_ q: String) -> String {
        guard q.split(separator: " ").count > 1, !q.contains("="), q.range(of: #"\d ?(?:k|f|ms|sec)\b"#, options: .regularExpression) == nil else { return q }
        return q.split(separator: " ", omittingEmptySubsequences: false).map { w in
            let c = w.lowercased(); let gol = c.trimmingCharacters(in: .punctuationCharacters)
            guard let x = slang[gol], c.count == gol.count || c.hasPrefix(gol), w.allSatisfy({ !$0.isUppercase }) else { return String(w) }
            return x + c.dropFirst(gol.count)
        }.joined(separator: " ")
    }
    /// Prescurtări, forme regionale și articole legate cu cratimă, aduse la scrierea obișnuită.
    public static func indreapta(_ q: String) -> String {
        var t = desfaPrescurtari(q)
        // „ba, cât e…”, „vreau și eu să știu…”: vorbe de început, fără rost în întrebare
        for _ in 0..<2 { t = t.replacingOccurrences(of: #"(?i)^\W*(?:ba|băi|bai|bă|bre|frate|coaie|boss|sefu|șefu|auzi|asculta|ascultă|vreau (?:și eu |si eu )?(?:să|sa) (?:știu|stiu|aflu)|(?:știi|stii|zi-mi|zi mi|spune-mi|spune mi) (?:și mie |si mie |cumva )?(?=(?:cât|cat|câte|cate|câți|cati|ce|cine|când|cand|unde|cum|care)\b)|zi (?:și mie|si mie)|deci|pai|păi|alo|salut|hei|hey),?\s+(?=\p{L}|\d)"#, with: "", options: .regularExpression) }
        // „bunica zice papușoi, ce e ăla?”, „aria cercului formula?”
        t = t.replacingOccurrences(of: #"(?i)^.{0,40}\b(?:zice|zic|zicea|spune|spun|spunea|zis|auzit|citit|scrie)\b (?:de |la |cuvântul |cuvantul |mereu |tot )*[„"]?(\p{L}{3,})[”"]?,?\.? (?:și |si )?ce (?:e|este|i|îi|ii|s|sunt|înseamnă|inseamna)(?: (?:ăla|ala|aia|asta|alea|ăștia))?\W*$"#, with: "ce înseamnă $1", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)^(\p{L}[\p{L} ]{3,40}?),? (?:formula|formla|formula\?)\W*$"#, with: "formula $1", options: .regularExpression)
        // „care-i treaba cu X”, „cu ce se mănâncă X”, „explică-mi și mie ce-i aia X”: toate cer „ce este X”
        for (a, b) in vorbire { t = t.replacingOccurrences(of: a, with: b, options: .regularExpression) }
        // „sunetulu”: ultima literă uitată
        t = t.replacingOccurrences(of: #"\b(\p{L}{3,}ulu)\b"#, with: "$1i", options: .regularExpression)
        // „h2so4”: formula scrisă cu litere mici
        for (k, _) in Self.formule where k.contains(where: \.isNumber) && k.count > 2 && t.lowercased().contains(k.lowercased()) { t = t.replacingOccurrences(of: "(?i)(?<![\\p{L}\\d])" + k + "(?![\\p{L}\\d])", with: k, options: .regularExpression) }
        // „intro zi”, „intrun an”, „sa nascut”: cratima uitată
        t = t.replacingOccurrences(of: #"(?i)\b(într|intr|dintr|printr|pr[ie]ntr) ?(o|un)\b"#, with: "$1-$2", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\b(cine|când|cand|unde|cum|cât|cat) la (?=(?:omor|uci[sg]|inven|scri|învin|invin|descoper|pict|compus|constru|f[ăa]cut|numit|ales|trimis|arestat|[îi]nlocuit|[îi]ncoronat|ajutat|n[ăa]scut|trădat|tradat|cre[as]|condus|crescut|găsit|gasit|v[ăa]zut)\p{L}*\b)"#, with: "$1 l-a ", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\b(cine (?:l-|i-|le-|o )?a) (?:omor[âa]t|[îi]mpușcat mortal)(o)?\b"#, with: "$1 ucis$2", options: .regularExpression)
        // „cum se calculează aria trapezului?” cere formula
        if !t.contains(where: \.isNumber) { t = t.replacingOccurrences(of: #"(?i)^\W*cum (?:se )?(?:calculeaz[ăa]|calculez|calculăm|calculam|afl[ăa]|aflu|aflăm|aflam) (aria|volumul|perimetrul|lungimea cercului|suprafața|suprafata|diagonala) (\p{L}[\p{L} ]{2,40}?)\W*$"#, with: "formula $1 $2", options: .regularExpression) }
        t = t.replacingOccurrences(of: #"(?i)\bsa (?!(?:ajut|caut|arat|uit|mut|salut|las|invit|ascult|port|pierd|cert|sărut|sarut|simt|văd|vad|aud|pot|scot|scut|iubesc|fie|vis|scris\w)\b)(?=(?:nascut|născut|intamplat|întâmplat|terminat|inceput|început|\p{L}{2,}(?:at|it|ut|ât|is|us|es|as|rs|ns|ps|pt|rt))\b)"#, with: "s-a ", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\bce (?:i|îi|ii|e) (?:ala|ăla|aia)\b"#, with: "ce este", options: .regularExpression).replacingOccurrences(of: #"(?i)\bce (?:s|îs|is|sunt) (?:alea|aia|ăia)\b"#, with: "ce sunt", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)^(\W*(?:și |si |dar )?(?:unde|cine|cum|care)) (?:i|îi|ii) (?=\p{L}{3,})"#, with: "$1 este ", options: .regularExpression).replacingOccurrences(of: #"(?i)^(\W*(?:și |si |dar )?(?:unde|cine|cum|care)) (?:s|îs|is) (?=\p{L}{3,})"#, with: "$1 sunt ", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\b(secunde|minute|ore|zile|luni|ani|metri|grame|litri|cm|ml|bani|lei) (?:is|îs|îi|ii|s|i) (?=(?:in|în|intr|într|la|pe)\b)"#, with: "$1 sunt ", options: .regularExpression)
        // „ADN-ul”, „PIB-ului”, „GPS-ul”: terminația nu e un cuvânt
        t = t.replacingOccurrences(of: #"(?<![\p{L}-])(\p{Lu}[\p{Lu}\d]+|(?i:adn|arn|pib|gps|ong|atp|tva|imc|cpu|ram|html|sql|usb|dvd|led|laser|bullying|online|site|link|blog|mouse|show|weekend|smartphone))(?:-?| (?=(?:ului|ul|urile|urilor)(?![\p{L}])))(?:ului|ul|urile|urilor|uri|ii|ei|u)(?![\p{L}])"#, with: "$1", options: .regularExpression)
        // „romania”, „bucuresti” scrise fără majusculă sunt tot nume proprii
        for (a, b) in [("românia|romania", "România"), ("româniei|romaniei", "României"), ("bucuresti", "București"), ("bucurestiului", "Bucureștiului")] { t = t.replacingOccurrences(of: "(?<![\\p{L}-])(?:\(a))(?![\\p{L}-])", with: b, options: .regularExpression) }
        // „gradul 2”, „gradul II” → „gradul al doilea”, cum scrie în lecții
        for (a, b) in [(#"(?i)\b(grad(?:ul)?|gr\.?) (?:1|I|unu|întâi|intai|întîi)\b(?!\s*[/*+=-])"#, "gradul întâi"), (#"(?i)\b(grad(?:ul)?|gr\.?) (?:2|al II-lea|II|doi)\b(?!\s*[/*+=-])"#, "gradul al doilea")] { t = t.replacingOccurrences(of: a, with: b, options: .regularExpression) }
        // „cum se numește omul care a inventat X” → „cine a inventat X”
        t = t.replacingOccurrences(of: #"(?i)^\W*(?:cum (?:se numește|se numeste|îl cheamă|il cheama)|care (?:e|este) numele) (?:omul|omului|persoana|persoanei|cel|celui|cea|celei|savantul|savantului|inventatorul|scriitorul|autorul) care (?=a\b|au\b)"#, with: "cine ", options: .regularExpression)
        // „cine o scris”, „cand o murit” → „a”; „cat ii”, „cine ii” → „e”
        t = t.replacingOccurrences(of: #"(?i)\b(cine|când|cand|unde|cum) o (?!(?:ajut|caut|arat|uit|mut|salut|las|invit|ascult|port|pierd|cert|sărut|sarut|simt|văd|vad)\b)(?=\p{L}{2,}(?:at|it|ut|ât|is|us|es|as|rs|ns|ps|pt|rt)\b)"#, with: "$1 a ", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\b(cât|cat|când|cand|unde|cine|care|ce|cum) (?:îi|ii|îs|is) (?=\d|(?:ziua|capitala|autorul|formula|valoarea|rezultatul|anul|orașul|orasul|cel mai|cea mai|diferența|diferenta|mai (?:mare|mic|lung|greu|înalt|inalt))\b)"#, with: "$1 e ", options: .regularExpression)
        if t.range(of: #"(?i)^\W*(?:who|what|when|where)\b"#, options: .regularExpression) != nil { for (a, b) in engleza { t = t.replacingOccurrences(of: a, with: b, options: .regularExpression) } }
        return t
    }
    static let vorbire: [(String, String)] = [
        // „ce viteză are lumina?” → „care este viteza lumina”; „ce face algoritmul lui X?” → „ce este”
        (#"(?i)^\W*(?:ce|c[âa]t[ăa]?) vitez[ăa] are ([^\d]+)$"#, "care este viteza $1"), (#"(?i)^\W*(?:ce|c[âa]t[ăa]?) mas[ăa] are ([^\d]+)$"#, "care este masa $1"), (#"(?i)^\W*ce densitate are ([^\d]+)$"#, "care este densitatea $1"),
        (#"(?i)^\W*(?:ce|la ce) (?:face|ajut[ăa]|folose[șs]te) (?=(?:algoritm|metod|teorem|criteri)\p{L}*\b)"#, "ce este "),
        // nume străine scrise cum se aud
        (#"(?i)\b(?:niuton|niutăn|newtăn)\b"#, "Newton"), (#"(?i)\b(?:ain[sș]tain|ein[sș]tain|ain[sș]tein)\b"#, "Einstein"), (#"(?i)\b(?:[sș]e[ck]?spir|[sș]ekspir|shakespear|sheakspeare|shakspeare)\b"#, "Shakespeare"), (#"(?i)\b(?:froid|froyd)\b"#, "Freud"), (#"(?i)\bdarvin\b"#, "Darwin"), (#"(?i)\b(?:bethoven|betoven|beetoven)\b"#, "Beethoven"), (#"(?i)\b(?:voltair|volter)\b"#, "Voltaire"), (#"(?i)\b(?:vaterlo|waterlo)\b"#, "Waterloo"), (#"(?i)\b(?:niu ?iork|new ?iork|niu york)\b"#, "New York"), (#"(?i)\b(?:ni[țt][sș]e|nietsche|nitzsche)\b"#, "Nietzsche"), (#"(?i)\b(?:va[sș]ington|washinton|wasington)\b"#, "Washington"), (#"(?i)\b(?:cercil|ciorcil|churcil)\b"#, "Churchill"), (#"(?i)\b(?:picaso|picasso)\b"#, "Picasso"), (#"(?i)\b(?:deicstra|dijcstra|dikstra|dijstra|daikstra)\b"#, "Dijkstra"), (#"(?i)\b(?:paiton|piton)(?= ?(?:\?|$|program|lista|liste|cod))"#, "Python"),
        (#"(?i)^\W*care(?:-i|i| e| este) (?:treaba|faza|chestia|povestea|șmecheria|smecheria|ideea|secretul) cu "#, "ce este "),
        (#"(?i)^\W*cu ce se m[ăa]n[âa]nc[ăa] (?!(?:sarmal|mamalig|mămălig|paste|pastel|peste|pește|supa|ciorb|micii|fript|branz|brânz)\w*)"#, "ce este "),
        (#"(?i)^\W*ce(?:-i|i| e| este| sunt|-s) cu (?=\p{L}{3,}(?: \p{L}+){0,3}\W*$)"#, "ce este "),
        (#"(?i)^\W*(?:explic[ăa]-mi|zi-mi|spune-mi|l[ăa]mure[șs]te-m[ăa]) (?:și mie |si mie |te rog |și mie te rog )?ce(?:-i|i| e| este|-s| sunt) (?:aia|ăla|ala|alea|ăia|asta|cu) "#, "ce este "),
        (#"(?i)^\W*((?:rezolv|calculeaz|simplific|demonstreaz|transform|deriveaz|arat|afl|g[ăa]se[șs]t)[ăae])-?(?:mi|ne)?(?: (?:și mie|si mie|te rog|repede|acum))+ "#, "$1 "),
        (#"(?i)\bnu (?:prea )?(?:pricep|m[ăa] prind la|le am cu|o am cu|m[ăa] descurc (?:cu|la)|dau de cap[ăa]t la) "#, "nu înțeleg "),
        (#"(?i)^\W*cine(?:-i|i| e| este| a fost| era) (?:tipul|ăla|ala|omul|cel|cea|tipa|persoana|nenea|savantul|inventatorul|scriitorul|autorul) (?:ăla |ala )?(?:care|ce) (?=a\b|au\b)"#, "cine "),
        (#"(?i)^\W*(cum (?:se |as |aș |să |sa )?(?:spune|zice|zici|spui|spun|zic)|cum(?:-i|i| e| este)) ((?:în|in|pe) (?:limba )?(?:englez[ăa]|francez[ăa]|german[ăa]|spaniol[ăa]|italian[ăa]|latin[ăa])) (?:la |pentru )?[„"]?([^?„”"]+?)[”"]?\W*$"#, "$1 $3 $2"),
        (#"(?i)^\W*ce (?:scrie|se [îi]nt[âa]mpl[ăa]|se petrece) (?:în|in) (?:cartea |romanul |nuvela |piesa |basmul |povestea )?(.+?),? (?:pe scurt|ca rezumat|rezumat)\W*$"#, "rezumat $1"),
    ]
    /// Întrebările scurte în engleză se aduc la forma românească, fiindcă textele sunt în română.
    static let engleza: [(String, String)] = [(#"(?i)^\W*who (?:wrote|has written) "#, "cine a scris "), (#"(?i)^\W*who (?:invented) "#, "cine a inventat "), (#"(?i)^\W*who (?:discovered) "#, "cine a descoperit "), (#"(?i)^\W*who (?:painted) "#, "cine a pictat "), (#"(?i)^\W*what is the capital(?: city)? of "#, "care este capitala "), (#"(?i)^\W*when was (.+?) born\W*$"#, "când s-a născut $1"), (#"(?i)^\W*when did (.+?) die\W*$"#, "când a murit $1"), (#"(?i)^\W*where was (.+?) born\W*$"#, "unde s-a născut $1"), (#"(?i)^\W*who (?:is|was) "#, "cine este "), (#"(?i)^\W*what (?:is|are) (?:a |an |the )?"#, "ce este ")]
    static let sinonime: [String: [String]] = {
        var r: [String: [String]] = [:]
        for g in ["batalie lupta confruntare infrangere victorie", "aparut publicat aparitie publicare", "calculator computer", "medic doctor", "automobil masina", "pret cost", "elev scolar", "deces moarte murit mort", "nascut nastere", "conducator domnitor domn voievod rege", "scriitor autor",
                  "sofer conducator", "vecin invecinat invecinare invecineaza", "salariu remuneratie", "munca serviciu", "concediere concediat demis", "inalt inaltime altitudine", "adanc adancime", "lung lungime", "populatie locuitori", "viteza rapiditate", "marime dimensiune", "presedinte prezidential prezidentiala", "parlament parlamentar", "fura furt furat", "ucis omorat asasinat", "tara stat", "sangerare hemoragie", "arsura ars oparit", "amenda sanctiune", "chirie inchiriere locatiune", "zis spus afirmat", "aderat aderare intrat", "terminat incheiat sfarsit terminare incheiere", "simptom semn manifestare", "initia initiat initiativa initiator", "ales alegere alegeri", "copil minor", "atentat asasinat asasinare", "imponderabilitate plutesc plutire", "regula norma"] {
            let w = g.split(separator: " ").map { radacina(String($0)) }
            for x in w { r[x, default: []] += w.filter { $0 != x } }
        }
        return r
    }()
    /// Întrebările despre „azi” sau „ieri” nu au răspuns într-o bază offline.
    static let zile: Set<String> = ["luni", "marti", "miercuri", "joi", "vineri", "sambata", "duminica"]
    static let momente: Set<String> = ["azi", "astazi", "acum", "maine", "ieri", "aseara", "diseara", "poimaine", "alaltaieri", "momentan", "meu", "mea", "mei", "mele"]

    /// Cuvintele scrise cu majusculă în interiorul întrebării. Fără majuscule nu se poate ști, deci lista e goală.
    static func numeProprii(_ q: String) -> [String] {
        let c = q.split(whereSeparator: { !$0.isLetter && $0 != "-" }).map(String.init)
        guard c.count > 2, c.filter({ $0.first!.isUppercase }).count * 2 <= c.count + 1 else { return [] }
        return c.dropFirst().filter { $0.count > 3 && $0.first!.isUppercase && $0.dropFirst().contains(where: \.isLowercase) }.flatMap(cuvinte).map(radacina)
    }
    /// Un nume se potrivește și după primele litere, ca formele de caz și scrierile apropiate să nu conteze.
    static func pomeneste(_ nume: [String], _ text: String) -> Bool {
        let t = Set(cuvinte(text).map(radacina))
        return nume.allSatisfy { n in t.contains(n) || t.contains { $0.prefix(4) == n.prefix(4) } }
    }

    /// Verbul din „cine a inventat…”, ca rădăcină; nil dacă întrebarea nu cere autorul unei creații.
    static func fapta(_ q: String) -> String? {
        let c = cuvinte(q)
        guard c.contains("cine"), let v = c.first(where: { ["inventat", "descoperit", "compus", "scris", "pictat", "sculptat"].contains($0) }) else { return nil }
        return radacina(v)
    }
    /// „Cine a inventat X” cere fie verbul, fie un nume de om în pasaj; altfel pasajul doar vorbește despre X.
    static func spuneCine(_ fapta: String, _ text: String) -> Bool {
        if text.range(of: #"\p{Lu}[\p{Ll}.]+(?<!ul)(?: de| van| von| da)?[ -]\p{Lu}\p{Ll}{2,}"#, options: .regularExpression) != nil { return true }
        return pomeneste([fapta], text)
    }

    /// De ce nu poate exista răspunsul într-o bază offline. Se folosește doar când căutarea nu a găsit nimic.
    static func dinAfaraBazei(_ q: String) -> String? {
        let c = Set(cuvinte(q)), p = cuvinte(q).joined(separator: " ")
        func are(_ r: String) -> Bool { p.range(of: r, options: .regularExpression) != nil }
        let acum = !c.isDisjoint(with: momente) || !c.isDisjoint(with: zile) || deMoment(q)
        if are(#"\b(?:vremea|meteo|prognoza|ploua|ploaie|ninge|ninsoare|afara|soare|furtuna|temperatura|grade)\b"#), acum || c.contains("meteo") || c.contains("prognoza") { return "Merg fără internet, deci nu am date meteo." }
        if acum, are(#"\b(?:meci\w*|partida|derbi\w*|etapa|finala|cursa|scorul?|castigat|alegerile)\b"#), !are(#"\b(?:am|meu|mea|mei|mele|nostru)\b"#) { return "Merg fără internet, deci nu știu ce se întâmplă acum." }
        if are(#"\b(?:cat costa|ce pret|pretul|cursul|cotatia)\b"#), !are(#"\b(?:meu|mea|mei|mele)\b"#) { return "Merg fără internet, deci nu știu prețurile de acum." }
        if q.split(separator: " ").count > 8, Probleme.toateGrupurile(#"\b(?!1[5-9]\d\d\b|20\d\d\b)\d+"#, q).count >= 2, are(#"\b(?:cat|cati|cate|afla|calculeaza)\b"#) { return "Pare o problemă de calcul pe care nu știu să o rezolv. Împarte-o în pași mai scurți." }
        if deMoment(q) || !c.isDisjoint(with: ["am", "meu", "mea", "mei", "mele"]) && acum { return "Nu știu lucruri despre tine sau despre ce faci." }
        if acum { return "Merg fără internet, deci nu știu ce se întâmplă acum." }
        return nil
    }

    /// Cineva spune că îl doare ceva sau că îi e rău.
    static func boala(_ q: String) -> Bool { cuvinte(q).joined(separator: " ").range(of: #"\b(?:ma|il|o|le|te|ne) (?:doare|dor|ustura|mananca pielea)\b|\bam (?:febra|tuse|diaree|greata|ameteli|frisoane|dureri)\b|\b(?:mi|imi|ii|i) (?:e|este) (?:rau|greata|frig tare)\b"#, options: .regularExpression) != nil }

    /// Întrebări despre viața celui care întreabă sau despre o alegere de moment: o enciclopedie nu are cum să răspundă.
    static let personale: Set<String> = ["imi", "ma", "mie", "mi", "ne", "eu", "tu", "iti", "te", "iubita", "iubit", "vecinul", "vecina", "loto"]
    /// „câți bani am în cont”, „ce mesaj am primit”, „cum mă cheamă”, „ce temperatură e afară”: răspunsul nu poate fi într-o bază de cunoștințe.
    /// „Câte zile de concediu am”, „ce drepturi am” rămân întrebări despre lege.
    static func deMoment(_ q: String) -> Bool {
        let p = cuvinte(q).joined(separator: " ")
        func are(_ r: String) -> Bool { p.range(of: r, options: .regularExpression) != nil }
        if are(#"\b(?:drept\w*|voie|concedi\w*|obligat\w*|nevoie|varsta minima)\b"#) { return false }
        return are(#"^(?:la |cu |de |pe |in |din )?(?:ce|cat|cata|cati|cate|unde|cand|care|cine)\b.*\bam\b"#)
            || are(#"\bma (?:cheama|numesc)\b|\bcine m a\b"#)
            || are(#"\b(?:e|este|i|sunt) afara$|^cum ajung (?:la|in|pana) |^cat costa\b|\bo sa (?:iau|fac|am|fiu|primesc|castig)\b"#)
            || are(#"^(?:cat e(?:ste)? ceasul|ce ora e(?:ste)?)\b|^ce faci$|^(?:salut|buna|hei|noroc)(?: ziua| seara)?$|^(?:imi|mi) (?:e|este) \w+$|^sunt (?:trist|obosit|suparat|fericit)\w*$"#)
            || are(#"^ce sa (?:ma |ii |i |imi |mi |le )*(?:mananc|gatesc|port|imbrac|scriu|spun|cumpar|joc)\b|\b(?:parola|codul) (?:de la|are|mea|meu)\b"#)
            || are(#"^cum (?:imi |mi )?(?:sterg|recuperez|dezactivez|resetez|deblochez|repar|desfund|scap de)\b|^(?:suna|trimite) |^pune (?:o |un )?(?:alarma|muzica|cronometru|temporizator)|\btrafic pe\b|\b(?:melodia|piesa|poza) asta$"#)
            || are(#"^cand (?:vine|ajunge|pleaca|trece) (?:curieru|autobuzu|trenu|tramvaiu|metrou|comanda|coletu|pachetu|salariu)|^cine (?:sta|locuieste|sade) (?:la|in|langa|deasupra)\b"#)
            || are(#"\b(?:anul|saptamana|luna|vara|iarna) (?:acesta|asta|aceasta|viitor|viitoare)\b"#)
            || are(#"^(?:cu )?(?:cat|cine|ce scor|scorul|cum)\b.*\b(?:meci\w*|partida|derbi\w*|etapa|finala|cursa)\b.*\b(?:trecuta?|asta|de (?:luni|marti|miercuri|joi|vineri|sambata|duminica)|de (?:ieri|aseara))\b|\b(?:saptamana|luna) trecuta\b"#)
    }
    /// „Spune-mi cine a fost X”, „poți să-mi explici Y”: rugămintea nu face întrebarea personală.
    static func faraRugaminte(_ q: String) -> String {
        let plat = Array(faraDiacritice(q)); var orig = Array(q.precomposedStringWithCanonicalMapping)
        guard plat.count == orig.count else { return q }   // literele mari contează la nume, deci se taie din textul original
        let p = String(plat); var de = p.startIndex, gasit = false
        while de < p.endIndex, let r = p.range(of: Text.rugaminte, options: .regularExpression, range: de..<p.endIndex), !r.isEmpty {
            let a = p.distance(from: p.startIndex, to: r.lowerBound), b = p.distance(from: p.startIndex, to: r.upperBound)
            for i in a..<b { orig[i] = " " }
            gasit = true; de = r.upperBound
        }
        let r = String(orig).trimmingCharacters(in: .whitespaces)
        return !gasit || cuvinte(r).isEmpty ? q : r
    }
    static let rugaminte = #"(?<!\bse )\b(?:te rog|ajuta-?\s?ma|vreau sa (?:stiu|inteleg|aflu)|(?:spune|zi|explica|arata|povesteste|aminteste|da|descrie)[- ]?(?:mi|ne)|(?:poti|ai putea|vrei) sa[- ]?(?:mi|imi|ne|ma)\s+\w+|(?:imi|ne) (?:poti|spui|explici|zici|arati|povestesti)(?: (?:spune|explica|zice|arata|povesti))?|(?:cate )?ceva (?=despre))\b"#
    /// Cereri practice, fără legătură cu materia sau cu enciclopedia.
    static let practice: Set<String> = ["recomanzi", "cumpar", "cumpara", "repar", "instalez", "conectez", "resetez", "parca", "parchez", "slabesc", "asortez", "cuceresc"]

    /// Textul pregătit pentru index: rădăcinile, despărțite prin spațiu.
    public static func pentruIndex(_ s: String) -> String { cuvinte(s).map(radacina).joined(separator: " ") }

    // MARK: Propoziții

    static let prescurtari: Set<String> = ["art", "alin", "nr", "lit", "dr", "prof", "ex", "etc", "pag", "cap", "sec", "aprox", "km", "min", "max", "str", "sf", "cca", "vol", "fig", "resp", "hr", "ing", "gen", "col", "lt", "ro", "engl", "lat", "fr", "germ", "gr", "n", "î", "d", "e", "m", "t", "h"]

    /// Împarte în propoziții, fără să rupă „art. 5”, „1.234” sau inițialele.
    public static func propozitii(_ s: String) -> [String] {
        var r: [String] = []
        for linie in s.split(whereSeparator: \.isNewline) {
            let c = Array(linie)
            var start = 0, i = 0
            while i < c.count {
                if c[i] == "." || c[i] == "!" || c[i] == "?" || c[i] == ";" && i - start > 120 {
                    var f = i + 1
                    while f < c.count, "\"”»)'".contains(c[f]) { f += 1 }
                    let spatiu = f < c.count && c[f] == " "
                    var ok = f >= c.count || spatiu
                    if ok, c[i] == ".", spatiu {
                        var k = i - 1
                        while k >= start, c[k].isLetter { k -= 1 }
                        let ultim = String(c[(k + 1)..<i]).lowercased()
                        if prescurtari.contains(ultim) || (ultim.count == 1 && c[i - 1].isUppercase) { ok = false }
                        if f + 1 < c.count, c[f + 1].isLowercase { ok = false }
                        if k == start - 1, ultim.isEmpty { ok = false }
                        if ultim.isEmpty, i > start, c[i - 1].isNumber, i - start <= 3 { ok = false }   // „1. Titlu”
                    }
                    if ok {
                        let p = String(c[start..<f]).trimmingCharacters(in: .whitespaces)
                        if !p.isEmpty { r.append(p) }
                        start = f; i = f; continue
                    }
                }
                i += 1
            }
            if start < c.count {
                let p = String(c[start...]).trimmingCharacters(in: .whitespaces)
                if !p.isEmpty { r.append(p) }
            }
        }
        return r
    }
}
