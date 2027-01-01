import AsistentCore
import Foundation

// Unealta care pregătește datele. Rulează pe Linux, la build.
func oprit(_ m: String) -> Never { FileHandle.standardError.write(Data((m + "\n").utf8)); exit(1) }
let a = Array(CommandLine.arguments.dropFirst())

func fisiere(_ dir: String, _ ext: String) -> [String] {
    ((FileManager.default.enumerator(atPath: dir)?.allObjects as? [String]) ?? []).filter { $0.hasSuffix(ext) }.sorted().map { dir + "/" + $0 }
}
func lectii(_ dir: String, _ data: String) throws -> [Document] {
    try fisiere(dir, ".txt").enumerated().flatMap { i, f in try Lectie.citeste(String(contentsOfFile: f, encoding: .utf8), fisier: f, ordine: i, data: data) }
}
/// Documente gata făcute, câte unul pe linie (JSON). Se citesc pe rând, ca fișierele mari să încapă în memorie.
func pentruFiecare(_ f: String, _ g: (Document) throws -> Void) throws {
    guard let h = fopen(f, "r") else { oprit("nu pot citi \(f)") }
    defer { fclose(h) }
    var p: UnsafeMutablePointer<CChar>?, n = 0; defer { free(p) }
    let d = JSONDecoder()
    while true { let k = getline(&p, &n, h); if k <= 0 { return }; if k > 2 { try autoreleasepool0 { try g(d.decode(Document.self, from: Data(bytes: p!, count: k))) } } }
}
func autoreleasepool0<T>(_ f: () throws -> T) rethrows -> T { try f() }

