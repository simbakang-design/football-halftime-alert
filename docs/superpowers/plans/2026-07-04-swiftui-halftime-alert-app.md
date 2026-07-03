# SwiftUI Halftime Alert App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first testable Swift implementation of the football halftime alert app, including alert rules, local match state, API-Football data mapping, and a SwiftUI app shell ready for iPhone development.

**Architecture:** Start with a Swift Package named `HalftimeAlertKit` so core logic can be tested now with the available Swift toolchain. Keep the SwiftUI app shell in a separate `HalftimeAlertApp/` source tree and wire it to the package once full Xcode is available. All score sources conform to a small `ScoreProvider` protocol so `MockScoreProvider` and `APIFootballScoreProvider` can be swapped without changing business logic.

**Tech Stack:** Swift 6.2, SwiftUI, UserNotifications, URLSession, API-Football v3, local `Config/Secrets.xcconfig` for the user's private API key. The full Xcode environment should eventually use XCTest for tests; the current Command Line Tools install lacks both Swift Testing and XCTest, so this implementation uses a lightweight `HalftimeAlertKitTestRunner` executable for automated verification until Xcode is available.

---

## Current Tooling Constraint

The machine currently has Swift command line tools, but `xcodebuild` reports that the active developer directory is Command Line Tools rather than full Xcode. The installed Command Line Tools can build and run Swift package executables, but `swift test` cannot be used because neither Swift Testing nor XCTest is available in this toolchain. Use `swift run HalftimeAlertKitTestRunner` for package verification until full Xcode is installed or selected.

When full Xcode is installed, run:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

Expected: `xcodebuild` prints an Xcode version instead of the Command Line Tools error.

## File Structure

Create and modify these files:

- Create `Package.swift`: Swift package manifest for `HalftimeAlertKit`.
- Create `Sources/HalftimeAlertKit/Domain/MatchStatus.swift`: normalized match status enum.
- Create `Sources/HalftimeAlertKit/Domain/MatchSnapshot.swift`: normalized score snapshot.
- Create `Sources/HalftimeAlertKit/Domain/MonitoredMatch.swift`: user's local watchlist item.
- Create `Sources/HalftimeAlertKit/Rules/HalftimeAlertRule.swift`: pure alert decision logic.
- Create `Sources/HalftimeAlertKit/State/MatchStore.swift`: in-memory match store for MVP.
- Create `Sources/HalftimeAlertKit/Providers/ScoreProvider.swift`: score provider protocol.
- Create `Sources/HalftimeAlertKit/Providers/MockScoreProvider.swift`: deterministic development data source.
- Create `Sources/HalftimeAlertKit/APIFootball/APIFootballModels.swift`: minimal decodable API response models.
- Create `Sources/HalftimeAlertKit/APIFootball/APIFootballScoreProvider.swift`: real provider with injectable HTTP client.
- Create `Sources/HalftimeAlertKit/Notifications/NotificationScheduling.swift`: protocol and alert request model.
- Create `Sources/HalftimeAlertKit/Notifications/HalftimeNotificationCoordinator.swift`: decides when to schedule a notification.
- Create `Sources/HalftimeAlertKitTestRunner/main.swift`: lightweight package verification runner while XCTest is unavailable.
- Create `HalftimeAlertApp/HalftimeAlertApp.swift`: SwiftUI app entry point once Xcode project exists.
- Create `HalftimeAlertApp/App/AppRootView.swift`: root navigation and dependency wiring.
- Create `HalftimeAlertApp/Matches/MatchListView.swift`: nightly match list.
- Create `HalftimeAlertApp/Matches/AddMatchView.swift`: add-match sheet.
- Create `HalftimeAlertApp/Matches/MatchDetailView.swift`: score/status correction screen.
- Create `HalftimeAlertApp/Settings/SettingsView.swift`: API-key setup status and provider mode.
- Modify `.gitignore`: already ignores `Config/Secrets.xcconfig`; keep it that way.

## Task 1: Scaffold The Testable Swift Package

**Files:**
- Create: `Package.swift`
- Create: `Sources/HalftimeAlertKit/HalftimeAlertKit.swift`
- Create: `Sources/HalftimeAlertKitTestRunner/main.swift`

- [ ] **Step 1: Create the package manifest**

```swift
// Package.swift
// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "HalftimeAlert",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "HalftimeAlertKit", targets: ["HalftimeAlertKit"]),
        .executable(name: "HalftimeAlertKitTestRunner", targets: ["HalftimeAlertKitTestRunner"])
    ],
    targets: [
        .target(name: "HalftimeAlertKit"),
        .executableTarget(
            name: "HalftimeAlertKitTestRunner",
            dependencies: ["HalftimeAlertKit"]
        )
    ]
)
```

- [ ] **Step 2: Create an empty library marker**

