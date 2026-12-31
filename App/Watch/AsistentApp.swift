import AsistentCore
import SwiftUI
import WatchKit

@main
struct AsistentApp: App {
    @State private var model = Model()
    @State private var pornit = false
    @Environment(\.scenePhase) private var faza
    var body: some Scene {
        WindowGroup {
            Radacina().environment(model).preferredColorScheme(.dark).tint(.accent).dynamicTypeSize(Demo.text)
                // sistemul reia „task” când se închide un ecran de deasupra; pornirea se face o singură dată
                .task { guard !pornit else { return }; pornit = true; await model.deschideDatele(); Demo.porneste(model); await Voce.comuna.cauta() }
        }
        .onChange(of: faza) { _, f in
            if f == .active { model.activ(true) } else if f == .background { model.activ(false); Model.programeazaVerificarea() }
        }
        .backgroundTask(.appRefresh) { _ in await model.descarcari.verificaDacaTrebuie(); await Model.programeazaVerificarea() }
        .backgroundTask(.urlSession(Descarcari.sesiuneID)) { await model.descarcari.evenimenteFundal() }
    }
}

enum Destinatie: Hashable {
    case conversatie, materii, quiz, carduri, bac, formule, cronologie, fapte, istoric, favorite, statistici, date, setari, diagnostic
    case materie(String), clasa(String, String), capitol(String, String, String)
}

struct Radacina: View {
    @Environment(Model.self) private var model
    var body: some View {
        @Bindable var m = model
        NavigationStack(path: $m.drum) {
            Acasa()
                .navigationDestination(for: Destinatie.self) { d in
                    switch d {
                    case .conversatie: Conversatie()
                    case .materii: ListaMaterii()
                    case .materie(let n): ListaClase(materie: n)
                    case .clasa(let n, let c): ListaCapitole(materie: n, clasa: c)
                    case .capitol(let n, let c, let k): ListaLectii(materie: n, clasa: c, capitol: k)
                    case .quiz: AlegeQuiz(bac: false)
                    case .bac: AlegeQuiz(bac: true)
                    case .carduri: Carduri()
                    case .formule: Adunate(titlu: "Formulas", sectiune: "Formule", gol: "Formulas come from the downloaded lessons.")
                    case .cronologie: Adunate(titlu: "Timeline", sectiune: "Cronologie", gol: "The timeline comes from the history lessons.", intai: "Istorie")
                    case .fapte: Fapte()
                    case .istoric: Istoric()
                    case .favorite: Favorite()
                    case .statistici: Statistici()
                    case .date: EcranDate()
                    case .setari: Setari()
                    case .diagnostic: Diagnostic()
                    }
                }
                .navigationDestination(for: FisaDocument.self) { EcranLectie(fisa: $0) }
                .navigationDestination(for: Pasaj.self) { EcranSursa(pasaj: $0) }
                .sheet(isPresented: $m.intampina) { BunVenit() }
        }
    }
}
