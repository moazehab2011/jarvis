import MediaPlayer
import Observation
import UIKit

/// Controls the Apple Music app: now playing, play/pause, skip, pick songs.
@Observable
final class MusicController {
    @ObservationIgnored private let player = MPMusicPlayerController.systemMusicPlayer
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    private(set) var authStatus: MPMediaLibraryAuthorizationStatus = MPMediaLibrary.authorizationStatus()
    private(set) var title: String?
    private(set) var artist: String?
    private(set) var artwork: UIImage?
    private(set) var isPlaying = false

    var isAuthorized: Bool { authStatus == .authorized }

    init() {
        player.beginGeneratingPlaybackNotifications()
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
                                            object: player, queue: .main) { [weak self] _ in self?.refresh() })
        observers.append(center.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange,
                                            object: player, queue: .main) { [weak self] _ in self?.refresh() })
        observers.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                            object: nil, queue: .main) { [weak self] _ in self?.refresh() })
        refresh()
    }

    deinit {
        player.endGeneratingPlaybackNotifications()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func requestAccess() {
        if authStatus == .denied || authStatus == .restricted {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        MPMediaLibrary.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.authStatus = status
                self?.refresh()
            }
        }
    }

    func togglePlayPause() {
        if player.playbackState == .playing { player.pause() } else { player.play() }
    }

    func next() { player.skipToNextItem() }

    func previous() {
        if player.currentPlaybackTime > 3 {
            player.skipToBeginning()
        } else {
            player.skipToPreviousItem()
        }
    }

    func play(_ collection: MPMediaItemCollection) {
        player.setQueue(with: collection)
        player.shuffleMode = .off
        player.play()
    }

    func shuffleLibrary() {
        player.setQueue(with: MPMediaQuery.songs())
        player.shuffleMode = .songs
        player.play()
    }

    func openMusicApp() {
        if let url = URL(string: "music://") { UIApplication.shared.open(url) }
    }

    func refresh() {
        authStatus = MPMediaLibrary.authorizationStatus()
        isPlaying = player.playbackState == .playing
        guard isAuthorized, let item = player.nowPlayingItem else {
            title = nil; artist = nil; artwork = nil
            return
        }
        title = item.title
        artist = item.artist
        artwork = item.artwork?.image(at: CGSize(width: 120, height: 120))
    }
}
