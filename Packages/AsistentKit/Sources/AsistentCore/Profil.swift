import Foundation

/// Profilul de liceu: ce materii apar primele, ce intră în carduri și în quizul amestecat, ce probe are Modul Bac.
public enum Profil: String, CaseIterable, Sendable, Identifiable {
    case mateInfo, stiinteNaturii, filologie, stiinteSociale, toate
    public var id: String { rawValue }
    public var nume: String {
        switch self {
        case .mateInfo: "Mate-info"
        case .stiinteNaturii: "Științe ale naturii"
        case .filologie: "Filologie"
        case .stiinteSociale: "Științe sociale"
        case .toate: "Toate materiile"
        }
    }
    /// Materiile principale, în ordinea importanței. Goală înseamnă fără preferință.
    public var materii: [String] {
        switch self {
        case .mateInfo: ["Matematică", "Informatică", "Fizică", "Limba și literatura română", "Chimie", "Biologie", "Logică"]
        case .stiinteNaturii: ["Biologie", "Chimie", "Fizică", "Matematică", "Limba și literatura română", "Informatică", "Logică"]
        case .filologie: ["Limba și literatura română", "Istorie", "Geografie", "Limba engleză", "Limba franceză", "Logică", "Psihologie"]
        case .stiinteSociale: ["Limba și literatura română", "Istorie", "Geografie", "Psihologie", "Economie", "Logică", "Filosofie"]
        case .toate: []
        }
    }
    /// Materiile din care se iau cardurile noi și quizul amestecat.
    public var deExersat: [String] { Array(materii.prefix(4)) }

    public static let clase = ["IX", "X", "XI", "XII"]
    /// Clasele din care se exersează: de la a IX-a până la clasa aleasă. Gol înseamnă toate, și gimnaziul.
    public func deExersat(pana clasa: String) -> [String] {
        guard let i = Self.clase.firstIndex(of: clasa) else { return self == .toate ? [] : Self.clase }
        return Array(Self.clase[...i])
    }

    public struct Proba: Sendable, Equatable { public let nume: String, materii: [String] }
    /// Probele scrise de la Bacalaureat. Goală înseamnă că se arată toate materiile.
    public var probe: [Proba] {
        let romana = Proba(nume: "Proba comună", materii: ["Limba și literatura română"])
        let umana = Proba(nume: "La alegere", materii: ["Geografie", "Logică", "Psihologie", "Economie", "Filosofie"])
        switch self {
        case .mateInfo: return [romana, Proba(nume: "Proba profilului", materii: ["Matematică"]), Proba(nume: "La alegere", materii: ["Informatică", "Fizică", "Chimie", "Biologie"])]
        case .stiinteNaturii: return [romana, Proba(nume: "Proba profilului", materii: ["Matematică"]), Proba(nume: "La alegere", materii: ["Biologie", "Chimie", "Fizică", "Informatică"])]
        case .filologie, .stiinteSociale: return [romana, Proba(nume: "Proba profilului", materii: ["Istorie"]), umana]
        case .toate: return []
        }
    }
    /// Întâi materiile profilului, apoi restul în ordinea primită.
    public func ordoneaza<T>(_ l: [T], _ materie: (T) -> String) -> [T] {
        let loc = Dictionary(uniqueKeysWithValues: materii.enumerated().map { ($0.element, $0.offset) })
        return l.enumerated().sorted { (loc[materie($0.element)] ?? 99, $0.offset) < (loc[materie($1.element)] ?? 99, $1.offset) }.map(\.element)
    }
}
