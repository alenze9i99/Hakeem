import SwiftUI
import CoreLocation
import UserNotifications
import Combine
import AVFoundation

// MARK: - Root & Clean 5-Tab Navigation

struct RootView: View {
    @EnvironmentObject private var store: QuranStore
    @StateObject private var permissionPrompter = AppPermissionPrompter()
    @State private var showSplash = true

    var body: some View {
        ZStack {
            MainTabView()
                .opacity(showSplash ? 0 : 1)

            if showSplash {
                SplashView(isPresented: $showSplash)
                    .transition(.opacity)
            }
        }
        .task {
            await store.load()
        }
        .onChange(of: showSplash) { isShowing in
            if !isShowing {
                permissionPrompter.requestAllIfNeeded()
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var store: QuranStore

    var body: some View {
        TabView {
            NavigationStack {
                SurahListView()
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            HStack(spacing: 14) {
                                NavigationLink {
                                    SearchView()
                                } label: {
                                    Image(systemName: "magnifyingglass")
                                }
                                NavigationLink {
                                    BookmarksView()
                                } label: {
                                    Image(systemName: "bookmark")
                                }
                            }
                        }
                    }
            }
            .tabItem {
                Label("المصحف", systemImage: "book.closed")
            }

            NavigationStack {
                PrayerTimesView()
            }
            .tabItem {
                Label("مواقيت", systemImage: "moon.stars")
            }

            NavigationStack {
                KhatmahView()
            }
            .tabItem {
                Label("ختمة", systemImage: "checkmark.seal")
            }

            NavigationStack {
                AdhkarView()
            }
            .tabItem {
                Label("أذكار", systemImage: "sparkles")
            }

            NavigationStack {
                EnhancedSettingsHubView()
            }
            .tabItem {
                Label("الإعدادات", systemImage: "gearshape")
            }
        }
        .tint(Color("AccentGold"))
    }
}

// MARK: - Startup Permission Prompter & Smart Notification Hub

final class AppPermissionPrompter: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private var didPromptThisLaunch = false

    override init() {
        super.init()
        locationManager.delegate = self
    }

    func requestAllIfNeeded() {
        guard !didPromptThisLaunch else { return }
        didPromptThisLaunch = true

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                if UserDefaults.standard.object(forKey: "hakeem.prayer.notificationsEnabled") == nil {
                    UserDefaults.standard.set(granted, forKey: "hakeem.prayer.notificationsEnabled")
                }
                if UserDefaults.standard.object(forKey: "hakeem.reminders.morning") == nil {
                    UserDefaults.standard.set(granted, forKey: "hakeem.reminders.morning")
                }
                if UserDefaults.standard.object(forKey: "hakeem.reminders.evening") == nil {
                    UserDefaults.standard.set(granted, forKey: "hakeem.reminders.evening")
                }
                if UserDefaults.standard.object(forKey: "hakeem.reminders.khatmah") == nil {
                    UserDefaults.standard.set(granted, forKey: "hakeem.reminders.khatmah")
                }
                if UserDefaults.standard.object(forKey: "hakeem.reminders.duas") == nil {
                    UserDefaults.standard.set(granted, forKey: "hakeem.reminders.duas")
                }
                if granted {
                    SmartReminderScheduler.syncAll()
                }
                if self.locationManager.authorizationStatus == .notDetermined {
                    self.locationManager.requestWhenInUseAuthorization()
                }
            }
        }
    }
}

enum SmartReminderScheduler {
    static let morningId = "hakeem.reminder.morning"
    static let duhaId = "hakeem.reminder.duha"
    static let istighfarId = "hakeem.reminder.istighfar"
    static let eveningId = "hakeem.reminder.evening"
    static let tasbihId = "hakeem.reminder.tasbih"
    static let khatmahId = "hakeem.reminder.khatmah"
    static let sleepId = "hakeem.reminder.sleep"

    static let allIds = [morningId, duhaId, istighfarId, eveningId, tasbihId, khatmahId, sleepId]

    static let duaSamples: [String] = [
        "اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.",
        "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.",
        "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.",
        "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ.",
        "اللَّهُمَّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُسْلِمِينَ وَالْمُسْلِمَاتِ الأَحْيَاءِ مِنْهُمْ وَالأَمْوَاتِ."
    ]

    static func notificationSound() -> UNNotificationSound {
        if Bundle.main.url(forResource: "adhan", withExtension: "caf") != nil {
            return UNNotificationSound(named: UNNotificationSoundName("adhan.caf"))
        }
        return .default
    }

    static func syncAll() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allIds)

        if UserDefaults.standard.bool(forKey: "hakeem.reminders.morning") {
            scheduleDaily(
                id: morningId,
                hour: 6,
                minute: 0,
                title: "أذكار الصباح",
                body: "ابدأ يومك بحصن المسلم وذكر الله في تطبيق حَكِيم."
            )
        }
        if UserDefaults.standard.bool(forKey: "hakeem.reminders.evening") {
            scheduleDaily(
                id: eveningId,
                hour: 16,
                minute: 30,
                title: "أذكار المساء",
                body: "لا تنسَ أذكار المساء وطمأنينة قلبك."
            )
        }
        if UserDefaults.standard.bool(forKey: "hakeem.reminders.duas") {
            scheduleDaily(
                id: duhaId, hour: 10, minute: 0,
                title: "دعاء اليوم",
                body: duaSamples.randomElement() ?? duaSamples[0]
            )
            scheduleDaily(
                id: istighfarId, hour: 13, minute: 30,
                title: "تذكير الاستغفار",
                body: "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ."
            )
            scheduleDaily(
                id: tasbihId, hour: 19, minute: 30,
                title: "ذكر وتسبيح",
                body: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ."
            )
            scheduleDaily(
                id: sleepId, hour: 22, minute: 30,
                title: "دعاء قبل النوم",
                body: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا. لا تنسَ أذكار النوم في تطبيق حَكِيم."
            )
        }
        if UserDefaults.standard.bool(forKey: "hakeem.reminders.khatmah") {
            scheduleDaily(
                id: khatmahId,
                hour: 21,
                minute: 0,
                title: "وردك اليومي من القرآن",
                body: "حان وقت قراءة ورد الختمة اليومي في تطبيق حَكِيم."
            )
        }
    }

    private static func scheduleDaily(id: String, hour: Int, minute: Int, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func sendTestNotification(withAdhan: Bool) {
        let content = UNMutableNotificationContent()
        content.title = withAdhan ? "تجربة إشعار الأذان" : "تجربة إشعار حَكِيم"
        content.body = withAdhan ? "إذا سمعت صوت الأذان فكل شيء مضبوط تماماً." : "الإشعارات تعمل بنجاح."
        content.sound = withAdhan ? notificationSound() : .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "hakeem.test.\(UUID().uuidString)", content: content, trigger: trigger)
        )
    }
}

