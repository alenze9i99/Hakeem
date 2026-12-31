import Foundation
import SwiftUI
import Combine

@MainActor
final class QuranStore: ObservableObject {
    @Published private(set) var surahs: [Surah] = []
    @Published private(set) var isLoading = true
    @Published private(set) var loadError: String?

    @Published var bookmarks: [Bookmark] = [] {
        didSet { persistBookmarks() }
    }

    @Published var lastRead: LastReadPosition? {
        didSet { persistLastRead() }
    }

    @AppStorage("appearanceMode") var appearanceMode: String = "system"

    private let bookmarksKey = "hakeem.bookmarks"
    private let lastReadKey = "hakeem.lastRead"

    init() {
        loadPersistedState()
    }

    func load() async {
        guard surahs.isEmpty else {
            isLoading = false
            return
        }
        do {
            let loaded = try await Task.detached(priority: .userInitiated) {
                guard let url = Bundle.main.url(forResource: "quran_uthmani", withExtension: "json") else {
                    throw QuranLoadError.missingResource
                }
                let data = try Data(contentsOf: url)
                let decoded = try JSONDecoder().decode(QuranData.self, from: data)
                return decoded.surahs
            }.value
            self.surahs = loaded
            self.isLoading = false
        } catch {
            self.loadError = "تعذّر تحميل المصحف. يرجى إعادة تشغيل التطبيق."
            self.isLoading = false
        }
    }

    func surah(number: Int) -> Surah? {
        surahs.first(where: { $0.number == number })
    }

    // MARK: - Bookmarks

    func isBookmarked(surah: Int, ayah: Int) -> Bool {
        bookmarks.contains(where: { $0.surahNumber == surah && $0.ayahNumberInSurah == ayah })
    }

    func toggleBookmark(surah: Surah, ayah: Ayah) {
        if let index = bookmarks.firstIndex(where: { $0.surahNumber == surah.number && $0.ayahNumberInSurah == ayah.numberInSurah }) {
            bookmarks.remove(at: index)
        } else {
            let snippet = makeSnippet(ayah.text)
            let bookmark = Bookmark(
                surahNumber: surah.number,
                ayahNumberInSurah: ayah.numberInSurah,
                surahName: surah.name,
                snippet: snippet,
                createdAt: Date()
            )
            bookmarks.insert(bookmark, at: 0)
        }
    }

    func removeBookmark(_ bookmark: Bookmark) {
        bookmarks.removeAll(where: { $0.id == bookmark.id })
    }

    // MARK: - Last Read

    func setLastRead(surah: Int, ayah: Int) {
        lastRead = LastReadPosition(surahNumber: surah, ayahNumberInSurah: ayah)
    }

    // MARK: - Search

    func searchAyahs(query: String) -> [(surah: Surah, ayah: Ayah)] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        let normalizedQuery = normalizeArabic(trimmed)
        var results: [(Surah, Ayah)] = []

        for surah in surahs {
            for ayah in surah.ayahs {
                let normalizedText = normalizeArabic(ayah.searchText)
                if normalizedText.contains(normalizedQuery) || ayah.searchText.contains(trimmed) {
                    results.append((surah, ayah))
                    if results.count >= 200 { return results }
                }
            }
        }
        return results
    }

    /// Normalizes Arabic text for search by removing diacritics and normalizing common letter variants.
    func normalizeArabic(_ text: String) -> String {
        let diacritics = CharacterSet(charactersIn: "\u{064B}\u{064C}\u{064D}\u{064E}\u{064F}\u{0650}\u{0651}\u{0652}\u{0653}\u{0654}\u{0655}\u{0656}\u{0657}\u{0658}\u{0670}\u{06D6}\u{06D7}\u{06D8}\u{06D9}\u{06DA}\u{06DB}\u{06DC}\u{06DF}\u{06E0}\u{06E1}\u{06E2}\u{06E3}\u{06E4}\u{06E5}\u{06E6}\u{06E7}\u{06E8}\u{06EA}\u{06EB}\u{06EC}\u{06ED}\u{0640}")
        var result = text.unicodeScalars
            .filter { !diacritics.contains($0) }
            .map { String($0) }
            .joined()

        // Normalize common variants
        result = result
            .replacingOccurrences(of: "أ", with: "ا")
            .replacingOccurrences(of: "إ", with: "ا")
            .replacingOccurrences(of: "آ", with: "ا")
            .replacingOccurrences(of: "ٱ", with: "ا")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ؤ", with: "و")
            .replacingOccurrences(of: "ئ", with: "ي")

        return result
    }

    private func makeSnippet(_ text: String, maxLength: Int = 80) -> String {
        guard text.count > maxLength else { return text }
        let prefix = String(text.prefix(maxLength))
        let words = prefix.split(separator: " ", omittingEmptySubsequences: false)
        if words.count > 1 {
            return words.dropLast().joined(separator: " ") + "…"
        }
        return prefix + "…"
    }

    // MARK: - Persistence

    private func loadPersistedState() {
        if let data = UserDefaults.standard.data(forKey: bookmarksKey),
           let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) {
            self.bookmarks = decoded
        }
        if let data = UserDefaults.standard.data(forKey: lastReadKey),
           let decoded = try? JSONDecoder().decode(LastReadPosition.self, from: data) {
            self.lastRead = decoded
        }
    }

    private func persistBookmarks() {
        if let data = try? JSONEncoder().encode(bookmarks) {
            UserDefaults.standard.set(data, forKey: bookmarksKey)
        }
    }

    private func persistLastRead() {
        guard let lastRead else { return }
        if let data = try? JSONEncoder().encode(lastRead) {
            UserDefaults.standard.set(data, forKey: lastReadKey)
        }
    }
}

enum QuranLoadError: Error {
    case missingResource
}
