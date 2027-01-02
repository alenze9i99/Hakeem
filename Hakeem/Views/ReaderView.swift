import SwiftUI
import UIKit

struct ReaderView: View {
    @EnvironmentObject private var store: QuranStore
    let surah: Surah
    let targetAyah: Int?

    @AppStorage("hakeem.reader.fontSize") private var fontSize: Double = 28
    @AppStorage("hakeem.reader.mushafMode") private var mushafMode: Bool = true
    @State private var showCopiedToast = false
    @State private var toastMessage = "تم نسخ الآية"

    private var showsBismillah: Bool {
        surah.number != 1 && surah.number != 9
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    if mushafMode {
                        continuousMushafPage
                            .padding(.horizontal, 12)
                            .padding(.top, 12)
                            .padding(.bottom, 28)
                    } else {
                        surahHeader
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            .padding(.bottom, 4)

                        if showsBismillah {
                            bismillahView
                                .padding(.bottom, 4)
                        }

                        LazyVStack(spacing: 0) {
                            ForEach(surah.ayahs) { ayah in
                                AyahRowView(
                                    surah: surah,
                                    ayah: ayah,
                                    fontSize: CGFloat(fontSize),
                                    isBookmarked: store.isBookmarked(surah: surah.number, ayah: ayah.numberInSurah),
                                    onBookmark: { store.toggleBookmark(surah: surah, ayah: ayah) },
                                    onSetLastRead: {
                                        store.setLastRead(surah: surah.number, ayah: ayah.numberInSurah)
                                    },
                                    onCopy: { copyAyah(ayah) }
                                )
                                .id(ayah.numberInSurah)

                                if ayah.id != surah.ayahs.last?.id {
                                    Divider()
                                        .padding(.horizontal, 20)
                                }
                            }
                        }
                        .background(Color("CardBackground"))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    }
                }
            }
            .background(Color("AppBackground"))
            .navigationTitle(surah.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            mushafMode.toggle()
                        } label: {
                            Label(
                                mushafMode ? "عرض الآيات منفصلة" : "عرض المصحف المتصل",
                                systemImage: mushafMode ? "list.bullet" : "book.pages"
                            )
                        }
                        Divider()
                        Button {
                            fontSize = min(fontSize + 2, 44)
                        } label: {
                            Label("تكبير الخط", systemImage: "textformat.size.larger")
                        }
                        Button {
                            fontSize = max(fontSize - 2, 20)
                        } label: {
                            Label("تصغير الخط", systemImage: "textformat.size.smaller")
                        }
                        Divider()
                        Button {
                            if let first = surah.ayahs.first {
                                store.setLastRead(surah: surah.number, ayah: first.numberInSurah)
                                showToast("تم حفظ موضع القراءة")
                            }
                        } label: {
                            Label("حفظ كبداية القراءة", systemImage: "bookmark")
                        }
                        Button {
                            copyFullSurah()
                        } label: {
                            Label("نسخ السورة كاملة", systemImage: "doc.on.doc")
                        }
                    } label: {
                        Image(systemName: "textformat.size")
                    }
                }
            }
            .onAppear {
                if !mushafMode, let targetAyah {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            proxy.scrollTo(targetAyah, anchor: .center)
                        }
                    }
                }
            }
            .overlay(alignment: .top) {
                if showCopiedToast {
                    Text(toastMessage)
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    /// Continuous Mushaf-style rendering without per-ayah cards or dividers.
    private var continuousMushafPage: some View {
        VStack(spacing: 18) {
            surahHeaderCompact

            if showsBismillah {
                bismillahView
                    .padding(.vertical, 2)
            }

            mushafText
                .multilineTextAlignment(.center)
                .lineSpacing(CGFloat(fontSize) * 0.65)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .textSelection(.enabled)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color("CardBackground"))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color("AccentGold").opacity(0.32), lineWidth: 1.5)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .strokeBorder(Color("AccentGold").opacity(0.16), lineWidth: 0.8)
                        .padding(5)
                )
        )
    }

    private var mushafText: Text {
        let verseFont = Font.uthmani(CGFloat(fontSize))
        let markerFont = Font.system(size: max(CGFloat(fontSize) * 0.62, 15), weight: .regular)
        let primary = Color("PrimaryText")
        let gold = Color("AccentGold")

        return surah.ayahs.reduce(Text("")) { partial, ayah in
            let body = Text(ayah.text)
                .font(verseFont)
                .foregroundColor(primary)

            let marker = Text(" ﴿\(arabicDigits(ayah.numberInSurah))﴾ ")
                .font(markerFont)
                .foregroundColor(gold)

            return partial + body + marker
        }
    }

    private func arabicDigits(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }

    private var surahHeaderCompact: some View {
        VStack(spacing: 8) {
            Text(surah.name)
                .font(.system(size: 30, weight: .semibold, design: .serif))
                .foregroundColor(Color("PrimaryText"))

            HStack(spacing: 8) {
                Text(surah.revelationArabic)
                Text("•")
                Text(surah.ayahCountText)
                Text("•")
                Text("سورة \(arabicDigits(surah.number))")
            }
            .font(.caption)
            .foregroundColor(Color("SecondaryText"))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color("AccentGold").opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color("AccentGold").opacity(0.35), lineWidth: 1)
                )
        )
        .padding(.horizontal, 10)
    }

    private var surahHeader: some View {
        VStack(spacing: 10) {
            Text(surah.name)
                .font(.system(size: 34, weight: .semibold, design: .serif))
                .foregroundStyle(Color("PrimaryText"))

            HStack(spacing: 8) {
                Text(surah.revelationArabic)
                Text("•")
                Text(surah.ayahCountText)
                Text("•")
                Text("ترتيبها \(surah.number)")
            }
            .font(.footnote)
            .foregroundStyle(Color("SecondaryText"))

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, Color("AccentGold").opacity(0.7), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
                .frame(maxWidth: 260)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color("CardBackground"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color("AccentGold").opacity(0.18), lineWidth: 1)
                )
        )
    }

    private var bismillahText: String {
        store.surah(number: 1)?.ayahs.first?.text
            ?? "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ"
    }

    private var bismillahView: some View {
        Text(bismillahText)
            .font(.uthmani(max(CGFloat(fontSize) - 2, 22)))
            .foregroundColor(Color("PrimaryText"))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .accessibilityLabel("بسم الله الرحمن الرحيم")
    }

    private func copyAyah(_ ayah: Ayah) {
        let text = "\(ayah.text) ﴿\(arabicDigits(ayah.numberInSurah))﴾"
        UIPasteboard.general.string = text
        showToast("تم نسخ الآية")
    }

    private func copyFullSurah() {
        let body = surah.ayahs
            .map { "\($0.text) ﴿\(arabicDigits($0.numberInSurah))﴾" }
            .joined(separator: " ")
        let header = showsBismillah ? "\(surah.name)\n\(bismillahText)\n\n" : "\(surah.name)\n\n"
        UIPasteboard.general.string = header + body
        showToast("تم نسخ السورة كاملة")
    }

    private func showToast(_ message: String) {
        toastMessage = message
        withAnimation(.easeInOut(duration: 0.2)) {
            showCopiedToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeInOut(duration: 0.2)) {
                showCopiedToast = false
            }
        }
    }
}
