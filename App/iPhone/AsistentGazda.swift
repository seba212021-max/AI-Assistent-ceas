import SwiftUI

/// Gazda cerută de Apple ca să se poată instala aplicația de ceas. Nu are altă funcție.
@main struct AsistentGazda: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 18) {
                Image(systemName: "applewatch.radiowaves.left.and.right").font(.system(size: 64, weight: .light)).foregroundStyle(.tint)
                Text("Asistent").font(.system(.largeTitle, design: .rounded, weight: .bold))
                Text("This app is used on Apple Watch. Open “Asistent” on your watch.\n\nDo not delete this app: the watch app and all its data would be deleted with it.").multilineTextAlignment(.center).foregroundStyle(.secondary)
            }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity).background(.black).preferredColorScheme(.dark)
        }
    }
}
