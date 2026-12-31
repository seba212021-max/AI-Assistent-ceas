import SwiftUI

/// Gazda cerută de Apple ca să se poată instala aplicația de ceas. Nu are altă funcție.
@main struct AsistentGazda: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 18) {
                Image(systemName: "applewatch.radiowaves.left.and.right").font(.system(size: 64, weight: .light)).foregroundStyle(.tint)
                Text("Asistent").font(.system(.largeTitle, design: .rounded, weight: .bold))
                Text("Aplicația se folosește pe Apple Watch. Deschide „Asistent” pe ceas.\n\nNu șterge această aplicație: odată cu ea s-ar șterge și cea de pe ceas, cu tot cu date.").multilineTextAlignment(.center).foregroundStyle(.secondary)
            }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity).background(.black).preferredColorScheme(.dark)
        }
    }
}
