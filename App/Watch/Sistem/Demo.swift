import AsistentCore
import SwiftUI

/// Scene pentru capturile din simulator: `-ecran <nume>`. În folosirea normală nu face nimic.
@MainActor enum Demo {
    static func porneste(_ m: Model) {
        guard let e = UserDefaults.standard.string(forKey: "ecran") else { return }
        func du(_ d: Destinatie) { m.drum.append(d) }
        func intreaba(_ q: String) { m.intreaba(q); du(.conversatie) }
        switch e {
        case "materii": du(.materii)
        case "clase": du(.materie("Biologie"))
        case "lectie": Task { let g = await m.biblioteca.raspunde("mitoza"); if case .gasit(let r, _) = g { m.drum.append(r.gasite[0].pasaj.fisa) } }
        case "sursa": Task { let g = await m.biblioteca.raspunde("mitoza"); if case .gasit(let r, _) = g { m.drum.append(r.gasite[0].pasaj) } }
        case "raspuns": intreaba("ce este mitoza")
        case "calcul": intreaba("rezolvă x²-5x+6=0")
        case "nustiu": intreaba("cine a câștigat campionatul de curling din Atlantida")
        case "quiz": du(.quiz)
        case "bac": du(.bac)
        case "carduri": du(.carduri)
        case "formule": du(.formule)
        case "cronologie": du(.cronologie)
        case "istoric": du(.istoric)
        case "favorite": du(.favorite)
        case "date": du(.date)
        case "date-pachete": m.descarcari.demonstratie(activ: false); du(.date)
        case "date-progres": m.descarcari.demonstratie(activ: true); du(.date)
        case "setari": du(.setari)
        case "diagnostic": du(.diagnostic)
        case let s where s.hasPrefix("orb-"): m.pune(StareOrb(rawValue: String(s.dropFirst(4))) ?? .asteapta)
        default: break
        }
    }
}