// MARK: - Saudi Prayer Times (Umm Al-Qura) + Offline Cache + Qibla Compass

struct SaudiCity: Identifiable, Hashable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double

    static let all: [SaudiCity] = [
        SaudiCity(id: "riyadh", name: "الرياض", latitude: 24.7136, longitude: 46.6753),
        SaudiCity(id: "makkah", name: "مكة المكرمة", latitude: 21.3891, longitude: 39.8579),
        SaudiCity(id: "madinah", name: "المدينة المنورة", latitude: 24.5247, longitude: 39.5692),
        SaudiCity(id: "jeddah", name: "جدة", latitude: 21.4858, longitude: 39.1925),
        SaudiCity(id: "dammam", name: "الدمام", latitude: 26.4207, longitude: 50.0888),
        SaudiCity(id: "arar", name: "عرعر", latitude: 30.9753, longitude: 41.0381),
        SaudiCity(id: "tabuk", name: "تبوك", latitude: 28.3835, longitude: 36.5662),
        SaudiCity(id: "hail", name: "حائل", latitude: 27.5114, longitude: 41.7208),
        SaudiCity(id: "qassim", name: "بريدة (القصيم)", latitude: 26.3592, longitude: 43.9818),
        SaudiCity(id: "abha", name: "أبها", latitude: 18.2164, longitude: 42.5053),
        SaudiCity(id: "jazan", name: "جازان", latitude: 16.8892, longitude: 42.5511),
        SaudiCity(id: "najran", name: "نجران", latitude: 17.5656, longitude: 44.2289)
    ]
}

struct PrayerTimeItem: Identifiable, Codable {
    let id: String
    let name: String
    let time24: String
    let icon: String
    let isObligatory: Bool
}

private struct CachedPrayerData: Codable {
    let items: [PrayerTimeItem]
    let hijriDate: String
    let cityName: String
    let latitude: Double
    let longitude: Double
}

private struct AlAdhanResponse: Decodable {
    struct DataPayload: Decodable {
        struct Timings: Decodable {
            let Fajr: String
            let Sunrise: String
            let Dhuhr: String
            let Asr: String
            let Maghrib: String
            let Isha: String
        }
        struct DateInfo: Decodable {
            struct Hijri: Decodable {
                struct Month: Decodable { let ar: String }
                let day: String
                let month: Month
                let year: String
            }
            let readable: String
            let hijri: Hijri
        }
        let timings: Timings
        let date: DateInfo
    }
    let data: DataPayload
}

