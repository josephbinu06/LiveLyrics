import Foundation
import MediaPlayer

@Observable
final class LiveLyricsCoordinator {
    let monitor = NowPlayingMonitor()
    private(set) var lyrics: [LyricLine] = []
    private(set) var currentLineIndex: Int = -1
    private(set) var statusMessage: String = ""
    var isEnabled: Bool = false {
        didSet { handleToggle() }
    }

    private let activityManager = LyricsActivityManager()
    private var syncEngine: LyricSyncEngine?
    private var lastSongKey: String = ""
    private var songObserver: NSObjectProtocol?
    private var stateObserver: NSObjectProtocol?
    private var authObserved = false

    var isActivityActive: Bool { activityManager.isActivityActive }

    init() {
        setupNotificationObservers()
    }

    deinit {
        if let o = songObserver { NotificationCenter.default.removeObserver(o) }
        if let o = stateObserver { NotificationCenter.default.removeObserver(o) }
    }

    // MARK: - NotificationCenter observers (fire in background)

    private func setupNotificationObservers() {
        let player = MPMusicPlayerController.systemMusicPlayer
        let nc = NotificationCenter.default

        songObserver = nc.addObserver(
            forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
            object: player, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleSongChange()
            }
        }

        stateObserver = nc.addObserver(
            forName: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handlePlaybackStateChange()
            }
        }
    }

    // MARK: - Song change (background-safe)

    private func handleSongChange() {
        Task { await fetchLyrics() }
    }

    private func handlePlaybackStateChange() {
        let playing = monitor.isPlaying
        Task {
            if playing && isEnabled && !lyrics.isEmpty && syncEngine == nil {
                await startLiveActivity()
            } else if !playing {
                syncEngine?.stop()
                syncEngine = nil
            }
        }
    }

    func handleAuthorizationChange() {
        if monitor.authorizationStatus == .authorized && !monitor.currentTitle.isEmpty {
            Task { await fetchLyrics() }
        }
    }

    // MARK: - Toggle

    private func handleToggle() {
        Task {
            if isEnabled {
                await startLiveActivity()
            } else {
                await stopLiveActivity()
            }
        }
    }

    // MARK: - Lyric fetching

    private func fetchLyrics() async {
        let title = monitor.currentTitle
        let artist = monitor.currentArtist
        let songKey = "\(title)|\(artist)"
        guard !title.isEmpty, songKey != lastSongKey else { return }
        lastSongKey = songKey

        syncEngine?.stop()
        syncEngine = nil
        currentLineIndex = -1

        statusMessage = "Loading lyrics…"

        if activityManager.isActivityActive {
            await activityManager.update(
                songTitle: title, artist: artist,
                currentLine: "♫ Loading lyrics…", nextLine: ""
            )
        }

        print("[LiveLyrics] Fetching lyrics for: '\(title)' by '\(artist)'")

        do {
            if let lrcString = try await LRCLIBService.fetchLyrics(title: title, artist: artist) {
                lyrics = LRCParser.parse(lrcString)
                if lyrics.isEmpty {
                    statusMessage = "No synced lyrics available"
                    print("[LiveLyrics] LRC returned but no synced lines parsed")
                } else {
                    statusMessage = ""
                    print("[LiveLyrics] Loaded \(lyrics.count) lines")
                    if isEnabled && monitor.isPlaying {
                        startSyncEngine()
                    }
                }
            } else {
                lyrics = []
                statusMessage = "No lyrics found for this song"
                print("[LiveLyrics] LRCLIB returned no results")
            }
        } catch {
            lyrics = []
            statusMessage = "Could not load lyrics"
            print("[LiveLyrics] Fetch error: \(error)")
        }
    }

    // MARK: - Live Activity lifecycle

    private func startLiveActivity() async {
        guard !lyrics.isEmpty else {
            statusMessage = "No lyrics to display"
            print("[LiveLyrics] Cannot start: no lyrics loaded")
            return
        }

        if !activityManager.isActivityActive {
            do {
                try activityManager.startActivity(
                    songTitle: monitor.currentTitle,
                    artist: monitor.currentArtist
                )
                print("[LiveLyrics] Live Activity started for: \(monitor.currentTitle)")
            } catch {
                statusMessage = error.localizedDescription
                print("[LiveLyrics] Failed to start activity: \(error)")
                return
            }
        }

        BackgroundAudioPlayer.shared.start()
        startSyncEngine()
    }

    private func startSyncEngine() {
        syncEngine?.stop()
        let engine = LyricSyncEngine(nowPlayingMonitor: monitor)
        engine.load(lyrics: lyrics)
        engine.start { [weak self] index, current, next in
            guard let self else { return }
            self.currentLineIndex = index
            let title = self.monitor.currentTitle
            let artist = self.monitor.currentArtist
            Task {
                await self.activityManager.update(
                    songTitle: title, artist: artist,
                    currentLine: current, nextLine: next
                )
            }
        }
        syncEngine = engine
    }

    private func stopLiveActivity() async {
        syncEngine?.stop()
        syncEngine = nil
        currentLineIndex = -1
        await activityManager.end()
        BackgroundAudioPlayer.shared.stop()
    }
}
