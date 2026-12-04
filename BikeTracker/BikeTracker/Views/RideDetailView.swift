import SwiftUI
import MapKit
import Charts
import SwiftData

struct RideDetailView: View {
    @Bindable var ride: Ride
    @AppStorage(AppSettings.useMetric) private var useMetric = true

    @State private var points: [TrackPoint] = []
    @State private var samples: [ChartSample] = []
    @State private var gpxURL: URL?
    @State private var renaming = false
    @State private var newName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                routeMap
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.name)
                        .font(.title.weight(.bold))
                    Text(ride.startDate.formatted(date: .complete, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Card {
                    Grid(horizontalSpacing: 8, verticalSpacing: 18) {
                        GridRow {
                            StatTile(title: "Distance", value: Format.distance(ride.distance, metric: useMetric),
                                     unit: Format.distanceUnit(useMetric), large: true)
                            StatTile(title: "Moving Time", value: Format.duration(ride.movingTime), large: true)
                        }
                        GridRow {
                            StatTile(title: "Avg Speed", value: Format.speed(ride.averageSpeed, metric: useMetric),
                                     unit: Format.speedUnit(useMetric))
                            StatTile(title: "Max Speed", value: Format.speed(ride.maxSpeed, metric: useMetric),
                                     unit: Format.speedUnit(useMetric))
                        }
                        GridRow {
                            StatTile(title: "Elevation Gain", value: Format.elevation(ride.elevationGain, metric: useMetric),
                                     unit: Format.elevationUnit(useMetric))
                            StatTile(title: "Calories", value: Format.calories(ride.calories), unit: "kcal")
                        }
                        GridRow {
                            StatTile(title: "Elapsed Time", value: Format.duration(ride.elapsedTime))
                            StatTile(title: "Finished", value: ride.endDate.formatted(date: .omitted, time: .shortened))
                        }
                    }
                }

                if samples.count > 2 {
                    Card {
                        Text("Speed").font(.headline)
                        speedChart.frame(height: 180)
                    }
                    Card {
                        Text("Elevation").font(.headline)
                        elevationChart.frame(height: 150)
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(ride.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    newName = ride.name
                    renaming = true
                } label: {
                    Image(systemName: "pencil")
                }
                if let gpxURL {
                    ShareLink(item: gpxURL) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .alert("Rename Ride", isPresented: $renaming) {
            TextField("Name", text: $newName)
            Button("Save") {
                let trimmed = newName.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { ride.name = trimmed }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task {
            let pts = ride.points
            points = pts
            samples = ChartSample.make(from: pts, metric: useMetric)
            gpxURL = GPX.write(ride: ride, points: pts)
        }
        .onChange(of: useMetric) {
            samples = ChartSample.make(from: points, metric: useMetric)
        }
    }

    // MARK: Map

    private var routeMap: some View {
        Map(initialPosition: .automatic) {
            if points.count > 1 {
                MapPolyline(coordinates: points.map(\.coordinate))
                    .stroke(.orange, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            if let first = points.first {
                Marker("Start", systemImage: "flag.fill", coordinate: first.coordinate)
                    .tint(.green)
            }
            if let last = points.last, points.count > 1 {
                Marker("Finish", systemImage: "flag.checkered", coordinate: last.coordinate)
                    .tint(.red)
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        // Recreate once points load so the camera fits the route.
        .id(points.count)
    }

    // MARK: Charts

    private var speedChart: some View {
        Chart(samples) { s in
            AreaMark(x: .value("Distance", s.distance), y: .value("Speed", s.speed))
                .interpolationMethod(.catmullRom)
                .foregroundStyle(LinearGradient(colors: [.orange.opacity(0.45), .orange.opacity(0.02)],
                                                startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Distance", s.distance), y: .value("Speed", s.speed))
                .interpolationMethod(.catmullRom)
                .foregroundStyle(.orange)
        }
        .chartXAxisLabel(Format.distanceUnit(useMetric))
        .chartYAxisLabel(Format.speedUnit(useMetric))
    }

    private var elevationChart: some View {
        Chart(samples) { s in
            AreaMark(x: .value("Distance", s.distance), y: .value("Elevation", s.altitude))
                .interpolationMethod(.catmullRom)
                .foregroundStyle(LinearGradient(colors: [.green.opacity(0.5), .green.opacity(0.05)],
                                                startPoint: .top, endPoint: .bottom))
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxisLabel(Format.distanceUnit(useMetric))
        .chartYAxisLabel(Format.elevationUnit(useMetric))
    }
}

struct ChartSample: Identifiable {
    let id: Int
    /// In display units (km or mi).
    let distance: Double
    /// In display units (km/h or mph).
    let speed: Double
    /// In display units (m or ft).
    let altitude: Double

    static func make(from points: [TrackPoint], metric: Bool, maxSamples: Int = 250) -> [ChartSample] {
        guard points.count > 2 else { return [] }
        var cumulative = [0.0]
        cumulative.reserveCapacity(points.count)
        for i in 1..<points.count {
            let a = CLLocation(latitude: points[i - 1].latitude, longitude: points[i - 1].longitude)
            let b = CLLocation(latitude: points[i].latitude, longitude: points[i].longitude)
            cumulative.append(cumulative[i - 1] + b.distance(from: a))
        }
        let step = max(1, points.count / maxSamples)
        let window = max(2, step)
        var out: [ChartSample] = []
        var id = 0
        for i in stride(from: 0, to: points.count, by: step) {
            let lo = max(0, i - window), hi = min(points.count - 1, i + window)
            let slice = points[lo...hi]
            let avgSpeed = slice.map(\.speed).reduce(0, +) / Double(slice.count)
            let avgAlt = slice.map(\.altitude).reduce(0, +) / Double(slice.count)
            let d = metric ? cumulative[i] / 1000 : cumulative[i] / Format.metresPerMile
            out.append(ChartSample(id: id,
                                   distance: d,
                                   speed: Format.speedValue(avgSpeed, metric: metric),
                                   altitude: Format.elevationValue(avgAlt, metric: metric)))
            id += 1
        }
        return out
    }
}
