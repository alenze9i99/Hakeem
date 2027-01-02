import SwiftUI
import UIKit
import AVFoundation

struct ReaderView: View {
    @EnvironmentObject private var store: QuranStore
    let surah: Surah
    let targetAyah: Int?

    @AppStorage("hakeem.reader.fontSize") private var fontSize: Double = 28
    @AppStorage("hakeem.reader.mushafMode") private var mushafMode: Bool = true
    @AppStorage("hakeem.reader.reciter") private var selectedReciterId: String = "ar.alafasy"
    @StateObject private var audioPlayer = SurahAudioPlayer()
    @State private var showTafsirSheet = false
    @State private var showCopiedToast = false
    @State private var toastMessage = "تم نسخ الآية"

    private var showsBismillah: Bool {
        surah.number != 1 && surah.number != 9
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    if audioPlayer.isPlaying || audioPlayer.isLoading {
                        miniAudioBar
                            .padding(.horizontal, 12)
                            .padding(.top, 8)
                    }

                    if mushafMode {
                        continuousMushafPage
                            .padding(.horizontal, 12)
                            .padding(.top, audioPlayer.isPlaying ? 0 : 12)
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
                    Button {
                        showTafsirSheet = true
                    } label: {
                        Image(systemName: "text.book.closed")
                    }

                    Button {
                        audioPlayer.toggle(surahNumber: surah.number, reciterId: selectedReciterId)
                    } label: {
                        Image(systemName: audioPlayer.isPlaying ? "stop.circle.fill" : "play.circle")
                    }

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
                        Menu("اختيار القارئ") {
                            ForEach(QuranReciter.all) { reciter in
                                Button {
                                    selectedReciterId = reciter.id
                                    if audioPlayer.isPlaying {
                                        audioPlayer.play(surahNumber: surah.number, reciterId: reciter.id)
                                    }
                                    showToast("القارئ: \(reciter.name)")
                                } label: {
                                    Label(
                                        reciter.name,
                                        systemImage: selectedReciterId == reciter.id ? "checkmark" : "waveform"
                                    )
                                }
                            }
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
            .sheet(isPresented: $showTafsirSheet) {
                SurahTafsirSheet(surah: surah)
                    .environment(\.layoutDirection, .rightToLeft)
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
            .onDisappear {
                audioPlayer.stop()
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

    private var miniAudioBar: some View {
        let reciterName = QuranReciter.all.first(where: { $0.id == selectedReciterId })?.name ?? "مشاري العفاسي"
        return HStack(spacing: 12) {
            if audioPlayer.isLoading {
                ProgressView()
            } else {
                Image(systemName: "waveform")
                    .foregroundColor(Color("AccentGold"))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("تلاوة \(surah.name)")
                    .font(.subheadline.weight(.semibold))
                Text(reciterName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button {
                audioPlayer.stop()
            } label: {
                Image(systemName: "stop.fill")
                    .foregroundColor(Color("AccentGold"))
                    .padding(8)
                    .background(Color("AccentGold").opacity(0.14))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color("CardBackground"))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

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

// MARK: - Quran Audio Streaming

struct QuranReciter: Identifiable {
    let id: String
    let name: String

    static let all: [QuranReciter] = [
        QuranReciter(id: "ar.alafasy", name: "مشاري راشد العفاسي"),
        QuranReciter(id: "ar.husary", name: "محمود خليل الحصري"),
        QuranReciter(id: "ar.abdulbasit", name: "عبدالباسط عبدالصمد")
    ]
}

final class SurahAudioPlayer: ObservableObject {
    @Published var isPlaying = false
    @Published var isLoading = false
    private var player: AVPlayer?

    func toggle(surahNumber: Int, reciterId: String) {
        if isPlaying || isLoading {
            stop()
        } else {
            play(surahNumber: surahNumber, reciterId: reciterId)
        }
    }

    func play(surahNumber: Int, reciterId: String) {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "cdn.islamic.network"
        components.path = "/quran/audio-surah/128/\(reciterId)/\(surahNumber).mp3"
        guard let url = components.url else { return }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { }

        isLoading = true
        let item = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: item)
        player?.play()
        isPlaying = true
        isLoading = false
    }

    func stop() {
        player?.pause()
        player = nil
        isPlaying = false
        isLoading = false
    }
}

// MARK: - Arabic Tafsir (Muyassar / Jalalayn / Waseet)

enum TafsirEdition: String, CaseIterable, Identifiable {
    case muyassar = "ar.muyassar"
    case jalalayn = "ar.jalalayn"
    case waseet = "ar.waseet"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .muyassar: return "التفسير الميسر"
        case .jalalayn: return "تفسير الجلالين"
        case .waseet: return "التفسير الوسيط"
        }
    }
}

private struct TafsirAPIResponse: Decodable {
    struct DataPayload: Decodable {
        struct TafsirAyah: Decodable {
            let numberInSurah: Int
            let text: String
        }
        let ayahs: [TafsirAyah]
    }
    let data: DataPayload
}

struct SurahTafsirSheet: View {
    let surah: Surah
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hakeem.tafsir.edition") private var editionRaw: String = TafsirEdition.muyassar.rawValue
    @State private var entries: [Int: String] = [:]
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var selectedEdition: TafsirEdition {
        TafsirEdition(rawValue: editionRaw) ?? .muyassar
    }

    private func cacheKey(for edition: TafsirEdition) -> String {
        "hakeem.tafsir.\(edition.rawValue).\(surah.number)"
    }

    private func loadTafsir() {
        let edition = selectedEdition
        let key = cacheKey(for: edition)

        if let data = UserDefaults.standard.data(forKey: key),
           let cached = try? JSONDecoder().decode([Int: String].self, from: data) {
            entries = cached
            errorMessage = nil
            return
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.alquran.cloud"
        components.path = "/v1/surah/\(surah.number)/\(edition.rawValue)"
        guard let url = components.url else { return }

        isLoading = true
        errorMessage = nil

        URLSession.shared.dataTask(with: url) { data, _, error in
            DispatchQueue.main.async {
                isLoading = false
                if error != nil {
                    errorMessage = "تعذّر تحميل التفسير. تأكد من الاتصال بالإنترنت."
                    return
                }
                guard let data = data,
                      let decoded = try? JSONDecoder().decode(TafsirAPIResponse.self, from: data) else {
                    errorMessage = "تعذّر قراءة بيانات التفسير."
                    return
                }
                var map: [Int: String] = [:]
                for ayah in decoded.data.ayahs {
                    map[ayah.numberInSurah] = ayah.text
                }
                entries = map
                if let encoded = try? JSONEncoder().encode(map) {
                    UserDefaults.standard.set(encoded, forKey: key)
                }
            }
        }.resume()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("نوع التفسير", selection: $editionRaw) {
                    ForEach(TafsirEdition.allCases) { edition in
                        Text(edition.title).tag(edition.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                .onChange(of: editionRaw) { _ in
                    entries = [:]
                    loadTafsir()
                }

                if isLoading {
                    Spacer()
                    ProgressView("جاري تحميل \(selectedEdition.title)...")
                    Spacer()
                } else if let errorMessage = errorMessage {
                    Spacer()
                    VStack(spacing: 12) {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Button("إعادة المحاولة") {
                            loadTafsir()
                        }
                        .foregroundColor(Color("AccentGold"))
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(surah.ayahs) { ayah in
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("\(ayah.text) ﴿\(arabicDigits(ayah.numberInSurah))﴾")
                                        .font(.uthmani(22))
                                        .foregroundColor(Color("PrimaryText"))
                                        .lineSpacing(8)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Divider()

                                    Text(entries[ayah.numberInSurah] ?? "...")
                                        .font(.body)
                                        .foregroundColor(Color("SecondaryText"))
                                        .lineSpacing(6)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding()
                                .background(Color("CardBackground"))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                        .padding()
                    }
                    .background(Color("AppBackground"))
                }
            }
            .navigationTitle("تفسير \(surah.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear {
                loadTafsir()
            }
        }
    }

    private func arabicDigits(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}
