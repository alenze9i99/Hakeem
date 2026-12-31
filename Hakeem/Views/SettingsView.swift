import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: QuranStore

    var body: some View {
        List {
            Section("المظهر") {
                Picker("الوضع", selection: $store.appearanceMode) {
                    Text("تلقائي").tag("system")
                    Text("فاتح").tag("light")
                    Text("داكن").tag("dark")
                }
                .pickerStyle(.segmented)
                .padding(.vertical, 4)
            }

            Section("عن التطبيق") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("حَكِيم")
                        .font(.system(size: 28, weight: .semibold, design: .serif))
                        .foregroundStyle(Color("PrimaryText"))
                    Text("حَكِيمٌ فِي رِحَابِ الْقُرْآنِ الْكَرِيمِ")
                        .font(.system(size: 18, weight: .regular, design: .serif))
                        .foregroundStyle(Color("SecondaryText"))
                        .lineSpacing(6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
            }

            Section("مصدر النص القرآني") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("المصحف الشريف — رواية حفص")
                        .font(.headline)
                        .foregroundStyle(Color("PrimaryText"))
                    Text("آيات القرآن الكريم كاملة (١١٤ سورة، ٦٢٣٦ آية) بالرسم العثماني وخط «KFGQPC HAFS Uthmanic Script»، من بيانات مجمع الملك فهد لطباعة المصحف الشريف بالمملكة العربية السعودية (الترميز Unicode v18).")
                        .font(.subheadline)
                        .foregroundStyle(Color("SecondaryText"))
                        .lineSpacing(5)

                    Link("موقع مجمع الملك فهد لطباعة المصحف الشريف", destination: URL(string: "https://qurancomplex.gov.sa")!)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color("AccentGold"))
                }
                .padding(.vertical, 6)
            }

            Section("ملاحظات") {
                Label("يعمل التطبيق بدون اتصال بعد تثبيته (النص مضمّن داخل التطبيق).", systemImage: "wifi.slash")
                    .foregroundStyle(Color("SecondaryText"))
                Label("الإصدار الأول يركّز على قراءة المصحف كاملًا بوضوح وسهولة.", systemImage: "checkmark.seal")
                    .foregroundStyle(Color("SecondaryText"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color("AppBackground"))
        .navigationTitle("الإعدادات")
    }
}
