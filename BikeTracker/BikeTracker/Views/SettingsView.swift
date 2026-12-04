import SwiftUI

struct SettingsView: View {
    @Environment(MusicController.self) private var music
    @Environment(LocationTracker.self) private var tracker
    @AppStorage(AppSettings.useMetric) private var useMetric = true
    @AppStorage(AppSettings.weightKg) private var weightKg = 70.0
    @AppStorage(AppSettings.voiceEnabled) private var voiceEnabled = true
    @AppStorage(AppSettings.keepScreenOn) private var keepScreenOn = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Units", selection: $useMetric) {
                        Text("Metric (km)").tag(true)
                        Text("Imperial (mi)").tag(false)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Stepper(value: $weightKg, in: 30...200, step: 1) {
                        HStack {
                            Text("Weight")
                            Spacer()
                            Text(useMetric ? "\(Int(weightKg)) kg" : "\(Int(weightKg * 2.20462)) lb")
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("You")
                } footer: {
                    Text("Used to estimate calories burned.")
                }

                Section {
                    Toggle("Voice updates", isOn: $voiceEnabled)
                    Toggle("Keep screen on while riding", isOn: $keepScreenOn)
                } header: {
                    Text("During a Ride")
                } footer: {
                    Text("Voice updates announce your distance, time and average speed every \(useMetric ? "kilometer" : "mile"), turning your music down while they speak.")
                }

                Section("Apple Music") {
                    HStack {
                        Label("Status", systemImage: "music.note")
                        Spacer()
                        Text(music.isAuthorized ? "Connected" : "Not connected")
                            .foregroundStyle(music.isAuthorized ? Color.green : Color.secondary)
                    }
                    if !music.isAuthorized {
                        Button("Connect Apple Music", action: music.requestAccess)
                    }
                }

                Section("Location") {
                    HStack {
                        Label("GPS", systemImage: "location.fill")
                        Spacer()
                        Text(tracker.isAuthorized ? "Allowed" : "Not allowed")
                            .foregroundStyle(tracker.isAuthorized ? Color.green : Color.red)
                    }
                    Button("Open iPhone Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section {
                    LabeledContent("Version", value: "1.0")
                } footer: {
                    Text("Tip: export any ride as GPX from its detail screen to upload it to Strava.")
                }
            }
            .navigationTitle("Settings")
        }
    }
}
