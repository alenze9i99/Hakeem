import SwiftUI
import UIKit

struct ReaderView: View {
    @EnvironmentObject private var store: QuranStore
    let surah: Surah
    let targetAyah: Int?

    @State private var fontSize: CGFloat = 30
    @State private var showCopiedToast = false

    private var showsBismillah: Bool {
        surah.number != 1 && surah.number != 9
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    surahHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 20)

                    if showsBismillah {
                        bismillahView
                            .padding(.bottom, 20)
                    }

                    LazyVStack(spacing: 0) {
                        ForEach(surah.ayahs) { ayah in
                            AyahRowView(
                                surah: surah,
                                ayah: ayah,
                                fontSize: fontSize,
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
            .background(Color("AppBackground"))
            .navigationTitle(surah.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            fontSize = min(fontSize + 2, 44)
                        } label: {
                            Label("تكبير الخط", systemImage: "textformat.size.larger")
                        }
                        Button {
                            fontSize = max(fontSize - 2, 22)
                        } label: {
                            Label("تصغير الخط", systemImage: "textformat.size.smaller")
                        }
                        Divider()
                        Button {
                            if let first = surah.ayahs.first {
                                store.setLastRead(surah: surah.number, ayah: first.numberInSurah)
                            }
                        } label: {
                            Label("حفظ كبداية القراءة", systemImage: "bookmark")
                        }
                    } label: {
                        Image(systemName: "textformat.size")
                    }
                }
            }
            .onAppear {
                if let targetAyah {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            proxy.scrollTo(targetAyah, anchor: .center)
                        }
                    }
                }
            }
            .overlay(alignment: .top) {
                if showCopiedToast {
                    Text("تم نسخ الآية")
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

    /// Exact Uthmani Basmalah from Surah Al-Fatihah, Ayah 1 of the bundled KFGQPC data.
    private var bismillahText: String {
        store.surah(number: 1)?.ayahs.first?.text
            ?? "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ"
    }

    private var bismillahView: some View {
        Text(bismillahText)
            .font(.uthmani(max(fontSize - 2, 24)))
            .foregroundStyle(Color("PrimaryText"))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .accessibilityLabel("بسم الله الرحمن الرحيم")
    }

    private func copyAyah(_ ayah: Ayah) {
        let text = "\(ayah.text) ۝\(ayah.numberInSurah)"
        UIPasteboard.general.string = text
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