```swift
// Sources/HalftimeAlertKit/HalftimeAlertKit.swift
public enum HalftimeAlertKit {
    public static let version = "0.1.0"
}
```

- [ ] **Step 3: Write a smoke test runner**

```swift
// Sources/HalftimeAlertKitTestRunner/main.swift
import HalftimeAlertKit

@main
struct HalftimeAlertKitTestRunner {
    static func main() {
        precondition(HalftimeAlertKit.version == "0.1.0")
        print("HalftimeAlertKit smoke test passed")
    }
}
```

- [ ] **Step 4: Run the smoke test**

Run:

```bash
swift run HalftimeAlertKitTestRunner
```

Expected: prints `HalftimeAlertKit smoke test passed`.

- [ ] **Step 5: Commit**

```bash
git add Package.swift Sources/HalftimeAlertKit/HalftimeAlertKit.swift Sources/HalftimeAlertKitTestRunner/main.swift docs/superpowers/plans/2026-07-04-swiftui-halftime-alert-app.md
git commit -m "Add Swift package scaffold"
```

## Task 2: TDD The Halftime Alert Rule

**Files:**
- Create: `Tests/HalftimeAlertKitTests/HalftimeAlertRuleTests.swift`
- Create: `Sources/HalftimeAlertKit/Domain/MatchStatus.swift`
- Create: `Sources/HalftimeAlertKit/Domain/MatchSnapshot.swift`
- Create: `Sources/HalftimeAlertKit/Rules/HalftimeAlertRule.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Testing
@testable import HalftimeAlertKit

@Suite struct HalftimeAlertRuleTests {
    @Test func alertsForTiedHalftimeScore() {
        let snapshot = MatchSnapshot(
            id: 1,
            homeTeam: "Arsenal",
            awayTeam: "Bayern",
            homeGoals: 1,
            awayGoals: 1,
            status: .halftime
        )

        XCTAssertTrue(HalftimeAlertRule.shouldAlert(for: snapshot))
    }

    @Test func alertsForOneGoalHalftimeGap() {
        let snapshot = MatchSnapshot(
            id: 2,
            homeTeam: "Inter",
            awayTeam: "PSG",
            homeGoals: 2,
            awayGoals: 1,
            status: .halftime
        )

        XCTAssertTrue(HalftimeAlertRule.shouldAlert(for: snapshot))
    }

    @Test func doesNotAlertForTwoGoalHalftimeGap() {
        let snapshot = MatchSnapshot(
            id: 3,
            homeTeam: "Japan",
            awayTeam: "Spain",
            homeGoals: 2,
            awayGoals: 0,
            status: .halftime
        )

        XCTAssertFalse(HalftimeAlertRule.shouldAlert(for: snapshot))
    }

    @Test func doesNotAlertBeforeHalftime() {
        let snapshot = MatchSnapshot(
            id: 4,
            homeTeam: "Brazil",
            awayTeam: "France",
            homeGoals: 0,
            awayGoals: 0,
            status: .firstHalf
        )

        XCTAssertFalse(HalftimeAlertRule.shouldAlert(for: snapshot))
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter HalftimeAlertRuleTests
```

Expected: FAIL because `MatchSnapshot`, `MatchStatus`, and `HalftimeAlertRule` do not exist.

- [ ] **Step 3: Implement minimal domain types and rule**

```swift
// Sources/HalftimeAlertKit/Domain/MatchStatus.swift
public enum MatchStatus: Equatable, Sendable {
    case scheduled
    case firstHalf
    case halftime
    case secondHalf
    case fullTime
    case unknown(String)
}
```

```swift
// Sources/HalftimeAlertKit/Domain/MatchSnapshot.swift
public struct MatchSnapshot: Equatable, Identifiable, Sendable {
    public let id: Int
    public let homeTeam: String
    public let awayTeam: String
    public let homeGoals: Int
    public let awayGoals: Int
    public let status: MatchStatus

    public init(
        id: Int,
        homeTeam: String,
        awayTeam: String,
        homeGoals: Int,
        awayGoals: Int,
        status: MatchStatus
    ) {
        self.id = id
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.homeGoals = homeGoals
        self.awayGoals = awayGoals
        self.status = status
    }

    public var scoreDifference: Int {
        abs(homeGoals - awayGoals)
    }
}
```

```swift
// Sources/HalftimeAlertKit/Rules/HalftimeAlertRule.swift
public enum HalftimeAlertRule {
    public static func shouldAlert(for snapshot: MatchSnapshot) -> Bool {
        snapshot.status == .halftime && snapshot.scoreDifference <= 1
    }
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter HalftimeAlertRuleTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/Domain Sources/HalftimeAlertKit/Rules Tests/HalftimeAlertKitTests/HalftimeAlertRuleTests.swift
git commit -m "Add halftime alert rule"
```

## Task 3: TDD Watchlist State And Duplicate Alert Tracking

