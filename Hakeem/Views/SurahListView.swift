import SwiftUI

struct SurahListView: View {
    @EnvironmentObject private var store: QuranStore
    @State private var searchText = ""

    private var filteredSurahs: [Surah] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return store.surahs }
        let normalized = store.normalizeArabic(trimmed)
        return store.surahs.filter { surah in
            let name = store.normalizeArabic(surah.name)
            let english = surah.englishName.lowercased()
            let queryLower = trimmed.lowercased()
            return name.contains(normalized)
                || surah.name.contains(trimmed)
                || english.contains(queryLower)
                || "\(surah.number)" == trimmed
        }
    }

    var body: some View {
        Group {
            if store.isLoading {
                ProgressView("جارٍ فتح المصحف…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = store.loadError {
                EmptyStateView(
                    title: "تعذّر الفتح",
                    systemImage: "exclamationmark.triangle",
                    description: error
                )
            } else {
                List {
                    if searchText.isEmpty, let lastRead = store.lastRead,
                       let surah = store.surah(number: lastRead.surahNumber) {
                        Section {
                            NavigationLink(value: ReaderDestination(surahNumber: surah.number, targetAyah: lastRead.ayahNumberInSurah)) {
                                ContinueReadingCard(surah: surah, ayahNumber: lastRead.ayahNumberInSurah)
                            }
                            .listRowBackground(Color("CardBackground"))
                        } header: {
                            Text("متابعة القراءة")
                        }
                    }

                    Section {
                        ForEach(filteredSurahs) { surah in
                            NavigationLink(value: ReaderDestination(surahNumber: surah.number, targetAyah: nil)) {
                                SurahRowView(surah: surah)
                            }
                            .listRowBackground(Color("CardBackground"))
                        }
                    } header: {
                        Text("سور القرآن الكريم")
                    } footer: {
                        if searchText.isEmpty {
                            Text("١١٤ سورة • ٦٢٣٦ آية")
                                .frame(maxWidth: .infinity)
                                .padding(.top, 8)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color("AppBackground"))
                .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "ابحث عن سورة")
            }
        }
        .navigationTitle("حَكِيم")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: ReaderDestination.self) { destination in
            if let surah = store.surah(number: destination.surahNumber) {
                ReaderView(surah: surah, targetAyah: destination.targetAyah)
            } else {
                EmptyStateView(title: "السورة غير موجودة", systemImage: "book", description: "")
            }
        }
    }
}

struct ReaderDestination: Hashable {
    let surahNumber: Int
    let targetAyah: Int?
}

struct ContinueReadingCard: View {
    let surah: Surah
    let ayahNumber: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color("AccentGold").opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "book.pages")
                    .foregroundStyle(Color("AccentGold"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("تابع من حيث توقفت")
                    .font(.subheadline)
                    .foregroundStyle(Color("SecondaryText"))
                Text("\(surah.name) • الآية \(ayahNumber)")
                    .font(.headline)
                    .foregroundStyle(Color("PrimaryText"))
            }

            Spacer()
        }
        .padding(.vertical, 6)
    }
}
