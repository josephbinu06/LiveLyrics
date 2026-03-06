import ActivityKit
import Foundation

struct LyricsActivityAttributes: ActivityAttributes {
    struct ContentState: Codable & Hashable {
        var songTitle: String
        var artist: String
        var currentLine: String
        var nextLine: String
    }
}
