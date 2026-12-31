import AsistentCore
import SwiftUI
import WatchKit

struct Istoric: View {
    @Environment(Model.self) private var model
    @State private var cauta = ""
    @State private var l: [Utilizator.Intrare] = []
    var body: some View {
        List {
            if l.isEmpty { Text(cauta.isEmpty ? "Întrebările tale apar aici. Rămân doar pe ceas." : "Nimic găsit.").font(.footnote).foregroundStyle(.secondary) }
            ForEach(l) { x in
                NavigationLink { DetaliuIstoric(x: x) } label: {
                    VStack(alignment: .leading, spacing: 2) { Text(x.intrebare).font(.system(.subheadline, design: .rounded, weight: .semibold)).lineLimit(2); Text(x.raspuns).font(.footnote).foregroundStyle(.secondary).lineLimit(2) }
                }
            }.onDelete { for i in $0 { try? model.utilizator.stergeIstoric(l[i].id) }; ia() }
        }
        .searchable(text: $cauta, prompt: "Caută").navigationTitle("Istoric").onAppear(perform: ia).onChange(of: cauta) { _, _ in ia() }
    }
    private func ia() { l = (try? model.utilizator.istoric(cauta: cauta)) ?? [] }
}
private struct DetaliuIstoric: View {
    @Environment(Model.self) private var model
    let x: Utilizator.Intrare
    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 8) {
            Text(x.intrebare).font(.system(.headline, design: .rounded)); Text(x.raspuns)
            if !x.sursa.isEmpty { Text(x.sursa).font(.caption2).foregroundStyle(.secondary) }
            Text(x.moment.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "ro_RO")))).font(.caption2).foregroundStyle(.tertiary)
            Button { model.intreaba(x.intrebare); model.drum.append(Destinatie.conversatie) } label: { Pastila(text: "Întreabă din nou", simbol: "arrow.clockwise", culoare: .accent) }.buttonStyle(Apasat())
        }.padding(.horizontal, 6) }
    }
}

struct Favorite: View {
    @Environment(Model.self) private var model
    @State private var l: [Utilizator.Favorit] = []
    var body: some View {
        List {
            if l.isEmpty { Text("Atinge steaua dintr-o lecție ca să o păstrezi aici.").font(.footnote).foregroundStyle(.secondary) }
            ForEach(l) { f in
                let t = Materie.pentru(f.materie)
                Button { Task { if let x = await model.biblioteca.fisa(f.cheie) { model.drum.append(x) } } } label: { Rand(titlu: f.titlu, detaliu: f.materie, simbol: t.simbol, culoare: t.culoare) }
            }.onDelete { for i in $0 { try? model.utilizator.comutaFavorit(cheie: l[i].cheie, titlu: "", materie: "") }; ia() }
        }.navigationTitle("Favorite").onAppear(perform: ia)
    }
    private func ia() { l = (try? model.utilizator.favorite()) ?? [] }
}

