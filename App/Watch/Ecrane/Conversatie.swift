import AsistentCore
import SwiftUI

struct Conversatie: View {
    @Environment(Model.self) private var model
    var body: some View {
        ScrollViewReader { sr in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(model.schimburi) { s in
                        RandSchimb(s: s, ultimul: s.id == model.schimburi.last?.id).id(s.id)
                    }
                    if model.schimburi.last?.gata ?? true { Intrare(continuare: true).id("intrare") }
                }
                .padding(.horizontal, 4).padding(.bottom, 10)
            }
            .onChange(of: model.schimburi.count) { _, _ in if let u = model.schimburi.last { withAnimation(.smooth) { sr.scrollTo(u.id, anchor: .top) } } }
            .onAppear { if let u = model.schimburi.last { sr.scrollTo(u.id, anchor: .top) } }
        }
        .navigationTitle("Asistent")
        .onDisappear { Voce.comuna.opreste() }
    }
}

struct RandSchimb: View {
    @Environment(Model.self) private var model
    let s: Schimb, ultimul: Bool
    private var culoare: Color { switch s.fel { case .calcul: Color(hex: 0x4C8DFF); case .necunoscut, .nesigur: Color(hex: 0xFF9F2E); case .mesaj: .accent; default: s.gasite.first?.pasaj.fisa.tema.culoare ?? .accent } }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                if ultimul { Orb(stare: model.orb, simplu: model.genereaza).frame(width: 46, height: 46) }
                Text(s.intrebare).font(.system(.footnote, design: .rounded, weight: .medium)).foregroundStyle(.secondary).lineLimit(3)
            }
            if !s.corecturi.isEmpty { Text("Also searched: \(s.corecturi.values.sorted().joined(separator: ", "))").font(.caption2).foregroundStyle(.tertiary) }
            if s.text.isEmpty { Text("Searching…").font(.footnote).foregroundStyle(.secondary) } else { raspuns }
            if model.genereaza, ultimul {
                Button { model.opreste(); model.pune(.asteapta) } label: { Pastila(text: "Stop", simbol: "stop.fill", culoare: Color(hex: 0xFF5D73)) }.buttonStyle(Apasat())
            }
            if s.gata { actiuni }
        }
    }

    @ViewBuilder private var raspuns: some View {
        Card(culoare: culoare) {
            VStack(alignment: .leading, spacing: 6) {
                if s.fel == .calcul {
                    Text(s.text).font(.system(.title2, design: .rounded, weight: .bold)).foregroundStyle(culoare).minimumScaleFactor(0.55)
                    ForEach(s.pasi, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) }
                } else {
                    if let f = s.gasite.first?.pasaj.fisa, f.tip == .lege { Text(f.titlu).font(.system(.footnote, design: .rounded, weight: .bold)).foregroundStyle(culoare) }
                    Text(s.text).font(.body).fixedSize(horizontal: false, vertical: true).contentTransition(.opacity).opacity(s.fel == .model && !s.gata ? 0.7 : 1)   // cât se scrie, textul AI nu e încă verificat cu sursa
                }
            }
        }
        if let f = s.gasite.first?.pasaj.fisa {
            VStack(alignment: .leading, spacing: 1) {
                Label(f.titlu, systemImage: f.tema.simbol).foregroundStyle(culoare)
                Text(eticheta(f)).foregroundStyle(.tertiary)
                if !s.nota.isEmpty { Text(s.nota).foregroundStyle(.tertiary) }
            }.font(.caption2).padding(.horizontal, 4)
        }
        if [.necunoscut, .mesaj].contains(s.fel), !s.apropiate.isEmpty {
            Text("Related topics").font(.system(.footnote, design: .rounded, weight: .semibold)).foregroundStyle(.secondary)
            ForEach(s.apropiate) { f in NavigationLink(value: f) { Rand(titlu: f.titlu, detaliu: Interfata.materie(f.materie), simbol: f.tema.simbol, culoare: f.tema.culoare) }.buttonStyle(Apasat()) }
        }
    }
    private func eticheta(_ f: FisaDocument) -> String {
        let cum = f.tip == .lege ? "Exact text" : s.fel == .model ? s.gata ? "Worded by AI from the source" : "AI is writing, not checked yet" : s.fel == .nesigur ? "Closest text, may not answer" : "Text from the source"
        return [cum, f.sursa.nume, f.data.isEmpty ? "" : "version \(f.data)"].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    @ViewBuilder private var actiuni: some View {
        if let p = s.gasite.first?.pasaj {
            if p.fisa.tip != .lege {
                HStack(spacing: 6) {
                    Button { model.altfel(s, .simplu) } label: { Pastila(text: "Simpler", simbol: "face.smiling", culoare: culoare) }
                    Button { model.altfel(s, .detalii) } label: { Pastila(text: "Details", simbol: "text.alignleft", culoare: culoare) }
                }.buttonStyle(Apasat())
            }
            HStack(spacing: 6) {
                NavigationLink(value: p) { Pastila(text: "View source", simbol: "doc.text") }.buttonStyle(Apasat())
                if Voce.comuna.disponibila { Button { Voce.comuna.comuta(s.text) } label: { Pastila(text: "Listen", simbol: "speaker.wave.2.fill") }.buttonStyle(Apasat()) }
            }
            ForEach(Asamblare.inrudite(s.intrebare, s.gasite).prefix(3)) { g in
                if g.pasaj.fisa.id != p.fisa.id { NavigationLink(value: g.pasaj) { Rand(titlu: g.pasaj.fisa.titlu, detaliu: Interfata.materie(g.pasaj.fisa.materie), simbol: g.pasaj.fisa.tema.simbol, culoare: g.pasaj.fisa.tema.culoare) }.buttonStyle(Apasat()) }
            }
        }
    }
}

/// Pasajul original, cu sursa, licența și data versiunii.
struct EcranSursa: View {
    let pasaj: Pasaj
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(pasaj.fisa.titlu).font(.system(.headline, design: .rounded)).foregroundStyle(pasaj.fisa.tema.culoare)
                if !pasaj.titlu.isEmpty, pasaj.titlu != pasaj.fisa.titlu { Text(pasaj.titlu).font(.system(.footnote, design: .rounded, weight: .semibold)).foregroundStyle(.secondary) }
                TextLectie(text: pasaj.text, culoare: pasaj.fisa.tema.culoare)
                InfoSursa(f: pasaj.fisa)
                NavigationLink(value: pasaj.fisa) { Pastila(text: "Open all", simbol: "book", culoare: pasaj.fisa.tema.culoare) }.buttonStyle(Apasat())
            }.padding(.horizontal, 6).padding(.bottom, 10)
        }.navigationTitle("Source")
    }
}
struct InfoSursa: View {
    let f: FisaDocument
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Source: \(f.sursa.nume)"); Text("License: \(f.sursa.licenta)")
            if !f.data.isEmpty { Text("Version from \(f.data)") }
            if !f.url.isEmpty { Text(f.url).lineLimit(3) }
        }.font(.caption2).foregroundStyle(.secondary).padding(.top, 4)
    }
}
