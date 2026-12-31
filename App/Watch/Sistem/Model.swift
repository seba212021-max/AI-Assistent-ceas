import AsistentCore
import Foundation
import Observation
import SwiftUI
import WatchKit

/// O întrebare și răspunsul ei, așa cum se văd în conversație.
struct Schimb: Identifiable {
    enum Fel { case calcul, sursa, model, mesaj, nesigur, necunoscut }
    let id = UUID()
    let intrebare: String
    var fel: Fel = .sursa
    var text = ""
    var pasi: [String] = []
    var gasite: [Gasit] = []
    var apropiate: [FisaDocument] = []
    var corecturi: [String: String] = [:]
    var gata = false
    var nota = ""
    var stil: Stil = .scurt
}

@MainActor @Observable
final class Model {
    // stare vizibilă
    var orb: StareOrb = .asteapta
    var schimburi: [Schimb] = []
    var drum = NavigationPath()
    var materii: [(materie: String, documente: Int)] = []
    var fapt: Pasaj?
    var avertisment: String?          // o problemă pe care utilizatorul trebuie să o știe
    var intampina = false             // ecranul de la prima pornire
    var stat = MotorAI.Statistica()
    var motivFaraAI: String?          // de ce nu răspunde modelul acum
    var genereaza = false
    var foloseste: Bool { didSet { UserDefaults.standard.set(foloseste, forKey: "folosesteModel"); if !foloseste { Task { await motor.elibereaza() } } } }
    /// Materiile profilului apar primele și dau cardurile, quizul amestecat și probele din Modul Bac.
    var profil: Profil { didSet { UserDefaults.standard.set(profil.rawValue, forKey: "profil") } }
    /// Clasa aleasă; goală înseamnă tot liceul.
    var clasa: String { didSet { UserDefaults.standard.set(clasa, forKey: "clasa") } }
    var deExersat: [String] { profil.deExersat(pana: clasa) }
    var vibratii: Bool { didSet { UserDefaults.standard.set(vibratii, forKey: "vibratii") } }

    let depozit: Depozit
    let utilizator: Utilizator
    let descarcari: Descarcari
    let biblioteca = Biblioteca()
    @ObservationIgnored let motor = MotorAI()
    @ObservationIgnored private var lucru: Task<Void, Never>?
    @ObservationIgnored private var presiune: DispatchSourceMemoryPressure?
    @ObservationIgnored private var revenire: Task<Void, Never>?

    init() {
        let u = UserDefaults.standard
        // AI-ul e oprit din start: textul original răspunde mai corect (Evaluare/model)
        u.register(defaults: ["folosesteModel": false, "vibratii": true, "profil": Profil.mateInfo.rawValue])
        // steagul rămâne ridicat doar dacă sistemul a închis aplicația cât lucra modelul
        let inchisa = u.bool(forKey: "modelInLucru")
        if inchisa { u.set(false, forKey: "modelInLucru"); u.set(false, forKey: "folosesteModel") }
        foloseste = u.bool(forKey: "folosesteModel"); vibratii = u.bool(forKey: "vibratii"); profil = Profil(rawValue: u.string(forKey: "profil") ?? "") ?? .mateInfo; clasa = u.string(forKey: "clasa") ?? ""
        let radacina = URL.applicationSupportDirectory.appending(path: "Asistent")
        // fără aceste două fișiere aplicația nu are ce arăta; un eșec aici înseamnă disc plin
        var probleme: [String] = []
        if let d = try? Depozit(radacina: radacina) { depozit = d } else { depozit = try! Depozit(radacina: URL.temporaryDirectory.appending(path: "Asistent")); probleme.append("The watch storage cannot be written. Free some space, then reopen the app.") }
        if let x = try? Utilizator(cale: radacina.appending(path: "utilizator.db").path) { utilizator = x } else { utilizator = try! Utilizator(cale: ":memory:"); probleme.append("History and progress cannot be saved right now.") }
        if !probleme.isEmpty { avertisment = probleme.joined(separator: " ") }
        intampina = !u.bool(forKey: "intampinat") && u.string(forKey: "ecran") == nil
        descarcari = Descarcari(depozit: depozit)
        descarcari.laInstalare = { [weak self] in Task { await self?.deschideDatele() } }
        urmaresteMemoria()
        if inchisa { motivFaraAI = "The app was closed last time while the model was working, probably out of memory." }
    }

    /// Cu două modele instalate se alege mereu același, primul în ordine alfabetică.
    var caleModel: URL? {
        #if targetEnvironment(simulator)
        if let u = Proba.model { return u }
        #endif
        return depozit.active.filter { $0.value.fel == .model }.keys.sorted().first.flatMap { depozit.cale($0) }
    }

