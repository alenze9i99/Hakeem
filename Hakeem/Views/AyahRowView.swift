import SwiftUI

struct AyahRowView: View {
    @EnvironmentObject private var store: QuranStore
    let surah: Surah
    let ayah: Ayah
    let fontSize: CGFloat
    let isBookmarked: Bool
    let onBookmark: () -> Void
    let onSetLastRead: () -> Void
    let onCopy: () -> Void

    private var isLastRead: Bool {
        store.lastRead?.surahNumber == surah.number && store.lastRead?.ayahNumberInSurah == ayah.numberInSurah
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 14) {
            HStack(alignment: .top, spacing: 10) {
                if isLastRead {
                    Image(systemName: "book.fill")
                        .font(.caption)
                        .foregroundStyle(Color("AccentGold"))
                        .padding(.top, 8)
                }

                Text(ayah.text + " " + ayahNumberMarker(ayah.numberInSurah))
                    .font(.uthmani(fontSize))
                    .foregroundStyle(Color("PrimaryText"))
                    .multilineTextAlignment(.trailing)
                    .lineSpacing(16)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .textSelection(.enabled)
                    .environment(\.layoutDirection, .rightToLeft)
            }

            HStack(spacing: 16) {
                Text("آية \(arabicIndic(ayah.numberInSurah))")
                    .font(.caption)
                    .foregroundStyle(Color("SecondaryText"))

                Spacer()

                Button(action: onCopy) {
                    Image(systemName: "doc.on.doc")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color("SecondaryText"))
                .accessibilityLabel("نسخ الآية")

                Button(action: onBookmark) {
                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(isBookmarked ? Color("AccentGold") : Color("SecondaryText"))
                .accessibilityLabel(isBookmarked ? "إزالة العلامة" : "إضافة علامة")

                Button(action: onSetLastRead) {
                    Image(systemName: isLastRead ? "book.fill" : "book")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(isLastRead ? Color("AccentGold") : Color("SecondaryText"))
                .accessibilityLabel("حفظ كموقع القراءة")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(isLastRead ? Color("AccentGold").opacity(0.06) : Color.clear)
        .contentShape(Rectangle())
        .contextMenu {
            Button(action: onBookmark) {
                Label(isBookmarked ? "إزالة العلامة" : "إضافة علامة", systemImage: isBookmarked ? "bookmark.slash" : "bookmark")
            }
            Button(action: onSetLastRead) {
                Label("حفظ كموقع القراءة", systemImage: "book")
            }
            Button(action: onCopy) {
                Label("نسخ الآية", systemImage: "doc.on.doc")
            }
        }
    }

    /// U+06DD (۝) followed by Arabic-Indic digits, rendered by the bundled KFGQPC Uthmani font.
    private func ayahNumberMarker(_ number: Int) -> String {
        "\u{06DD}\(arabicIndic(number))"
    }

    private func arabicIndic(_ number: Int) -> String {
        let map: [Character: Character] = [
            "0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
            "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"
        ]
        return String(String(number).map { map[$0] ?? $0 })
    }
}
