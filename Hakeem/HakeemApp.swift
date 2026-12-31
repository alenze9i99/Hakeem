import SwiftUI

@main
struct HakeemApp: App {
    @StateObject private var store = QuranStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(colorScheme)
        }
    }

    private var colorScheme: ColorScheme? {
        switch store.appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}
