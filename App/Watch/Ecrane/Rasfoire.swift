import AsistentCore
import SwiftUI

struct ListaMaterii: View {
    @Environment(Model.self) private var model
    var body: some View {
        List(model.profil.ordoneaza(model.materii) { $0.materie }, id: \.materie) { m in
            let t = Materie.pentru(m.materie)
            NavigationLink(value: Destinatie.materie(m.materie)) { Rand(titlu: Interfata.materie(m.materie), detaliu: "\(m.documente) \(m.documente == 1 ? "topic" : "topics")", simbol: t.simbol, culoare: t.culoare) }
                .listRowBackground(RoundedRectangle(cornerRadius: 20).fill(t.culoare.opacity(0.12)))
        }.navigationTitle("Subjects")
    }
}
/// O listă de nume încărcată din bază; un singur element se sare.
private struct ListaNume: View {
    @Environment(Model.self) private var model
    let titlu: String, materie: String, simbol: String
    let ia: (Biblioteca) async -> [String]; let spre: (String) -> Destinatie; let nume: (String) -> String
    @State private var l: [String]?
    var body: some View {
        let t = Materie.pentru(materie)
        List(l ?? [], id: \.self) { c in
            NavigationLink(value: spre(c)) { Rand(titlu: nume(c), simbol: simbol, culoare: t.culoare) }.listRowBackground(RoundedRectangle(cornerRadius: 20).fill(t.culoare.opacity(0.12)))
        }
        .overlay { if l == nil { ProgressView() } }
        .navigationTitle(titlu).task { if l == nil { l = await ia(model.biblioteca) } }
    }
}
struct ListaClase: View {
    let materie: String
    var body: some View { ListaNume(titlu: Interfata.materie(materie), materie: materie, simbol: "square.stack.3d.up.fill", ia: { await $0.clase(materie) }, spre: { .clasa(materie, $0) }, nume: Interfata.clasa) }
}
struct ListaCapitole: View {
    let materie: String, clasa: String
    var body: some View { ListaNume(titlu: clasa.isEmpty ? Interfata.materie(materie) : Interfata.clasa(clasa), materie: materie, simbol: "folder.fill", ia: { await $0.capitole(materie, clasa) }, spre: { .capitol(materie, clasa, $0) }, nume: { $0.isEmpty ? "All" : $0 }) }
}
struct ListaLectii: View {
    @Environment(Model.self) private var model
    let materie: String, clasa: String, capitol: String
    @State private var l: [FisaDocument]?
    @State private var total = 0
    var body: some View {
        let t = Materie.pentru(materie)
        List {
            ForEach(l ?? []) { f in NavigationLink(value: f) { Rand(titlu: f.titlu, simbol: t.simbol, culoare: t.culoare) }.listRowBackground(RoundedRectangle(cornerRadius: 20).fill(t.culoare.opacity(0.12))) }
            if let n = l?.count, n < total { Text("Showing \(n) of \(total) articles. Find the others by typing their name in a question.").font(.footnote).foregroundStyle(.secondary).listRowBackground(Color.clear) }
        }
            .overlay { if l == nil { ProgressView() } }
            .navigationTitle(capitol.isEmpty ? Interfata.materie(materie) : capitol).task { if l == nil { l = await model.biblioteca.documente(materie, clasa, capitol); total = await model.biblioteca.numar(materie, clasa, capitol) } }
    }
}

