import Foundation
import CoreLocation
import Observation

enum RideState {
    case idle, recording, paused
}

/// Records a ride from GPS: route, distance, speed, climbing, time.
/// Keeps running with the screen locked (background location mode).
@Observable
final class LocationTracker: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let coach = VoiceCoach()

    private(set) var state: RideState = .idle
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var lastLocation: CLLocation?

    private(set) var points: [TrackPoint] = []
    private(set) var route: [CLLocationCoordinate2D] = []
    private(set) var distance: Double = 0          // m
    private(set) var currentSpeed: Double = 0      // m/s
    private(set) var maxSpeed: Double = 0          // m/s
    private(set) var elevationGain: Double = 0     // m
    private(set) var movingTime: TimeInterval = 0
    private(set) var startDate: Date?
    private(set) var isAutoPaused = false
    /// Ticks once a second so time-based values refresh on screen.
    private(set) var now = Date()

    @ObservationIgnored private var accumulatedElapsed: TimeInterval = 0
    @ObservationIgnored private var segmentStart: Date?
    @ObservationIgnored private var lastRecorded: CLLocation?
    @ObservationIgnored private var elevationRef: Double?
    @ObservationIgnored private var lastMovingDate: Date?
    @ObservationIgnored private var nextAnnouncement: Double = 0
    @ObservationIgnored private var timer: Timer?

    /// Below this, you're standing still (≈ 3 km/h).
    private let movingThreshold = 0.8

    var elapsedTime: TimeInterval {
        var t = accumulatedElapsed
        if let s = segmentStart { t += now.timeIntervalSince(s) }
        return max(t, 0)
    }

    var averageSpeed: Double { movingTime > 0 ? distance / movingTime : 0 }

    var calories: Double {
        Calories.estimate(distance: distance, movingTime: movingTime, weightKg: AppSettings.weight)
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
        authorization = manager.authorizationStatus
    }

    // MARK: - Controls

    /// Show your position on the map before a ride starts.
    func startPreview() {
        if authorization == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if isAuthorized {
            manager.startUpdatingLocation()
        }
    }

    func start() {
        guard isAuthorized else {
            manager.requestWhenInUseAuthorization()
            return
        }
        resetRide()
        state = .recording
        startDate = .now
        segmentStart = .now
        now = .now
        nextAnnouncement = announceInterval
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        startTimer()
        if AppSettings.voice { coach.say("Ride started. Have a good one.") }
    }

    func pause() {
        guard state == .recording else { return }
        if let s = segmentStart { accumulatedElapsed += Date.now.timeIntervalSince(s) }
        segmentStart = nil
        lastRecorded = nil   // don't count the gap as distance
        currentSpeed = 0
        isAutoPaused = false
        state = .paused
        if AppSettings.voice { coach.say("Ride paused.") }
    }

    func resume() {
        guard state == .paused else { return }
        segmentStart = .now
        now = .now
        state = .recording
        if AppSettings.voice { coach.say("Ride resumed.") }
    }

    /// Ends the ride. Returns nil if nothing worth saving was recorded.
    func finish() -> Ride? {
        if state == .recording, let s = segmentStart {
            accumulatedElapsed += Date.now.timeIntervalSince(s)
        }
        segmentStart = nil
        let ride: Ride?
        if let start = startDate, distance >= 20, points.count >= 2 {
            ride = Ride(name: Ride.defaultName(for: start),
                        startDate: start,
                        endDate: .now,
                        distance: distance,
                        movingTime: movingTime,
                        elapsedTime: accumulatedElapsed,
                        maxSpeed: maxSpeed,
                        elevationGain: elevationGain,
                        calories: calories,
                        points: points)
        } else {
            ride = nil
        }
        stopRecording()
        return ride
    }

    func discard() {
        stopRecording()
    }

    // MARK: - Internals

    private var announceInterval: Double {
        AppSettings.isMetric ? 1000 : Format.metresPerMile
    }

    private func stopRecording() {
        timer?.invalidate()
        timer = nil
        manager.allowsBackgroundLocationUpdates = false
        state = .idle
        resetRide()
    }

    private func resetRide() {
        points = []
        route = []
        distance = 0
        currentSpeed = 0
        maxSpeed = 0
        elevationGain = 0
        movingTime = 0
        accumulatedElapsed = 0
        segmentStart = nil
        startDate = nil
        lastRecorded = nil
        elevationRef = nil
        lastMovingDate = nil
        isAutoPaused = false
    }

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        now = .now
        guard state == .recording else { return }
        // No fresh fix for a while: you've stopped.
        if let last = lastLocation, now.timeIntervalSince(last.timestamp) > 5 {
            currentSpeed = 0
        }
        let stoppedFor = now.timeIntervalSince(lastMovingDate ?? startDate ?? now)
        isAutoPaused = elapsedTime > 5 && stoppedFor > 5
    }

    private func process(_ loc: CLLocation) {
        // Drop stale or inaccurate fixes.
        guard loc.horizontalAccuracy >= 0, loc.horizontalAccuracy <= 30,
              abs(loc.timestamp.timeIntervalSinceNow) < 15 else { return }
        lastLocation = loc

        guard state == .recording else {
            currentSpeed = max(loc.speed, 0)
            return
        }

        var speed = loc.speed
        if let prev = lastRecorded {
            let dt = loc.timestamp.timeIntervalSince(prev.timestamp)
            guard dt > 0 else { return }
            let delta = loc.distance(from: prev)
            if speed < 0 { speed = delta / dt }
            // Reject GPS teleports (> 144 km/h).
            guard delta / dt < 40 else { return }

            if speed > movingThreshold {
                distance += delta
                movingTime += min(dt, 10)
                lastMovingDate = loc.timestamp
                appendPoint(loc, speed: speed)
            }
        } else {
            if speed < 0 { speed = 0 }
            appendPoint(loc, speed: speed)
        }
        lastRecorded = loc

        // Light smoothing so the big number doesn't flicker.
        currentSpeed = currentSpeed * 0.3 + max(speed, 0) * 0.7
        if loc.horizontalAccuracy <= 20, speed < 30, speed > maxSpeed {
            maxSpeed = speed
        }

        trackElevation(loc)
        announceIfNeeded()
    }

    private func appendPoint(_ loc: CLLocation, speed: Double) {
        points.append(TrackPoint(latitude: loc.coordinate.latitude,
                                 longitude: loc.coordinate.longitude,
                                 altitude: loc.altitude,
                                 speed: max(speed, 0),
                                 timestamp: loc.timestamp))
        route.append(loc.coordinate)
    }

    /// Counts climbing with a little hysteresis so GPS noise isn't summed up.
    private func trackElevation(_ loc: CLLocation) {
        guard loc.verticalAccuracy > 0, loc.verticalAccuracy < 20 else { return }
        let alt = loc.altitude
        guard let ref = elevationRef else { elevationRef = alt; return }
        if alt > ref + 3 {
            elevationGain += alt - ref
            elevationRef = alt
        } else if alt < ref {
            elevationRef = alt
        }
    }

    private func announceIfNeeded() {
        guard distance >= nextAnnouncement else { return }
        nextAnnouncement += announceInterval
        guard AppSettings.voice else { return }
        let metric = AppSettings.isMetric
        let units = metric ? "kilometers" : "miles"
        let d = metric ? distance / 1000 : distance / Format.metresPerMile
        let avg = Format.speed(averageSpeed, metric: metric)
        let speedUnit = metric ? "kilometers per hour" : "miles per hour"
        coach.say("\(Int(d.rounded())) \(units). Time \(Format.spokenDuration(movingTime)). Average speed \(avg) \(speedUnit).")
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if isAuthorized { manager.startUpdatingLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for loc in locations { process(loc) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Temporary GPS loss (tunnels etc.) is normal; just keep going.
    }
}
