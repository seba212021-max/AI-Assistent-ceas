#if targetEnvironment(simulator)
import AsistentCore
import Foundation

/// Proba de rezistență din simulator (`-ecran proba`, opțional `-model <cale>`). Nu intră în varianta de ceas.
/// Trece prin același drum ca o întrebare pusă din butoane și scrie rezultatul în proba.json.
@MainActor enum Proba {
    /// Modelul dat la pornire, ca să nu fie nevoie de o descărcare în timpul probei.
    static let model: URL? = UserDefaults.standard.string(forKey: "model").map { URL(fileURLWithPath: $0) }

    struct Rand: Codable { var pas: String, milisecunde: Double, amprentaMB: Double, rezidentaMB: Double, detaliu: String }
    static func dePornire() -> Double {   // milisecunde de când sistemul a pornit procesul
        var k = kinfo_proc(), n = MemoryLayout<kinfo_proc>.stride, mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, 4, &k, &n, nil, 0) == 0 else { return -1 }
        let t = k.kp_proc.p_starttime; return (Date().timeIntervalSince1970 - Double(t.tv_sec) - Double(t.tv_usec) / 1e6) * 1000
    }
    static func ruleaza(_ m: Model) async {
        var r: [Rand] = []
        func noteaza(_ pas: String, _ ms: Double = 0, _ d: String = "") {
            r.append(Rand(pas: pas, milisecunde: ms, amprentaMB: Double(Memorie.amprenta) / 1e6, rezidentaMB: Double(Memorie.rezidenta) / 1e6, detaliu: d))
            try? JSONEncoder().encode(r).write(to: URL.applicationSupportDirectory.appending(path: "proba.json"), options: .atomic)
        }
        func ms(_ t: ContinuousClock.Instant) -> Double { let d = ContinuousClock.now - t; return Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15 }
        func intreaba(_ q: String, pana sec: Double = 120) async -> Schimb? {
            m.intreaba(q); let t = ContinuousClock.now
            while !(m.schimburi.last?.gata ?? false), ms(t) < sec * 1000 { try? await Task.sleep(for: .milliseconds(5)) }
            return m.schimburi.last
        }
        noteaza("pornire", dePornire(), "de la pornirea procesului până la baza deschisă")
        // 50 de întrebări diferite, luate din întrebările lecțiilor
        let q = await m.biblioteca.quiz(nil, limita: 50).map(\.intrebare.text); var cautari: [Double] = [], cuText = 0
        for (i, x) in q.enumerated() {
            let t = ContinuousClock.now; _ = await m.biblioteca.raspunde(x, dupa: []); cautari.append(ms(t))
            if let s = await intreaba(x), s.gata, !s.text.isEmpty { cuText += 1 }
            if i == 0 || (i + 1) % 10 == 0 { noteaza("întrebarea \(i + 1)", cautari.max() ?? 0) }
        }
        cautari.sort(); noteaza("50 de întrebări", cautari.isEmpty ? 0 : cautari[cautari.count / 2], "cu răspuns afișat: \(cuText) din \(q.count); căutarea cea mai lentă \(Int(cautari.last ?? 0)) ms")
        if let u = m.caleModel {
            m.foloseste = true
            let t = ContinuousClock.now; var primul = 0.0, pasi = Set<Int>()
            m.intreaba("ce este mitoza")
            while !(m.schimburi.last?.gata ?? false), ms(t) < 240_000 {
                if m.schimburi.last?.fel == .model { if primul == 0 { primul = ms(t) }; pasi.insert(m.schimburi.last!.text.count) }
                try? await Task.sleep(for: .milliseconds(20))
            }
            noteaza("model: răspuns", primul, "\(u.lastPathComponent); afișat în \(pasi.count) trepte; \(m.stat.tokeniRaspuns) tokeni, \(String(format: "%.1f", m.stat.viteza)) tokeni/s; rămas pe ecran: \(m.schimburi.last?.fel == .model ? "textul modelului" : "textul sursei"); „\(m.schimburi.last?.text ?? "")”")
            // oprire la jumătate
            m.intreaba("ce este fotosinteza"); let t2 = ContinuousClock.now
            while m.schimburi.last?.fel != .model, !(m.schimburi.last?.gata ?? false), ms(t2) < 120_000 { try? await Task.sleep(for: .milliseconds(5)) }
            try? await Task.sleep(for: .milliseconds(300)); let t3 = ContinuousClock.now; m.opreste()
            while !(m.schimburi.last?.gata ?? false), ms(t3) < 20_000 { try? await Task.sleep(for: .milliseconds(5)) }
            let oprit = m.schimburi.last?.text.count ?? 0; try? await Task.sleep(for: .seconds(1))
            noteaza("model: oprire", ms(t3) - 1000, "textul nu mai crește: \(oprit == m.schimburi.last?.text.count ? "da" : "NU")")
            // avertismentul de memorie sau de căldură: modelul se descarcă, aplicația răspunde mai departe
            noteaza("model: încărcat", 0, m.motor.incarcat ? "încărcat" : "NU e încărcat")
            m.renuntaLaModel("The watch is low on memory."); let t4 = ContinuousClock.now
            while m.motor.incarcat, ms(t4) < 20_000 { try? await Task.sleep(for: .milliseconds(5)) }
            noteaza("model: descărcat la avertisment", ms(t4), m.motor.incarcat ? "NU s-a descărcat" : "descărcat")
            let s = await intreaba("ce este un silogism"); noteaza("răspuns după avertisment", 0, s?.fel == .sursa && !(s?.text.isEmpty ?? true) ? "din sursă" : "NU a răspuns")
        }
        noteaza("gata", 0, "vârf \(String(format: "%.1f", Double(Memorie.varf) / 1e6)) MB")
    }
}
#endif