    func deschideDatele() async {
        let cai = depozit.active.filter { $0.value.fel != .model }.keys.sorted().compactMap { depozit.cale($0) }
        await biblioteca.deschide(cai)
        let rele = await biblioteca.nedeschise
        if !rele.isEmpty { avertisment = "Some data could not be opened: \(rele.joined(separator: ", ")). Update the app or download it again from Data." }
        materii = await biblioteca.materii()
        fapt = await biblioteca.faptulZilei(Int(Date().timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT())) / 86400)
    }

    // MARK: Protecția memoriei și a temperaturii

    private func urmaresteMemoria() {
        let s = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        s.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.renuntaLaModel("The watch is low on memory.") } }
        s.resume(); presiune = s
        NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if ProcessInfo.processInfo.thermalState.preaCald { self?.renuntaLaModel("The watch is too hot.") } else if self?.motivFaraAI == "The watch is too hot." { self?.motivFaraAI = nil }
            }
        }
    }
    func renuntaLaModel(_ motiv: String) {
        motivFaraAI = motiv
        Task { await motor.elibereaza() }
    }

    // MARK: Întrebări

    func vibreaza(_ h: WKHapticType) { if vibratii { WKInterfaceDevice.current().play(h) } }
    func pune(_ s: StareOrb) { revenire?.cancel(); orb = s }
    private func revino(dupa: Double) { revenire?.cancel(); revenire = Task { try? await Task.sleep(for: .seconds(dupa)); if !Task.isCancelled { orb = descarcari.stare == .activ ? .actualizeaza : .asteapta } } }

    func intreaba(_ q: String) {
        let q = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        opreste()
        let inainte = schimburi.suffix(6).map(\.intrebare)
        schimburi.append(Schimb(intrebare: q))
        if schimburi.count > 20 { schimburi.removeFirst() }
        let id = schimburi.last!.id
        vibreaza(.start); pune(.cauta)
        lucru = Task { await raspunde(id, q, dupa: inainte) }
    }
    func opreste() { motor.cereOprire(); lucru?.cancel(); genereaza = false }
    private func schimba(_ id: UUID, _ f: (inout Schimb) -> Void) { if let i = schimburi.firstIndex(where: { $0.id == id }) { f(&schimburi[i]) } }

    private func raspunde(_ id: UUID, _ scris: String, dupa inainte: [String]) async {
        let inceput = ContinuousClock.now
        let (r, q) = await biblioteca.raspunde(scris, dupa: inainte)
        // căutarea e de obicei instantanee; orbul are nevoie de o clipă ca trecerea să se vadă
        let ramas = Duration.milliseconds(420) - (ContinuousClock.now - inceput)
        if ramas > .zero { try? await Task.sleep(for: ramas) }
        // oprită cât căuta: nu rămâne la „Searching…”
        guard !Task.isCancelled else { return schimba(id) { if !$0.gata { $0.fel = .mesaj; $0.text = "Am oprit căutarea."; $0.nota = "Stopped"; $0.gata = true } } }
        switch r {
        case .calcul(let c):
            schimba(id) { $0.fel = .calcul; $0.text = c.rezultat; $0.pasi = c.pasi; $0.gata = true }
            incheie(id, .raspunde)
        case .mesaj(let t, let a):
            schimba(id) { $0.fel = .mesaj; $0.text = t; $0.apropiate = a; $0.gata = true }
            incheie(id, .raspunde)
        case .aproape(let g, let extras):   // fără AI: un text nesigur nu se reformulează
            schimba(id) { $0.fel = .nesigur; $0.gasite = g.gasite; $0.corecturi = g.corecturi; $0.text = Asamblare.nesigur + "\n\n" + extras; $0.gata = true }
            incheie(id, .nuStie)
        case .necunoscut(let a, let c, let m):
            schimba(id) { $0.fel = .necunoscut; $0.text = m.isEmpty ? "Nu am informația asta." : "Nu am informația asta. " + m; $0.apropiate = a; $0.corecturi = c; $0.gata = true }
            incheie(id, .nuStie)
        case .gasit(let g, let extras):
            schimba(id) { $0.gasite = g.gasite; $0.corecturi = g.corecturi; $0.text = extras }
            await formuleaza(id, q, g.gasite, .scurt)
        }
    }

    private func incheie(_ id: UUID, _ s: StareOrb) {
        pune(s); vibreaza(s == .nuStie ? .failure : .success)
        revino(dupa: s == .nuStie ? 3.5 : 2.2)
        if let x = schimburi.first(where: { $0.id == id }) {
            let f = x.gasite.first?.pasaj.fisa
            salveaza { try utilizator.noteaza(intrebare: x.intrebare, raspuns: x.text, sursa: f.map { "\($0.titlu) · \($0.sursa.nume)" } ?? "", cheie: f?.cheie ?? "", fel: "\(x.fel)") }
        }
    }

    /// Modelul reformulează pasajul găsit. Legile și modul fără AI arată textul exact.
    private func formuleaza(_ id: UUID, _ q: String, _ g: [Gasit], _ stil: Stil) async {
        func direct(_ nota: String = "") { schimba(id) { $0.fel = .sursa; $0.gata = true; $0.nota = nota }; incheie(id, .raspunde) }
        guard let prim = g.first, prim.pasaj.fisa.tip != .lege, !(stil == .scurt && Asamblare.eValoare(prim)), foloseste, let u = caleModel, motivFaraAI == nil else { return direct() }
        let original = schimburi.first { $0.id == id }?.text ?? ""
        if stil == .scurt, original.count < Asamblare.preaScurt { return direct() }
        do {
            pune(.gandeste); genereaza = true
            UserDefaults.standard.set(true, forKey: "modelInLucru")
            defer { genereaza = false; UserDefaults.standard.set(false, forKey: "modelInLucru") }
            try await motor.incarca(u)
            var scris = ""
            for try await e in motor.genereaza(sistem: Asamblare.sistem, mesaj: Asamblare.mesaj(q, g, stil: stil), maxim: stil == .detalii ? 200 : 120) {
                switch e {
                case .text(let t):
                    if scris.isEmpty { pune(.raspunde); schimba(id) { $0.fel = .model } }
                    scris += t
                    let curent = scris.trimmingCharacters(in: .whitespacesAndNewlines)
                    schimba(id) { $0.text = curent }
                case .gata(let s): stat = s
                }
            }
            // oprit la mijloc: ce s-a scris trece prin același filtru ca un răspuns întreg
            guard !Task.isCancelled else {
                let s = Asamblare.faraEcou(scris, q), bun = !s.isEmpty && Asamblare.seArata(s, q, g, original: "")
                schimba(id) { if bun { $0.text = s } else { $0.text = original; $0.fel = .sursa }; $0.gata = true; $0.nota = "Stopped" }; return revino(dupa: 0)
            }
            // ce nu apare în sursă nu se arată: revine textul original
            let final = Asamblare.faraEcou(scris, q), bun = Asamblare.seArata(final, q, g, original: stil == .scurt ? original : "")
            schimba(id) { if bun { $0.text = final } else { $0.text = original; $0.fel = .sursa }; $0.gata = true }
            incheie(id, .raspunde)
        } catch {
            schimba(id) { $0.text = original }
            direct(error.localizedDescription)
        }
    }

    /// „Explică mai simplu” și „Detalii” pentru un răspuns deja dat.
    func altfel(_ s: Schimb, _ stil: Stil) {
        opreste()
        schimba(s.id) { $0.gata = false; $0.stil = stil }
        vibreaza(.click)
        lucru = Task {
            guard let p = s.gasite.first?.pasaj else { return }
            // fără model: secțiunea potrivită din lecție sau pasajul întreg
            let toate = await biblioteca.citeste(p.fisa).pasaje
            let text = stil == .simplu ? Asamblare.simplu(p, toate) : Asamblare.detalii(p, toate)
            schimba(s.id) { $0.text = text }
            await formuleaza(s.id, s.intrebare, s.gasite, stil)
        }
    }

    func stergeTot() { opreste(); schimburi = []; salveaza { try utilizator.stergeTot() } }
    /// Istoricul, cardurile și favoritele: dacă scrierea nu reușește, utilizatorul află, nu se pierde pe tăcute.
    func salveaza(_ f: () throws -> Void) { do { try f() } catch { avertisment = "Could not save: \(error.localizedDescription)" } }

    // MARK: Prim-plan și fundal

    func activ(_ da: Bool) {
        if da { Task { await descarcari.verificaDacaTrebuie() } }
        else if !genereaza { Task { await motor.elibereaza() } }   // în fundal nu ținem memorie ocupată
    }
    static func programeazaVerificarea() {
        WKApplication.shared().scheduleBackgroundRefresh(withPreferredDate: Date().addingTimeInterval(12 * 3600), userInfo: nil) { _ in }
    }
}
