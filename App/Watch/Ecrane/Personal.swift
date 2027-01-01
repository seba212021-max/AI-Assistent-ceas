import AsistentCore
import SwiftUI
import WatchKit

struct Istoric: View {
    @Environment(Model.self) private var model
    @State private var cauta = ""
    @State private var l: [Utilizator.Intrare] = []
    var body: some View {
        List {
            if l.isEmpty { Text(cauta.isEmpty ? "Your questions appear here. They stay on the watch only." : "Nothing found.").font(.footnote).foregroundStyle(.secondary) }
            ForEach(l) { x in
                NavigationLink { DetaliuIstoric(x: x) } label: {
                    VStack(alignment: .leading, spacing: 2) { Text(x.intrebare).font(.system(.subheadline, design: .rounded, weight: .semibold)).lineLimit(2); Text(x.raspuns).font(.footnote).foregroundStyle(.secondary).lineLimit(2) }
                }
            }.onDelete { for i in $0 { model.salveaza { try model.utilizator.stergeIstoric(l[i].id) } }; ia() }
        }
        .searchable(text: $cauta, prompt: "Search").navigationTitle("Recents").onAppear(perform: ia).onChange(of: cauta) { _, _ in ia() }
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
            Text(x.moment.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "en_GB")))).font(.caption2).foregroundStyle(.tertiary)
            Button { model.intreaba(x.intrebare); model.drum.append(Destinatie.conversatie) } label: { Pastila(text: "Ask again", simbol: "arrow.clockwise", culoare: .accent) }.buttonStyle(Apasat())
        }.padding(.horizontal, 6) }
    }
}

struct Favorite: View {
    @Environment(Model.self) private var model
    @State private var l: [Utilizator.Favorit] = []
    @State private var lipsa: String?
    var body: some View {
        List {
            if l.isEmpty { Text("Tap the star in a lesson to keep it here.").font(.footnote).foregroundStyle(.secondary) }
            ForEach(l) { f in
                let t = Materie.pentru(f.materie)
                Button { Task { if let x = await model.biblioteca.fisa(f.cheie) { model.drum.append(x) } else { lipsa = f.titlu } } } label: { Rand(titlu: f.titlu, detaliu: Interfata.materie(f.materie), simbol: t.simbol, culoare: t.culoare) }
            }.onDelete { for i in $0 { model.salveaza { _ = try model.utilizator.comutaFavorit(cheie: l[i].cheie, titlu: "", materie: "") } }; ia() }
        }.navigationTitle("Favorites").onAppear(perform: ia)
        .alert("Not on this watch", isPresented: Binding(get: { lipsa != nil }, set: { if !$0 { lipsa = nil } })) { Button("OK") { lipsa = nil } } message: { Text("“\(lipsa ?? "")” is part of a download that was removed. Get it again from Downloads.") }
    }
    private func ia() { l = (try? model.utilizator.favorite()) ?? [] }
}

/// Ce ai exersat: ultimele 7 zile, cardurile și materiile, de la cea mai slabă.
struct Statistici: View {
    @Environment(Model.self) private var model
    @State private var l: [Utilizator.Statistica] = []
    @State private var zile: [(zi: Date, corecte: Int, total: Int)] = []
    @State private var carduri = (scadente: 0, total: 0)
    @State private var incarcat = false
    var body: some View {
        let total = l.reduce(0) { $0 + $1.total }, bune = l.reduce(0) { $0 + $1.corecte }, maxim = max(1, zile.map(\.total).max() ?? 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if incarcat, total == 0 {
                    Text("Nothing here yet. Answer a quiz or a few flashcards and your progress shows up.").font(.footnote).foregroundStyle(.secondary)
                    NavigationLink(value: Destinatie.quiz) { Pastila(text: "Start a quiz", simbol: "checkmark.seal.fill", culoare: Color(hex: 0x3DDC6B)) }.buttonStyle(Apasat())
                } else if incarcat {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(100 * bune / max(1, total))%").font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                        Text("correct of \(total) answers").font(.footnote).foregroundStyle(.secondary)
                    }
                    Card(culoare: Color(hex: 0x3DDC6B)) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Last 7 days").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                            HStack(alignment: .bottom, spacing: 6) {
                                ForEach(zile, id: \.zi) { z in
                                    VStack(spacing: 3) {
                                        RoundedRectangle(cornerRadius: 4).fill(z.total == 0 ? Color.white.opacity(0.12) : Color(hex: 0x3DDC6B)).frame(height: z.total == 0 ? 4 : 8 + 40 * Double(z.total) / Double(maxim))
                                        Text(z.zi.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "en_GB")))).font(.caption2).foregroundStyle(.secondary)
                                    }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel("\(z.zi.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_GB")))): \(z.total) answers")
                                }
                            }.frame(height: 66, alignment: .bottom)
                        }
                    }
                    NavigationLink(value: Destinatie.carduri) { Rand(titlu: "Flashcards", detaliu: "\(carduri.scadente) to review of \(carduri.total)", simbol: "rectangle.on.rectangle.angled.fill", culoare: Color(hex: 0xFF7AC6)) }.buttonStyle(Apasat())
                    Text("Weakest first").font(.system(.headline, design: .rounded)).padding(.top, 4)
                    ForEach(l) { s in
                        let t = Materie.pentru(s.materie), p = Double(s.corecte) / Double(max(1, s.total))
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text(Interfata.materie(s.materie)).font(.system(.subheadline, design: .rounded, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8); Spacer(); Text("\(Int(p * 100))% · \(s.total)").font(.footnote).monospacedDigit().foregroundStyle(.secondary) }
                            ProgressView(value: p).tint(t.culoare)
                        }.accessibilityElement(children: .combine)
                    }
                }
            }.padding(.horizontal, 4).padding(.bottom, 12)
        }
        .navigationTitle("Statistics").onAppear {
            let u = model.utilizator
            l = ((try? u.statistici()) ?? []).sorted { $0.corecte * $1.total < $1.corecte * $0.total }
            zile = (try? u.peZile()) ?? []; carduri = (try? u.carduri()) ?? (0, 0); incarcat = true
        }
    }
}

