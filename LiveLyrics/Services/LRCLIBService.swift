import Foundation

enum LRCLIBService {
    private struct Response: Decodable {
        let syncedLyrics: String?
        let plainLyrics: String?
    }

    static func fetchLyrics(title: String, artist: String) async throws -> String? {
        var components = URLComponents(string: "https://lrclib.net/api/get")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]

        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue("LiveLyrics/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            return nil
        }

        let decoded = try JSONDecoder().decode(Response.self, from: data)
        return decoded.syncedLyrics
    }
}
