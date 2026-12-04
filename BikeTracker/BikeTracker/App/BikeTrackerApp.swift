import SwiftUI
import SwiftData

@main
struct BikeTrackerApp: App {
    @State private var tracker: LocationTracker
    @State private var music = MusicController()

    init() {
        UserDefaults.standard.register(defaults: [
            AppSettings.useMetric: true,
            AppSettings.weightKg: 70.0,
            AppSettings.voiceEnabled: true,
            AppSettings.keepScreenOn: true,
        ])
        _tracker = State(initialValue: LocationTracker())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(tracker)
                .environment(music)
                .tint(.orange)
        }
        .modelContainer(for: Ride.self)
    }
}