**Files:**
- Create: `Tests/HalftimeAlertKitTests/MatchStoreTests.swift`
- Create: `Sources/HalftimeAlertKit/Domain/MonitoredMatch.swift`
- Create: `Sources/HalftimeAlertKit/State/MatchStore.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Foundation
import Testing
@testable import HalftimeAlertKit

@Suite struct MatchStoreTests {
    @Test func addsMatchesToNightlyWatchlist() {
        let store = MatchStore()
        let kickoff = Date(timeIntervalSince1970: 1_800_000_000)

        store.addMatch(
            homeTeam: "Arsenal",
            awayTeam: "Bayern",
            kickoff: kickoff
        )

        XCTAssertEqual(store.matches.count, 1)
        XCTAssertEqual(store.matches[0].homeTeam, "Arsenal")
        XCTAssertEqual(store.matches[0].awayTeam, "Bayern")
        XCTAssertEqual(store.matches[0].kickoff, kickoff)
    }

    @Test func updatesSnapshotForExistingMatch() throws {
        let store = MatchStore()
        let match = store.addMatch(
            homeTeam: "Inter",
            awayTeam: "PSG",
            kickoff: Date(timeIntervalSince1970: 1_800_000_100)
        )

        let snapshot = MatchSnapshot(
            id: 99,
            homeTeam: "Inter",
            awayTeam: "PSG",
            homeGoals: 1,
            awayGoals: 0,
            status: .halftime
        )
        store.updateSnapshot(snapshot, for: match.id)

        let updated = try XCTUnwrap(store.matches.first)
        XCTAssertEqual(updated.latestSnapshot, snapshot)
    }

    @Test func tracksWhetherHalftimeAlertWasSent() throws {
        let store = MatchStore()
        let match = store.addMatch(
            homeTeam: "Japan",
            awayTeam: "Spain",
            kickoff: Date(timeIntervalSince1970: 1_800_000_200)
        )

        XCTAssertFalse(store.hasSentHalftimeAlert(for: match.id))

        store.markHalftimeAlertSent(for: match.id)

        XCTAssertTrue(store.hasSentHalftimeAlert(for: match.id))
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter MatchStoreTests
```

Expected: FAIL because `MatchStore` and `MonitoredMatch` do not exist.

- [ ] **Step 3: Implement local state**

```swift
// Sources/HalftimeAlertKit/Domain/MonitoredMatch.swift
import Foundation

public struct MonitoredMatch: Equatable, Identifiable, Sendable {
    public let id: UUID
    public var homeTeam: String
    public var awayTeam: String
    public var kickoff: Date
    public var externalFixtureID: Int?
    public var latestSnapshot: MatchSnapshot?
    public var halftimeAlertSent: Bool

    public init(
        id: UUID = UUID(),
        homeTeam: String,
        awayTeam: String,
        kickoff: Date,
        externalFixtureID: Int? = nil,
        latestSnapshot: MatchSnapshot? = nil,
        halftimeAlertSent: Bool = false
    ) {
        self.id = id
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.kickoff = kickoff
        self.externalFixtureID = externalFixtureID
        self.latestSnapshot = latestSnapshot
        self.halftimeAlertSent = halftimeAlertSent
    }
}
```

```swift
// Sources/HalftimeAlertKit/State/MatchStore.swift
import Foundation

@MainActor
public final class MatchStore {
    public private(set) var matches: [MonitoredMatch]

    public init(matches: [MonitoredMatch] = []) {
        self.matches = matches
    }

    @discardableResult
    public func addMatch(
        homeTeam: String,
        awayTeam: String,
        kickoff: Date,
        externalFixtureID: Int? = nil
    ) -> MonitoredMatch {
        let match = MonitoredMatch(
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            kickoff: kickoff,
            externalFixtureID: externalFixtureID
        )
        matches.append(match)
        return match
    }

    public func updateSnapshot(_ snapshot: MatchSnapshot, for id: MonitoredMatch.ID) {
        guard let index = matches.firstIndex(where: { $0.id == id }) else { return }
        matches[index].latestSnapshot = snapshot
    }

    public func markHalftimeAlertSent(for id: MonitoredMatch.ID) {
        guard let index = matches.firstIndex(where: { $0.id == id }) else { return }
        matches[index].halftimeAlertSent = true
    }

    public func hasSentHalftimeAlert(for id: MonitoredMatch.ID) -> Bool {
        matches.first(where: { $0.id == id })?.halftimeAlertSent ?? false
    }
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter MatchStoreTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/Domain/MonitoredMatch.swift Sources/HalftimeAlertKit/State/MatchStore.swift Tests/HalftimeAlertKitTests/MatchStoreTests.swift
git commit -m "Add match watchlist store"
```

## Task 4: TDD Score Provider Protocol And Mock Provider

