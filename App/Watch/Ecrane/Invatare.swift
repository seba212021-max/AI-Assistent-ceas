import AsistentCore
import SwiftUI

struct AlegeQuiz: View {
    @Environment(Model.self) private var model
    let bac: Bool
    @State private var m: [(materie: String, intrebari: Int)] = []
    @State private var st: [Utilizator.Statistica] = []
    private let claseBac = ["IX", "X", "XI", "XII"]
    var body: some View {
        List {
            if bac { Text("\(model.profil.nume): 20 questions from grades 9-12, with a mark at the end.").font(.footnote).foregroundStyle(.secondary).listRowBackground(Color.clear) }
            else { NavigationLink { Quiz(titlu: "Mixed") { [d = model.profil.deExersat, c = model.deExersat] in await $0.quiz(din: d, clase: c) } } label: { Rand(titlu: "Mixed", detaliu: model.profil == .toate ? "From all subjects" : "\(model.profil.nume) profile", simbol: "shuffle") } }
            if bac, !model.profil.probe.isEmpty {
                ForEach(model.profil.probe, id: \.nume) { p in
                    Section(p.nume) { ForEach(p.materii.compactMap { n in m.first { $0.materie == n } }, id: \.materie) { rand($0) } }
                }
            } else { ForEach(model.profil.ordoneaza(m) { $0.materie }, id: \.materie) { rand($0) } }
        }
        .navigationTitle(bac ? "Bac mode" : "Quiz").task { m = await model.biblioteca.materiiQuiz(); st = (try? model.utilizator.statistici()) ?? [] }
    }
    private func rand(_ x: (materie: String, intrebari: Int)) -> some View {
        let t = Materie.pentru(x.materie), s = st.first { $0.materie == x.materie }
        return NavigationLink { if bac { Quiz(titlu: Interfata.materie(x.materie), cuNota: true) { [claseBac] in await $0.quiz(x.materie, clase: claseBac, limita: 20) } } else { Quiz(titlu: Interfata.materie(x.materie)) { [c = model.deExersat] in await $0.quiz(din: [x.materie], clase: c) } } }
            label: { Rand(titlu: Interfata.materie(x.materie), detaliu: s.map { "\(100 * $0.corecte / max(1, $0.total))% correct of \($0.total)" } ?? "\(x.intrebari) questions", simbol: t.simbol, culoare: t.culoare) }
            .listRowBackground(RoundedRectangle(cornerRadius: 20).fill(t.culoare.opacity(0.12)))
    }
}

struct Quiz: View {
    @Environment(Model.self) private var model
    @Environment(\.dismiss) private var inchide
    let titlu: String; var cuNota = false
    let ia: (Biblioteca) async -> [IntrebareQuiz]
    @State private var q: [IntrebareQuiz] = []
    @State private var ordine: [Int] = []
    @State private var i = 0
    @State private var ales: Int?
    @State private var corecte = 0
    @State private var incarcat = false
    var body: some View {
        ScrollViewReader { sr in
            ScrollView {
                if !incarcat { ProgressView().padding(.top, 40) }
                else if q.isEmpty { Text("No questions for this choice.").font(.footnote).foregroundStyle(.secondary) }
                else if i >= q.count { final } else { intrebare(q[i], sr) }
            }
        }
        .navigationTitle(incarcat && i < q.count ? "\(i + 1)/\(q.count)" : titlu)
        .task { if !incarcat { q = await ia(model.biblioteca); amesteca(); incarcat = true } }
    }
    private func amesteca() { if i < q.count { ordine = Array(q[i].intrebare.variante.indices).shuffled() } }