/// Descărcarea și actualizarea datelor.
struct EcranDate: View {
    @Environment(Model.self) private var model
    @State private var alese: Set<String> = []
    @State private var verifica = false
    @State private var mesaj = ""
    @State private var intreabaPornire = false
    var body: some View {
        let d = model.descarcari, active = model.depozit.active
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                switch d.stare {
                case .activ, .pauza:
                    VStack(spacing: 6) {
                        Orb(stare: d.stare == .activ ? .actualizeaza : .asteapta, progres: d.progres).frame(height: 92)
                        Text("\(Int(d.progres * 100))%").font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText())
                        Text(d.stare == .pauza ? "În pauză. Se reia de unde a rămas." : "\(d.acum ?? "Se descarcă") · din \(Marime.text(d.total))").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button { if d.stare == .activ { d.pauza() } else { Task { await d.reia() } } } label: { Pastila(text: d.stare == .activ ? "Pauză" : "Continuă", simbol: d.stare == .activ ? "pause.fill" : "play.fill", culoare: Color(hex: 0x2BD9C4)) }.buttonStyle(Apasat())
                    }.frame(maxWidth: .infinity)
                case .eroare(let e):
                    Card(culoare: Color(hex: 0xFF5D73)) { VStack(alignment: .leading, spacing: 6) { Text(e).font(.footnote); Text("Datele vechi au rămas neatinse.").font(.caption2).foregroundStyle(.secondary) } }
                    Button { Task { await d.reia() } } label: { Pastila(text: "Încearcă din nou", simbol: "arrow.clockwise", culoare: Color(hex: 0xFF9F2E)) }.buttonStyle(Apasat())
                case .nimic: EmptyView()
                }
                Button { Task { await actualizeaza() } } label: { Pastila(text: verifica ? "Verific…" : "Actualizează informațiile", simbol: "arrow.triangle.2.circlepath", culoare: Color(hex: 0x2BD9C4)) }.buttonStyle(Apasat()).disabled(verifica || d.stare == .activ)
                Text(d.ultimaVerificare.map { "Ultima verificare: " + $0.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "ro_RO"))) } ?? "Nu s-a verificat încă.").font(.caption2).foregroundStyle(.secondary)
                if !mesaj.isEmpty { Text(mesaj).font(.footnote).foregroundStyle(Color(hex: 0x2BD9C4)) }
                if let m = d.manifest {
                    Text("Pachete").font(.system(.headline, design: .rounded)).padding(.top, 4)
                    ForEach(m.pachete.filter { $0.fel != .noutati }) { p in
                        let are = active[p.id] != nil, pus = alese.contains(p.id)
                        Button { if pus { alese.remove(p.id) } else { alese.insert(p.id) }; d.alese = alese; model.vibreaza(.click) } label: {
                            HStack { VStack(alignment: .leading, spacing: 1) { Text(p.nume).font(.system(.subheadline, design: .rounded, weight: .semibold)); Text(Marime.text(p.octeti) + (are ? " · pe ceas" : "")).font(.caption2).foregroundStyle(.secondary) }; Spacer()
                                Image(systemName: pus ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(pus ? Color(hex: 0x2BD9C4) : .secondary) }
                                .frame(minHeight: 44).padding(.horizontal, 12).background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)))
                        }.buttonStyle(Apasat())
                    }
                    let aduse = model.depozit.deAdus(m, alese: alese), sterse = active.keys.filter { k in m.pachete.contains { $0.id == k && $0.fel != .noutati } && !alese.contains(k) }
                    if d.stare != .activ, !aduse.isEmpty { Button { intreabaPornire = true } label: { Pastila(text: "Descarcă \(Marime.text(aduse.reduce(0) { $0 + $1.octeti }))", simbol: "arrow.down", culoare: Color(hex: 0x3DDC6B)) }.buttonStyle(Apasat()) }
                    if !sterse.isEmpty { Button { for k in sterse { try? model.depozit.sterge(k) }; Task { await model.deschideDatele() } } label: { Pastila(text: "Șterge ce nu e bifat", simbol: "trash", culoare: Color(hex: 0xFF5D73)) }.buttonStyle(Apasat()) }
                    if !m.noutati.isEmpty {
                        Text("Noutăți").font(.system(.headline, design: .rounded)).padding(.top, 4)
                        ForEach(m.noutati.prefix(20)) { n in VStack(alignment: .leading, spacing: 1) { Text(n.titlu).font(.footnote); Text("\(n.materie) · \(n.data)").font(.caption2).foregroundStyle(.secondary) } }
                    }
                }
            }.padding(.horizontal, 4).padding(.bottom, 12)
        }
        .navigationTitle("Date").onAppear { alese = d.alese }
        .confirmationDialog(Descarcari.intrebarePornire, isPresented: $intreabaPornire, titleVisibility: .visible) {
            Button("Pornește") { if let m = d.manifest { d.porneste(model.depozit.deAdus(m, alese: alese)) } }
        }
    }
    private func actualizeaza() async {
        verifica = true; mesaj = ""; defer { verifica = false }
        do {
            let prima = model.descarcari.manifest == nil, p = try await model.descarcari.verifica()
            if prima, alese.isEmpty { alese = Set(model.descarcari.manifest?.pachete.filter(\.recomandat).map(\.id) ?? []); model.descarcari.alese = alese; mesaj = "Alege ce vrei să ai pe ceas."; return }
            mesaj = p.isEmpty ? "Ai cele mai noi informații." : "Sunt noutăți de descărcat."
            if !p.isEmpty { intreabaPornire = true }
        } catch { mesaj = error.localizedDescription }
    }
}

