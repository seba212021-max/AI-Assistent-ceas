import AsistentCore
import SwiftUI

/// Scene pentru capturile din simulator: `-ecran <nume>`. În folosirea normală nu face nimic.
@MainActor enum Demo {
    /// `-text mare`: simulatorul de watchOS nu poate schimba mărimea textului din afara aplicației.
    static let text: PartialRangeFrom<DynamicTypeSize> = UserDefaults.standard.string(forKey: "text") == "mare" ? DynamicTypeSize.xxxLarge... : DynamicTypeSize.xSmall...

    static func porneste(_ m: Model) {
        guard let e = UserDefaults.standard.string(forKey: "ecran") else { return }
        func du(_ d: Destinatie) { m.drum.append(d) }
        func intreaba(_ q: String) { m.intreaba(q); du(.conversatie) }
        switch e {
        case "materii": du(.materii)
        case "clase": du(.materie("Biologie"))
        case "lectie": Task { let g = await m.biblioteca.raspunde("mitoza", dupa: []).0; if case .gasit(let r, _) = g { m.drum.append(r.gasite[0].pasaj.fisa) } }
        case "sursa": Task { let g = await m.biblioteca.raspunde("mitoza", dupa: []).0; if case .gasit(let r, _) = g { m.drum.append(r.gasite[0].pasaj) } }
        case "raspuns": intreaba("ce este mitoza")
        case "calcul": intreaba("rezolvă x²-5x+6=0")
        case "nustiu": intreaba("cine a câștigat campionatul de curling din Atlantida")
        case "nesigur": intreaba("TCP sau UDP pentru jocuri?")
        case "urgenta": intreaba("a luat foc o tigaie")
        case "statistici": du(.statistici)
        case "bunvenit": m.intampina = true
        case "quiz": du(.quiz)
        case "bac": du(.bac)
        case "carduri": du(.carduri)
        case "formule": du(.formule)
        case "cronologie": du(.cronologie)
        case "istoric": du(.istoric)
        case "favorite": du(.favorite)
        case "date": du(.date)
        // descărcare adevărată, de la serverul dat cu -adresa: lista, alegerea și pornirea, ca din butoane
        case "date-real": du(.date); Task {
            do { _ = try await m.descarcari.verifica(); m.descarcari.alese = Set(m.descarcari.manifest?.pachete.map(\.id) ?? []); if let l = m.descarcari.manifest { m.descarcari.porneste(m.depozit.deAdus(l, alese: m.descarcari.alese)) } }
            catch { m.avertisment = error.localizedDescription }
        }
        #if targetEnvironment(simulator)
        case "proba": du(.conversatie); Task { await Proba.ruleaza(m) }
        #endif
        case "setari": du(.setari)
        case "diagnostic": du(.diagnostic)
        case let s where s.hasPrefix("orb-"): m.pune(StareOrb(rawValue: String(s.dropFirst(4))) ?? .asteapta)
        default: break
        }
    }
}
