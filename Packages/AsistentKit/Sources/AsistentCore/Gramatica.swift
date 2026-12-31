import Foundation

/// Modul și timpul unui verb dat într-un exemplu, după forma lui. Când forma e ambiguă, nu răspunde.
enum Gramatica {
    static func verb(_ q: String) -> RezultatCalcul? {
        let t = Text.faraDiacritice(q).lowercased()
        guard t.range(of: #"\bla ce (?:mod|timp)\b|\bce (?:mod|timp) (?:e|este|are|verbal)\b|\bmodul (?:si timpul )?(?:verbului|verbal)|\btimpul verbului|\bmodul si timpul"#, options: .regularExpression) != nil else { return nil }
        // exemplul stă între ghilimele sau după „din”, „verbul”
        guard let ex = Calcul.gaseste(#"[„"«]([^„”"»]+)[”"»]"#, q)?[1] ?? Calcul.gaseste(#"(?i)\b(?:verbul(?:ui)?(?: din)?|din|în|in) (?:propoziția |propozitia |forma |exemplul )?([\p{L} -]+?)\W*$"#, q)?[1] else { return nil }
        let d = " " + Text.faraDiacritice(ex).lowercased().replacingOccurrences(of: #"[^a-z-]+"#, with: " ", options: .regularExpression) + " "
        func g(_ r: String) -> String? { Calcul.gaseste(r, d)?[0].trimmingCharacters(in: .whitespaces) }
        let CL = #"(?:(?:ma|te|se|ne|va|imi|iti|isi|mi|ti|si|il|o|ii|i|le|l|mai|tot|si) )*"#, PART = #"(?:[a-z]+(?:at|it|ut|is|us|es|as|rs|ns|ps|pt|rt)|fost|facut|dus|spus)"#, INF = #"(?:fi|[a-z]+(?:a|e|i|ea))"#
        let r: (String, String, String)?
        if let x = g(#" (?:m-|te-|s-|ne-|v-|l-|le-|i-|mi-|ti-|si-)?(?:as|ai|ar|am|ati) \#(CL)fi \#(PART) "#), x.range(of: #"(?:^|-)(?:as|ar|ati|ai|am) "#, options: .regularExpression) != nil { r = ("condițional-optativ", "perfect", x) }
        else if let x = g(#" (?:sa |s-)(?:nu )?\#(CL)fi \#(PART) "#) { r = ("conjunctiv", "perfect", x) }
        else if let x = g(#" (?:sa |s-)(?:nu )?\#(CL)[a-z]+ "#) { r = ("conjunctiv", "prezent", x) }
        else if let x = g(#" (?:voi|vei|va|vom|veti|vor) \#(CL)fi \#(PART) "#) { r = ("indicativ", "viitor anterior", x) }
        else if let x = g(#" (?:m-|te-|s-|ne-|v-|l-|le-|i-|mi-|ti-|si-)?(?:am|ai|a|au|ati) \#(CL)\#(PART) "#) { r = ("indicativ", "perfect compus", x) }
        else if let x = g(#" (?:m-|te-|s-|ne-|v-|l-|le-|i-|mi-|ti-|si-)?(?:as|ai|ar|am|ati) \#(CL)\#(INF) "#) { r = ("condițional-optativ", "prezent", x) }
        else if let x = g(#" (?:voi|vei|va|vom|veti|vor) \#(CL)\#(INF) "#) { r = ("indicativ", "viitor", x) }
        else if let x = g(#" [a-z]{2,}(?:and|ind)(?:u-[a-z]+)? "#) { r = ("gerunziu", "", x) }
        else if let x = g(#" nu [a-z]+(?:a|e|i|ea) "#), d.split(separator: " ").count <= 3, !x.hasSuffix(" e") { r = ("imperativ", "", x) }
        else if let x = g(#" [a-z]+(?:sem|sesi|sesem|seram|serati|sera) "#), x.hasSuffix("sem") || x.hasSuffix("sesi") || x.hasSuffix("sera") && x.contains("se") && x.count > 6 { r = ("indicativ", "mai-mult-ca-perfect", x) }
        else if let x = g(#" [a-z]{2,}(?:eam|eai|eau|eati|iam|iai|iau) "#), !["iau", "vreau", "beau", "stau", "dau"].contains(x) { r = ("indicativ", "imperfect", x) }
        else { r = nil }
        guard let r else { return nil }
        let de = ["condițional-optativ": "Auxiliarul „aș, ai, ar, am, ați, ar” + infinitivul (sau „fi” + participiul, la perfect).", "conjunctiv": "Se recunoaște după „să”.", "gerunziu": "Se recunoaște după terminația „-ând” sau „-ind”.", "imperativ": "Exprimă un ordin sau un îndemn."]
        let ti = ["viitor": "„voi, vei, va, vom, veți, vor” + infinitivul.", "perfect compus": "„am, ai, a, am, ați, au” + participiul.", "viitor anterior": "„voi, vei…” + „fi” + participiul.", "imperfect": "Acțiune trecută, neterminată: „mergeam”.", "mai-mult-ca-perfect": "Acțiune trecută, terminată înaintea alteia: „mersesem”."]
        return RezultatCalcul(rezultat: "Modul \(r.0)\(r.1.isEmpty ? "" : ", timpul \(r.1)")", pasi: ["Forma: „\(r.2)”.", de[r.0] ?? ti[r.1] ?? ""])
    }
}

extension Cautare {
    /// „De ce e București capitala Bulgariei?”: capitala se verifică în articolul țării înainte de orice răspuns.
    func capitalaGresita(_ q: String) -> (gasit: Gasit, text: String)? {
        guard let g = Calcul.gaseste(#"(?i)^\W*(?:de ce|din ce cauză|din ce cauza|de când|de cand|cum de|cum a ajuns|când a devenit|cand a devenit|e adevărat că|e adevarat ca)\s+(?:e|este|a fost|era)?\s*(?:ales[aă]?\s+)?(\p{L}[\p{L} -]+?) (?:e |este |a fost |a fost aleasă )?capitala (?:lui )?(\p{L}[\p{L} -]+?)\W*$"#, q) else { return nil }
        guard let x = atribut("care este capitala " + g[2]), x.sigur, let c = Calcul.gaseste(#"Capitala: ([^\n]+)"#, x.text)?[1] else { return nil }
        let a = Set(Text.cuvinte(c).map(Text.radacina)), b = Text.cuvinte(g[1]).filter { !Text.goale.contains($0) }.map(Text.radacina)
        guard !b.isEmpty, a.isDisjoint(with: b) else { return nil }
        return (x.gasit, "\(g[1].prefix(1).uppercased() + g[1].dropFirst()) nu este capitala \(g[2]). Capitala \(g[2]): \(c)")
    }
    /// „Cu câte țări se învecinează România?”: vecinii enumerați în lecție sau în articol, numărați.
    func vecini(_ q: String) -> (gasit: Gasit, text: String)? {
        let t = Text.cuvinte(q).joined(separator: " ")
        guard let g = Calcul.gaseste(#"(?:cu )?(?:cate|ce) (?:tari|state) (?:se |este |e )?(?:invecin\w*|margin\w*|vecine?\w*)(?: cu| are)? ([a-z ]+)$|^cu (?:cine|cate tari|ce tari) (?:se )?(?:invecin\w*|margin\w*) ([a-z ]+)$|^(?:cati|ce) vecini are ([a-z ]+)$|^(?:care sunt )?vecinii ([a-z ]+)$"#, t) else { return nil }
        let x = Text.cuvinte(g[1] + g[2] + g[3]).filter { !Text.goale.contains($0) }.map(Text.radacina); guard let tara = x.first, x.count <= 3 else { return nil }
        let r = cauta("vecinii " + (g[1] + g[2] + g[3])), art = pachete.filter(\.enciclopedie).flatMap { p in p.intocmai(g[1] + g[2] + g[3]).prefix(2).flatMap { (try? p.pasaje(doc: $0))?.prefix(12) ?? [] } }
        for p in r.gasite.map(\.pasaj) + r.aproape.map(\.pasaj) + art {
            guard Set(Text.cuvinte(p.fisa.titlu + " " + p.text).map(Text.radacina)).contains(tara) else { continue }
            for s in Text.propozitii(p.text) {
                guard let m = Calcul.gaseste(#"(?i)(?:[Vv]ecinii(?: \p{L}+)?(?: sunt|:)|se învecinează(?: \p{L}+)? cu|are graniță(?: comună)? cu|se mărginește cu) ([^.;:]+)"#, s)?[1] else { continue }
                let n = Probleme.toateGrupurile(#"\p{Lu}[\p{L}-]+(?: (?:de |și )?\p{Lu}[\p{L}-]+)*"#, m).map { $0[0] }.filter { !$0.hasPrefix("Marea ") && !$0.hasPrefix("Oceanul ") && !["Nord", "Sud", "Est", "Vest"].contains($0) }
                let l = n.flatMap { $0.contains(" și ") ? $0.components(separatedBy: " și ") : [$0] }; guard l.count >= 2, Set(l).count == l.count, !l.contains(where: { Set(Text.cuvinte($0).map(Text.radacina)).contains(tara) }), Set(Text.cuvinte(p.fisa.titlu + " " + s).map(Text.radacina)).contains(tara) else { continue }
                return (Gasit(pasaj: p, scor: 1.2, acoperire: 1), "\(l.count) țări: " + l.dropLast().joined(separator: ", ") + " și " + l.last! + ".")
            }
        }
        return nil
    }
}
