import SwiftUI
import SwiftData

struct ActivitiesView: View {
    @Query(sort: \Ride.startDate, order: .reverse) private var rides: [Ride]
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Group {
                if rides.isEmpty {
                    ContentUnavailableView("No rides yet",
                                           systemImage: "bicycle",
                                           description: Text("Go to the Record tab and start your first ride."))
                } else {
                    List {
                        ForEach(rides) { ride in
                            NavigationLink(value: ride) {
                                RideRow(ride: ride)
                            }
                        }
                        .onDelete { offsets in
                            for i in offsets { context.delete(rides[i]) }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Activities")
            .navigationDestination(for: Ride.self) { ride in
                RideDetailView(ride: ride)
            }
        }
    }
}

struct RideRow: View {
    let ride: Ride
    @AppStorage(AppSettings.useMetric) private var useMetric = true

    var body: some View {
        HStack(spacing: 14) {
            RouteThumbnail(coordinates: ride.previewCoordinates)
                .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 4) {
                Text(ride.name)
                    .font(.headline)
                Text(ride.startDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    Label("\(Format.distance(ride.distance, metric: useMetric)) \(Format.distanceUnit(useMetric))",
                          systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    Label(Format.duration(ride.movingTime), systemImage: "stopwatch")
                    Label("\(Format.speed(ride.averageSpeed, metric: useMetric))", systemImage: "speedometer")
                }
                .font(.caption.weight(.medium))
                .labelStyle(CompactLabelStyle())
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.foregroundStyle(.orange)
            configuration.title
        }
    }
}
