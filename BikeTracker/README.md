# Velo: bike ride tracker for iPhone

A native SwiftUI iPhone app for tracking bike rides, Strava-style, with Apple Music built in.

> **No Mac?** There's also a website version in [`web/`](web/README.md) that runs in Safari and installs to your home screen.

## Features

**Record**
- Live GPS map with your route drawn as you ride
- Big live speed readout, plus distance, moving time, average speed, max speed, climbing and calories
- Keeps tracking with the phone locked in your pocket (background GPS)
- Auto-pause detection when you stop at lights, plus manual pause/resume
- Voice updates every km or mile (distance, time, average speed). Your music dips while it talks.
- Option to keep the screen on during a ride

**Apple Music**
- Mini-player on the ride screen: artwork, song, artist
- Play/pause, next, previous
- Pick songs or playlists from your library, or shuffle the whole library
- Jump straight into the Apple Music app

**Activities**
- Saved ride history with route thumbnails, auto-named "Morning Ride", "Evening Ride" and so on
- Ride detail: route map with start and finish flags, full stats, speed and elevation charts
- Rename rides, swipe to delete
- **Export GPX** to share or upload to Strava, Komoot, Garmin and others

**Progress**
- This week, month, year and all-time totals
- Distance chart for the last 12 weeks
- Personal records: longest ride, fastest average, top speed, biggest climb, longest time

**Settings**: metric or imperial units, your weight (for calories), voice updates, keep screen on.

## Requirements

- An **iPhone on iOS 17 or later**
- A **Mac with Xcode 16 or later** (free from the Mac App Store)
- A free **Apple ID**. You don't need a paid developer account to put it on your own phone.

## Installing on your iPhone

1. Open `BikeTracker/BikeTracker.xcodeproj` in Xcode.
2. In the left sidebar click the blue **BikeTracker** project, select the **BikeTracker** target, and open **Signing & Capabilities**.
3. Under **Team**, choose your Apple ID. Use *Add an Account…* if it isn't listed.
4. Change **Bundle Identifier** from `com.yourname.velo` to something unique, e.g. `com.<yourname>.velo`.
5. Plug your iPhone into the Mac and tap **Trust** on the phone. On iOS 16+, turn on
   **Settings → Privacy & Security → Developer Mode** and restart the phone.
6. At the top of Xcode, pick your iPhone as the run destination and press **▶ Run**.
7. The first time, the iPhone will block the app. Go to **Settings → General → VPN & Device Management**,
   tap your Apple ID and choose **Trust**. Then open **Velo**.
8. When asked, allow **Location** and **Apple Music**.

> With a free Apple ID the app expires after 7 days. Plug in and press Run again to refresh it.
> A paid Apple Developer account ($99/yr) gives you 1-year installs and TestFlight.

## Tips

- For background tracking, choose **Allow While Using App** for location. The blue pill in the status bar means it's still recording.
- The Simulator can't run Apple Music or the song picker. Use a real iPhone.
- To put a ride on Strava: open the ride → share button → save the `.gpx` to Files →
  upload it at strava.com → *Upload activity → File*.

## Project layout

```
BikeTracker/
├── BikeTracker.xcodeproj
├── Config/Info.plist           # permissions + background GPS/audio
└── BikeTracker/
    ├── App/                    # app entry + tab bar
    ├── Models/Ride.swift       # SwiftData ride + GPS points
    ├── Services/
    │   ├── LocationTracker.swift   # GPS, speed, distance, climb, auto-pause
    │   ├── MusicController.swift   # Apple Music control
    │   └── VoiceCoach.swift        # spoken split updates
    ├── Views/                  # Record, Activities, Ride detail, Progress, Settings
    └── Utilities/              # formatting, units, GPX export
```
