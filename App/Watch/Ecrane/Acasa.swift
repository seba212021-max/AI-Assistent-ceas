import AsistentCore
import SwiftUI

struct Acasa: View {
    @Environment(Model.self) private var model
    @Environment(\.dynamicTypeSize) private var marime
    @State private var sugestii: [String] = Sugestii.alege(3)

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Orb(stare: model.descarcari.stare == .activ && model.orb == .asteapta ? .actualizeaza : model.orb, progres: model.descarcari.progres)
                    .frame(height: 104)
                    .onTapGesture { model.vibreaza(.click); sugestii = Sugestii.alege(3) }
                Intrare()
                ForEach(sugestii, id: \.self) { s in
                    Button { intreaba(s) } label: {
                        Text(s).font(.system(.subheadline, design: .rounded)).foregroundStyle(.primary.opacity(0.9)).multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading).padding(.horizontal, 13).background(RoundedRectangle(cornerRadius: 19).fill(.white.opacity(0.07)))
                    }.buttonStyle(Apasat())
                }
                if let f = model.fapt {
                    NavigationLink(value: Destinatie.fapte) {
                        Card(culoare: Color(hex: 0xF2C94C)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Label("Did you know?", systemImage: "sparkles").font(.system(.footnote, design: .rounded, weight: .bold)).foregroundStyle(Color(hex: 0xF2C94C))
                                Text(f.text).font(.footnote).lineLimit(5)
                            }
                        }
                    }.buttonStyle(Apasat())
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: marime >= .accessibility1 ? 1 : 2), spacing: 8) {
                    dala("Subjects", "books.vertical.fill", 0x4C8DFF, .materii); dala("Quiz", "checkmark.seal.fill", 0x3DDC6B, .quiz)
                    dala("Flashcards", "rectangle.on.rectangle.angled.fill", 0xFF7AC6, .carduri); dala("Bac mode", "graduationcap.fill", 0xFF9F2E, .bac)
                    dala("Formulas", "function", 0xA06BFF, .formule); dala("Timeline", "calendar", 0xE8A24C, .cronologie)
                    dala("Recents", "clock.fill", 0x37B6E9, .istoric); dala("Favorites", "star.fill", 0xF2C94C, .favorite)
                    dala("Data", "arrow.down.circle.fill", 0x2BD9C4, .date); dala("Settings", "gearshape.fill", 0x9FB3C8, .setari)
                }
            }
            .padding(.horizontal, 4).padding(.bottom, 12)
        }
        .toolbar { if !model.schimburi.isEmpty { ToolbarItem(placement: .topBarTrailing) { NavigationLink(value: Destinatie.conversatie) { Image(systemName: "bubble.left.fill") }.accessibilityLabel("Conversation") } } }
    }
    private func intreaba(_ s: String) { model.intreaba(s); model.drum.append(Destinatie.conversatie) }
    private func dala(_ t: String, _ s: String, _ c: UInt32, _ d: Destinatie) -> some View {
        NavigationLink(value: d) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: s).font(.system(size: 20, weight: .semibold)).foregroundStyle(Color(hex: c))
                Text(t).font(.system(.subheadline, design: .rounded, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading).padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: c).opacity(0.15)))
        }.buttonStyle(Apasat())
    }
}

/// Câmpul de întrebare: deschide tastatura ceasului.
struct Intrare: View {
    @Environment(Model.self) private var model
    var continuare = false
    var body: some View {
        TextFieldLink(prompt: Text("Type your question")) {
            Label(continuare ? "Continue" : "Ask", systemImage: "keyboard").font(.system(.body, design: .rounded, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x5B6BFF), Color(hex: 0x9A5BFF)], startPoint: .leading, endPoint: .trailing)))
        } onSubmit: { t in
            model.intreaba(t)
            if !continuare { model.drum.append(Destinatie.conversatie) }
        }
        .buttonStyle(Apasat())
    }
}

enum Sugestii {
    static let toate = ["Ce este mitoza?", "Cât e 15% din 240?", "Când a fost Marea Unire?", "Rezolvă x²-5x+6=0", "Ce este o funcție de gradul I?", "Transformă 72 km/h în m/s", "Ce este un algoritm?", "Legea lui Ohm", "Ce este un silogism?", "255 în binar",
                        "Ce este ADN-ul?", "Cine a fost Mihai Viteazul?", "Ce este inflația?", "Ce este o metaforă?", "Ce este pH-ul?", "Cum funcționează căutarea binară?"]
    static func alege(_ n: Int) -> [String] { Array(toate.shuffled().prefix(n)) }
}
