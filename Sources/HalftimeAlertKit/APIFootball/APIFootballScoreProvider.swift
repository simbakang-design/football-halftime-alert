import Foundation

public enum APIFootballProviderError: LocalizedError, Equatable, Sendable {
    case missingAPIKey
    case invalidURL
    case apiError(String)
    case fixtureNotFound(Int)
    case unexpectedHTTPStatus(Int)

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "API-Football key is missing."
        case .invalidURL:
            "API-Football request URL could not be built."
        case let .apiError(message):
            message
        case let .fixtureNotFound(id):
            "Fixture \(id) was not found."
        case let .unexpectedHTTPStatus(status):
            "API-Football returned HTTP \(status)."
        }
    }
}

public final class APIFootballScoreProvider: @unchecked Sendable, ScoreProvider {
    private let apiKey: String
    private let baseURL: URL
    private let session: URLSession

    public init(
        apiKey: String,
        baseURL: URL = URL(string: "https://v3.football.api-sports.io")!,
        session: URLSession = .shared
    ) {
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.baseURL = baseURL
        self.session = session
    }

    public func snapshot(for fixtureID: Int) async throws -> MatchSnapshot {
        guard let fixture = try await fixture(id: fixtureID) else {
            throw APIFootballProviderError.fixtureNotFound(fixtureID)
        }
        return fixture.snapshot
    }

    public func fixture(id fixtureID: Int) async throws -> APIFootballFixtureSummary? {
        let envelope = try await request(path: "/fixtures", queryItems: [
            URLQueryItem(name: "id", value: String(fixtureID))
        ])
        return envelope.response.first?.summary
    }

    public func searchFixtures(localDate: Date, teamQuery: String = "") async throws -> [APIFootballFixtureSummary] {
        let utcDates = utcDateStringsCoveringLocalDay(localDate)
        var fixturesByID: [Int: APIFootballFixtureSummary] = [:]

        for utcDate in utcDates {
            let envelope = try await request(path: "/fixtures", queryItems: [
                URLQueryItem(name: "date", value: utcDate)
            ])

            for response in envelope.response {
                let summary = response.summary
                if Calendar.current.isDate(summary.kickoffTime, inSameDayAs: localDate) {
                    fixturesByID[summary.id] = summary
                }
            }
        }

        let trimmedQuery = teamQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return fixturesByID.values
            .filter { fixture in
                guard !trimmedQuery.isEmpty else { return true }
                return fixture.homeTeam.localizedCaseInsensitiveContains(trimmedQuery)
                    || fixture.awayTeam.localizedCaseInsensitiveContains(trimmedQuery)
                    || fixture.leagueName.localizedCaseInsensitiveContains(trimmedQuery)
                    || fixture.countryName.localizedCaseInsensitiveContains(trimmedQuery)
            }
            .sorted { $0.kickoffTime < $1.kickoffTime }
    }

    private func request(path: String, queryItems: [URLQueryItem]) async throws -> APIFootballEnvelope {
        guard !apiKey.isEmpty else {
            throw APIFootballProviderError.missingAPIKey
        }

        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard var components = URLComponents(url: baseURL.appendingPathComponent(normalizedPath), resolvingAgainstBaseURL: false) else {
            throw APIFootballProviderError.invalidURL
        }
        components.queryItems = queryItems

        guard let url = components.url else {
            throw APIFootballProviderError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "x-apisports-key")

        let (data, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            throw APIFootballProviderError.unexpectedHTTPStatus(httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIFootballEnvelope.self, from: data)
        if let message = envelope.errors.messages.first {
            throw APIFootballProviderError.apiError(message)
        }

        return envelope
    }

    private func utcDateStringsCoveringLocalDay(_ date: Date) -> [String] {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: DateComponents(day: 1, second: -1), to: start) ?? start

        return Set([
            formatter.string(from: start),
            formatter.string(from: end)
        ]).sorted()
    }
}
