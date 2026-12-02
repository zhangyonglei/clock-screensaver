import Foundation
import ScreenSaver

struct ClockDisplay: Equatable {
    var digits: [String]
    var meridiem: String?

    init(digits: [String] = [], meridiem: String? = nil) {
        self.digits = digits
        self.meridiem = meridiem
    }
}

struct ClockPreferences {
    enum Key {
        static let showSeconds = "showSeconds"
        static let use24Hour = "use24Hour"
        static let showMeridiem = "showMeridiem"
        static let flipAnimation = "flipAnimation"
    }

    static let moduleName = "com.zhangyonglei.FlipClockSaver"
    static let didChangeNotification = Notification.Name("FlipClockPreferencesDidChange")

    var showSeconds: Bool
    var use24Hour: Bool
    var showMeridiem: Bool
    var flipAnimation: Bool

    init(showSeconds: Bool = false,
         use24Hour: Bool = true,
         showMeridiem: Bool = false,
         flipAnimation: Bool = true) {
        self.showSeconds = showSeconds
        self.use24Hour = use24Hour
        self.showMeridiem = showMeridiem
        self.flipAnimation = flipAnimation
    }

    private static let registeredDefaults: [String: Any] = [
        Key.showSeconds: false,
        Key.use24Hour: true,
        Key.showMeridiem: false,
        Key.flipAnimation: true,
    ]

    static var preferencesStore: UserDefaults {
        if let store = ScreenSaverDefaults(forModuleWithName: moduleName) {
            store.register(defaults: registeredDefaults)
            return store
        }
        let fallback = UserDefaults(suiteName: moduleName) ?? .standard
        fallback.register(defaults: registeredDefaults)
        return fallback
    }

    static func load() -> ClockPreferences {
        let store = preferencesStore
        return ClockPreferences(
            showSeconds: store.bool(forKey: Key.showSeconds),
            use24Hour: store.bool(forKey: Key.use24Hour),
            showMeridiem: store.bool(forKey: Key.showMeridiem),
            flipAnimation: store.bool(forKey: Key.flipAnimation)
        )
    }

    func save() {
        let store = Self.preferencesStore
        store.set(showSeconds, forKey: Key.showSeconds)
        store.set(use24Hour, forKey: Key.use24Hour)
        store.set(showMeridiem, forKey: Key.showMeridiem)
        store.set(flipAnimation, forKey: Key.flipAnimation)
        store.synchronize()
        NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
    }

    func display(for date: Date, calendar: Calendar = .current) -> ClockDisplay {
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        let minute = components.minute ?? 0
        let second = components.second ?? 0
        var hour = components.hour ?? 0
        var meridiem: String?

        if !use24Hour {
            meridiem = hour < 12 ? "AM" : "PM"
            hour %= 12
            if hour == 0 { hour = 12 }
        }

        var values = [hour, minute]
        if showSeconds {
            values.append(second)
        }
        let digits = values.flatMap { Array(Self.twoDigits($0)).map(String.init) }
        return ClockDisplay(digits: digits, meridiem: meridiem)
    }

    private static func twoDigits(_ value: Int) -> String {
        String(format: "%02d", value)
    }
}
