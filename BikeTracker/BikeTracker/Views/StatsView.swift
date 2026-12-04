import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \Ride.startDate, order: .reverse) private var rides: [Ride]
    @AppStorage(AppSettings.useMetric) private var useMetric = true

    private var calendar: Calendar { Calendar.current }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    totalsCard("This Week", rides: ridesIn(.weekOfYear))
                    weeklyChart
                    totalsCard("This Month", rides: ridesIn(.month))
                    totalsCard("This Year", rides: ridesIn(.year))
                    totalsCard("All Time", rides: rides)
                    records
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progress")
        }
    }

    // MARK: Totals

    private func ridesIn(_ component: Calendar.Component) -> [Ride] {
        guard let interval = calendar.dateInterval(of: component, for: .now) else { return [] }
        return rides.filter { interval.contains($0.startDate) }
    }

    private func totalsCard(_ title: String, rides: [Ride]) -> some View {
        let distance = rides.reduce(0) { $0 + $1.distance }
        let time = rides.reduce(0) { $0 + $1.movingTime }
        let climb = rides.reduce(0) { $0 + $1.elevationGain }
        return Card {
            Text(title).font(.headline)
            HStack {
                StatTile(title: "Rides", value: "\(rides.count)")
                StatTile(title: "Distance", value: Format.distance(distance, metric: useMetric),
                         unit: Format.distanceUnit(useMetric))
                StatTile(title: "Time", value: Format.duration(time))
                StatTile(title: "Climb", value: Format.elevation(climb, metric: useMetric),
                         unit: Format.elevationUnit(useMetric))
            }
        }
    }

    // MARK: Weekly chart

    private struct WeekTotal: Identifiable {
        let start: Date
        let distance: Double
        var id: Date { start }
    }

    private var weeklyTotals: [WeekTotal] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: .now)?.start else { return [] }
        return (0..<12).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let metres = rides.filter { $0.startDate >= start && $0.startDate < end }
                .reduce(0) { $0 + $1.distance }
            let value = useMetric ? metres / 1000 : metres / Format.metresPerMile
            return WeekTotal(start: start, distance: value)
        }
    }

    private var weeklyChart: some View {
        Card {
            Text("Last 12 Weeks").font(.headline)
            Chart(weeklyTotals) { week in
                BarMark(x: .value("Week", week.start, unit: .weekOfYear),
                        y: .value("Distance", week.distance))
                    .foregroundStyle(Color.orange.gradient)
                    .cornerRadius(4)
            }
            .chartYAxisLabel(Format.distanceUnit(useMetric))
            .frame(height: 180)
        }
    }

    // MARK: Records

    private var records: some View {
        Card {
            Text("Personal Records").font(.headline)
            if rides.isEmpty {
                Text("Your best efforts will show up here.")
                    .foregroundStyle(.secondary)
            } else {
                recordRow("Longest Ride", icon: "road.lanes",
                          ride: rides.max { $0.distance < $1.distance }) {
                    "\(Format.distance($0.distance, metric: useMetric)) \(Format.distanceUnit(useMetric))"
                }
                recordRow("Fastest Average", icon: "gauge.with.dots.needle.67percent",
                          ride: rides.filter { $0.distance > 1000 }.max { $0.averageSpeed < $1.averageSpeed }) {
                    "\(Format.speed($0.averageSpeed, metric: useMetric)) \(Format.speedUnit(useMetric))"
                }
                recordRow("Top Speed", icon: "bolt.fill",
                          ride: rides.max { $0.maxSpeed < $1.maxSpeed }) {
                    "\(Format.speed($0.maxSpeed, metric: useMetric)) \(Format.speedUnit(useMetric))"
                }
                recordRow("Biggest Climb", icon: "mountain.2.fill",
                          ride: rides.max { $0.elevationGain < $1.elevationGain }) {
                    "\(Format.elevation($0.elevationGain, metric: useMetric)) \(Format.elevationUnit(useMetric))"
                }
                recordRow("Longest Time", icon: "stopwatch.fill",
                          ride: rides.max { $0.movingTime < $1.movingTime }) {
                    Format.duration($0.movingTime)
                }
            }
        }
    }

    @ViewBuilder
    private func recordRow(_ title: String, icon: String, ride: Ride?, value: (Ride) -> String) -> some View {
        if let ride {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.orange)
                    .frame(width: 28)
                VStack(alignment: .leading) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(ride.startDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(value(ride))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
            }
        }
    }
}
