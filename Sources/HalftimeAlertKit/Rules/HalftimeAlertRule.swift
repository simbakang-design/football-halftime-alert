public enum HalftimeAlertDecision: Equatable, Sendable {
    case shouldAlert(reason: String)
    case shouldStayQuiet(reason: String)

    public var shouldAlert: Bool {
        switch self {
        case .shouldAlert:
            true
        case .shouldStayQuiet:
            false
        }
    }

    public var reason: String {
        switch self {
        case let .shouldAlert(reason), let .shouldStayQuiet(reason):
            reason
        }
    }
}

public enum HalftimeAlertRule {
    public static func evaluate(_ snapshot: MatchSnapshot, alreadyAlerted: Bool = false) -> HalftimeAlertDecision {
        guard snapshot.status == .halftime else {
            return .shouldStayQuiet(reason: "Only halftime scores can trigger an alert.")
        }

        guard !alreadyAlerted else {
            return .shouldStayQuiet(reason: "This match has already alerted at halftime.")
        }

        if snapshot.goalDifference <= 1 {
            return .shouldAlert(reason: "Halftime gap is \(snapshot.goalDifference), so the match is still worth waking up for.")
        }

        return .shouldStayQuiet(reason: "Halftime gap is \(snapshot.goalDifference), so no wake-up alert is needed.")
    }

    public static func shouldAlert(for snapshot: MatchSnapshot, alreadyAlerted: Bool = false) -> Bool {
        evaluate(snapshot, alreadyAlerted: alreadyAlerted).shouldAlert
    }
}