struct Setari: View {
    @Environment(Model.self) private var model
    @State private var sterge = false
    var body: some View {
        @Bindable var m = model
        List {
            Section { Toggle("Formulare cu AI (experimental)", isOn: $m.foloseste) } footer: { Text(model.caleModel == nil ? "Modelul nu e descărcat. Aplicația arată direct textul din sursă." : "Modelul mic greșește des. Oprit, aplicația arată direct textul din sursă, care e mai sigur.") }
            Section { Picker("Profil", selection: $m.profil) { ForEach(Profil.allCases) { Text($0.nume).tag($0) } }.pickerStyle(.navigationLink)
                Picker("Clasa", selection: $m.clasa) { Text("Tot liceul").tag(""); ForEach(Profil.clase, id: \.self) { Text("A \($0)-a").tag($0) } }.pickerStyle(.navigationLink)
            } footer: { Text("Profilul alege ce materii apar primele și ce probe are Modul Bac. Quizul și cardurile merg până la clasa ta.") }
            Toggle("Vibrații", isOn: $m.vibratii)
            Section { Label("Tastatura merge offline", systemImage: "keyboard"); Label("Dictarea în română cere internet", systemImage: "mic.slash") } footer: { Text("Dictarea aparține ceasului și trimite vocea la Apple. Fără internet, scrie sau alege din materii.") }
            NavigationLink(value: Destinatie.diagnostic) { Label("Diagnostic", systemImage: "waveform.path.ecg") }
            Section { Button("Șterge istoricul și progresul", role: .destructive) { sterge = true } } footer: { Text("Lecțiile și modelul descărcat rămân.") }
        }
        .navigationTitle("Setări")
        .confirmationDialog("Ștergi istoricul, favoritele și progresul? Nu se pot recupera.", isPresented: $sterge, titleVisibility: .visible) { Button("Șterge tot", role: .destructive) { model.stergeTot(); model.vibreaza(.success) } }
    }
}