final class PrayerTimesManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var items: [PrayerTimeItem] = []
    @Published var cityName: String = "الرياض"
    @Published var hijriDate: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var locationStatus: CLAuthorizationStatus = .notDetermined
    @Published var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published var notificationsEnabled: Bool = false
    @Published var selectedCity: SaudiCity = SaudiCity.all[0]
    @Published var usingCurrentLocation = false
    @Published var isPlayingAdhan = false
    @Published var currentLatitude: Double = 24.7136
    @Published var currentLongitude: Double = 46.6753

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var audioPlayer: AVAudioPlayer?
    private let savedCityKey = "hakeem.prayer.cityId"
    private let notifEnabledKey = "hakeem.prayer.notificationsEnabled"
    private let cacheKey = "hakeem.prayer.cache"
    private let prayerIds = ["fajr", "dhuhr", "asr", "maghrib", "isha"]

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locationStatus = locationManager.authorizationStatus

        if let savedId = UserDefaults.standard.string(forKey: savedCityKey),
           let city = SaudiCity.all.first(where: { $0.id == savedId }) {
            selectedCity = city
            cityName = city.name
            currentLatitude = city.latitude
            currentLongitude = city.longitude
        }

        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(CachedPrayerData.self, from: data) {
            items = cached.items
            hijriDate = cached.hijriDate
            cityName = cached.cityName
            currentLatitude = cached.latitude
            currentLongitude = cached.longitude
        }

        if UserDefaults.standard.object(forKey: notifEnabledKey) != nil {
            notificationsEnabled = UserDefaults.standard.bool(forKey: notifEnabledKey)
        }

        refreshStatuses()
    }

    var needsInitialPermissions: Bool {
        locationStatus == .notDetermined || notificationStatus == .notDetermined
    }

    var qiblaBearing: Double {
        let kaabaLat = 21.4225 * .pi / 180
        let kaabaLon = 39.8262 * .pi / 180
        let userLat = currentLatitude * .pi / 180
        let userLon = currentLongitude * .pi / 180
        let dLon = kaabaLon - userLon
        let y = sin(dLon) * cos(kaabaLat)
        let x = cos(userLat) * sin(kaabaLat) - sin(userLat) * cos(kaabaLat) * cos(dLon)
        var degrees = atan2(y, x) * 180 / .pi
        if degrees < 0 { degrees += 360 }
        return degrees
    }

    func refreshStatuses() {
        locationStatus = locationManager.authorizationStatus
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.notificationStatus = settings.authorizationStatus
                if settings.authorizationStatus == .authorized &&
                    UserDefaults.standard.object(forKey: self.notifEnabledKey) == nil {
                    self.notificationsEnabled = true
                    UserDefaults.standard.set(true, forKey: self.notifEnabledKey)
                }
            }
        }
    }

    func requestPermissionsAndLoad() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.notificationStatus = granted ? .authorized : .denied
                self.notificationsEnabled = granted
                UserDefaults.standard.set(granted, forKey: self.notifEnabledKey)
                if granted {
                    self.scheduleNotifications()
                }
            }
        }

        let status = locationManager.authorizationStatus
        locationStatus = status
        if status == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            isLoading = true
            locationManager.requestLocation()
        } else {
            fetchTimes(latitude: selectedCity.latitude, longitude: selectedCity.longitude)
        }
    }

    func loadInitialTimes() {
        let status = locationManager.authorizationStatus
        locationStatus = status
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            locationManager.requestLocation()
        } else {
            fetchTimes(latitude: selectedCity.latitude, longitude: selectedCity.longitude)
        }
    }

    func selectCity(_ city: SaudiCity) {
        usingCurrentLocation = false
        selectedCity = city
        cityName = city.name
        currentLatitude = city.latitude
        currentLongitude = city.longitude
        UserDefaults.standard.set(city.id, forKey: savedCityKey)
        fetchTimes(latitude: city.latitude, longitude: city.longitude)
    }

    func useCurrentLocation() {
        let status = locationManager.authorizationStatus
        locationStatus = status
        if status == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            isLoading = true
            locationManager.requestLocation()
        }
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: notifEnabledKey)

        if enabled {
            if notificationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        self.notificationStatus = granted ? .authorized : .denied
                        self.notificationsEnabled = granted
                        UserDefaults.standard.set(granted, forKey: self.notifEnabledKey)
                        if granted { self.scheduleNotifications() }
                    }
                }
            } else if notificationStatus == .authorized {
                scheduleNotifications()
            }
        } else {
            let ids = prayerIds.map { "hakeem.prayer.\($0)" }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func cleanTime(_ raw: String) -> String {
        raw.components(separatedBy: " ").first ?? raw
    }

    func fetchTimes(latitude: Double, longitude: Double) {
        currentLatitude = latitude
        currentLongitude = longitude

        let timestamp = Int(Date().timeIntervalSince1970)
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.aladhan.com"
        components.path = "/v1/timings/\(timestamp)"
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "method", value: "4")
        ]
        guard let url = components.url else { return }

        DispatchQueue.main.async {
            self.isLoading = true
            self.errorMessage = nil
        }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isLoading = false

                if error != nil {
                    if self.items.isEmpty {
                        self.errorMessage = "تعذّر تحديث المواقيت حالياً. تأكد من الاتصال بالإنترنت."
                    }
                    return
                }

                guard let data = data,
                      let decoded = try? JSONDecoder().decode(AlAdhanResponse.self, from: data) else {
                    if self.items.isEmpty {
                        self.errorMessage = "تعذّر قراءة بيانات مواقيت الصلاة."
                    }
                    return
                }

                let t = decoded.data.timings
                let newItems = [
                    PrayerTimeItem(id: "fajr", name: "الفجر", time24: self.cleanTime(t.Fajr), icon: "sunrise", isObligatory: true),
                    PrayerTimeItem(id: "sunrise", name: "الشروق", time24: self.cleanTime(t.Sunrise), icon: "sun.horizon", isObligatory: false),
                    PrayerTimeItem(id: "dhuhr", name: "الظهر", time24: self.cleanTime(t.Dhuhr), icon: "sun.max", isObligatory: true),
                    PrayerTimeItem(id: "asr", name: "العصر", time24: self.cleanTime(t.Asr), icon: "sun.min", isObligatory: true),
                    PrayerTimeItem(id: "maghrib", name: "المغرب", time24: self.cleanTime(t.Maghrib), icon: "sunset", isObligatory: true),
                    PrayerTimeItem(id: "isha", name: "العشاء", time24: self.cleanTime(t.Isha), icon: "moon.stars", isObligatory: true)
                ]
                let h = decoded.data.date.hijri
                let hijri = "\(h.day) \(h.month.ar) \(h.year) هـ"

                self.items = newItems
                self.hijriDate = hijri

                let cache = CachedPrayerData(items: newItems, hijriDate: hijri, cityName: self.cityName, latitude: latitude, longitude: longitude)
                if let encoded = try? JSONEncoder().encode(cache) {
                    UserDefaults.standard.set(encoded, forKey: self.cacheKey)
                }

                if self.notificationsEnabled && self.notificationStatus == .authorized {
                    self.scheduleNotifications()
                }
            }
        }.resume()
    }

    func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        let ids = prayerIds.map { "hakeem.prayer.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)

        guard notificationsEnabled && notificationStatus == .authorized else { return }

        for item in items where item.isObligatory {
            let parts = item.time24.split(separator: ":")
            guard parts.count == 2,
                  let hour = Int(parts[0]),
                  let minute = Int(parts[1]) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "حان وقت صلاة \(item.name)"
            content.body = "حسب تقويم أم القرى — \(cityName)"
            content.sound = SmartReminderScheduler.notificationSound()

            var components = DateComponents()
            components.hour = hour
            components.minute = minute

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            center.add(UNNotificationRequest(identifier: "hakeem.prayer.\(item.id)", content: content, trigger: trigger))
        }
    }

    func nextPrayer(now: Date) -> (item: PrayerTimeItem, remaining: String)? {
        let obligatory = items.filter { $0.isObligatory }
        guard !obligatory.isEmpty else { return nil }

        let cal = Calendar.current
        var targetItem: PrayerTimeItem?
        var targetDate: Date?

        for item in obligatory {
            let parts = item.time24.split(separator: ":")
            guard parts.count == 2,
                  let hour = Int(parts[0]),
                  let minute = Int(parts[1]) else { continue }

            if let candidate = cal.date(bySettingHour: hour, minute: minute, second: 0, of: now),
               candidate > now {
                targetItem = item
                targetDate = candidate
                break
            }
        }

        if targetItem == nil, let fajr = obligatory.first {
            let parts = fajr.time24.split(separator: ":")
            if parts.count == 2,
               let hour = Int(parts[0]),
               let minute = Int(parts[1]),
               let tomorrow = cal.date(byAdding: .day, value: 1, to: now),
               let nextFajr = cal.date(bySettingHour: hour, minute: minute, second: 0, of: tomorrow) {
                targetItem = fajr
                targetDate = nextFajr
            }
        }

        guard let item = targetItem, let date = targetDate else { return nil }
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        return (item, String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60))
    }

    func toggleTestAdhan() {
        if isPlayingAdhan {
            audioPlayer?.stop()
            audioPlayer = nil
            isPlayingAdhan = false
            return
        }
        guard let url = Bundle.main.url(forResource: "adhan", withExtension: "caf") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            isPlayingAdhan = true
        } catch {
            isPlayingAdhan = false
        }
    }

    func formatArabic12Hour(_ time24: String) -> String {
        let parts = time24.split(separator: ":")
        guard parts.count == 2,
              let hour24 = Int(parts[0]),
              let minute = Int(parts[1]) else { return time24 }

        let period = hour24 >= 12 ? "م" : "ص"
        let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
        return String(format: "%d:%02d %@", hour12, minute, period)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            self.locationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.isLoading = true
                manager.requestLocation()
            } else if status == .denied || status == .restricted {
                self.usingCurrentLocation = false
                if self.items.isEmpty {
                    self.fetchTimes(latitude: self.selectedCity.latitude, longitude: self.selectedCity.longitude)
                }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else { return }
        DispatchQueue.main.async {
            self.usingCurrentLocation = true
        }
        fetchTimes(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)

        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ar_SA")) { [weak self] placemarks, _ in
            guard let self = self, let placemark = placemarks?.first else { return }
            let resolved = placemark.locality ?? placemark.subAdministrativeArea ?? placemark.administrativeArea ?? "موقعك الحالي"
            DispatchQueue.main.async {
                self.cityName = resolved
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.usingCurrentLocation = false
            self.isLoading = false
            if self.items.isEmpty {
                self.fetchTimes(latitude: self.selectedCity.latitude, longitude: self.selectedCity.longitude)
            }
        }
    }
}

