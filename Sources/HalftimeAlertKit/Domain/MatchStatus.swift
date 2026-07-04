public enum MatchStatus: Equatable, Hashable, Sendable {
    case scheduled
    case firstHalf
    case halftime
    case secondHalf
    case fullTime
    case unknown(String)

    public var displayName: String {
        switch self {
        case .scheduled:
            "Scheduled"
        case .firstHalf:
            "First half"
        case .halftime:
            "Halftime"
        case .secondHalf:
            "Second half"
        case .fullTime:
            "Full time"
        case let .unknown(rawValue):
            rawValue.isEmpty ? "Unknown" : rawValue
        }
    }
}