/// Descărcarea și actualizarea datelor.
struct EcranDate: View {
    @Environment(Model.self) private var model
    @State private var alese: Set<String> = []
    @State private var verifica = false
    @State private var mesaj = ""
    @State private var intreabaPornire = false
    @State private var deSters: [String] = []
    var body: some View {
        let d = model.descarcari, active = model.depozit.active
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                switch d.stare {
                case .activ, .pauza:
                    VStack(spacing: 6) {
                        Orb(stare: d.stare == .activ ? .actualizeaza : .asteapta, progres: d.progres).frame(height: 92)
                        Text("\(Int(d.progres * 100))%").font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText())
                        Text(d.stare == .pauza ? "Paused. It resumes from where it stopped." : "\(d.acum ?? "Downloading") · of \(Marime.text(d.total))").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        if d.cuEcranulDeschis, d.stare == .activ { Text("Keep the app open until it finishes. If you leave, it resumes from here.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center) }
                        Button { if d.stare == .activ { d.pauza() } else { Task { await d.reia() } } } label: { Pastila(text: d.stare == .activ ? "Pause" : "Resume", simbol: d.stare == .activ ? "pause.fill" : "play.fill", culoare: Color(hex: 0x2BD9C4)) }.buttonStyle(Apasat())
                    }.frame(maxWidth: .infinity)
                case .eroare(let e):
                    Card(culoare: Color(hex: 0xFF5D73)) { VStack(alignment: .leading, spacing: 6) { Text(e).font(.footnote); Text("Your old data is untouched.").font(.caption2).foregroundStyle(.secondary) } }
                    Button { Task { await d.reia() } } label: { Pastila(text: "Try again", simbol: "arrow.clockwise", culoare: Color(hex: 0xFF9F2E)) }.buttonStyle(Apasat())
                case .nimic: EmptyView()
                }
                Button { Task { await actualizeaza() } } label: { Pastila(text: verifica ? "Checking…" : "Update information", simbol: "arrow.triangle.2.circlepath", culoare: Color(hex: 0x2BD9C4)) }.buttonStyle(Apasat()).disabled(verifica || d.stare == .activ)
                Text(d.ultimaVerificare.map { "Last checked: " + $0.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "en_GB"))) } ?? "Not checked yet.").font(.caption2).foregroundStyle(.secondary)
                if !mesaj.isEmpty { Text(mesaj).font(.footnote).foregroundStyle(Color(hex: 0x2BD9C4)) }
                if let m = d.manifest {
                    Text("Packages").font(.system(.headline, design: .rounded)).padding(.top, 4)
                    ForEach(m.pachete.filter { $0.fel != .noutati && $0.potrivit }) { p in
                        let are = active[p.id] != nil, pus = alese.contains(p.id)
                        Button { if pus { alese.remove(p.id) } else { alese.insert(p.id) }; d.alese = alese; model.vibreaza(.click) } label: {
                            HStack { VStack(alignment: .leading, spacing: 1) { Text(p.nume).font(.system(.subheadline, design: .rounded, weight: .semibold)); Text(Marime.text(p.octeti) + (are ? " · on watch" : "")).font(.caption2).foregroundStyle(.secondary) }; Spacer()
                                Image(systemName: pus ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(pus ? Color(hex: 0x2BD9C4) : .secondary) }
                                .frame(minHeight: 44).padding(.horizontal, 12).background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.07)))
                        }.buttonStyle(Apasat())
                    }
                    if m.pachete.contains(where: { !$0.potrivit }) { Text("Some packages need a newer version of the app. Install the latest build, then update again.").font(.footnote).foregroundStyle(.orange) }
                    let aduse = model.depozit.deAdus(m, alese: alese), sterse = active.keys.filter { k in m.pachete.contains { $0.id == k && $0.fel != .noutati } && !alese.contains(k) }
                    if d.stare != .activ, !aduse.isEmpty { Button { intreabaPornire = true } label: { Pastila(text: "Download \(Marime.text(aduse.reduce(0) { $0 + $1.octeti }))", simbol: "arrow.down", culoare: Color(hex: 0x3DDC6B)) }.buttonStyle(Apasat()) }
                    if !sterse.isEmpty { Button { deSters = Array(sterse) } label: { Pastila(text: "Delete unchecked", simbol: "trash", culoare: Color(hex: 0xFF5D73)) }.buttonStyle(Apasat()) }
                    if !m.noutati.isEmpty {
                        Text("What's new").font(.system(.headline, design: .rounded)).padding(.top, 4)
                        ForEach(m.noutati.prefix(20)) { n in VStack(alignment: .leading, spacing: 1) { Text(n.titlu).font(.footnote); Text("\(Interfata.materie(n.materie)) · \(n.data)").font(.caption2).foregroundStyle(.secondary) } }
                    }
                }
            }.padding(.horizontal, 4).padding(.bottom, 12)
        }
        .navigationTitle("Data").onAppear { alese = d.alese; _ = propune() }
        .confirmationDialog("Delete the unchecked packages from the watch? You can download them again.", isPresented: Binding { !deSters.isEmpty } set: { if !$0 { deSters = [] } }, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { for k in deSters { model.salveaza { try model.depozit.sterge(k) } }; deSters = []; Task { await model.deschideDatele() } }
        }
        .confirmationDialog(Descarcari.intrebarePornire, isPresented: $intreabaPornire, titleVisibility: .visible) {
            Button("Start") { if let m = d.manifest { d.porneste(model.depozit.deAdus(m, alese: alese)) } }
        }
    }
    /// Prima dată sunt bifate pachetele recomandate, chiar dacă lista a venit de la verificarea automată.
    private func propune() -> Bool {
        let d = model.descarcari; guard !d.aAles, alese.isEmpty, let m = d.manifest else { return false }
        alese = Set(m.pachete.filter { $0.recomandat && $0.potrivit }.map(\.id)); d.alese = alese
        mesaj = "Choose what you want on the watch, then tap Download."; return true
    }
    private func actualizeaza() async {
        verifica = true; mesaj = ""; defer { verifica = false }
        do {
            let p = try await model.descarcari.verifica()
            if propune() { return }
            mesaj = p.isEmpty ? "You have the latest information." : "There are updates to download."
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
            Section { Toggle("AI wording (experimental)", isOn: $m.foloseste) } footer: { Text(model.caleModel == nil ? "The model is not downloaded. The app shows the source text directly." : "The small model is often wrong. When off, the app shows the source text directly, which is safer.") }
            Section { Picker("Profile", selection: $m.profil) { ForEach(Profil.allCases) { Text($0.nume).tag($0) } }.pickerStyle(.navigationLink)
                Picker("Grade", selection: $m.clasa) { Text("All of high school").tag(""); ForEach(Profil.clase, id: \.self) { Text(Interfata.clasa($0)).tag($0) } }.pickerStyle(.navigationLink)
            } footer: { Text("The profile sets which subjects come first and the exams in Bac mode. Quizzes and flashcards go up to your grade.") }
            Toggle("Haptics", isOn: $m.vibratii)
            Section { Label("The keyboard works offline", systemImage: "keyboard"); Label("Romanian dictation needs internet", systemImage: "mic.slash") } footer: { Text("Dictation belongs to the watch and sends your voice to Apple. Without internet, type or browse the subjects.") }
            NavigationLink(value: Destinatie.diagnostic) { Label("Diagnostic", systemImage: "waveform.path.ecg") }
            Section { Button("Delete history and progress", role: .destructive) { sterge = true } } footer: { Text("Lessons and the downloaded model stay.") }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Delete history, favorites and progress? This cannot be undone.", isPresented: $sterge, titleVisibility: .visible) { Button("Delete all", role: .destructive) { model.stergeTot(); model.vibreaza(.success) } }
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
                Section("Memory") {
                    rand("Used", Marime.text(Memorie.amprenta)); rand("Peak", Marime.text(Memorie.varf)); rand("With mapped file", Marime.text(Memorie.rezidenta))
                    rand("System limit", Memorie.limita > 0 ? Marime.text(Memorie.limita) : "unknown")
                }
                Section("Model") {
                    rand("File", model.caleModel?.lastPathComponent ?? "not downloaded"); rand("Speed", model.stat.viteza > 0 ? String(format: "%.1f tokens/s", model.stat.viteza) : "—"); rand("Reading", model.stat.vitezaPrompt > 0 ? String(format: "%.0f tokens/s", model.stat.vitezaPrompt) : "—")
                    rand("Engine", MotorAI.versiune); if !MotorAI.procesorPotrivit { Text("The processor lacks the instructions the model needs.").font(.footnote).foregroundStyle(.red) }
                    if let x = model.motivFaraAI { Text("No AI: \(x)").font(.footnote).foregroundStyle(.orange); Button("Turn AI back on") { model.motivFaraAI = nil } }
                }
                Section { Button(ruleaza ? "Running…" : "Memory test") { Task { await testeaza() } }.disabled(ruleaza || model.caleModel == nil)
                    if let t = test {
                        if !t.terminat, !ruleaza { Text("The test from \(t.inceput.formatted(date: .numeric, time: .shortened)) did not finish. The app was closed after the step “\(t.pasi.last?.nume ?? "?")”.").font(.footnote).foregroundStyle(.orange) }
                        ForEach(t.pasi) { p in VStack(alignment: .leading, spacing: 1) { Text(p.nume).font(.footnote); Text("\(Marime.text(p.amprenta)) · mapped \(Marime.text(p.rezidenta)) · free \(Marime.text(p.ramasa))").font(.caption2).foregroundStyle(.secondary) } }
                        if !t.rezumat.isEmpty { Text(t.rezumat).font(.footnote).foregroundStyle(.green) }
                    }
                } footer: { Text("Loads the model and generates an answer. Each step is saved, so the result stays even if the system closes the app.") }
                Section("System") { rand("Temperature", ProcessInfo.processInfo.thermalState.nume); rand("watchOS", WKInterfaceDevice.current().systemVersion); rand("App", "\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"))"); rand("Free space", Marime.text(model.depozit.spatiuLiber())) }
                Section("Data") { ForEach(versiuni, id: \.nume) { v in VStack(alignment: .leading, spacing: 1) { Text(v.nume).font(.footnote); Text("version \(v.versiune) · \(v.pasaje) passages").font(.caption2).foregroundStyle(.secondary) } } }
            }
        }
        .navigationTitle("Diagnostic").task { versiuni = await model.biblioteca.versiuni }
    }
    private func rand(_ a: String, _ b: String) -> some View { HStack(alignment: .firstTextBaseline) { Text(a).foregroundStyle(.secondary); Spacer(); Text(b).multilineTextAlignment(.trailing).monospacedDigit() }.font(.footnote) }

    private func testeaza() async {
        guard let u = model.caleModel else { return }
        ruleaza = true; defer { ruleaza = false }
        var j = JurnalTest(); j.noteaza("Before the model"); test = j
        await model.motor.elibereaza()
        do {
            j.noteaza("Loading the model"); test = j
            try await model.motor.incarca(u)
            j.noteaza("Model loaded"); test = j
            let text = "Mitoza este diviziunea prin care dintr-o celulă-mamă rezultă două celule-fiice identice genetic. Are patru faze: profaza, metafaza, anafaza și telofaza. În metafază cromozomii se așază în planul ecuatorial al celulei."
            var n = 0, stat = MotorAI.Statistica()
            for runda in 1...3 {
                for try await e in model.motor.genereaza(sistem: Asamblare.sistem, mesaj: "Text:\n" + String(repeating: text + " ", count: runda) + "\n\nÎntrebare: Care sunt fazele mitozei?\nRăspunde pe scurt.", maxim: 100) {
                    switch e { case .text: n += 1; if n % 20 == 1 { j.noteaza("Round \(runda), \(n) tokens"); test = j }; case .gata(let s): stat = s }
                }
            }
            model.stat = stat
            await model.motor.elibereaza()
            j.noteaza("Model unloaded")
            j.rezumat = String(format: "Peak %@, %.1f tokens/s, reading %.0f tokens/s.", Marime.text(Memorie.varf), stat.viteza, stat.vitezaPrompt)
        } catch { j.rezumat = error.localizedDescription }
        j.terminat = true; j.scrie(); test = j
        model.vibreaza(.success)
    }
}
