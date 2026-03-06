import Foundation
import MediaPlayer
import Observation

@Observable
final class NowPlayingMonitor {
    var currentTitle: String = ""
    var currentArtist: String = ""
    var isPlaying: Bool = false
    var songDuration: TimeInterval = 0
    var authorizationStatus: MPMediaLibraryAuthorizationStatus = .notDetermined

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var observers: [NSObjectProtocol] = []

    init() {
        requestAuthorizationAndStart()
    }

    private func requestAuthorizationAndStart() {
        let status = MPMediaLibrary.authorizationStatus()
        authorizationStatus = status

        switch status {
        case .authorized:
            startMonitoring()
        case .notDetermined:
            MPMediaLibrary.requestAuthorization { [weak self] newStatus in
                Task { @MainActor in
                    self?.authorizationStatus = newStatus
                    if newStatus == .authorized {
                        self?.startMonitoring()
                    }
                }
            }
        default:
            break
        }
    }

    deinit {
        stopMonitoring()
    }

    var currentPlaybackTime: TimeInterval {
        player.currentPlaybackTime
    }

    func startMonitoring() {
        player.beginGeneratingPlaybackNotifications()

        let nc = NotificationCenter.default

        observers.append(
            nc.addObserver(
                forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
                object: player, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.updateNowPlaying() }
            }
        )

        observers.append(
            nc.addObserver(
                forName: .MPMusicPlayerControllerPlaybackStateDidChange,
                object: player, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.updatePlaybackState() }
            }
        )

        updateNowPlaying()
    }

    func stopMonitoring() {
        player.endGeneratingPlaybackNotifications()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }

    private func updateNowPlaying() {
        guard let item = player.nowPlayingItem else {
            currentTitle = ""
            currentArtist = ""
            isPlaying = false
            songDuration = 0
            return
        }
        currentTitle = item.title ?? ""
        currentArtist = item.artist ?? ""
        songDuration = item.playbackDuration
        updatePlaybackState()
    }

    private func updatePlaybackState() {
        isPlaying = player.playbackState == .playing
    }
}