**Files:**
- Create: `Tests/HalftimeAlertKitTests/MockScoreProviderTests.swift`
- Create: `Sources/HalftimeAlertKit/Providers/ScoreProvider.swift`
- Create: `Sources/HalftimeAlertKit/Providers/MockScoreProvider.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Testing
@testable import HalftimeAlertKit

@Suite struct MockScoreProviderTests {
    @Test func returnsConfiguredLiveMatches() async throws {
        let snapshots = [
            MatchSnapshot(id: 10, homeTeam: "Arsenal", awayTeam: "Bayern", homeGoals: 0, awayGoals: 0, status: .firstHalf)
        ]
        let provider = MockScoreProvider(liveMatches: snapshots)

        let result = try await provider.fetchLiveMatches()

        XCTAssertEqual(result, snapshots)
    }

    @Test func findsMatchByFixtureID() async throws {
        let provider = MockScoreProvider(liveMatches: [
            MatchSnapshot(id: 11, homeTeam: "Inter", awayTeam: "PSG", homeGoals: 2, awayGoals: 1, status: .halftime)
        ])

        let result = try await provider.fetchMatch(fixtureID: 11)

        XCTAssertEqual(result?.homeTeam, "Inter")
        XCTAssertEqual(result?.status, .halftime)
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter MockScoreProviderTests
```

Expected: FAIL because provider types do not exist.

- [ ] **Step 3: Implement provider protocol and mock**

```swift
// Sources/HalftimeAlertKit/Providers/ScoreProvider.swift
public protocol ScoreProvider: Sendable {
    func fetchLiveMatches() async throws -> [MatchSnapshot]
    func fetchMatch(fixtureID: Int) async throws -> MatchSnapshot?
}
```

```swift
// Sources/HalftimeAlertKit/Providers/MockScoreProvider.swift
public struct MockScoreProvider: ScoreProvider {
    private let liveMatches: [MatchSnapshot]

    public init(liveMatches: [MatchSnapshot] = MockScoreProvider.defaultLiveMatches) {
        self.liveMatches = liveMatches
    }

    public func fetchLiveMatches() async throws -> [MatchSnapshot] {
        liveMatches
    }

    public func fetchMatch(fixtureID: Int) async throws -> MatchSnapshot? {
        liveMatches.first { $0.id == fixtureID }
    }

    public static let defaultLiveMatches: [MatchSnapshot] = [
        MatchSnapshot(id: 1001, homeTeam: "Arsenal", awayTeam: "Bayern", homeGoals: 0, awayGoals: 0, status: .firstHalf),
        MatchSnapshot(id: 1002, homeTeam: "Inter", awayTeam: "PSG", homeGoals: 2, awayGoals: 0, status: .halftime),
        MatchSnapshot(id: 1003, homeTeam: "Japan", awayTeam: "Spain", homeGoals: 1, awayGoals: 0, status: .halftime)
    ]
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter MockScoreProviderTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/Providers Tests/HalftimeAlertKitTests/MockScoreProviderTests.swift
git commit -m "Add score provider abstraction"
```

## Task 5: TDD API-Football JSON Mapping

**Files:**
- Create: `Tests/HalftimeAlertKitTests/APIFootballMappingTests.swift`
- Create: `Sources/HalftimeAlertKit/APIFootball/APIFootballModels.swift`

- [ ] **Step 1: Write failing mapping tests**

```swift
import Foundation
import Testing
@testable import HalftimeAlertKit

@Suite struct APIFootballMappingTests {
    @Test func mapsHalftimeFixtureResponseToSnapshot() throws {
        let json = """
        {
          "response": [
            {
              "fixture": {
                "id": 12345,
                "status": { "short": "HT" }
              },
              "teams": {
                "home": { "name": "Arsenal" },
                "away": { "name": "Bayern" }
              },
              "goals": {
                "home": 1,
                "away": 1
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIFootballFixturesResponse.self, from: json)

        #expect(response.snapshots == [
            MatchSnapshot(id: 12345, homeTeam: "Arsenal", awayTeam: "Bayern", homeGoals: 1, awayGoals: 1, status: .halftime)
        ])
    }

    @Test func mapsUnknownStatusWithoutAlerting() throws {
        let json = """
        {
          "response": [
            {
              "fixture": {
                "id": 67890,
                "status": { "short": "SUSP" }
              },
              "teams": {
                "home": { "name": "Inter" },
                "away": { "name": "PSG" }
              },
              "goals": {
                "home": 0,
                "away": 0
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIFootballFixturesResponse.self, from: json)

        XCTAssertEqual(response.snapshots[0].status, .unknown("SUSP"))
        XCTAssertFalse(HalftimeAlertRule.shouldAlert(for: response.snapshots[0]))
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter APIFootballMappingTests
```

Expected: FAIL because API-Football model types do not exist.

- [ ] **Step 3: Implement minimal models and mapping**

