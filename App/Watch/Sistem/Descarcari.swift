import AsistentCore
import Foundation
import Observation
import WatchKit

/// Descărcările mari merg printr-o sesiune de fundal: continuă și cu ecranul stins.
/// Fiecare bucată sosită e verificată și lipită de `Depozit`, care știe de unde se reia.
@MainActor @Observable
final class Descarcari: NSObject {
    nonisolated static let sesiuneID = "ro.asistent.ceas.descarcari"
    static let adresa = URL(string: "https://github.com/seba212021-max/AI-Assistent-ceas/releases/download/date/manifest.json")!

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
    @ObservationIgnored private var partial: [Int: Int] = [:]
    @ObservationIgnored private var sesiuneGata: Task<URLSession, Never>?
    /// Crearea sesiunii de fundal așteaptă un serviciu al sistemului, uneori câteva secunde: niciodată pe firul interfeței.
    private var sesiune: URLSession {
        get async {
            if let t = sesiuneGata { return await t.value }
            let t = Task.detached(priority: .userInitiated) { [self] in Descarcari.creeaza(self) }
            sesiuneGata = t
            return await t.value
        }
    }
    private nonisolated static func creeaza(_ d: Descarcari) -> URLSession {
        let c = URLSessionConfiguration.background(withIdentifier: Descarcari.sesiuneID)
        c.isDiscretionary = false; c.sessionSendsLaunchEvents = true
        c.allowsCellularAccess = false; c.waitsForConnectivity = true
        c.httpMaximumConnectionsPerHost = 2
        c.timeoutIntervalForResource = 3 * 86400
        return URLSession(configuration: c, delegate: d, delegateQueue: .main)
    }
    private func anuleaza() { Task { for t in await sesiune.allTasks { t.cancel() } } }

    private var fisierManifest: URL { depozit.radacina.appending(path: "manifest.json") }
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
    }

    var progres: Double { total > 0 ? min(1, Double(descarcati + partial.values.reduce(0, +)) / Double(total)) : 0 }

    // MARK: Lista de date

    /// Aduce lista. Nu trimite nimic despre utilizator: e un fișier public, același pentru toți.
    func verifica() async throws -> [PachetLa] {
        let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 20; c.requestCachePolicy = .reloadIgnoringLocalCacheData
        let m = try await Descarcator(depozit, TransportURL(URLSession(configuration: c))).manifest(Descarcari.adresa)
        try JSONEncoder().encode(m).write(to: fisierManifest, options: .atomic)
        manifest = m
        UserDefaults.standard.set(Date(), forKey: "ultimaVerificare")
        return depozit.deAdus(m, alese: alese)
    }

    /// La deschidere și din fundal: dacă au trecut 5 zile, aduce noutățile mici. Pachetele mari se confirmă de utilizator.
    func verificaDacaTrebuie() async {
        guard stare != .activ, Calendar5.trebuie(ultima: ultimaVerificare), let p = try? await verifica() else { return }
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

    /// Doar pentru capturile din simulator: o listă de pachete inventată, fără rețea și fără scriere pe disc.
    func demonstratie(activ: Bool) {
        func p(_ id: String, _ nume: String, _ fel: PachetLa.Fel, _ mb: Int) -> PachetLa { PachetLa(id: id, nume: nume, fel: fel, versiune: "demo", octeti: mb * 1_000_000, sha256: "", recomandat: false, parti: []) }
        manifest = Manifest(data: "2026-12-31", pachete: [p("demo-ro", "Wikipedia in Romanian", .date, 1000), p("demo-en", "Wikipedia in English, essentials", .date, 48), p("demo-model", "AI model (experimental)", .model, 250)],
                            noutati: [Noutate(data: "2026-12-31", titlu: "Exemplu de noutate", materie: "Istorie")])
        if activ { stare = .activ; acum = "Wikipedia in Romanian"; total = 1_000_000_000; descarcati = 420_000_000 }
    }

    // MARK: Pornire, pauză, reluare

    func porneste(_ p: [PachetLa]) {
        guard !p.isEmpty else { return }
        coada = p; esecuri = [:]; partial = [:]
        total = p.reduce(0) { $0 + $1.octeti }
        do { for x in p { try depozit.verificaSpatiul(x) } } catch { stare = .eroare(error.localizedDescription); return }
        UserDefaults.standard.set(true, forKey: "descarcareActiva")
        UserDefaults.standard.set(p.map(\.fisier), forKey: "descarcareCoada")
        stare = .activ
        Task { await cere() }
    }
    func pauza() {
        stare = .pauza; UserDefaults.standard.set(false, forKey: "descarcareActiva")
        anuleaza()
        partial = [:]
    }
    func reia() async {
        guard let m = manifest else { return }
        let nume = Set(UserDefaults.standard.stringArray(forKey: "descarcareCoada") ?? [])
        porneste(m.pachete.filter { nume.contains($0.fisier) && depozit.active[$0.id]?.versiune != $0.versiune })
        if coada.isEmpty { termina() }
    }
    private func termina() {
        stare = .nimic; acum = nil; coada = []; partial = [:]
        UserDefaults.standard.set(false, forKey: "descarcareActiva")
    }

    /// Cere bucățile lipsă care nu sunt deja pe drum.
    private func cere() async {
        let sesiune = await sesiune
        let peDrum = Set(await sesiune.allTasks.filter { $0.state == .running || $0.state == .suspended }.compactMap(\.taskDescription))
        guard stare == .activ else { return }
        descarcati = coada.reduce(0) { $0 + depozit.progres($1) }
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

    private func instaleaza(_ p: PachetLa) {
        let d = depozit
        coada.removeAll { $0.id == p.id }
        Task.detached(priority: .utility) {
            do {
                try d.instaleaza(p)
                await MainActor.run { self.laInstalare(); self.acum = self.coada.first?.nume; if self.coada.isEmpty { self.termina() } }
            } catch { await MainActor.run { self.stare = .eroare(error.localizedDescription); UserDefaults.standard.set(false, forKey: "descarcareActiva") } }
        }
    }

    fileprivate func sosit(_ id: String, _ fisier: URL, _ cod: Int) {
        let c = id.split(separator: "|")
        guard c.count == 2, let i = Int(c[1]), let p = coada.first(where: { $0.fisier == c[0] }) ?? manifest?.pachete.first(where: { $0.fisier == c[0] }), p.parti.indices.contains(i) else { try? FileManager.default.removeItem(at: fisier); return }
        do {
            guard cod == 200 else { try? FileManager.default.removeItem(at: fisier); throw EroareDate.retea("The server answered \(cod).") }
            try depozit.primeste(p, i, fisier)
            descarcati = coada.reduce(0) { $0 + depozit.progres($1) }
            if try depozit.lipsa(p).isEmpty { instaleaza(p) }
        } catch { esec(id, error) }
    }
    fileprivate func esec(_ id: String, _ e: Error) {
        guard stare == .activ else { return }
        esecuri[id, default: 0] += 1
        if esecuri[id]! >= 4 { stare = .eroare(e.localizedDescription); UserDefaults.standard.set(false, forKey: "descarcareActiva"); anuleaza() }
        else { Task { try? await Task.sleep(for: .seconds(3 * esecuri[id]!)); await cere() } }
    }
    /// Când sistemul trezește aplicația pentru bucățile sosite.
    func evenimenteFundal() async { _ = await sesiune; await cere() }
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
        let id = t.taskDescription ?? "", n = t.taskIdentifier
        MainActor.assumeIsolated { partial[n] = nil; if (e as? URLError)?.code != .cancelled { esec(id, e) } }
    }
}
