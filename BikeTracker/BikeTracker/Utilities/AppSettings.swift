import Foundation

/// UserDefaults keys shared by @AppStorage and the services.
enum AppSettings {
    static let useMetric = "useMetric"
    static let weightKg = "weightKg"
    static let voiceEnabled = "voiceEnabled"
    static let keepScreenOn = "keepScreenOn"

    static var isMetric: Bool { UserDefaults.standard.bool(forKey: useMetric) }
    static var weight: Double {
        let w = UserDefaults.standard.double(forKey: weightKg)
        return w > 0 ? w : 70
    }
    static var voice: Bool { UserDefaults.standard.bool(forKey: voiceEnabled) }
}