struct EcranLectie: View {
    @Environment(Model.self) private var model
    let fisa: FisaDocument
    @State private var pasaje: [Pasaj] = []
    @State private var intrebari = 0
    @State private var favorit = false
    @State private var arata = 30      // articolele lungi se deschid pe bucăți
    var body: some View {
        let c = fisa.tema.culoare
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    if !fisa.loc.isEmpty { Text(fisa.loc).font(.caption2).foregroundStyle(.secondary) }
                    Text(fisa.titlu).font(.system(.title3, design: .rounded, weight: .bold)).foregroundStyle(c)
                }
                ForEach(Array(pasaje.prefix(arata).enumerated()), id: \.offset) { i, p in
                    VStack(alignment: .leading, spacing: 6) {
                        if !p.titlu.isEmpty, p.titlu != fisa.titlu, i == 0 || pasaje[i - 1].titlu != p.titlu { Text(p.titlu).font(.system(.headline, design: .rounded)) }
                        if ["Formule", "Greșeli frecvente"].contains(p.titlu) { Card(culoare: p.titlu == "Formule" ? c : Color(hex: 0xFF9F2E)) { TextLectie(text: p.text, culoare: c) } } else { TextLectie(text: p.text, culoare: c) }
                    }
                }
                if pasaje.count > arata { Button { arata += 30 } label: { Pastila(text: "Show more", simbol: "chevron.down", culoare: c) }.buttonStyle(Apasat()) }
                if intrebari > 0 { NavigationLink { Quiz(titlu: fisa.titlu) { await $0.quizLectie(fisa) } } label: { Pastila(text: "Test yourself (\(intrebari))", simbol: "checkmark.seal.fill", culoare: c) }.buttonStyle(Apasat()) }
                InfoSursa(f: fisa)
            }.padding(.horizontal, 6).padding(.bottom, 12)
        }
        .toolbar { ToolbarItem(placement: .topBarTrailing) {
            Button { model.salveaza { favorit = try model.utilizator.comutaFavorit(cheie: fisa.cheie, titlu: fisa.titlu, materie: fisa.materie) }; model.vibreaza(.click) } label: { Image(systemName: favorit ? "star.fill" : "star").foregroundStyle(Color(hex: 0xF2C94C)) }
                .accessibilityLabel(favorit ? "Remove from favorites" : "Add to favorites")
        } }
        .task { favorit = model.utilizator.eFavorit(fisa.cheie); (pasaje, intrebari) = await model.biblioteca.citeste(fisa) }
    }
}

/// Formulele sau cronologia, adunate din toate lecțiile.
struct Adunate: View {
    @Environment(Model.self) private var model
    let titlu: String, sectiune: String, gol: String
    var intai = ""          // materia care stă prima, oricare ar fi profilul
    @State private var p: [Pasaj]?
    var body: some View {
        let grupe = model.profil.ordoneaza(Dictionary(grouping: p ?? [], by: \.fisa.materie).sorted { $0.key < $1.key }) { $0.key }.sorted { $0.key == intai && $1.key != intai }
        List {
            if let p, p.isEmpty { Text(gol).font(.footnote).foregroundStyle(.secondary).listRowBackground(Color.clear) }
            ForEach(grupe, id: \.key) { g in
                let t = Materie.pentru(g.key)
                Section {
                    ForEach(g.value) { x in
                        NavigationLink(value: x.fisa) { VStack(alignment: .leading, spacing: 5) { Text(x.fisa.titlu).font(.system(.footnote, design: .rounded, weight: .bold)); TextLectie(text: x.text, culoare: t.culoare).font(.footnote) }.padding(.vertical, 6) }
                            .listRowBackground(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(t.culoare.opacity(0.14)))
                    }
                } header: { Label(Interfata.materie(g.key), systemImage: t.simbol).font(.system(.headline, design: .rounded)).foregroundStyle(t.culoare).textCase(nil) }
            }
        }
        .overlay { if p == nil { ProgressView() } }
        .navigationTitle(titlu).task { if p == nil { p = await model.biblioteca.sectiuni(sectiune) } }
    }
}

struct Fapte: View {
    @Environment(Model.self) private var model
    @State private var n = 0.0
    @State private var f: Pasaj?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if let f {
                    Card(culoare: Color(hex: 0xF2C94C)) { Text(f.text).font(.body).fixedSize(horizontal: false, vertical: true) }.id(f.id).transition(.opacity)
                    InfoSursa(f: f.fisa)
                } else { Text("No facts downloaded yet.").font(.footnote).foregroundStyle(.secondary) }
                Button { n += 1; model.vibreaza(.click) } label: { Pastila(text: "Another one", simbol: "shuffle", culoare: Color(hex: 0xF2C94C)) }.buttonStyle(Apasat())
            }.padding(.horizontal, 4)
        }
        .navigationTitle("Did you know?")
        .task(id: n) { let x = n == 0 ? model.fapt : await model.biblioteca.faptulZilei(Int.random(in: 0..<100_000)); withAnimation(.smooth) { f = x } }
    }
}
