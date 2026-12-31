import AsistentCore
import Foundation
import Observation
import WatchKit

/// Descărcările mari merg printr-o sesiune de fundal: continuă și cu ecranul stins.
/// Fiecare bucată sosită e verificată și lipită de `Depozit`, care știe de unde se reia.
@MainActor @Observable
final class Descarcari: NSObject {
    nonisolated static let sesiuneID = "ro.asistent.ceas.descarcari"
    static var adresa: URL {
        #if targetEnvironment(simulator)
        if let a = UserDefaults.standard.string(forKey: "adresa"), let u = URL(string: a) { return u }   // serverul de probă din CI
        #endif
        return URL(string: "https://github.com/seba212021-max/AI-Assistent-ceas/releases/download/date/manifest.json")!
    }

    enum Stare: Equatable { case nimic, activ, pauza, eroare(String) }
    private(set) var stare: Stare = .nimic
    private(set) var manifest: Manifest?
    private(set) var descarcati = 0
    private(set) var total = 0
    private(set) var acum: String?
    var laInstalare: () -> Void = {}

    let depozit: Depozit
    @ObservationIgnored private var coada: [PachetLa] = []
    @ObservationIgnored private var esecuri: [String: Int] = [:]
    /// Octeții pachetelor deja instalate din descărcarea de acum: fără ei, procentul ar scădea la fiecare instalare.
    @ObservationIgnored private var instalati = 0
    /// Un pachet care nu s-a putut instala: se spune la sfârșit, chiar dacă celelalte au reușit.
    @ObservationIgnored private var eroarePachet: String?
    @ObservationIgnored private var partial: [Int: Int] = [:]
    /// Bucățile se verifică una după alta, în afara firului interfeței; trezirea din fundal așteaptă ultima.
    @ObservationIgnored private var verificari: Task<Void, Never>?
    @ObservationIgnored private var sesiuneGata: Task<URLSession, Never>?
    /// Sistemul a refuzat sesiunea de fundal: descărcăm direct, cât timp aplicația e deschisă.
    private(set) var cuEcranulDeschis = false
    /// Crearea sesiunii de fundal așteaptă un serviciu al sistemului, uneori câteva secunde: niciodată pe firul interfeței.
    private var sesiune: URLSession {
        get async {
            if let t = sesiuneGata { return await t.value }
            let fundal = !cuEcranulDeschis
            let t = Task.detached(priority: .userInitiated) { [self] in Descarcari.creeaza(self, fundal: fundal) }
            sesiuneGata = t
            return await t.value
        }
    }
    private nonisolated static func creeaza(_ d: Descarcari, fundal: Bool) -> URLSession {
        let c = fundal ? URLSessionConfiguration.background(withIdentifier: Descarcari.sesiuneID) : .default
        if fundal { c.isDiscretionary = false; c.sessionSendsLaunchEvents = true } else { c.urlCache = nil }
        c.allowsCellularAccess = false; c.waitsForConnectivity = true
        c.httpMaximumConnectionsPerHost = 2
        c.timeoutIntervalForResource = 3 * 86400
        return URLSession(configuration: c, delegate: d, delegateQueue: .main)
    }
    private func anuleaza() { Task { for t in await sesiune.allTasks { t.cancel() } } }