final class CompassManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
    }

    func start() {
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func stop() {
        manager.stopUpdatingHeading()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        DispatchQueue.main.async {
            self.heading = value
        }
    }
}

struct QiblaCompassView: View {
    let qiblaBearing: Double
    let cityName: String
    @StateObject private var compass = CompassManager()
    @State private var wasAligned = false

    private var relativeAngle: Double {
        var delta = qiblaBearing - compass.heading
        if delta < -180 { delta += 360 }
        if delta > 180 { delta -= 360 }
        return delta
    }

    private var isAligned: Bool {
        abs(relativeAngle) <= 5
    }

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 6) {
                Text("اتجاه القبلة")
                    .font(.title2.weight(.bold))
                Text("\(cityName) • زاوية \(Int(qiblaBearing.rounded()))°")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            ZStack {
                Circle()
                    .stroke(isAligned ? Color("AccentGold") : Color.secondary.opacity(0.25), lineWidth: isAligned ? 6 : 3)
                    .frame(width: 240, height: 240)

                Circle()
                    .fill(Color("AccentGold").opacity(isAligned ? 0.14 : 0.05))
                    .frame(width: 224, height: 224)

                VStack {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 56))
                        .foregroundColor(isAligned ? Color("AccentGold") : .primary)
                    Spacer()
                }
                .frame(height: 180)
                .rotationEffect(.degrees(relativeAngle))
                .animation(.easeOut(duration: 0.15), value: relativeAngle)

                VStack(spacing: 4) {
                    Image(systemName: "location.north.fill")
                        .font(.title3)
                        .foregroundColor(Color("AccentGold"))
                    Text(isAligned ? "أنت باتجاه القبلة" : "أدر الجوال نحو السهم")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(isAligned ? Color("AccentGold") : .secondary)
                }
            }

            Text("ملاحظة: أبعد الجوال عن المغناطيس للحصول على أدق قراءة للبوصلة.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("القبلة")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
        .onChange(of: isAligned) { aligned in
            if aligned && !wasAligned {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            wasAligned = aligned
        }
    }
}

struct PrayerTimesView: View {
    @StateObject private var manager = PrayerTimesManager()
    @State private var now = Date()
    @State private var hasLoaded = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if manager.needsInitialPermissions {
                    permissionsCard
                }

                nextPrayerCard

                NavigationLink {
                    QiblaCompassView(qiblaBearing: manager.qiblaBearing, cityName: manager.cityName)
                } label: {
                    HStack {
                        Label("بوصلة اتجاه القبلة", systemImage: "safari.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(Color("AccentGold"))
                        Spacer()
                        Text("\(Int(manager.qiblaBearing.rounded()))°")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.left")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                .buttonStyle(.plain)

                cityAndControlsCard

                if let errorMessage = manager.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }

                prayerListCard

                Text("الحساب وفق تقويم أم القرى — مكة المكرمة")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("مواقيت الأذان")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    if manager.usingCurrentLocation {
                        manager.useCurrentLocation()
                    } else {
                        manager.fetchTimes(latitude: manager.selectedCity.latitude, longitude: manager.selectedCity.longitude)
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .onAppear {
            manager.refreshStatuses()
            if !hasLoaded {
                hasLoaded = true
                manager.loadInitialTimes()
            }
        }
        .onReceive(timer) { value in
            now = value
        }
    }

    private var permissionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "bell.and.waves.left.and.right")
                    .foregroundColor(Color("AccentGold"))
                Text("تفعيل الموقع والإشعارات")
                    .font(.headline)
            }

            Text("اسمح لتطبيق حَكِيم بالوصول إلى موقعك لحساب مواقيت مدينتك في السعودية تلقائياً، وتفعيل الإشعارات للتنبيه عند دخول وقت كل صلاة.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button {
                manager.requestPermissionsAndLoad()
            } label: {
                Text("تفعيل الأذونات الآن")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color("AccentGold"))
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var nextPrayerCard: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(manager.cityName)
                        .font(.title3.weight(.bold))
                    if !manager.hijriDate.isEmpty {
                        Text(manager.hijriDate)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if manager.isLoading {
                    ProgressView()
                } else {
                    Image(systemName: manager.usingCurrentLocation ? "location.fill" : "building.2")
                        .foregroundColor(Color("AccentGold"))
                }
            }

            Divider()

