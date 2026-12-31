import Foundation
import WatchKit
import os

/// Memoria așa cum o socotește sistemul când decide ce aplicație închide.
enum Memorie {
    private static func info() -> task_vm_info_data_t? {
        var i = task_vm_info_data_t()
        var n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &i) { p in p.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
        return r == KERN_SUCCESS ? i : nil
    }
    /// Amprenta (phys_footprint): fișierele mapate și neschimbate nu intră aici.
    static var amprenta: Int { Int(info()?.phys_footprint ?? 0) }
    /// Vârful amprentei de la pornirea aplicației.
    static var varf: Int { Int(info()?.ledger_phys_footprint_peak ?? 0) }
    /// Tot ce e în memorie acum, cu paginile din fișierul modelului.
    static var rezidenta: Int { Int(info()?.resident_size ?? 0) }
    /// Cât mai poate cere aplicația până la limită. 0 în simulator.
    static var ramasa: Int { os_proc_available_memory() }
    static var limita: Int { ramasa > 0 ? amprenta + ramasa : 0 }
}

extension ProcessInfo.ThermalState {
    var nume: String { switch self { case .nominal: "Normal"; case .fair: "Călduț"; case .serious: "Cald"; case .critical: "Supraîncălzit"; @unknown default: "Necunoscut" } }
    var preaCald: Bool { self == .serious || self == .critical }
}

/// Jurnalul testului de memorie. Fiecare pas se scrie pe disc înainte să înceapă,
/// deci dacă sistemul închide aplicația, la următoarea pornire se vede unde s-a oprit.
struct JurnalTest: Codable {
    struct Pas: Codable, Identifiable { var id: Int; var nume: String; var amprenta: Int; var rezidenta: Int; var ramasa: Int }
    var inceput = Date(), pasi: [Pas] = [], terminat = false, rezumat = ""

    static var fisier: URL { URL.applicationSupportDirectory.appending(path: "test-memorie.json") }
    static func citeste() -> JurnalTest? { (try? Data(contentsOf: fisier)).flatMap { try? JSONDecoder().decode(JurnalTest.self, from: $0) } }
    mutating func noteaza(_ n: String) { pasi.append(Pas(id: pasi.count, nume: n, amprenta: Memorie.amprenta, rezidenta: Memorie.rezidenta, ramasa: Memorie.ramasa)); scrie() }
    func scrie() { try? JSONEncoder().encode(self).write(to: JurnalTest.fisier, options: .atomic) }
}
