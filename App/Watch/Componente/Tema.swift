import AsistentCore
import SwiftUI

/// O culoare și un simbol pentru fiecare materie.
struct Materie {
    let culoare: Color, simbol: String
    private static let tabel: [(String, UInt32, String)] = [
        ("Matematică", 0x4C8DFF, "function"), ("Informatică", 0x2BD9C4, "chevron.left.forwardslash.chevron.right"), ("Fizică", 0xA06BFF, "atom"), ("Chimie", 0xFF9F2E, "flask.fill"), ("Biologie", 0x3DDC6B, "leaf.fill"),
        ("Istorie", 0xE8A24C, "building.columns.fill"), ("Geografie", 0x37B6E9, "globe.europe.africa.fill"), ("Limba și literatura română", 0xFF5D73, "book.fill"), ("Limba engleză", 0x6F8CFF, "textformat.abc"), ("Limba franceză", 0x5AA8FF, "character.bubble.fill"),
        ("Logică", 0xC98BFF, "arrow.triangle.branch"), ("Psihologie", 0xFF7AC6, "brain.head.profile.fill"), ("Economie", 0xF2C94C, "chart.line.uptrend.xyaxis"), ("Filosofie", 0xB6A6FF, "sparkle.magnifyingglass"), ("Educație civică", 0x62D2A2, "person.3.fill"),
        ("Legislație", 0xD9B26A, "text.book.closed.fill"), ("Cultură generală", 0x8FD14F, "lightbulb.fill"), ("Fapte interesante", 0xF2C94C, "sparkles"), ("Medicină", 0xFF6B6B, "cross.case.fill"), ("Drept", 0xD9B26A, "scalemass.fill"), ("Viața de zi cu zi", 0x4FD1C5, "house.fill"), ("Inginerie", 0xFFB057, "gearshape.2.fill"),
        ("Arte vizuale", 0xFF8AB3, "paintpalette.fill"), ("Muzică", 0xC98BFF, "music.note"), ("Educație tehnologică", 0x8FB8C9, "hammer.fill"), ("Limba latină", 0xE8C39E, "scroll.fill"), ("Dicționar", 0x9FD8FF, "character.book.closed.fill")]
    static func pentru(_ n: String) -> Materie {
        let t = tabel.first { $0.0 == n } ?? tabel.first { n.hasPrefix($0.0) } ?? ("", 0x8E9BFF, "book.closed.fill")
        return Materie(culoare: Color(hex: t.1), simbol: t.2)
    }
}
extension Color {
    init(hex: UInt32) { self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    static let accent = Color(hex: 0x7C86FF)
}
extension FisaDocument {
    var tema: Materie { .pentru(materie) }
    var loc: String { [clasa.isEmpty ? "" : Interfata.clasa(clasa), capitol].filter { !$0.isEmpty }.joined(separator: " · ") }
}

/// Cardul folosit peste tot: fundal aproape negru, colorat discret după materie.
struct Card<C: View>: View {
    var culoare: Color = .white
    @ViewBuilder var continut: C
    var body: some View {
        continut.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(culoare.opacity(0.14)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(culoare.opacity(0.18), lineWidth: 0.8))
    }
}

/// Rând mare de atins, cu simbol colorat.
struct Rand: View {
    let titlu: String; var detaliu = ""; let simbol: String; var culoare: Color = .accent
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: simbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(culoare).frame(width: 34, height: 34).background(Circle().fill(culoare.opacity(0.18)))
            VStack(alignment: .leading, spacing: 1) {
                Text(titlu).font(.system(.body, design: .rounded, weight: .medium)).lineLimit(2).minimumScaleFactor(0.85)
                if !detaliu.isEmpty { Text(detaliu).font(.footnote).foregroundStyle(.secondary).lineLimit(2) }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3).contentShape(Rectangle())
    }
}

struct Apasat: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.96 : 1).opacity(c.isPressed ? 0.8 : 1).animation(.easeOut(duration: 0.12), value: c.isPressed) }
}

/// Butonul mic de sub un răspuns.
struct Pastila: View {
    let text: String, simbol: String; var culoare: Color = .white
    var body: some View {
        Label(text, systemImage: simbol).font(.system(.footnote, design: .rounded, weight: .semibold)).foregroundStyle(culoare)
            .frame(maxWidth: .infinity, minHeight: 40).padding(.horizontal, 8).background(Capsule().fill(culoare.opacity(0.16))).contentShape(Capsule())
    }
}

/// Text care respectă rândurile și scoate în evidență etichetele „Definiție:”.
struct TextLectie: View {
    let text: String; var culoare: Color = .accent
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(text.components(separatedBy: "\n").filter { !$0.isEmpty }.enumerated()), id: \.offset) { _, l in
                if l.hasPrefix("- ") {
                    HStack(alignment: .firstTextBaseline, spacing: 6) { Circle().fill(culoare).frame(width: 5, height: 5); Text(evidentiat(String(l.dropFirst(2)))) }
                } else { Text(evidentiat(l)) }
            }
        }
        .font(.body).fixedSize(horizontal: false, vertical: true)
    }
    private func evidentiat(_ l: String) -> AttributedString {
        for s in [" — ", ": "] { if let r = l.range(of: s), l.distance(from: l.startIndex, to: r.lowerBound) <= 34 {
            var a = AttributedString(String(l[..<r.lowerBound])); a.foregroundColor = culoare; a.font = .body.weight(.semibold)
            return a + AttributedString(String(l[r.lowerBound...]))
        } }
        return AttributedString(l)
    }
}
