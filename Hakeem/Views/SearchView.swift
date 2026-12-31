import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var store: QuranStore
    @State private var query = ""
    @State private var results: [(surah: Surah, ayah: Ayah)] = []

    var body: some View {
        Group {
            if store.isLoading {
                ProgressView("جارٍ تحميل المصحف…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if query.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
                EmptyStateView(
                    title: "ابحث في آيات القرآن الكريم",
                    systemImage: "magnifyingglass",
                    description: "اكتب كلمة أو جزءًا من آية للبحث"
                )
            } else if results.isEmpty {
                EmptyStateView(
                    title: "لا توجد نتائج",
                    systemImage: "text.magnifyingglass",
                    description: "لم يتم العثور على آيات تطابق «\(query)»"
                )
            } else {
                List {
                    Section {
                        ForEach(results, id: \.ayah.id) { item in
                            NavigationLink(value: ReaderDestination(surahNumber: item.surah.number, targetAyah: item.ayah.numberInSurah)) {
                                SearchResultRow(surah: item.surah, ayah: item.ayah, query: query)
                            }
                            .listRowBackground(Color("CardBackground"))
                        }
                    } header: {
                        Text("\(results.count) نتيجة")
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color("AppBackground"))
            }
        }
        .navigationTitle("بحث")
        .navigationDestination(for: ReaderDestination.self) { destination in
            if let surah = store.surah(number: destination.surahNumber) {
                ReaderView(surah: surah, targetAyah: destination.targetAyah)
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "ابحث عن آية أو كلمة")
        .onChange(of: query) { _, newValue in
            results = store.searchAyahs(query: newValue)
        }
    }
}

struct SearchResultRow: View {
    let surah: Surah
    let ayah: Ayah
    let query: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(surah.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("AccentGold"))
                Spacer()
                Text("آية \(ayah.numberInSurah)")
                    .font(.caption)
                    .foregroundStyle(Color("SecondaryText"))
            }

            Text(ayah.text)
                .font(.uthmani(20))
                .foregroundStyle(Color("PrimaryText"))
                .lineLimit(3)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineSpacing(6)
        }
        .padding(.vertical, 6)
    }
}