struct Diagnostic: View {
    @Environment(Model.self) private var model
    @State private var test: JurnalTest? = JurnalTest.citeste()
    @State private var ruleaza = false
    @State private var versiuni: [(nume: String, versiune: String, pasaje: Int)] = []
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            List {
                Section("Memorie") {
                    rand("Folosită", Marime.text(Memorie.amprenta)); rand("Vârf", Marime.text(Memorie.varf)); rand("Cu fișierul mapat", Marime.text(Memorie.rezidenta))
                    rand("Limita sistemului", Memorie.limita > 0 ? Marime.text(Memorie.limita) : "necunoscută")
                }
                Section("Model") {
                    rand("Fișier", model.caleModel?.lastPathComponent ?? "nedescărcat"); rand("Viteză", model.stat.viteza > 0 ? String(format: "%.1f tokeni/s", model.stat.viteza) : "—"); rand("Citire", model.stat.vitezaPrompt > 0 ? String(format: "%.0f tokeni/s", model.stat.vitezaPrompt) : "—")
                    rand("Motor", MotorAI.versiune); if !MotorAI.procesorPotrivit { Text("Procesorul nu are instrucțiunile necesare modelului.").font(.footnote).foregroundStyle(.red) }
                    if let x = model.motivFaraAI { Text("Fără AI: \(x)").font(.footnote).foregroundStyle(.orange); Button("Pornește din nou AI") { model.motivFaraAI = nil } }
                }
                Section { Button(ruleaza ? "Rulează…" : "Test de memorie") { Task { await testeaza() } }.disabled(ruleaza || model.caleModel == nil)
                    if let t = test {
                        if !t.terminat, !ruleaza { Text("Testul din \(t.inceput.formatted(date: .numeric, time: .shortened)) nu s-a terminat. Aplicația a fost închisă după pasul „\(t.pasi.last?.nume ?? "?")”.").font(.footnote).foregroundStyle(.orange) }
                        ForEach(t.pasi) { p in VStack(alignment: .leading, spacing: 1) { Text(p.nume).font(.footnote); Text("\(Marime.text(p.amprenta)) · mapat \(Marime.text(p.rezidenta)) · liber \(Marime.text(p.ramasa))").font(.caption2).foregroundStyle(.secondary) } }
                        if !t.rezumat.isEmpty { Text(t.rezumat).font(.footnote).foregroundStyle(.green) }
                    }
                } footer: { Text("Încarcă modelul și generează un răspuns. Fiecare pas se salvează, deci rezultatul rămâne chiar dacă sistemul închide aplicația.") }
                Section("Sistem") { rand("Temperatură", ProcessInfo.processInfo.thermalState.nume); rand("watchOS", WKInterfaceDevice.current().systemVersion); rand("Aplicația", "\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"))"); rand("Spațiu liber", Marime.text(model.depozit.spatiuLiber())) }
                Section("Date") { ForEach(versiuni, id: \.nume) { v in VStack(alignment: .leading, spacing: 1) { Text(v.nume).font(.footnote); Text("versiunea \(v.versiune) · \(v.pasaje) pasaje").font(.caption2).foregroundStyle(.secondary) } } }
            }
        }
        .navigationTitle("Diagnostic").task { versiuni = await model.biblioteca.versiuni }
    }
    private func rand(_ a: String, _ b: String) -> some View { HStack(alignment: .firstTextBaseline) { Text(a).foregroundStyle(.secondary); Spacer(); Text(b).multilineTextAlignment(.trailing).monospacedDigit() }.font(.footnote) }

    private func testeaza() async {
        guard let u = model.caleModel else { return }
        ruleaza = true; defer { ruleaza = false }
        var j = JurnalTest(); j.noteaza("Înainte de model"); test = j
        await model.motor.elibereaza()
        do {
            j.noteaza("Încarc modelul"); test = j
            try await model.motor.incarca(u)
            j.noteaza("Model încărcat"); test = j
            let text = "Mitoza este diviziunea prin care dintr-o celulă-mamă rezultă două celule-fiice identice genetic. Are patru faze: profaza, metafaza, anafaza și telofaza. În metafază cromozomii se așază în planul ecuatorial al celulei."
            var n = 0, stat = MotorAI.Statistica()
            for runda in 1...3 {
                for try await e in model.motor.genereaza(sistem: Asamblare.sistem, mesaj: "Text:\n" + String(repeating: text + " ", count: runda) + "\n\nÎntrebare: Care sunt fazele mitozei?\nRăspunde pe scurt.", maxim: 100) {
                    switch e { case .text: n += 1; if n % 20 == 1 { j.noteaza("Runda \(runda), \(n) tokeni"); test = j }; case .gata(let s): stat = s }
                }
            }
            model.stat = stat
            await model.motor.elibereaza()
            j.noteaza("Model descărcat din memorie")
            j.rezumat = String(format: "Vârf %@, %.1f tokeni/s, citire %.0f tokeni/s.", Marime.text(Memorie.varf), stat.viteza, stat.vitezaPrompt)
        } catch { j.rezumat = error.localizedDescription }
        j.terminat = true; j.scrie(); test = j
        model.vibreaza(.success)
    }
}