            if let next = manager.nextPrayer(now: now) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("الصلاة القادمة")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(next.item.name)
                            .font(.title2.weight(.bold))
                            .foregroundColor(Color("AccentGold"))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(manager.formatArabic12Hour(next.item.time24))
                            .font(.headline)
                        Text("متبقي \(next.remaining)")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }
            } else {
                Text("جاري تحميل مواقيت الأذان...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 6)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var cityAndControlsCard: some View {
        VStack(spacing: 12) {
            Toggle(isOn: Binding(
                get: { manager.notificationsEnabled },
                set: { manager.setNotificationsEnabled($0) }
            )) {
                Label("تنبيهات الأذان", systemImage: "bell.fill")
                    .font(.subheadline.weight(.medium))
            }
            .tint(Color("AccentGold"))

            Divider()

            HStack {
                Menu {
                    Button {
                        manager.useCurrentLocation()
                    } label: {
                        Label("استخدام موقعي الحالي", systemImage: "location.fill")
                    }
                    Divider()
                    ForEach(SaudiCity.all) { city in
                        Button(city.name) {
                            manager.selectCity(city)
                        }
                    }
                } label: {
                    Label("تغيير المدينة: \(manager.cityName)", systemImage: "mappin.and.ellipse")
                        .font(.subheadline)
                        .foregroundColor(Color("AccentGold"))
                }
                Spacer()
            }

            Divider()

            Button {
                manager.toggleTestAdhan()
            } label: {
                Label(
                    manager.isPlayingAdhan ? "إيقاف صوت الأذان" : "تجربة صوت الأذان",
                    systemImage: manager.isPlayingAdhan ? "stop.circle.fill" : "speaker.wave.2.fill"
                )
                .font(.subheadline)
                .foregroundColor(Color("AccentGold"))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var prayerListCard: some View {
        let nextId = manager.nextPrayer(now: now)?.item.id

        return VStack(spacing: 0) {
            ForEach(Array(manager.items.enumerated()), id: \.element.id) { index, item in
                let isNext = (item.id == nextId)
                HStack {
                    Image(systemName: item.icon)
                        .frame(width: 26)
                        .foregroundColor(isNext ? Color("AccentGold") : .secondary)

                    Text(item.name)
                        .font(.body.weight(isNext ? .bold : .regular))
                        .foregroundColor(isNext ? Color("AccentGold") : .primary)

                    Spacer()

                    Text(manager.formatArabic12Hour(item.time24))
                        .font(.body.weight(isNext ? .bold : .medium).monospacedDigit())
                        .foregroundColor(isNext ? Color("AccentGold") : .primary)
                }
                .padding(.horizontal)
                .padding(.vertical, 14)
                .background(isNext ? Color("AccentGold").opacity(0.10) : Color.clear)

                if index < manager.items.count - 1 {
                    Divider()
                        .padding(.horizontal)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

// MARK: - Khatmah Planner (Direct Reader Integration)

struct KhatmahDay: Identifiable, Codable {
    let dayNumber: Int
    let surahNumbers: [Int]
    var id: Int { dayNumber }
}

final class KhatmahManager: ObservableObject {
    @Published var targetDays: Int = 30
    @Published var completedDays: Set<Int> = []
    @Published var schedule: [KhatmahDay] = []
    @Published var startDate: Date = Date()

    private let daysKey = "hakeem.khatmah.targetDays"
    private let completedKey = "hakeem.khatmah.completedDays"
    private let startKey = "hakeem.khatmah.startDate"

    static let presets: [Int] = [7, 15, 20, 30, 45, 60]

    init() {
        let savedDays = UserDefaults.standard.integer(forKey: daysKey)
        if savedDays >= 1 && savedDays <= 114 {
            targetDays = savedDays
        }
        if let savedCompleted = UserDefaults.standard.array(forKey: completedKey) as? [Int] {
            completedDays = Set(savedCompleted)
        }
        if let savedStart = UserDefaults.standard.object(forKey: startKey) as? Date {
            startDate = savedStart
        }
    }

    func buildSchedule(from surahs: [Surah]) {
        guard !surahs.isEmpty else { return }
        let ordered = surahs.sorted { $0.number < $1.number }
        let clampedDays = max(1, min(targetDays, ordered.count))
        let totalWeight = ordered.reduce(0) { $0 + max(1, $1.ayahs.count) }

        var result: [KhatmahDay] = []
        var currentIndex = 0
        var accumulatedWeight = 0

        for day in 1...clampedDays {
            let remainingDays = clampedDays - day
            let remainingSurahs = ordered.count - currentIndex
            if remainingSurahs <= 0 { break }

            let targetAccumulated = (totalWeight * day) / clampedDays
            var daySurahs: [Int] = []

            while currentIndex < ordered.count {
                let leftAfterTaking = (ordered.count - currentIndex) - 1
                let surah = ordered[currentIndex]
                daySurahs.append(surah.number)
                accumulatedWeight += max(1, surah.ayahs.count)
                currentIndex += 1

                if remainingDays == 0 { continue }
                if leftAfterTaking < remainingDays { break }
                if accumulatedWeight >= targetAccumulated { break }
            }

            if !daySurahs.isEmpty {
                result.append(KhatmahDay(dayNumber: day, surahNumbers: daySurahs))
            }
        }

        schedule = result
    }

    func setDuration(_ days: Int, surahs: [Surah], resetProgress: Bool) {
        let clamped = max(1, min(days, max(1, surahs.count)))
        targetDays = clamped
        UserDefaults.standard.set(clamped, forKey: daysKey)
        if resetProgress {
            completedDays = []
            startDate = Date()
            UserDefaults.standard.set([Int](), forKey: completedKey)
            UserDefaults.standard.set(startDate, forKey: startKey)
        }
        buildSchedule(from: surahs)
    }

    func toggleDay(_ dayNumber: Int) {
        if completedDays.contains(dayNumber) {
            completedDays.remove(dayNumber)
        } else {
            completedDays.insert(dayNumber)
        }
        UserDefaults.standard.set(Array(completedDays), forKey: completedKey)
    }

    func resetAll() {
        completedDays = []
        startDate = Date()
        UserDefaults.standard.set([Int](), forKey: completedKey)
        UserDefaults.standard.set(startDate, forKey: startKey)
    }

    var progress: Double {
        guard !schedule.isEmpty else { return 0 }
        let done = schedule.filter { completedDays.contains($0.dayNumber) }.count
        return Double(done) / Double(schedule.count)
    }

    var completedSurahsCount: Int {
        schedule
            .filter { completedDays.contains($0.dayNumber) }
            .reduce(0) { $0 + $1.surahNumbers.count }
    }

    var nextDay: KhatmahDay? {
        schedule.first { !completedDays.contains($0.dayNumber) }
    }
}

struct KhatmahView: View {
    @EnvironmentObject private var store: QuranStore
    @StateObject private var manager = KhatmahManager()
    @State private var customDays: Int = 30
    @State private var showDurationSheet = false
    @State private var showResetConfirm = false

    private var surahByNumber: [Int: Surah] {
        Dictionary(uniqueKeysWithValues: store.surahs.map { ($0.number, $0) })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                progressCard

                if let today = manager.nextDay {
                    todayCard(day: today)
                } else if !manager.schedule.isEmpty {
                    completedBannerCard
                }

                durationQuickCard

                if store.isLoading {
                    ProgressView("جاري تحميل السور...")
                        .padding(.vertical, 24)
                } else {
                    scheduleListCard
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("ختمة")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        customDays = manager.targetDays
                        showDurationSheet = true
                    } label: {
                        Label("تحديد مدة مخصصة", systemImage: "calendar.badge.plus")
                    }
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("بدء ختمة جديدة", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear {
            if manager.schedule.isEmpty && !store.surahs.isEmpty {
                manager.buildSchedule(from: store.surahs)
            }
            customDays = manager.targetDays
        }
        .onChange(of: store.surahs.count) { _ in
            if manager.schedule.isEmpty && !store.surahs.isEmpty {
                manager.buildSchedule(from: store.surahs)
            }
        }
        .alert("بدء ختمة جديدة؟", isPresented: $showResetConfirm) {
            Button("إلغاء", role: .cancel) {}
            Button("نعم، ابدأ من جديد", role: .destructive) {
                manager.resetAll()
            }
        } message: {
            Text("سيتم تصفير علامات الأيام المنجزة والبدء من اليوم الأول.")
        }
        .sheet(isPresented: $showDurationSheet) {
            NavigationStack {
                Form {
                    Section(header: Text("اختر عدد أيام الختمة")) {
                        Stepper(value: $customDays, in: 3...114) {
                            Text("\(customDays) يوم")
                                .font(.headline)
                        }
                        Text("سيتم توزيع السور الـ 114 تلقائياً بالتوازن حسب عدد الآيات لتكون القراءة اليومية مريحة.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
                .navigationTitle("مدة الختمة")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("إلغاء") { showDurationSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("تطبيق") {
                            manager.setDuration(customDays, surahs: store.surahs, resetProgress: false)
                            showDurationSheet = false
                        }
                    }
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .presentationDetents([.medium])
        }
    }

    private var progressCard: some View {
        let doneDays = manager.schedule.filter { manager.completedDays.contains($0.dayNumber) }.count
        let percent = Int((manager.progress * 100).rounded())

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("تقدّم الختمة")
                    .font(.headline)
                Spacer()
                Text("\(percent)%")
                    .font(.title3.weight(.bold))
                    .foregroundColor(Color("AccentGold"))
            }

            ProgressView(value: manager.progress)
                .tint(Color("AccentGold"))

            HStack {
                Label("\(doneDays) من \(manager.schedule.count) يوم", systemImage: "calendar")
                Spacer()
                Label("\(manager.completedSurahsCount) من 114 سورة", systemImage: "book.closed")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private func todayCard(day: KhatmahDay) -> some View {
        let daySurahs = day.surahNumbers.compactMap { surahByNumber[$0] }
        let ayahCount = daySurahs.reduce(0) { $0 + $1.ayahs.count }
        let estMinutes = max(3, ayahCount / 10)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("وردك التالي — اليوم \(day.dayNumber)")
                    .font(.headline)
                    .foregroundColor(Color("AccentGold"))
                Spacer()
                Text("~\(estMinutes) دقيقة")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(daySurahs) { surah in
                        NavigationLink {
                            ReaderView(surah: surah, targetAyah: nil)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "book.fill")
                                    .font(.caption)
                                Text(surah.name)
                                    .font(.subheadline.weight(.medium))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color("AccentGold").opacity(0.14))
                            .foregroundColor(Color("AccentGold"))
                            .cornerRadius(10)
                        }
                    }
                }
            }

            Button {
                manager.toggleDay(day.dayNumber)
            } label: {
                Label("تمّت قراءة اليوم \(day.dayNumber)", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color("AccentGold"))
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var completedBannerCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "star.circle.fill")
                .font(.largeTitle)
                .foregroundColor(Color("AccentGold"))
            Text("مبارك! أتممت الختمة كاملة")
                .font(.headline)
            Text("تقبّل الله منك صالح الأعمال.")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button("بدء ختمة جديدة") {
                manager.resetAll()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Color("AccentGold"))
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var durationQuickCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("مدة الختمة المطلوبة")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(manager.targetDays) يوم")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(Color("AccentGold"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(KhatmahManager.presets, id: \.self) { days in
                        let selected = (manager.targetDays == days)
                        Button {
                            manager.setDuration(days, surahs: store.surahs, resetProgress: false)
                        } label: {
                            Text(days == 30 ? "شهر (30)" : "\(days) يوم")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selected ? Color("AccentGold") : Color(.tertiarySystemGroupedBackground))
                                .foregroundColor(selected ? .white : .primary)
                                .cornerRadius(10)
                        }
                    }
                    Button {
                        customDays = manager.targetDays
                        showDurationSheet = true
                    } label: {
                        Text("مخصص")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .foregroundColor(Color("AccentGold"))
                            .cornerRadius(10)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var scheduleListCard: some View {
        let nextId = manager.nextDay?.dayNumber

        return VStack(spacing: 0) {
            ForEach(Array(manager.schedule.enumerated()), id: \.element.id) { index, day in
                let isDone = manager.completedDays.contains(day.dayNumber)
                let isNext = (day.dayNumber == nextId)
                let daySurahs = day.surahNumbers.compactMap { surahByNumber[$0] }
                let ayahCount = daySurahs.reduce(0) { $0 + $1.ayahs.count }

                HStack(alignment: .center, spacing: 12) {
                    Button {
                        manager.toggleDay(day.dayNumber)
                    } label: {
                        Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundColor(isDone ? Color("AccentGold") : .secondary)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("اليوم \(day.dayNumber)")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(isNext ? Color("AccentGold") : .primary)
                            if isNext {
                                Text("التالي")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color("AccentGold").opacity(0.18))
                                    .foregroundColor(Color("AccentGold"))
                                    .cornerRadius(6)
                            }
                            Spacer()
                            Text("\(daySurahs.count) سورة • \(ayahCount) آية")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(daySurahs) { surah in
                                    NavigationLink {
                                        ReaderView(surah: surah, targetAyah: nil)
                                    } label: {
                                        Text(surah.name)
                                            .font(.caption)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color(.tertiarySystemGroupedBackground))
                                            .foregroundColor(.primary)
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(isNext ? Color("AccentGold").opacity(0.08) : Color.clear)

                if index < manager.schedule.count - 1 {
                    Divider()
                        .padding(.horizontal)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

// MARK: - Daily Adhkar (Persistent Daily Progress + Free Tasbih Counter)

struct DhikrItem: Identifiable, Hashable {
    let id: String
    let text: String
    let targetCount: Int
    let virtue: String
}

struct AdhkarCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let items: [DhikrItem]

    static let all: [AdhkarCategory] = [
        AdhkarCategory(
            id: "morning",
            title: "أذكار الصباح",
            subtitle: "تحصين اليوم وبركته",
            icon: "sunrise.fill",
            items: [
                DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.", targetCount: 1, virtue: "ذكر الصباح"),
                DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.", targetCount: 1, virtue: "ذكر الصباح"),
                DhikrItem(id: "m3", text: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.", targetCount: 1, virtue: "سيد الاستغفار"),
                DhikrItem(id: "m4", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.", targetCount: 3, virtue: "لم يضره شيء"),
                DhikrItem(id: "m5", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.", targetCount: 3, virtue: "حق على الله أن يرضيه"),
                DhikrItem(id: "m6", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.", targetCount: 3, virtue: "أجر عظيم"),
                DhikrItem(id: "m7", text: "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ.", targetCount: 3, virtue: "دعاء العافية"),
                DhikrItem(id: "m8", text: "حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.", targetCount: 7, virtue: "كفاه الله ما أهمه")
            ]
        ),
        AdhkarCategory(
            id: "evening",
            title: "أذكار المساء",
            subtitle: "سكينة المساء وحفظ الليل",
            icon: "sunset.fill",
            items: [
                DhikrItem(id: "e1", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.", targetCount: 1, virtue: "ذكر المساء"),
                DhikrItem(id: "e2", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.", targetCount: 1, virtue: "ذكر المساء"),
                DhikrItem(id: "e3", text: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.", targetCount: 1, virtue: "سيد الاستغفار"),
                DhikrItem(id: "e4", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.", targetCount: 3, virtue: "حفظ من الشر"),
                DhikrItem(id: "e5", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.", targetCount: 3, virtue: "لم يضره شيء"),
                DhikrItem(id: "e6", text: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.", targetCount: 1, virtue: "تفويض الأمر لله"),
                DhikrItem(id: "e7", text: "حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.", targetCount: 7, virtue: "كفاه الله ما أهمه")
            ]
        ),
        AdhkarCategory(
            id: "istighfar",
            title: "الاستغفار والتسبيح",
            subtitle: "مسبحة يومية بعدّاد تفاعلي",
            icon: "sparkles",
            items: [
                DhikrItem(id: "i1", text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.", targetCount: 100, virtue: "كان النبي ﷺ يستغفر في اليوم أكثر من سبعين مرة"),
                DhikrItem(id: "i2", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.", targetCount: 100, virtue: "حُطّت خطاياه وإن كانت مثل زبد البحر"),
                DhikrItem(id: "i3", text: "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ.", targetCount: 33, virtue: "أحب الكلام إلى الله"),
                DhikrItem(id: "i4", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.", targetCount: 100, virtue: "عدل عشر رقاب"),
                DhikrItem(id: "i5", text: "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.", targetCount: 100, virtue: "من صلى عليّ واحدة صلى الله عليه عشراً"),
                DhikrItem(id: "i6", text: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.", targetCount: 33, virtue: "كنز من كنوز الجنة")
            ]
        ),
        AdhkarCategory(
            id: "after_prayer",
            title: "أذكار بعد الصلاة",
            subtitle: "تُقال دُبُرَ الصلوات المكتوبة",
            icon: "clock.fill",
            items: [
                DhikrItem(id: "p1", text: "أَسْتَغْفِرُ اللَّهَ.", targetCount: 3, virtue: "بعد السلام مباشرة"),
                DhikrItem(id: "p2", text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ.", targetCount: 1, virtue: "دُبُرَ الصلاة"),
                DhikrItem(id: "p3", text: "سُبْحَانَ اللَّهِ.", targetCount: 33, virtue: "ثلاثاً وثلاثين"),
                DhikrItem(id: "p4", text: "الْحَمْدُ لِلَّهِ.", targetCount: 33, virtue: "ثلاثاً وثلاثين"),
                DhikrItem(id: "p5", text: "اللَّهُ أَكْبَرُ.", targetCount: 33, virtue: "ثلاثاً وثلاثين"),
                DhikrItem(id: "p6", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.", targetCount: 1, virtue: "تمام المائة")
            ]
        ),
        AdhkarCategory(
            id: "sleep",
            title: "أذكار النوم",
            subtitle: "طمأنينة وحفظ قبل النوم",
            icon: "moon.zzz.fill",
            items: [
                DhikrItem(id: "s1", text: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.", targetCount: 1, virtue: "عند النوم"),
                DhikrItem(id: "s2", text: "بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ.", targetCount: 1, virtue: "حفظ النفس"),
                DhikrItem(id: "s3", text: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.", targetCount: 3, virtue: "ثلاث مرات"),
                DhikrItem(id: "s4", text: "سُبْحَانَ اللَّهِ (33) — الْحَمْدُ لِلَّهِ (33) — اللَّهُ أَكْبَرُ (34).", targetCount: 1, virtue: "خير من خادم")
            ]
        )
    ]
}

struct FreeTasbihView: View {
    @AppStorage("hakeem.tasbih.total") private var totalCount: Int = 0
    @State private var sessionCount: Int = 0
    @State private var target: Int = 33
    private let phrases = ["سبحان الله", "الحمد لله", "الله أكبر", "أستغفر الله", "لا إله إلا الله"]
    @State private var selectedPhrase = "سبحان الله"

    var body: some View {
        VStack(spacing: 22) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(phrases, id: \.self) { phrase in
                        Button {
                            selectedPhrase = phrase
                            sessionCount = 0
                        } label: {
                            Text(phrase)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selectedPhrase == phrase ? Color("AccentGold") : Color(.secondarySystemGroupedBackground))
                                .foregroundColor(selectedPhrase == phrase ? .white : .primary)
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal)
            }

            HStack(spacing: 12) {
                ForEach([33, 100, 1000], id: \.self) { value in
                    Button("الهدف: \(value)") {
                        target = value
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(target == value ? Color("AccentGold").opacity(0.2) : Color(.secondarySystemGroupedBackground))
                    .foregroundColor(target == value ? Color("AccentGold") : .secondary)
                    .cornerRadius(8)
                }
            }

            Button {
                sessionCount += 1
                totalCount += 1
                if sessionCount == target {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                } else {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(Color("AccentGold").opacity(0.14))
                        .frame(width: 220, height: 220)
                    Circle()
                        .stroke(Color("AccentGold"), lineWidth: 5)
                        .frame(width: 204, height: 204)
                    VStack(spacing: 8) {
                        Text("\(sessionCount)")
                            .font(.system(size: 62, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundColor(Color("AccentGold"))
                        Text(selectedPhrase)
                            .font(.headline)
                            .foregroundColor(.primary)
                        Text("من \(target)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)

            Text("المجموع الكلي: \(totalCount)")
                .font(.footnote)
                .foregroundColor(.secondary)

            Button("تصفير الجلسة") {
                sessionCount = 0
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .padding(.vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("المسبحة الحرّة")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AdhkarView: View {
    var body: some View {
        List {
            Section {
                NavigationLink {
                    FreeTasbihView()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "circle.dotted")
                            .font(.title2)
                            .frame(width: 38, height: 38)
                            .background(Color("AccentGold"))
                            .foregroundColor(.white)
                            .cornerRadius(10)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("المسبحة الحرّة")
                                .font(.headline)
                            Text("عدّاد تسبيح واستغفار مفتوح مع حفظ المجموع")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Section(header: Text("الأذكار اليومية")) {
                ForEach(AdhkarCategory.all) { category in
                    NavigationLink {
                        AdhkarDetailView(category: category)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: category.icon)
                                .font(.title3)
                                .frame(width: 36, height: 36)
                                .background(Color("AccentGold").opacity(0.14))
                                .foregroundColor(Color("AccentGold"))
                                .cornerRadius(10)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(category.title)
                                    .font(.headline)
                                Text("\(category.subtitle) • \(category.items.count) أذكار")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("الأذكار")
    }
}

struct AdhkarDetailView: View {
    let category: AdhkarCategory
    @State private var counts: [String: Int] = [:]

    private var storageKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return "hakeem.adhkar.\(category.id).\(f.string(from: Date()))"
    }

    private func loadCounts() {
        if let saved = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: Int] {
            counts = saved
        }
    }

    private func saveCounts() {
        UserDefaults.standard.set(counts, forKey: storageKey)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(category.items) { item in
                    let current = counts[item.id] ?? 0
                    let done = current >= item.targetCount

                    Button {
                        if current < item.targetCount {
                            counts[item.id] = current + 1
                            saveCounts()
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(item.text)
                                .font(.body)
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(6)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Divider()

                            HStack {
                                Text(item.virtue)
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Spacer()

                                HStack(spacing: 6) {
                                    if done { Image(systemName: "checkmark.circle.fill") }
                                    Text("\(current) / \(item.targetCount)")
                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(done ? Color("AccentGold") : Color("AccentGold").opacity(0.14))
                                .foregroundColor(done ? .white : Color("AccentGold"))
                                .cornerRadius(10)
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(category.title)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("إعادة") {
                    counts = [:]
                    saveCounts()
                }
            }
        }
        .onAppear {
            loadCounts()
        }
    }
}

// MARK: - Unified Settings & Notifications Hub

struct EnhancedSettingsHubView: View {
    @AppStorage("hakeem.reminders.morning") private var morningReminder = false
    @AppStorage("hakeem.reminders.evening") private var eveningReminder = false
    @AppStorage("hakeem.reminders.khatmah") private var khatmahReminder = false
    @AppStorage("hakeem.reminders.duas") private var duasReminder = false
    @State private var testSentAlert = false

    var body: some View {
        List {
            Section(header: Text("التذكيرات والإشعارات الذكية")) {
                Toggle(isOn: $morningReminder) {
                    Label("تذكير أذكار الصباح (6:00 ص)", systemImage: "sunrise")
                }
                .tint(Color("AccentGold"))
                .onChange(of: morningReminder) { _ in SmartReminderScheduler.syncAll() }

                Toggle(isOn: $eveningReminder) {
                    Label("تذكير أذكار المساء (4:30 م)", systemImage: "sunset")
                }
                .tint(Color("AccentGold"))
                .onChange(of: eveningReminder) { _ in SmartReminderScheduler.syncAll() }

                Toggle(isOn: $duasReminder) {
                    Label("إشعارات الأدعية والتسبيح اليومية", systemImage: "sparkles")
                }
                .tint(Color("AccentGold"))
                .onChange(of: duasReminder) { _ in SmartReminderScheduler.syncAll() }

                Toggle(isOn: $khatmahReminder) {
                    Label("تذكير ورد الختمة (9:00 م)", systemImage: "book.closed")
                }
                .tint(Color("AccentGold"))
                .onChange(of: khatmahReminder) { _ in SmartReminderScheduler.syncAll() }

                Button {
                    SmartReminderScheduler.sendTestNotification(withAdhan: true)
                    testSentAlert = true
                } label: {
                    Label("إرسال إشعار تجريبي بعد 5 ثوانٍ", systemImage: "bell.badge.fill")
                        .foregroundColor(Color("AccentGold"))
                }
            }

            Section(header: Text("إعدادات التطبيق")) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Label("المظهر وتخصيص القراءة", systemImage: "paintbrush")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("الإعدادات")
        .alert("تمت الجدولة", isPresented: $testSentAlert) {
            Button("حسناً", role: .cancel) {}
        } message: {
            Text("اقفل الشاشة أو اخرج من التطبيق الآن؛ سيصلك إشعار تجريبي بعد 5 ثوانٍ.")
        }
    }
}