    private func intrebare(_ x: IntrebareQuiz, _ sr: ScrollViewProxy) -> some View {
        let c = x.fisa.tema.culoare
        return VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: Double(i), total: Double(q.count)).tint(c).id("sus")
            Text(x.intrebare.text).font(.system(.body, design: .rounded, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
            ForEach(ordine, id: \.self) { v in
                let bun = v == x.intrebare.corect, vopsea: Color = ales == nil ? .white : bun ? Color(hex: 0x3DDC6B) : v == ales ? Color(hex: 0xFF5D73) : .white
                Button {
                    guard ales == nil else { return }
                    withAnimation(.snappy) { ales = v }
                    if bun { corecte += 1 }
                    model.vibreaza(bun ? .success : .failure)
                    model.salveaza { try model.utilizator.raspundeCard(x.id, materie: x.fisa.materie, bun ? .usor : .gresit) }
                    withAnimation(.smooth.delay(0.35)) { sr.scrollTo("jos", anchor: .bottom) }
                } label: {
                    HStack { Text(x.intrebare.variante[v]).multilineTextAlignment(.leading); Spacer(minLength: 4); if ales != nil, bun || v == ales { Image(systemName: bun ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(vopsea) } }
                        .font(.subheadline).frame(maxWidth: .infinity, minHeight: 42, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 19).fill(vopsea.opacity(ales != nil && (bun || v == ales) ? 0.22 : 0.09)))
                }.buttonStyle(Apasat())
            }
            if ales != nil {
                if !x.intrebare.explicatie.isEmpty { Text(x.intrebare.explicatie).font(.footnote).foregroundStyle(.secondary) }
                Button { withAnimation(.smooth) { i += 1; ales = nil; amesteca(); sr.scrollTo("sus", anchor: .top) } } label: { Pastila(text: i + 1 < q.count ? "Next" : "Result", simbol: "arrow.right", culoare: c) }.buttonStyle(Apasat()).id("jos")
            }
        }.padding(.horizontal, 4).padding(.bottom, 8)
    }
    private var final: some View {
        let p = Double(corecte) / Double(max(1, q.count))
        return VStack(spacing: 10) {
            Orb(stare: p >= 0.5 ? .raspunde : .nuStie).frame(height: 84)
            Text(cuNota ? "Mark: \(String(format: "%.2f", 1 + 9 * p))" : "\(corecte) of \(q.count)").font(.system(.title2, design: .rounded, weight: .bold))
            Text(p >= 0.9 ? "Excellent!" : p >= 0.7 ? "Very good." : p >= 0.5 ? "Good, review a little more." : "Go over the lessons and try again.").font(.footnote).foregroundStyle(.secondary)
            Text("What you missed comes back in Flashcards.").font(.caption2).foregroundStyle(.tertiary).multilineTextAlignment(.center)
            Button { inchide() } label: { Pastila(text: "Done", simbol: "checkmark") }.buttonStyle(Apasat())
        }.padding(.horizontal, 4)
    }
}

/// Flashcarduri cu repetiție spațiată: întâi cele scadente, apoi unele noi.
struct Carduri: View {
    @Environment(Model.self) private var model
    @State private var q: [IntrebareQuiz] = []
    @State private var intors = false
    @State private var incarcat = false
    @State private var facute = 0
    var body: some View {
        ScrollView {
            if !incarcat { ProgressView().padding(.top, 40) }
            else if let x = q.first {
                let c = x.fisa.tema.culoare
                VStack(spacing: 10) {
                    Button { withAnimation(.smooth(duration: 0.35)) { intors.toggle() }; model.vibreaza(.click) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(intors ? "Answer" : x.fisa.titlu).font(.caption2.weight(.semibold)).foregroundStyle(c)
                            Text(intors ? x.intrebare.variante[x.intrebare.corect] : x.intrebare.text).font(.system(.body, design: .rounded, weight: .semibold)).multilineTextAlignment(.leading)
                            if intors, !x.intrebare.explicatie.isEmpty { Text(x.intrebare.explicatie).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.leading) }
                            if !intors { Text("Tap to flip").font(.caption2).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading).padding(14)
                        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LinearGradient(colors: [c.opacity(0.30), c.opacity(0.10)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    }.buttonStyle(Apasat())
                    if intors { HStack(spacing: 5) { nota("Wrong", .gresit, 0xFF5D73, x); nota("Hard", .greu, 0xFF9F2E, x); nota("Easy", .usor, 0x3DDC6B, x) } }
                }.padding(.horizontal, 4)
            } else {
                VStack(spacing: 8) { Orb(stare: .raspunde).frame(height: 84); Text(facute > 0 ? "Done for today: \(facute) cards." : "No cards to review.").font(.footnote) }
            }
        }
        .navigationTitle(q.isEmpty ? "Flashcards" : "Left: \(q.count)")
        .task {
            guard !incarcat else { return }
            var r: [IntrebareQuiz] = []
            for id in (try? model.utilizator.scadente()) ?? [] { if let x = await model.biblioteca.quiz(id: id) { r.append(x) } }
            if r.count < 10 { let noi = await model.biblioteca.quiz(din: model.profil.deExersat, clase: model.deExersat, limita: 10 - r.count); r += noi.filter { n in !r.contains { $0.id == n.id } } }
            q = r; incarcat = true
        }
    }
    private func nota(_ t: String, _ n: Utilizator.Nota, _ c: UInt32, _ x: IntrebareQuiz) -> some View {
        Button {
            model.salveaza { try model.utilizator.raspundeCard(x.id, materie: x.fisa.materie, n) }
            model.vibreaza(.click); facute += 1
            withAnimation(.smooth) { intors = false; q.removeFirst(); if n == .gresit { q.append(x) } }
        } label: { Text(t).font(.system(.footnote, design: .rounded, weight: .bold)).foregroundStyle(Color(hex: c)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 46).background(Capsule().fill(Color(hex: c).opacity(0.18))) }.buttonStyle(Apasat())
    }
}