do {
    switch a.first {
    case "lectii" where a.count == 4:   // lectii <dosar> <iesire.db> <versiune>
        let l = try lectii(a[1], a[3])
        var chei = Set<String>(); for d in l where !chei.insert(d.cheie).inserted { oprit("cheie dublă: \(d.cheie)") }
        let k = try Constructor(cale: a[2], id: "lectii", nume: "Lessons", versiune: a[3], prioritate: 0.12, mostre: l.compactMap { $0.sectiuni.first?.text })
        for d in l { try k.adauga(d) }
        if let t = try? String(contentsOfFile: a[1] + "/../frecvente.txt", encoding: .utf8) { try k.fundal(t) }
        if let t = try? String(contentsOfFile: a[1] + "/../vecini.txt", encoding: .utf8) { try k.vecini(t) }
        if let t = try? String(contentsOfFile: a[1] + "/../forme.txt", encoding: .utf8), let u = try? String(contentsOfFile: a[1] + "/../uzuale.txt", encoding: .utf8) { try k.forme(t, uzuale: u, lectii: l) }
        let f = a[1] + "/../fapte.jsonl", cons = a[1] + "/../constitutie.jsonl"
        var fapte = 0
        if FileManager.default.fileExists(atPath: cons) { try pentruFiecare(cons) { try k.adauga($0) } }
        if FileManager.default.fileExists(atPath: f) { try pentruFiecare(f) { try k.adauga($0); fapte += 1 } }
        print("\(l.count) lecții, \(fapte) fapte, \(try k.incheie()) pasaje, \(l.reduce(0) { $0 + $1.intrebari.count }) întrebări")
    case "pachet" where a.count == 7:   // pachet <intrare.jsonl> <iesire.db> <id> <nume> <versiune> <prioritate>
        var mostre: [String] = [], n = 0
        try pentruFiecare(a[1]) { d in n += 1; if mostre.count < 40, n % 97 == 1, let t = d.sectiuni.first?.text { mostre.append(t) } }
        let k = try Constructor(cale: a[2], id: a[3], nume: a[4], versiune: a[5], prioritate: Double(a[6]) ?? 0, prag: n > 50_000 ? 3 : 1, mostre: mostre)
        try pentruFiecare(a[1]) { try k.adauga($0) }
        print("\(n) documente, \(try k.incheie()) pasaje")
    case "valideaza" where a.count == 2:   // valideaza <db,db> : se deschid, sunt întregi, iar fiecare document e lizibil și se găsește după titlu
        for f in a[1].split(separator: ",").map(String.init) {
            let s = try BazaSQL(f), stare = try s.unul("PRAGMA integrity_check") { $0.text(0) }; guard stare == "ok" else { oprit("\(f): \(stare ?? "?")") }
            let p = try Pachet(cale: f), c = Cautare([p]), id = try s.toate("SELECT id FROM document WHERE tip<>'fapt'") { $0.int(0) }
            var gasite = 0, probe = 0
            for (i, d) in id.enumerated() {
                guard let fisa = try p.fisa(doc: d), !fisa.url.isEmpty || fisa.tip == .lectie, !fisa.sursa.licenta.isEmpty else { oprit("\(f): documentul \(d) nu are sursă sau licență") }
                guard try p.pasaje(doc: d).allSatisfy({ !$0.text.isEmpty }) else { oprit("\(f): \(fisa.titlu) nu se poate citi") }
                if i % max(1, id.count / 200) == 0 { probe += 1; 
                    // un dicționar se întreabă „ce înseamnă…”, nu se caută ca o lecție
                    if p.id == "dictionar" { if case .gasit(let y, _) = Asamblare.raspunde("Ce înseamnă „\(fisa.titlu)”?", in: c), y.gasite.first?.pasaj.fisa.doc == d { gasite += 1 } }
                    else if c.cauta(fisa.titlu).gasite.prefix(5).contains(where: { $0.pasaj.fisa.doc == d }) { gasite += 1 } }
            }
            print("\(f): \(id.count) documente bune; găsite după titlu \(gasite) din \(probe)"); if gasite * 10 < probe * 8 { oprit("căutarea nu găsește destule documente") }
        }
    case "nume" where a.count == 2:   // nume <pachet.db> : adaugă tabelul titlu → articol unui pachet mai vechi
        let s = try BazaSQL(a[1], .scriere); try s.executa("DROP TABLE IF EXISTS nume; BEGIN"); try Constructor.nume(s); try s.executa("COMMIT")
        print("\(try s.unul("SELECT count(*) FROM nume") { $0.int(0) } ?? 0) nume")
    case "descarca" where a.count == 3 || a.count == 4:   // descarca <manifest.json de pe net> <dosar> [octeți liberi] : același cod ca pe ceas, cu fișiere și rețea adevărate
        guard let u = URL(string: a[1]) else { throw EroareDate.manifest(a[1]) }
        let d = try Depozit(radacina: URL(fileURLWithPath: a[2])); if a.count == 4, let n = Int(a[3]) { d.spatiuLiber = { n } }
        var x = Descarcator(d, TransportURL()); x.pauzaIntreIncercari = 100_000_000
        let descarcator = x, m = try await descarcator.manifest(u); d.curataDescarcari(pastreaza: Set(m.pachete.map(\.fisier)))
        do {
            let l = d.deAdus(m, alese: Set(m.pachete.map(\.id))); try d.verificaSpatiul(l)
            for p in l { print("\(p.id): reiau de la \(d.progres(p)) din \(p.octeti)"); try await descarcator.aduce(p); print("\(p.id): instalat \(p.versiune)") }
        } catch { print("EROARE: \(error.localizedDescription)"); for (k, v) in d.active.sorted(by: { $0.key < $1.key }) { print("rămâne \(k) \(v.versiune)") }; exit(3) }
        for k in d.active.keys.sorted() { let v = d.active[k]!, s = try Suma.fisier(d.cale(k)!); print("activ \(k) \(v.versiune) \(s == v.sha256 ? "sumă corectă" : "SUMĂ GREȘITĂ")") }

    case "calcul":   // întrebări pe intrare, câte una pe linie → ce spune motorul de calcul
        while let l = readLine() { let r = Calcul.rezolva(l) ?? Probleme.rezolva(l) ?? Silogism.verifica(l); print(l + "\t" + (r.map { $0.rezultat + "\t" + $0.pasi.joined(separator: " | ") } ?? "-")) }
    case "indreapta" where a.count == 2:   // indreapta <db,db> : întrebări pe intrare → cum le citește aplicația după ce îndreaptă greșelile de tastare
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) })
        while let l = readLine() { let x = Text.indreapta(l); print(x + "\t" + c.indreptat(x)) }
    case "radacini":   // text pe intrare, câte o propoziție pe linie → rădăcinile, fără cuvinte de legătură
        while let l = readLine() { let r = Text.cuvinte(l).filter { !Text.goale.contains($0) }.map(Text.radacina); if r.count > 3 { print(r.joined(separator: " ")) } }
    case "fidelitate" where a.count == 3:   // fidelitate <set.jsonl> <raspunsuri.jsonl|-> : filtrul din aplicație; „-” = răspunsul fără model
        struct Q: Codable { var id: String, titlu: String, text: String, intrebare: String }
        struct R: Codable { var id: String, raspuns: String }
        func g(_ x: Q) -> Gasit {
            Gasit(pasaj: Pasaj(fisa: FisaDocument(pachet: "", doc: 0, cheie: "", titlu: x.titlu, tip: .lectie, materie: "", clasa: "", capitol: "", url: "", data: "", sursa: Sursa(nume: "", licenta: ""), cuvinte: ""), nr: 0, titlu: "", text: x.text), scor: 1, acoperire: 1)
        }
        let set = try String(contentsOfFile: a[1], encoding: .utf8).split(separator: "\n").map { try JSONDecoder().decode(Q.self, from: Data($0.utf8)) }
        if a[2] == "-" { for x in set { print(String(decoding: try JSONSerialization.data(withJSONObject: ["id": x.id, "raspuns": Asamblare.extras(x.intrebare, g(x).pasaj), "tr": 0, "sr": 0.0, "anon_kb": 0]), as: UTF8.self)) } }
        else {
            let dupa = Dictionary(uniqueKeysWithValues: set.map { ($0.id, $0) })
            for l in try String(contentsOfFile: a[2], encoding: .utf8).split(separator: "\n") {
                if let r = try? JSONDecoder().decode(R.self, from: Data(l.utf8)), let x = dupa[r.id] { print(r.id, Asamblare.seArata(r.raspuns.trimmingCharacters(in: .whitespacesAndNewlines), x.intrebare, [g(x)]) ? 1 : 0, separator: "\t") }
            }
        }
    case "filtru" where a.count == 2:   // filtru <rezultate cu model.jsonl> : aplică din nou filtrul din aplicație
        for l in try String(contentsOfFile: a[1], encoding: .utf8).split(separator: "\n") {
            guard var x = try JSONSerialization.jsonObject(with: Data(l.utf8)) as? [String: Any], let m = x["model"] as? String, let q = x["completata"] as? String, let f = x["fara_model"] as? String else { print(l); continue }
            let g = (x["pasaje"] as? [[String: Any]] ?? []).map { p in Gasit(pasaj: Pasaj(fisa: FisaDocument(pachet: "", doc: 0, cheie: "", titlu: p["titlu"] as? String ?? "", tip: .lectie, materie: "", clasa: "", capitol: "", url: "", data: "", sursa: Sursa(nume: "", licenta: ""), cuvinte: ""), nr: 0, titlu: p["sectiune"] as? String ?? "", text: p["text"] as? String ?? ""), scor: 1, acoperire: 1) }
            let curat = Asamblare.faraEcou(m, q), bun = Asamblare.seArata(curat, q, g, original: f)
            x["model_acceptat"] = bun; x["fel"] = bun ? "model" : "sursă"; x["ecran"] = bun ? curat : f
            print(String(decoding: try JSONSerialization.data(withJSONObject: x, options: .sortedKeys), as: UTF8.self))
        }
    case "verifica" where a.count == 2:   // ce le lipsește lecțiilor
        let l = try lectii(a[1], ""); var rele = 0
        for d in l { let x = Lectie.lipsuri(d); if !x.isEmpty { rele += 1; print("\(d.cheie): lipsesc \(x.joined(separator: ", "))") } }
        print("\(l.count) lecții, \(rele) incomplete"); if rele > 0 { exit(1) }
    case "scoruri" where a.count == 2:   // întrebări pe intrare → cele mai bune pasaje, fără prag
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) }); c.prag = 0; c.pragArticol = 0
        while let l = readLine() { print("## \(l)"); for g in c.cauta(l, limita: 6).gasite { print(String(format: "%.2f %.2f", g.scor, g.acoperire), g.pasaj.fisa.titlu, "|", g.pasaj.titlu, "|", g.pasaj.text.prefix(110).replacingOccurrences(of: "\n", with: " ")) } }
    case "lipsa" where a.count == 3:   // lipsa <db,db> <intrebari.tsv> : ce cuvinte din întrebare nu apar în primul pasaj
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) })
        for l in try String(contentsOfFile: a[2], encoding: .utf8).split(separator: "\n") where !l.hasPrefix("#") {
            let k = l.split(separator: "\t", omittingEmptySubsequences: false).map(String.init); guard k.count >= 4, let x = c.lipsuri(k[2]) else { continue }
            print([k[0], k[3] == "-" ? "N" : "D", String(format: "%.2f %.2f", x.scor, x.acoperire), x.tip, x.titlu, k[2], x.lipsa].joined(separator: "\t"))
        }
    case "intreaba" where a.count >= 3:   // intreaba <db,db> <întrebare>
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) }), q = a[2...].joined(separator: " ")
        switch Dialog.raspunde(q, dupa: [], in: c).0 {
        case .calcul(let r): print("CALCUL \(r.rezultat)\n" + r.pasi.joined(separator: "\n"))
        case .necunoscut(let x, let k, let m): print("NU ȘTIU. \(m) Apropiate: \(x.map(\.titlu)) \(k)")
        case .mesaj(let t, _): print(t)
        case .aproape(let r, let e): print(Asamblare.nesigur + "\n" + e + "\n"); for g in r.gasite { print(String(format: "%.3f %.2f", g.scor, g.acoperire), g.pasaj.fisa.materie, "|", g.pasaj.fisa.titlu, "|", g.pasaj.titlu) }
        case .gasit(let r, let e): print(e + "\n"); for g in r.gasite { print(String(format: "%.3f %.2f", g.scor, g.acoperire), g.pasaj.fisa.materie, "|", g.pasaj.fisa.titlu, "|", g.pasaj.titlu) }; print(r.corecturi)
        }
    case "lant" where a.count == 3 || a.count == 4:   // lant <db,db> <replici.jsonl> [raspunsuri model.jsonl] : ce ajunge pe ecran, ca în aplicație
        struct L: Codable { var id: String, replici: [String] }
        struct M: Codable { var id: String, raspuns: String }
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) })
        let linii = { (f: String) in try String(contentsOfFile: f, encoding: .utf8).split(separator: "\n").map { Data($0.utf8) } }
        let model = a.count == 4 ? Dictionary(try linii(a[3]).compactMap { try? JSONDecoder().decode(M.self, from: $0) }.map { ($0.id, $0.raspuns) }, uniquingKeysWith: { $1 }) : [:]
        for l in try linii(a[2]) {
            let x = try JSONDecoder().decode(L.self, from: l); var inainte: [String] = []
            for (i, r) in x.replici.enumerated() {
                let id = "\(x.id)#\(i + 1)", t0 = Date(), (raspuns, q) = Dialog.raspunde(r, dupa: inainte, in: c), ms = Date().timeIntervalSince(t0) * 1000; inainte.append(r)
                var o: [String: Any] = ["id": id, "intrebare": r, "completata": q, "cautare_ms": (ms * 10).rounded() / 10]
                switch raspuns {
                case .calcul(let y): o["fel"] = "calcul"; o["ecran"] = y.rezultat; o["pasi"] = y.pasi
                case .necunoscut(let ap, _, let m): o["fel"] = "nu știu"; o["ecran"] = m.isEmpty ? "Nu am informația asta." : "Nu am informația asta. " + m; o["apropiate"] = ap.map(\.titlu)
                case .mesaj(let t, let ap): o["fel"] = "mesaj"; o["ecran"] = t; o["apropiate"] = ap.map(\.titlu)
                case .aproape(let g, let extras):
                    o["fel"] = "nesigur"; o["ecran"] = Asamblare.nesigur + "\n" + extras
                    o["pasaje"] = g.gasite.prefix(5).map { ["titlu": $0.pasaj.fisa.titlu, "sectiune": $0.pasaj.titlu, "scor": String(format: "%.2f", $0.scor), "text": $0.pasaj.text] }
                case .gasit(let g, let extras):
                    o["pasaje"] = g.gasite.prefix(5).map { ["titlu": $0.pasaj.fisa.titlu, "sectiune": $0.pasaj.titlu, "scor": String(format: "%.2f", $0.scor), "text": $0.pasaj.text] }
                    o["fel"] = "sursă"; o["ecran"] = extras; o["fara_model"] = extras
                    // aceleași condiții ca în Model.formuleaza
                    if let prim = g.gasite.first, prim.pasaj.fisa.tip != .lege, !Asamblare.eValoare(prim), extras.count >= Asamblare.preaScurt {
                        o["sistem"] = Asamblare.sistem; o["mesaj"] = Asamblare.mesaj(q, g.gasite, stil: .scurt)
                        if let t = model[id]?.trimmingCharacters(in: .whitespacesAndNewlines) {
                            o["model"] = t; let curat = Asamblare.faraEcou(t, q), bun = Asamblare.seArata(curat, q, g.gasite, original: o["fara_model"] as? String ?? ""); o["model_acceptat"] = bun; if bun { o["ecran"] = curat; o["fel"] = "model" }
                        }
                    }
                }
                print(String(decoding: try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys, .withoutEscapingSlashes]), as: UTF8.self))
            }
        }
    case "evalueaza" where a.count == 3:   // evalueaza <db,db> <intrebari.tsv>: id, fel, întrebare, titlu așteptat (sau „-” la cele fără răspuns)
        let c = Cautare(try a[1].split(separator: ",").map { try Pachet(cale: String($0)) })
        var peFel: [String: (bune: Int, prima: Int, total: Int)] = [:], timp = 0.0
        for l in try String(contentsOfFile: a[2], encoding: .utf8).split(separator: "\n") where !l.hasPrefix("#") {
            let k = l.split(separator: "\t", omittingEmptySubsequences: false).map(String.init); guard k.count >= 4 else { continue }
            let t0 = Date(), r = Dialog.raspunde(k[2], dupa: [], in: c).0; timp += Date().timeIntervalSince(t0)
            var bun = false, prima = false, detaliu = ""
            switch r {
            case .calcul(let x): bun = k[3] == "=" + x.rezultat.replacingOccurrences(of: "\u{202F}", with: " "); prima = bun; detaliu = "calcul \(x.rezultat)"
            case .necunoscut(let ap, _, _): bun = k[3] == "-"; prima = bun; detaliu = "nu știu; apropiate: " + ap.prefix(2).map(\.titlu).joined(separator: " / ")
            case .mesaj: bun = k[3] == "-"; prima = bun; detaliu = "mesaj"   // cere lămuriri, nu inventează
            case .aproape where k[3] == "-": bun = true; prima = true   // spune că nu are un răspuns sigur
            case .gasit(let g, _), .aproape(let g, _):
                let tinte = k[3].split(separator: "|").map { Text.faraDiacritice($0.trimmingCharacters(in: .whitespaces)) }
                let i = g.gasite.prefix(5).firstIndex { x in tinte.contains { Text.faraDiacritice(x.pasaj.fisa.titlu) == $0 } }
                bun = i != nil; prima = i == 0; detaliu = g.gasite.prefix(3).map { "\($0.pasaj.fisa.titlu) (\(String(format: "%.2f", $0.scor)))" }.joined(separator: " / ")
            }
            var s = peFel[k[1]] ?? (0, 0, 0); s.total += 1; if bun { s.bune += 1 }; if prima { s.prima += 1 }; peFel[k[1]] = s
            if !bun { print("GREȘIT\t\(k[0])\t\(k[2])\taștept: \(k[3])\tam: \(detaliu)") }
        }
        print("\n| Set | Întrebări | În primele 5 | Pe primul loc |\n| --- | ---: | ---: | ---: |")
        for (f, s) in peFel.sorted(by: { $0.key < $1.key }) { print("| \(f) | \(s.total) | \(s.bune) (\(100 * s.bune / s.total)%) | \(s.prima) (\(100 * s.prima / s.total)%) |") }
        print(String(format: "\nTimp mediu: %.1f ms", 1000 * timp / Double(max(1, peFel.values.reduce(0) { $0 + $1.total }))))
    default: oprit("comenzi: lectii, pachet, verifica, intreaba, evalueaza")
    }
} catch { oprit("\(error)") }
