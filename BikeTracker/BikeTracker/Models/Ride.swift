import Foundation
import SwiftData
import CoreLocation

/// One GPS sample along a ride.
struct TrackPoint: Codable, Hashable {
    var latitude: Double
    var longitude: Double
    var altitude: Double
    /// Metres per second.
    var speed: Double
    var timestamp: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

@Model
final class Ride {
    var name: String = ""
    var startDate: Date = Date.now
    var endDate: Date = Date.now
    /// Metres.
    var distance: Double = 0
    /// Seconds spent actually moving.
    var movingTime: Double = 0
    /// Seconds from start to finish, excluding manual pauses.
    var elapsedTime: Double = 0
    /// Metres per second.
    var maxSpeed: Double = 0
    /// Metres climbed.
    var elevationGain: Double = 0
    var calories: Double = 0
    /// Down-sampled route for list thumbnails: [lat, lon, lat, lon, ...].
    var preview: [Double] = []
    @Attribute(.externalStorage) var pointsData: Data = Data()

    init(name: String, startDate: Date, endDate: Date, distance: Double,
         movingTime: Double, elapsedTime: Double, maxSpeed: Double,
         elevationGain: Double, calories: Double, points: [TrackPoint]) {
        self.name = name
        self.startDate = startDate
        self.endDate = endDate
        self.distance = distance
        self.movingTime = movingTime
        self.elapsedTime = elapsedTime
        self.maxSpeed = maxSpeed
        self.elevationGain = elevationGain
        self.calories = calories
        self.pointsData = (try? JSONEncoder().encode(points)) ?? Data()
        self.preview = Ride.makePreview(points)
    }

    var points: [TrackPoint] {
        (try? JSONDecoder().decode([TrackPoint].self, from: pointsData)) ?? []
    }

    /// Metres per second, over moving time.
    var averageSpeed: Double {
        movingTime > 0 ? distance / movingTime : 0
    }

    var previewCoordinates: [CLLocationCoordinate2D] {
        stride(from: 0, to: preview.count - 1, by: 2).map {
            CLLocationCoordinate2D(latitude: preview[$0], longitude: preview[$0 + 1])
        }
    }

    static func makePreview(_ points: [TrackPoint], maxPoints: Int = 120) -> [Double] {
        guard !points.isEmpty else { return [] }
        let step = max(1, points.count / maxPoints)
        var out: [Double] = []
        for i in stride(from: 0, to: points.count, by: step) {
            out.append(points[i].latitude)
            out.append(points[i].longitude)
        }
        if let last = points.last {
            out.append(last.latitude)
            out.append(last.longitude)
        }
        return out
    }

    /// "Morning Ride", "Evening Ride"... like you'd expect.
    static func defaultName(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<12: return "Morning Ride"
        case 12..<17: return "Afternoon Ride"
        case 17..<21: return "Evening Ride"
        default: return "Night Ride"
        }
    }
}
