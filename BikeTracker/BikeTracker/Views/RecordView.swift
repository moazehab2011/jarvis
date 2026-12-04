import SwiftUI
import MapKit
import SwiftData

struct RecordView: View {
    @Environment(LocationTracker.self) private var tracker
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.useMetric) private var useMetric = true
    @AppStorage(AppSettings.keepScreenOn) private var keepScreenOn = true

    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var showFinishDialog = false
    @State private var savedRide: Ride?
    @State private var showTooShort = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                map
                statusBadges
            }
            panel
        }
        .onAppear { tracker.startPreview() }
        .onChange(of: tracker.state) { updateIdleTimer() }
        .onChange(of: keepScreenOn) { updateIdleTimer() }
        .sensoryFeedback(.impact(weight: .heavy), trigger: tracker.state)
        .confirmationDialog("Finish your ride?", isPresented: $showFinishDialog, titleVisibility: .visible) {
            Button("Save Ride") { save() }
            Button("Discard Ride", role: .destructive) { tracker.discard() }
            Button("Keep Riding", role: .cancel) {}
        }
        .alert("Ride too short", isPresented: $showTooShort) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Nothing was saved. Ride a little further next time!")
        }
        .sheet(item: $savedRide) { ride in
            NavigationStack {
                RideDetailView(ride: ride)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { savedRide = nil }
                        }
                    }
            }
        }
    }

    // MARK: Map

    private var map: some View {
        Map(position: $position) {
            UserAnnotation()
            if tracker.route.count > 1 {
                MapPolyline(coordinates: tracker.route)
                    .stroke(.orange, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
    }

    @ViewBuilder
    private var statusBadges: some View {
        VStack(spacing: 8) {
            if tracker.authorization == .denied || tracker.authorization == .restricted {
                HStack {
                    Image(systemName: "location.slash.fill")
                    Text("Location is off for Velo")
                    Spacer()
                    Button("Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .fontWeight(.bold)
                }
                .font(.subheadline)
                .padding(12)
                .background(.red.gradient, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
            }
            if tracker.state == .paused {
                badge("PAUSED", color: .gray)
            } else if tracker.isAutoPaused {
                badge("AUTO-PAUSED", color: .yellow)
            } else if tracker.state == .recording {
                badge("● RECORDING", color: .red)
            }
        }
        .padding()
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.heavy))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.gradient, in: Capsule())
            .foregroundStyle(color == .yellow ? Color.black : Color.white)
    }

    // MARK: Panel

    private var panel: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(Format.speed(tracker.currentSpeed, metric: useMetric))
                    .font(.system(size: 76, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy, value: tracker.currentSpeed)
                Text("SPEED · \(Format.speedUnit(useMetric))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Grid(horizontalSpacing: 8, verticalSpacing: 12) {
                GridRow {
                    StatTile(title: "Distance", value: Format.distance(tracker.distance, metric: useMetric),
                             unit: Format.distanceUnit(useMetric))
                    StatTile(title: "Time", value: Format.duration(tracker.movingTime))
                    StatTile(title: "Avg", value: Format.speed(tracker.averageSpeed, metric: useMetric),
                             unit: Format.speedUnit(useMetric))
                }
                GridRow {
                    StatTile(title: "Max", value: Format.speed(tracker.maxSpeed, metric: useMetric),
                             unit: Format.speedUnit(useMetric))
                    StatTile(title: "Climb", value: Format.elevation(tracker.elevationGain, metric: useMetric),
                             unit: Format.elevationUnit(useMetric))
                    StatTile(title: "Calories", value: Format.calories(tracker.calories), unit: "kcal")
                }
            }

            MusicBar()

            controls
        }
        .padding()
        .background(.bar)
    }

    @ViewBuilder
    private var controls: some View {
        switch tracker.state {
        case .idle:
            Button {
                tracker.start()
            } label: {
                Label("Start Ride", systemImage: "play.fill")
            }
            .buttonStyle(BigButtonStyle(color: .orange))
        case .recording:
            Button {
                tracker.pause()
            } label: {
                Label("Pause", systemImage: "pause.fill")
            }
            .buttonStyle(BigButtonStyle(color: .gray))
        case .paused:
            HStack(spacing: 12) {
                Button {
                    tracker.resume()
                } label: {
                    Label("Resume", systemImage: "play.fill")
                }
                .buttonStyle(BigButtonStyle(color: .orange))
                Button {
                    showFinishDialog = true
                } label: {
                    Label("Finish", systemImage: "flag.checkered")
                }
                .buttonStyle(BigButtonStyle(color: .green))
            }
        }
    }

    // MARK: Actions

    private func save() {
        guard let ride = tracker.finish() else {
            showTooShort = true
            return
        }
        context.insert(ride)
        try? context.save()
        savedRide = ride
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = keepScreenOn && tracker.state != .idle
    }
}
