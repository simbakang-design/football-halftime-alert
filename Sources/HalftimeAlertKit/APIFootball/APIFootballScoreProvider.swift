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
        try await searchFixturesWithDiagnostics(localDate: localDate, teamQuery: teamQuery).fixtures
    }

    public func searchFixtures(
        aroundLocalDate localDate: Date,
        dayRadius: Int,
        teamQuery: String = ""
    ) async throws -> APIFootballFixtureSearchResult {
        let safeRadius = max(0, min(dayRadius, 7))
        let calendar = Calendar.current
        var fixturesByID: [Int: APIFootballFixtureSummary] = [:]
        var diagnostics: [String] = []
        var lastError: Error?

        for offset in (-safeRadius)...safeRadius {
            guard let date = calendar.date(byAdding: .day, value: offset, to: localDate) else {
                continue
            }

            do {
                let result = try await searchFixturesWithDiagnostics(localDate: date, teamQuery: teamQuery)
                for fixture in result.fixtures {
                    fixturesByID[fixture.id] = fixture
                }
                diagnostics.append(contentsOf: result.diagnostics)
            } catch {
                lastError = error
                diagnostics.append(error.localizedDescription)
            }
        }

        let fixtures = fixturesByID.values.sorted { $0.kickoffTime < $1.kickoffTime }
        if fixtures.isEmpty, let lastError {
            throw lastError
        }

        return APIFootballFixtureSearchResult(
            fixtures: fixtures,
            diagnostics: Array(Set(diagnostics)).sorted()
        )
    }

    public func searchFixturesWithDiagnostics(localDate: Date, teamQuery: String = "") async throws -> APIFootballFixtureSearchResult {
        let queries = dateQueriesCoveringLocalDay(localDate)
        var fixturesByID: [Int: APIFootballFixtureSummary] = [:]
        var lastError: Error?
        var diagnostics: [String] = []

        for query in queries {
            do {
                let envelope = try await request(path: "/fixtures", queryItems: [
                    URLQueryItem(name: "date", value: query.dateString),
                    URLQueryItem(name: "timezone", value: query.timeZoneIdentifier)
                ])

                for response in envelope.response {
                    let summary = response.summary
                    if Calendar.current.isDate(summary.kickoffTime, inSameDayAs: localDate) {
                        fixturesByID[summary.id] = summary
                    }
                }
            } catch {
                lastError = error
                diagnostics.append(error.localizedDescription)
                continue
            }
        }

        if fixturesByID.isEmpty, let lastError {
            throw lastError
        }

        let trimmedQuery = teamQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let queryTerms = trimmedQuery
            .split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == "/" })
            .map(String.init)

        let fixtures = fixturesByID.values
            .filter { fixture in
                guard !queryTerms.isEmpty else { return true }
                let searchableText = [
                    fixture.homeTeam,
                    fixture.awayTeam,
                    fixture.leagueName,
                    fixture.countryName
                ].joined(separator: " ")
                return queryTerms.allSatisfy { searchableText.localizedCaseInsensitiveContains($0) }
            }
            .sorted { $0.kickoffTime < $1.kickoffTime }

        return APIFootballFixtureSearchResult(
            fixtures: fixtures,
            diagnostics: Array(Set(diagnostics)).sorted()
        )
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

    private func dateQueriesCoveringLocalDay(_ date: Date) -> [APIFootballDateQuery] {
        let calendar = Calendar.current
        let startOfLocalDay = calendar.startOfDay(for: date)
        let endOfLocalDay = calendar.date(byAdding: DateComponents(day: 1, second: -1), to: startOfLocalDay) ?? startOfLocalDay

        let timeZoneIdentifiers = [
            TimeZone.current.identifier,
            "UTC",
            "Europe/London",
            "Europe/Berlin",
            "America/Mexico_City",
            "America/New_York",
            "America/Los_Angeles"
        ]

        var queries: [APIFootballDateQuery] = []
        for timeZoneIdentifier in timeZoneIdentifiers {
            queries.append(dateQuery(for: startOfLocalDay, timeZoneIdentifier: timeZoneIdentifier))
            queries.append(dateQuery(for: endOfLocalDay, timeZoneIdentifier: timeZoneIdentifier))
        }

        var seen = Set<APIFootballDateQuery>()
        return queries.filter { seen.insert($0).inserted }
    }

    private func dateQuery(for date: Date, timeZoneIdentifier: String) -> APIFootballDateQuery {
        let timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"

        return APIFootballDateQuery(
            dateString: formatter.string(from: date),
            timeZoneIdentifier: timeZone.identifier
        )
    }
}

private struct APIFootballDateQuery: Hashable {
    let dateString: String
    let timeZoneIdentifier: String
}

public struct APIFootballFixtureSearchResult: Equatable, Sendable {
    public let fixtures: [APIFootballFixtureSummary]
    public let diagnostics: [String]

    public init(fixtures: [APIFootballFixtureSummary], diagnostics: [String]) {
        self.fixtures = fixtures
        self.diagnostics = diagnostics
    }
}
