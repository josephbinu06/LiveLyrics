import Foundation

struct LyricLine: Sendable {
    let timestamp: TimeInterval
    let text: String
}

enum LRCParser {
    static func parse(_ lrcString: String) -> [LyricLine] {
        var lines: [LyricLine] = []

        for rawLine in lrcString.components(separatedBy: .newlines) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("["),
                  let closeBracket = trimmed.firstIndex(of: "]") else { continue }

            let timeStr = String(trimmed[trimmed.index(after: trimmed.startIndex)..<closeBracket])
            let text = String(trimmed[trimmed.index(after: closeBracket)...])
                .trimmingCharacters(in: .whitespaces)

            guard let timestamp = parseTime(timeStr), !text.isEmpty else { continue }
            lines.append(LyricLine(timestamp: timestamp, text: text))
        }

        return lines.sorted { $0.timestamp < $1.timestamp }
    }

    private static func parseTime(_ timeString: String) -> TimeInterval? {
        let parts = timeString.split(separator: ":")
        guard parts.count == 2,
              let minutes = Double(parts[0]),
              let seconds = Double(parts[1]) else {
            return nil
        }
        return minutes * 60 + seconds
    }
}