```swift
// Sources/HalftimeAlertKit/APIFootball/APIFootballModels.swift
public struct APIFootballFixturesResponse: Decodable, Sendable {
    public let response: [APIFootballFixtureEnvelope]

    public var snapshots: [MatchSnapshot] {
        response.map(\.snapshot)
    }
}

public struct APIFootballFixtureEnvelope: Decodable, Sendable {
    public let fixture: APIFootballFixture
    public let teams: APIFootballTeams
    public let goals: APIFootballGoals

    public var snapshot: MatchSnapshot {
        MatchSnapshot(
            id: fixture.id,
            homeTeam: teams.home.name,
            awayTeam: teams.away.name,
            homeGoals: goals.home ?? 0,
            awayGoals: goals.away ?? 0,
            status: MatchStatus(apiFootballShortCode: fixture.status.short)
        )
    }
}

public struct APIFootballFixture: Decodable, Sendable {
    public let id: Int
    public let status: APIFootballStatus
}

public struct APIFootballStatus: Decodable, Sendable {
    public let short: String
}

public struct APIFootballTeams: Decodable, Sendable {
    public let home: APIFootballTeam
    public let away: APIFootballTeam
}

public struct APIFootballTeam: Decodable, Sendable {
    public let name: String
}

public struct APIFootballGoals: Decodable, Sendable {
    public let home: Int?
    public let away: Int?
}

public extension MatchStatus {
    init(apiFootballShortCode: String) {
        switch apiFootballShortCode {
        case "NS":
            self = .scheduled
        case "1H":
            self = .firstHalf
        case "HT":
            self = .halftime
        case "2H":
            self = .secondHalf
        case "FT":
            self = .fullTime
        default:
            self = .unknown(apiFootballShortCode)
        }
    }
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter APIFootballMappingTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/APIFootball Tests/HalftimeAlertKitTests/APIFootballMappingTests.swift
git commit -m "Map API-Football fixtures"
```

## Task 6: TDD API-Football Provider Request Construction

**Files:**
- Create: `Tests/HalftimeAlertKitTests/APIFootballScoreProviderTests.swift`
- Create: `Sources/HalftimeAlertKit/APIFootball/APIFootballScoreProvider.swift`

- [ ] **Step 1: Write failing provider tests**

```swift
import Foundation
import Testing
@testable import HalftimeAlertKit

@Suite struct APIFootballScoreProviderTests {
    @Test func liveMatchesRequestUsesExpectedEndpointAndHeader() async throws {
        let client = RecordingHTTPClient(responseData: """
        { "response": [] }
        """.data(using: .utf8)!)
        let provider = APIFootballScoreProvider(apiKey: "test-key", httpClient: client)

        _ = try await provider.fetchLiveMatches()

        let request = try XCTUnwrap(client.lastRequest)
        XCTAssertEqual(request.url?.absoluteString, "https://v3.football.api-sports.io/fixtures?live=all")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-apisports-key"), "test-key")
    }

    @Test func fixtureLookupUsesFixtureIDQuery() async throws {
        let client = RecordingHTTPClient(responseData: """
        { "response": [] }
        """.data(using: .utf8)!)
        let provider = APIFootballScoreProvider(apiKey: "test-key", httpClient: client)

        _ = try await provider.fetchMatch(fixtureID: 12345)

        let request = try XCTUnwrap(client.lastRequest)
        XCTAssertEqual(request.url?.absoluteString, "https://v3.football.api-sports.io/fixtures?id=12345")
    }
}

private final class RecordingHTTPClient: HTTPClient, @unchecked Sendable {
    private let responseData: Data
    private(set) var lastRequest: URLRequest?

    init(responseData: Data) {
        self.responseData = responseData
    }

    func data(for request: URLRequest) async throws -> Data {
        lastRequest = request
        return responseData
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter APIFootballScoreProviderTests
```

Expected: FAIL because `APIFootballScoreProvider` and `HTTPClient` do not exist.

- [ ] **Step 3: Implement provider**

