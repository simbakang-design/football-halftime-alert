import HalftimeAlertKit

@main
struct HalftimeAlertKitTestRunner {
    static func main() {
        precondition(HalftimeAlertKit.version == "0.1.0")
        verifyHalftimeAlertRule()
        print("HalftimeAlertKit checks passed")
    }

    private static func verifyHalftimeAlertRule() {
        assertAlert(
            snapshot(homeGoals: 1, awayGoals: 1, status: .halftime),
            "tied halftime score should alert"
        )
        assertAlert(
            snapshot(homeGoals: 2, awayGoals: 1, status: .halftime),
            "one-goal halftime gap should alert"
        )
        assertQuiet(
            snapshot(homeGoals: 2, awayGoals: 0, status: .halftime),
            "two-goal halftime gap should stay quiet"
        )
        assertQuiet(
            snapshot(homeGoals: 0, awayGoals: 0, status: .firstHalf),
            "pre-halftime score should stay quiet"
        )
        assertQuiet(
            snapshot(homeGoals: 1, awayGoals: 1, status: .halftime),
            alreadyAlerted: true,
            "duplicate halftime alert should stay quiet"
        )
    }

    private static func snapshot(
        homeGoals: Int,
        awayGoals: Int,
        status: MatchStatus
    ) -> MatchSnapshot {
        MatchSnapshot(
            id: 1,
            homeTeam: "Home",
            awayTeam: "Away",
            homeGoals: homeGoals,
            awayGoals: awayGoals,
            status: status
        )
    }

    private static func assertAlert(
        _ snapshot: MatchSnapshot,
        alreadyAlerted: Bool = false,
        _ message: String
    ) {
        precondition(
            HalftimeAlertRule.shouldAlert(for: snapshot, alreadyAlerted: alreadyAlerted),
            message
        )
    }

    private static func assertQuiet(
        _ snapshot: MatchSnapshot,
        alreadyAlerted: Bool = false,
        _ message: String
    ) {
        precondition(
            !HalftimeAlertRule.shouldAlert(for: snapshot, alreadyAlerted: alreadyAlerted),
            message
        )
    }
}
