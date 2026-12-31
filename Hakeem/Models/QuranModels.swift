import Foundation

struct QuranData: Codable, Sendable {
    let surahs: [Surah]
}

struct Surah: Codable, Identifiable, Hashable, Sendable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let revelationType: String
    let ayahs: [Ayah]

    var id: Int { number }

    var revelationArabic: String {
        revelationType == "Meccan" ? "مكية" : "مدنية"
    }

    var ayahCountText: String {
        "\(ayahs.count) آية"
    }
}

struct Ayah: Codable, Identifiable, Hashable, Sendable {
    let numberInSurah: Int
    let text: String
    let searchText: String
    let juz: Int
    let page: Int
    let number: Int

    var id: Int { number }
}

struct Bookmark: Codable, Identifiable, Hashable, Sendable {
    let surahNumber: Int
    let ayahNumberInSurah: Int
    let surahName: String
    let snippet: String
    let createdAt: Date

    var id: String { "\(surahNumber):\(ayahNumberInSurah)" }
}

struct LastReadPosition: Codable, Hashable, Sendable {
    let surahNumber: Int
    let ayahNumberInSurah: Int
}
