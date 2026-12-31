import SwiftUI

struct SurahRowView: View {
    let surah: Surah

    var body: some View {
        HStack(spacing: 14) {
            SurahNumberBadge(number: surah.number)

            VStack(alignment: .leading, spacing: 4) {
                Text(surah.name)
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .foregroundStyle(Color("PrimaryText"))
                    .lineLimit(1)

                Text(surah.englishName)
                    .font(.footnote)
                    .foregroundStyle(Color("SecondaryText"))
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(surah.revelationArabic)
                    .font(.caption)
                    .foregroundStyle(Color("AccentGold"))
                Text(surah.ayahCountText)
                    .font(.caption2)
                    .foregroundStyle(Color("SecondaryText"))
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("سورة \(surah.englishName)، \(surah.name)، \(surah.revelationArabic)، \(surah.ayahCountText)")
    }
}

struct SurahNumberBadge: View {
    let number: Int

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color("AccentGold").opacity(0.12))
                .frame(width: 44, height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color("AccentGold").opacity(0.35), lineWidth: 1)
                )

            Text("\(number)")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color("AccentGold"))
        }
    }
}