    private var fisierManifest: URL { depozit.radacina.appending(path: "manifest.json") }
    var aAles: Bool { UserDefaults.standard.object(forKey: "pacheteAlese") != nil }
    var alese: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "pacheteAlese") ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "pacheteAlese") }
    }
    var ultimaVerificare: Date? { UserDefaults.standard.object(forKey: "ultimaVerificare") as? Date }

    init(depozit: Depozit) {
        self.depozit = depozit
        super.init()
        manifest = (try? Data(contentsOf: fisierManifest)).flatMap { try? JSONDecoder().decode(Manifest.self, from: $0) }
        // o descărcare începută înainte de închiderea aplicației continuă singură
        if UserDefaults.standard.bool(forKey: "descarcareActiva") { Task { await reia() } }
        else if UserDefaults.standard.bool(forKey: "descarcarePauza"), !deReluat.isEmpty {   // pusă pe pauză înainte de închidere: rămâne pe pauză
            total = deReluat.reduce(0) { $0 + $1.octeti }; descarcati = deReluat.reduce(0) { $0 + depozit.progres($1) }; stare = .pauza
        }
    }
    /// Pachetele cerute de utilizator și neinstalate încă.
    private var deReluat: [PachetLa] {
        let nume = Set(UserDefaults.standard.stringArray(forKey: "descarcareCoada") ?? [])
        return (manifest?.pachete ?? []).filter { nume.contains($0.fisier) && depozit.active[$0.id]?.versiune != $0.versiune }
    }

    var progres: Double { total > 0 ? min(1, Double(descarcati + partial.values.reduce(0, +)) / Double(total)) : 0 }

    // MARK: Lista de date

    private nonisolated static func aduLista(_ d: Depozit) async throws -> Manifest {
        let a = await adresa
        return try await cuLimita(25) {
            let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 20; c.requestCachePolicy = .reloadIgnoringLocalCacheData
            return try await Descarcator(d, TransportURL(URLSession(configuration: c))).manifest(a)
        }
    }
    /// Aduce lista. Nu trimite nimic despre utilizator: e un fișier public, același pentru toți.
    func verifica() async throws -> [PachetLa] {
        let m: Manifest
        do { m = try await Descarcari.aduLista(depozit) } catch EroareDate.faraRaspuns { m = try await Descarcari.aduLista(depozit) }
        try JSONEncoder().encode(m).write(to: fisierManifest, options: .atomic)
        manifest = m
        if stare != .activ { depozit.curataDescarcari(pastreaza: Set(m.pachete.map(\.fisier))) }
        UserDefaults.standard.set(Date(), forKey: "ultimaVerificare")
        return depozit.deAdus(m, alese: alese)
    }

    /// La deschidere și din fundal: dacă au trecut 5 zile, aduce noutățile mici. Pachetele mari se confirmă de utilizator.
    /// O descărcare pusă pe pauză sau oprită de o eroare nu se înlocuiește: utilizatorul hotărăște când o reia.
    func verificaDacaTrebuie() async {
        guard stare == .nimic, Calendar5.trebuie(ultima: ultimaVerificare), let p = try? await verifica() else { return }
        let mici = p.filter { $0.octeti < 30_000_000 && $0.fel != .model }
        if !mici.isEmpty { porneste(mici) }
    }

    /// Pentru descărcările mari: întrebarea ține cont de starea reală a bateriei.
    static var intrebarePornire: String {
        let c = WKInterfaceDevice.current(); c.isBatteryMonitoringEnabled = true
        let peIncarcator = c.batteryState == .charging || c.batteryState == .full
        return peIncarcator
            ? "The watch is charging. Leave it there, on Wi-Fi: the download continues with the screen off."
            : "The watch is not charging. Put it on the charger, on Wi-Fi, before you start: the download uses a lot of battery."
    }

    // MARK: Pornire, pauză, reluare

    func porneste(_ p: [PachetLa]) {
        guard !p.isEmpty else { return }
        coada = p; esecuri = [:]; partial = [:]; instalati = 0; eroarePachet = nil
        total = p.reduce(0) { $0 + $1.octeti }; descarcati = p.reduce(0) { $0 + depozit.progres($1) }
        // lista se ține minte înaintea verificării spațiului: „Try again” trebuie să știe ce are de adus
        UserDefaults.standard.set(p.map(\.fisier), forKey: "descarcareCoada"); UserDefaults.standard.set(false, forKey: "descarcarePauza")
        do { try depozit.verificaSpatiul(p) } catch { stare = .eroare(error.localizedDescription); return }
        UserDefaults.standard.set(true, forKey: "descarcareActiva")
        stare = .activ
        Task { await cere() }
    }
    func pauza() {
        stare = .pauza; UserDefaults.standard.set(false, forKey: "descarcareActiva"); UserDefaults.standard.set(true, forKey: "descarcarePauza")
        anuleaza()
        partial = [:]
    }
    func reia() async {
        guard manifest != nil else { stare = .nimic; return }   // fără listă: „Update information” o aduce din nou
        let p = deReluat; if p.isEmpty { termina() } else { porneste(p) }
    }
    private func termina() {
        stare = eroarePachet.map { .eroare($0) } ?? .nimic; acum = nil; coada = []; partial = [:]; eroarePachet = nil
        UserDefaults.standard.set(false, forKey: "descarcareActiva"); UserDefaults.standard.set(false, forKey: "descarcarePauza")
    }

    /// Cere bucățile lipsă care nu sunt deja pe drum.
    private func cere() async {
        let sesiune = await sesiune
        let peDrum = Set(await sesiune.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap(\.taskDescription))
        guard stare == .activ else { return }
        numara()
        for p in coada {
            guard let l = try? depozit.lipsa(p) else { continue }
            if l.isEmpty { instaleaza(p); continue }
            for i in l {
                let id = "\(p.fisier)|\(i)"
                guard !peDrum.contains(id), let u = URL(string: p.parti[i].url) else { continue }
                let t = sesiune.downloadTask(with: u)
                t.taskDescription = id; t.countOfBytesClientExpectsToReceive = Int64(p.parti[i].octeti)
                t.resume()
            }
        }
        acum = coada.first?.nume
    }

    private func numara() { descarcati = instalati + coada.reduce(0) { $0 + depozit.progres($1) } }

    private func instaleaza(_ p: PachetLa) {
        let d = depozit
        if coada.contains(where: { $0.id == p.id }) { instalati += p.octeti }
        coada.removeAll { $0.id == p.id }
        Task.detached(priority: .utility) {
            do {
                try d.instaleaza(p)
                await MainActor.run { self.laInstalare(); self.acum = self.coada.first?.nume; if self.coada.isEmpty { self.termina() } }
            } catch { await MainActor.run { self.eroarePachet = "\(p.nume): \(error.localizedDescription)"; self.acum = self.coada.first?.nume; if self.coada.isEmpty { self.termina() } } }
        }
    }

    fileprivate func sosit(_ id: String, _ fisier: URL, _ cod: Int) {
        let c = id.split(separator: "|")
        guard c.count == 2, let i = Int(c[1]), let p = coada.first(where: { $0.fisier == c[0] }) ?? manifest?.pachete.first(where: { $0.fisier == c[0] }), p.parti.indices.contains(i) else { try? FileManager.default.removeItem(at: fisier); return }
        guard cod == 200 else { try? FileManager.default.removeItem(at: fisier); return esec(id, EroareDate.retea("The server answered \(cod).")) }
        guard depozit.active[p.id]?.versiune != p.versiune else { try? FileManager.default.removeItem(at: fisier); return }
        let d = depozit, inainte = verificari
        verificari = Task.detached(priority: .utility) { [weak self] in
            await inainte?.value
            do {
                try d.primeste(p, i, fisier)
                let gata = try d.lipsa(p).isEmpty
                await self?.lipita(p, gata)
            } catch { await self?.esec(id, error) }
        }
    }
    private func lipita(_ p: PachetLa, _ gata: Bool) {
        numara()
        if gata, coada.contains(where: { $0.fisier == p.fisier }) || depozit.active[p.id]?.versiune != p.versiune { instaleaza(p) }
    }
    /// Refuzuri ale serviciului de fundal, nu ale rețelei sau ale serverului.
    private nonisolated static let refuzFundal: Set<URLError.Code> = [.unknown, .backgroundSessionWasDisconnected, .backgroundSessionInUseByAnotherProcess, .backgroundSessionRequiresSharedContainer]
    /// Codul rămâne în mesaj: „unknown error” singur nu ajută pe nimeni.
    private static func spune(_ e: Error) -> String {
        guard let u = e as? URLError else { return e.localizedDescription }
        return "\(u.code == .unknown ? "The download was refused by the system" : u.localizedDescription) (\(u.errorCode))"
    }
    private func treciPeDirect() {
        cuEcranulDeschis = true
        let veche = sesiuneGata; sesiuneGata = nil; partial = [:]; esecuri = [:]
        Task { await veche?.value.invalidateAndCancel(); await cere() }
    }
    fileprivate func esec(_ id: String, _ e: Error, dinFundal: Bool = false) {
        guard stare == .activ else { return }
        if dinFundal, cuEcranulDeschis { return }   // ecoul sesiunii la care am renunțat
        if dinFundal, let u = e as? URLError, Descarcari.refuzFundal.contains(u.code) { return treciPeDirect() }
        esecuri[id, default: 0] += 1
        if esecuri[id]! >= 4 { stare = .eroare(Descarcari.spune(e)); UserDefaults.standard.set(false, forKey: "descarcareActiva"); anuleaza() }
        else { Task { try? await Task.sleep(for: .seconds(3 * esecuri[id]!)); await cere() } }
    }
    /// Când sistemul trezește aplicația pentru bucățile sosite.
    func evenimenteFundal() async { _ = await sesiune; await cere(); await verificari?.value }
}

extension Descarcari: URLSessionDownloadDelegate {
    nonisolated func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo u: URL) {
        // fișierul dispare la ieșirea din funcție: îl mutăm întâi
        let f = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try? FileManager.default.moveItem(at: u, to: f)
        let id = t.taskDescription ?? "", cod = (t.response as? HTTPURLResponse)?.statusCode ?? 0, n = t.taskIdentifier
        MainActor.assumeIsolated { partial[n] = nil; sosit(id, f, cod) }
    }
    nonisolated func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData _: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite _: Int64) {
        let k = t.taskIdentifier
        MainActor.assumeIsolated { partial[k] = Int(n) }
    }
    nonisolated func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: Error?) {
        guard let e else { return }
        let id = t.taskDescription ?? "", n = t.taskIdentifier, fundal = s.configuration.identifier != nil
        MainActor.assumeIsolated { partial[n] = nil; if (e as? URLError)?.code != .cancelled { esec(id, e, dinFundal: fundal) } }
    }
}