```swift
// Sources/HalftimeAlertKit/APIFootball/APIFootballScoreProvider.swift
import Foundation

public protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> Data
}

public struct URLSessionHTTPClient: HTTPClient {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func data(for request: URLRequest) async throws -> Data {
        let (data, _) = try await session.data(for: request)
        return data
    }
}

public struct APIFootballScoreProvider: ScoreProvider {
    private let apiKey: String
    private let httpClient: HTTPClient
    private let decoder: JSONDecoder

    public init(
        apiKey: String,
        httpClient: HTTPClient = URLSessionHTTPClient(),
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.apiKey = apiKey
        self.httpClient = httpClient
        self.decoder = decoder
    }

    public func fetchLiveMatches() async throws -> [MatchSnapshot] {
        var components = URLComponents(string: "https://v3.football.api-sports.io/fixtures")!
        components.queryItems = [
            URLQueryItem(name: "live", value: "all")
        ]
        let response = try await fetchFixtures(from: components)
        return response.snapshots
    }

    public func fetchMatch(fixtureID: Int) async throws -> MatchSnapshot? {
        var components = URLComponents(string: "https://v3.football.api-sports.io/fixtures")!
        components.queryItems = [
            URLQueryItem(name: "id", value: String(fixtureID))
        ]
        let response = try await fetchFixtures(from: components)
        return response.snapshots.first
    }

    private func fetchFixtures(from components: URLComponents) async throws -> APIFootballFixturesResponse {
        guard let url = components.url else {
            throw APIFootballProviderError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "x-apisports-key")
        let data = try await httpClient.data(for: request)
        return try decoder.decode(APIFootballFixturesResponse.self, from: data)
    }
}

public enum APIFootballProviderError: Error, Equatable {
    case invalidURL
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter APIFootballScoreProviderTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/APIFootball/APIFootballScoreProvider.swift Tests/HalftimeAlertKitTests/APIFootballScoreProviderTests.swift
git commit -m "Add API-Football score provider"
```

## Task 7: TDD Notification Coordination

**Files:**
- Create: `Tests/HalftimeAlertKitTests/HalftimeNotificationCoordinatorTests.swift`
- Create: `Sources/HalftimeAlertKit/Notifications/NotificationScheduling.swift`
- Create: `Sources/HalftimeAlertKit/Notifications/HalftimeNotificationCoordinator.swift`

- [ ] **Step 1: Write failing tests**

```swift
import Foundation
import Testing
@testable import HalftimeAlertKit

@Suite struct HalftimeNotificationCoordinatorTests {
    @Test func schedulesNotificationForEligibleHalftimeMatch() async throws {
        let match = MonitoredMatch(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            homeTeam: "Arsenal",
            awayTeam: "Bayern",
            kickoff: Date(timeIntervalSince1970: 1_800_000_000),
            latestSnapshot: MatchSnapshot(id: 7, homeTeam: "Arsenal", awayTeam: "Bayern", homeGoals: 1, awayGoals: 1, status: .halftime)
        )
        let scheduler = RecordingNotificationScheduler()
        let coordinator = HalftimeNotificationCoordinator(scheduler: scheduler)

        let didSchedule = await coordinator.scheduleIfNeeded(for: match)

        XCTAssertTrue(didSchedule)
        #expect(scheduler.requests == [
            HalftimeNotificationRequest(
                matchID: match.id,
                title: "Halftime: Arsenal 1-1 Bayern",
                body: "The match is still close. Worth waking up for."
            )
        ])
    }

    @Test func doesNotScheduleWhenAlreadySent() async {
        let match = MonitoredMatch(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            homeTeam: "Inter",
            awayTeam: "PSG",
            kickoff: Date(timeIntervalSince1970: 1_800_000_100),
            latestSnapshot: MatchSnapshot(id: 8, homeTeam: "Inter", awayTeam: "PSG", homeGoals: 2, awayGoals: 1, status: .halftime),
            halftimeAlertSent: true
        )
        let scheduler = RecordingNotificationScheduler()
        let coordinator = HalftimeNotificationCoordinator(scheduler: scheduler)

        let didSchedule = await coordinator.scheduleIfNeeded(for: match)

        XCTAssertFalse(didSchedule)
        XCTAssertTrue(scheduler.requests.isEmpty)
    }
}

private final class RecordingNotificationScheduler: NotificationScheduling, @unchecked Sendable {
    private(set) var requests: [HalftimeNotificationRequest] = []

    func schedule(_ request: HalftimeNotificationRequest) async {
        requests.append(request)
    }
}
```

- [ ] **Step 2: Verify tests fail**

Run:

```bash
swift test --filter HalftimeNotificationCoordinatorTests
```

Expected: FAIL because notification types do not exist.

- [ ] **Step 3: Implement notification coordination**

```swift
// Sources/HalftimeAlertKit/Notifications/NotificationScheduling.swift
import Foundation

public struct HalftimeNotificationRequest: Equatable, Sendable {
    public let matchID: UUID
    public let title: String
    public let body: String

    public init(matchID: UUID, title: String, body: String) {
        self.matchID = matchID
        self.title = title
        self.body = body
    }
}

public protocol NotificationScheduling: Sendable {
    func schedule(_ request: HalftimeNotificationRequest) async
}
```

```swift
// Sources/HalftimeAlertKit/Notifications/HalftimeNotificationCoordinator.swift
public struct HalftimeNotificationCoordinator: Sendable {
    private let scheduler: NotificationScheduling

    public init(scheduler: NotificationScheduling) {
        self.scheduler = scheduler
    }

    @discardableResult
    public func scheduleIfNeeded(for match: MonitoredMatch) async -> Bool {
        guard !match.halftimeAlertSent else { return false }
        guard let snapshot = match.latestSnapshot else { return false }
        guard HalftimeAlertRule.shouldAlert(for: snapshot) else { return false }

        let request = HalftimeNotificationRequest(
            matchID: match.id,
            title: "Halftime: \(snapshot.homeTeam) \(snapshot.homeGoals)-\(snapshot.awayGoals) \(snapshot.awayTeam)",
            body: "The match is still close. Worth waking up for."
        )
        await scheduler.schedule(request)
        return true
    }
}
```

