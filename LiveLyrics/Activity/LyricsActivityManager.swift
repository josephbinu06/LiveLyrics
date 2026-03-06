import ActivityKit
import Foundation

final class LyricsActivityManager {
    private var activity: Activity<LyricsActivityAttributes>?
    private var lastUpdateKey: String = ""
    private var lastUpdateTime: Date = .distantPast
    private var pendingState: LyricsActivityAttributes.ContentState?
    private var throttleTimer: DispatchSourceTimer?

    private let minUpdateInterval: TimeInterval = 0.5

    var isActivityActive: Bool { activity != nil }

    func startActivity(songTitle: String, artist: String) throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            throw LyricsActivityError.notAuthorized
        }

        let attributes = LyricsActivityAttributes()
        let initialState = LyricsActivityAttributes.ContentState(
            songTitle: songTitle,
            artist: artist,
            currentLine: "♫ Waiting for lyrics…",
            nextLine: ""
        )
        let content = ActivityContent(state: initialState, staleDate: nil)
        activity = try Activity.request(attributes: attributes, content: content)
        lastUpdateKey = ""
        lastUpdateTime = .now
    }

    func update(songTitle: String, artist: String, currentLine: String, nextLine: String) async {
        guard activity != nil else { return }
        let key = "\(songTitle)|\(currentLine)"
        guard key != lastUpdateKey else { return }
        lastUpdateKey = key

        let state = LyricsActivityAttributes.ContentState(
            songTitle: songTitle,
            artist: artist,
            currentLine: currentLine,
            nextLine: nextLine
        )

        let elapsed = Date.now.timeIntervalSince(lastUpdateTime)
        if elapsed >= minUpdateInterval {
            cancelThrottleTimer()
            await pushUpdate(state)
        } else {
            pendingState = state
            scheduleFlush(in: minUpdateInterval - elapsed)
        }
    }

    func end() async {
        flushNow()
        guard let activity else { return }
        let finalState = LyricsActivityAttributes.ContentState(
            songTitle: "",
            artist: "",
            currentLine: "♫ Music stopped",
            nextLine: ""
        )
        let content = ActivityContent(state: finalState, staleDate: nil)
        await activity.end(content, dismissalPolicy: .after(.now + 5))
        self.activity = nil
        lastUpdateKey = ""
    }

    func endImmediately() async {
        flushNow()
        guard let activity else { return }
        let state = LyricsActivityAttributes.ContentState(
            songTitle: "", artist: "", currentLine: "", nextLine: ""
        )
        await activity.end(ActivityContent(state: state, staleDate: nil), dismissalPolicy: .immediate)
        self.activity = nil
        lastUpdateKey = ""
    }

    // MARK: - Private

    private func pushUpdate(_ state: LyricsActivityAttributes.ContentState) async {
        guard let activity else { return }
        lastUpdateTime = .now
        let stale = Date.now.addingTimeInterval(3)
        await activity.update(ActivityContent(state: state, staleDate: stale))
    }

    private func scheduleFlush(in delay: TimeInterval) {
        cancelThrottleTimer()
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + delay, leeway: .milliseconds(50))
        t.setEventHandler { [weak self] in
            self?.flushNow()
        }
        t.resume()
        throttleTimer = t
    }

    private func flushNow() {
        cancelThrottleTimer()
        guard let state = pendingState, activity != nil else { return }
        pendingState = nil
        lastUpdateTime = .now
        Task { await pushUpdate(state) }
    }

    private func cancelThrottleTimer() {
        throttleTimer?.cancel()
        throttleTimer = nil
    }
}

enum LyricsActivityError: LocalizedError {
    case notAuthorized

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Live Activities are not enabled. Please enable them in Settings."
        }
    }
}
