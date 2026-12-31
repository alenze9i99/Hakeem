import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var store: QuranStore

    var body: some View {
        Group {
            if store.bookmarks.isEmpty {
                EmptyStateView(
                    title: "لا توجد علامات بعد",
                    systemImage: "bookmark",
                    description: "احفظ الآيات التي تود العودة إليها من صفحة القراءة"
                )
            } else {
                List {
                    ForEach(store.bookmarks) { bookmark in
                        NavigationLink(value: ReaderDestination(surahNumber: bookmark.surahNumber, targetAyah: bookmark.ayahNumberInSurah)) {
                            BookmarkRowView(bookmark: bookmark)
                        }
                        .listRowBackground(Color("CardBackground"))
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                store.removeBookmark(bookmark)
                            } label: {
                                Label("حذف", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color("AppBackground"))
            }
        }
        .navigationTitle("العلامات")
        .navigationDestination(for: ReaderDestination.self) { destination in
            if let surah = store.surah(number: destination.surahNumber) {
                ReaderView(surah: surah, targetAyah: destination.targetAyah)
            }
        }
    }
}

struct BookmarkRowView: View {
    let bookmark: Bookmark

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(bookmark.surahName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("AccentGold"))
                Spacer()
                Text("آية \(bookmark.ayahNumberInSurah)")
                    .font(.caption)
                    .foregroundStyle(Color("SecondaryText"))
            }

            Text(bookmark.snippet)
                .font(.uthmani(18))
                .foregroundStyle(Color("PrimaryText"))
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineSpacing(6)
        }
        .padding(.vertical, 6)
    }
}