- [ ] **Step 4: Verify tests pass**

Run:

```bash
swift test --filter HalftimeNotificationCoordinatorTests
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/HalftimeAlertKit/Notifications Tests/HalftimeAlertKitTests/HalftimeNotificationCoordinatorTests.swift
git commit -m "Add halftime notification coordination"
```

## Task 8: Add SwiftUI App Shell Source

**Files:**
- Create: `HalftimeAlertApp/HalftimeAlertApp.swift`
- Create: `HalftimeAlertApp/App/AppRootView.swift`
- Create: `HalftimeAlertApp/Matches/MatchListView.swift`
- Create: `HalftimeAlertApp/Matches/AddMatchView.swift`
- Create: `HalftimeAlertApp/Matches/MatchDetailView.swift`
- Create: `HalftimeAlertApp/Settings/SettingsView.swift`

- [ ] **Step 1: Add app entry source**

```swift
// HalftimeAlertApp/HalftimeAlertApp.swift
import SwiftUI
import HalftimeAlertKit

@main
struct HalftimeAlertApp: App {
    @State private var matchStore = MatchStore()

    var body: some Scene {
        WindowGroup {
            AppRootView(matchStore: matchStore)
        }
    }
}
```

- [ ] **Step 2: Add root view**

```swift
// HalftimeAlertApp/App/AppRootView.swift
import SwiftUI
import HalftimeAlertKit

struct AppRootView: View {
    @State var matchStore: MatchStore

    var body: some View {
        TabView {
            NavigationStack {
                MatchListView(matchStore: matchStore)
            }
            .tabItem {
                Label("Matches", systemImage: "sportscourt")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
    }
}
```

- [ ] **Step 3: Add match list**

```swift
// HalftimeAlertApp/Matches/MatchListView.swift
import SwiftUI
import HalftimeAlertKit

struct MatchListView: View {
    @State var matchStore: MatchStore
    @State private var isAddingMatch = false

    var body: some View {
        List {
            ForEach(matchStore.matches) { match in
                NavigationLink(value: match.id) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("\(match.homeTeam) vs \(match.awayTeam)")
                                .font(.headline)
                            Spacer()
                            Text(match.kickoff, style: .time)
                                .foregroundStyle(.secondary)
                        }

                        if let snapshot = match.latestSnapshot {
                            Text("\(snapshot.homeGoals) - \(snapshot.awayGoals)")
                                .font(.title2.weight(.semibold))
                            Text(alertStateText(for: snapshot))
                                .font(.subheadline)
                                .foregroundStyle(HalftimeAlertRule.shouldAlert(for: snapshot) ? .green : .secondary)
                        } else {
                            Text("Monitoring halftime")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .navigationTitle("Halftime Alerts")
        .toolbar {
            Button {
                isAddingMatch = true
            } label: {
                Image(systemName: "plus")
            }
        }
        .navigationDestination(for: MonitoredMatch.ID.self) { id in
            MatchDetailView(matchStore: matchStore, matchID: id)
        }
        .sheet(isPresented: $isAddingMatch) {
            AddMatchView(matchStore: matchStore)
        }
    }

    private func alertStateText(for snapshot: MatchSnapshot) -> String {
        if HalftimeAlertRule.shouldAlert(for: snapshot) {
            return "Will alert if HT now"
        }
        if snapshot.status == .halftime {
            return "No alert at halftime"
        }
        return "Monitoring halftime"
    }
}
```

- [ ] **Step 4: Add add-match sheet**

```swift
// HalftimeAlertApp/Matches/AddMatchView.swift
import SwiftUI
import HalftimeAlertKit

struct AddMatchView: View {
    @Environment(\.dismiss) private var dismiss
    @State var matchStore: MatchStore
    @State private var homeTeam = ""
    @State private var awayTeam = ""
    @State private var kickoff = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Home team", text: $homeTeam)
                TextField("Away team", text: $awayTeam)
                DatePicker("Kickoff", selection: $kickoff)
            }
            .navigationTitle("Add Match")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start Monitoring") {
                        matchStore.addMatch(homeTeam: homeTeam, awayTeam: awayTeam, kickoff: kickoff)
                        dismiss()
                    }
                    .disabled(homeTeam.isEmpty || awayTeam.isEmpty)
                }
            }
        }
    }
}
```

- [ ] **Step 5: Add match detail placeholder with manual correction intent**

