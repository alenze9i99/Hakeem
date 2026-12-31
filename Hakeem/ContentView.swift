import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: QuranStore
    @State private var showSplash = true

    var body: some View {
        ZStack {
            MainTabView()
                .opacity(showSplash ? 0 : 1)

            if showSplash {
                SplashView(isPresented: $showSplash)
                    .transition(.opacity)
            }
        }
        .task {
            await store.load()
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var store: QuranStore

    var body: some View {
        TabView {
            NavigationStack {
                SurahListView()
            }
            .tabItem {
                Label("المصحف", systemImage: "book.closed")
            }

            NavigationStack {
                SearchView()
            }
            .tabItem {
                Label("بحث", systemImage: "magnifyingglass")
            }

            NavigationStack {
                BookmarksView()
            }
            .tabItem {
                Label("العلامات", systemImage: "bookmark")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("الإعدادات", systemImage: "gearshape")
            }
        }
        .tint(Color("AccentGold"))
    }
}
