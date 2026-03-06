import Foundation

@Observable
final class LyricSyncEngine {
    private(set) var currentLine: String = ""
    private(set) var nextLine: String = ""
    private(set) var activeIndex: Int = -1

    private var lyrics: [LyricLine] = []
    private var timer: DispatchSourceTimer?
    private let nowPlayingMonitor: NowPlayingMonitor
    private var onUpdate: ((Int, String, String) -> Void)?
    private var lastSentIndex: Int = -2

    private let earlyArrival: TimeInterval = 0.08

    init(nowPlayingMonitor: NowPlayingMonitor) {
        self.nowPlayingMonitor = nowPlayingMonitor
    }

    func load(lyrics: [LyricLine]) {
        self.lyrics = lyrics
        self.activeIndex = -1
        self.lastSentIndex = -2
        currentLine = ""
        nextLine = ""
    }

    func start(onUpdate: @escaping (Int, String, String) -> Void) {
        self.onUpdate = onUpdate
        tick()
    }

    func stop() {
        cancelTimer()
        onUpdate = nil
        activeIndex = -1
        lastSentIndex = -2
    }

    // MARK: - Private

    private func tick() {
        guard !lyrics.isEmpty else { return }

        guard nowPlayingMonitor.isPlaying else {
            scheduleNext(delay: 2.0)
            return
        }

        let playbackTime = nowPlayingMonitor.currentPlaybackTime

        var newIndex = -1
        for (i, line) in lyrics.enumerated() {
            if line.timestamp <= playbackTime + earlyArrival {
                newIndex = i
            } else {
                break
            }
        }

        if newIndex != activeIndex {
            if newIndex > activeIndex + 1 && activeIndex >= 0 {
                let skipped = activeIndex + 1
                emitLine(at: skipped)

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                    self?.emitLine(at: newIndex)
                    self?.scheduleForNextLine(after: newIndex, playbackTime: playbackTime)
                }
                return
            }

            emitLine(at: newIndex)
        }

        scheduleForNextLine(after: newIndex, playbackTime: playbackTime)
    }

    private func emitLine(at index: Int) {
        activeIndex = index

        if index >= 0 && index < lyrics.count {
            currentLine = lyrics[index].text
            nextLine = (index + 1 < lyrics.count) ? lyrics[index + 1].text : ""
        } else {
            currentLine = lyrics.first?.text ?? ""
            nextLine = (lyrics.count > 1) ? lyrics[1].text : ""
        }

        if activeIndex != lastSentIndex {
            lastSentIndex = activeIndex
            onUpdate?(activeIndex, currentLine, nextLine)
        }
    }

    private func scheduleForNextLine(after currentIdx: Int, playbackTime: TimeInterval) {
        let nextIdx = currentIdx + 1
        if nextIdx < lyrics.count {
            let timeUntilNext = lyrics[nextIdx].timestamp - playbackTime - earlyArrival
            scheduleNext(delay: max(timeUntilNext, 0.05))
        } else {
            scheduleNext(delay: 2.0)
        }
    }

    private func scheduleNext(delay: TimeInterval) {
        cancelTimer()
        let t = DispatchSource.makeTimerSource(queue: .main)
        let leeway: DispatchTimeInterval = delay > 3.0
            ? .milliseconds(500)
            : .milliseconds(50)
        t.schedule(deadline: .now() + delay, leeway: leeway)
        t.setEventHandler { [weak self] in
            self?.tick()
        }
        t.resume()
        timer = t
    }

    private func cancelTimer() {
        timer?.cancel()
        timer = nil
    }
}
