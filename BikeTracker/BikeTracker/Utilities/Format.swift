import Foundation

enum Format {
    static let metresPerMile = 1609.344

    // MARK: Distance
    static func distance(_ metres: Double, metric: Bool) -> String {
        let v = metric ? metres / 1000 : metres / metresPerMile
        return String(format: v >= 100 ? "%.0f" : "%.2f", v)
    }
    static func distanceUnit(_ metric: Bool) -> String { metric ? "km" : "mi" }

    // MARK: Speed
    static func speedValue(_ mps: Double, metric: Bool) -> Double {
        metric ? mps * 3.6 : mps * 2.236936
    }
    static func speed(_ mps: Double, metric: Bool) -> String {
        String(format: "%.1f", speedValue(max(mps, 0), metric: metric))
    }
    static func speedUnit(_ metric: Bool) -> String { metric ? "km/h" : "mph" }

    // MARK: Elevation
    static func elevationValue(_ metres: Double, metric: Bool) -> Double {
        metric ? metres : metres * 3.28084
    }
    static func elevation(_ metres: Double, metric: Bool) -> String {
        String(format: "%.0f", elevationValue(metres, metric: metric))
    }
    static func elevationUnit(_ metric: Bool) -> String { metric ? "m" : "ft" }

    // MARK: Time
    static func duration(_ seconds: TimeInterval) -> String {
        let s = Int(max(seconds, 0))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec)
                     : String(format: "%d:%02d", m, sec)
    }

    static func spokenDuration(_ seconds: TimeInterval) -> String {
        let f = DateComponentsFormatter()
        f.allowedUnits = seconds >= 3600 ? [.hour, .minute] : [.minute, .second]
        f.unitsStyle = .full
        return f.string(from: seconds) ?? ""
    }

    static func calories(_ kcal: Double) -> String { String(format: "%.0f", kcal) }
}

enum Calories {
    /// MET-based estimate for road cycling, from average moving speed.
    static func estimate(distance: Double, movingTime: Double, weightKg: Double) -> Double {
        guard movingTime > 0 else { return 0 }
        let kmh = distance / movingTime * 3.6
        let met: Double
        switch kmh {
        case ..<16: met = 4.0
        case ..<19: met = 6.8
        case ..<22: met = 8.0
        case ..<25: met = 10.0
        case ..<30: met = 12.0
        default: met = 15.8
        }
        return met * weightKg * movingTime / 3600
    }
}
