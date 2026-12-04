import Foundation

/// GPX export, so a ride can be shared or uploaded to Strava, Komoot, etc.
enum GPX {
    static func write(ride: Ride, points: [TrackPoint]) -> URL? {
        let iso = ISO8601DateFormatter()
        let name = escape(ride.name)
        var s = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="Velo" xmlns="http://www.topografix.com/GPX/1/1">
          <metadata><name>\(name)</name><time>\(iso.string(from: ride.startDate))</time></metadata>
          <trk>
            <name>\(name)</name>
            <type>cycling</type>
            <trkseg>

        """
        for p in points {
            s += "      <trkpt lat=\"\(p.latitude)\" lon=\"\(p.longitude)\">"
            s += "<ele>\(String(format: "%.1f", p.altitude))</ele>"
            s += "<time>\(iso.string(from: p.timestamp))</time></trkpt>\n"
        }
        s += "    </trkseg>\n  </trk>\n</gpx>\n"

        let safe = ride.name.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safe.isEmpty ? "Ride" : safe).gpx")
        do {
            try s.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