```swift
// HalftimeAlertApp/Matches/MatchDetailView.swift
import SwiftUI
import HalftimeAlertKit

struct MatchDetailView: View {
    @State var matchStore: MatchStore
    let matchID: MonitoredMatch.ID

    var body: some View {
        if let match = matchStore.matches.first(where: { $0.id == matchID }) {
            Form {
                Section("Match") {
                    LabeledContent("Home", value: match.homeTeam)
                    LabeledContent("Away", value: match.awayTeam)
                    LabeledContent("Kickoff", value: match.kickoff.formatted(date: .omitted, time: .shortened))
                }

                Section("Current State") {
                    if let snapshot = match.latestSnapshot {
                        LabeledContent("Score", value: "\(snapshot.homeGoals)-\(snapshot.awayGoals)")
                        LabeledContent("Status", value: "\(snapshot.status)")
                        LabeledContent("Alert", value: HalftimeAlertRule.shouldAlert(for: snapshot) ? "Yes" : "No")
                    } else {
                        Text("Waiting for score data")
                    }
                }
            }
            .navigationTitle("Match Detail")
        } else {
            ContentUnavailableView("Match not found", systemImage: "exclamationmark.triangle")
        }
    }
}
```

- [ ] **Step 6: Add settings**

```swift
// HalftimeAlertApp/Settings/SettingsView.swift
import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Section("API-Football") {
                Text("API key is read from local build configuration.")
                Text("Config/Secrets.xcconfig is ignored by Git.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}
```

- [ ] **Step 7: Verify source files compile when Xcode is available**

Run after Xcode is installed and an app project is created:

```bash
xcodebuild -scheme HalftimeAlert -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED.

- [ ] **Step 8: Commit**

```bash
git add HalftimeAlertApp
git commit -m "Add SwiftUI app shell"
```

## Task 9: Wire Local API Key Into Xcode Project

**Files:**
- Modify generated Xcode project build settings.
- Modify app `Info.plist` or generated build settings.

- [ ] **Step 1: Confirm private key file exists without printing it**

Run:

```bash
test -f Config/Secrets.xcconfig
```

Expected: command exits with code 0.

- [ ] **Step 2: Confirm Git ignores it**

Run:

```bash
git check-ignore -v Config/Secrets.xcconfig
```

Expected: output references `.gitignore` and `Config/Secrets.xcconfig`.

- [ ] **Step 3: Attach `Config/Secrets.xcconfig` in Xcode**

In Xcode:

1. Open the project.
2. Select the project in the navigator.
3. Select the app target.
4. Open Build Settings or project Info configuration.
5. Set the Debug and Release configuration files to `Config/Secrets.xcconfig`.
6. Add an Info.plist key named `APIFootballKey`.
7. Set its value to `$(API_FOOTBALL_KEY)`.

- [ ] **Step 4: Add a small runtime reader**

```swift
// HalftimeAlertApp/App/APIKeyReader.swift
import Foundation

enum APIKeyReader {
    static var apiFootballKey: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "APIFootballKey") as? String else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
```

- [ ] **Step 5: Commit non-secret wiring**

```bash
git add HalftimeAlertApp/App/APIKeyReader.swift
git commit -m "Read API-Football key from app configuration"
```

## Task 10: Final Verification

**Files:**
- No new files.

- [ ] **Step 1: Run all package tests**

Run:

```bash
swift test
```

Expected: all `HalftimeAlertKitTests` pass.

- [ ] **Step 2: Verify no secret is tracked**

Run:

```bash
git status --short
git ls-files Config/Secrets.xcconfig
```

Expected: `git status --short` does not show `Config/Secrets.xcconfig`; `git ls-files Config/Secrets.xcconfig` prints nothing.

- [ ] **Step 3: Build iOS app after Xcode is available**

Run:

```bash
xcodebuild -scheme HalftimeAlert -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED. If Xcode is still unavailable, record the exact toolchain blocker and continue with the package-tested core.

- [ ] **Step 4: Commit final adjustments**

```bash
git status --short
git add Package.swift Sources Tests HalftimeAlertApp Config/Secrets.xcconfig.example docs/superpowers/plans/2026-07-04-swiftui-halftime-alert-app.md
git commit -m "Prepare halftime alert MVP"
```

Only run the final commit if there are actual non-secret changes.

## Self-Review

- Spec coverage: the plan covers local key safety, alert rule, 2-5 match watchlist, mock provider, API-Football provider, notification coordination, and SwiftUI app shell.
- Placeholder scan: no unresolved marker words or unspecified implementation placeholders are required for task execution.
- Type consistency: `MatchSnapshot`, `MonitoredMatch`, `ScoreProvider`, `APIFootballScoreProvider`, and `HalftimeNotificationCoordinator` are introduced before later tasks reference them.
- Tooling risk: full iOS app build depends on Xcode availability; core logic remains testable immediately with `swift test`.
