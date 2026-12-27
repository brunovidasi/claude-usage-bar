import Foundation

/// One limit of the plan: the 5-hour session, the week, or the week of one model.
public struct Limit: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case session, week, scoped }

    public let kind: Kind
    public let name: String
    public let percent: Double
    public let resetsAt: Date?

    public init(kind: Kind, name: String, percent: Double, resetsAt: Date?) {
        self.kind = kind
        self.name = name
        self.percent = percent
        self.resetsAt = resetsAt
    }

    /// Whether the window this was read in has ended, so its percentage says nothing any more.
    public func hasReset(by now: Date) -> Bool {
        resetsAt.map { $0 <= now } ?? false
    }
}

/// How close to a limit a percentage is.
public enum Level: Equatable, Sendable { case normal, warning, critical }

/// What Anthropic said about the plan's usage at one moment.
public struct Usage: Equatable, Sendable {
    public let limits: [Limit]
    public let warningAt: Double
    public let criticalAt: Double

    public var session: Limit? { limits.first { $0.kind == .session } }
    public var week: Limit? { limits.first { $0.kind == .week } }

    public func level(_ percent: Double) -> Level {
        percent >= criticalAt ? .critical : percent >= warningAt ? .warning : .normal
    }

    /// Reads the answer of /api/oauth/usage. The address isn't documented, so anything missing or
    /// unknown is passed over; nil only when no limit at all can be found.
    public init?(json data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }

        var found = (root["limits"] as? [[String: Any]] ?? []).compactMap(Self.limit)

        // The older fields, for either of the two main limits the list doesn't have.
        for (key, kind, name) in [("five_hour", Limit.Kind.session, "Session (5 hours)"),
                                  ("seven_day", Limit.Kind.week, "Week")]
        where !found.contains(where: { $0.kind == kind }) {
            if let old = root[key] as? [String: Any], let percent = Self.number(old["utilization"]) {
                found.append(Limit(kind: kind, name: name, percent: percent, resetsAt: Self.date(old["resets_at"])))
            }
        }
        guard !found.isEmpty else { return nil }

        let order: [Limit.Kind] = [.session, .week, .scoped]
        limits = order.flatMap { kind in found.filter { $0.kind == kind } }

        let meter = root["meter"] as? [String: Any]
        warningAt = Self.number(meter?["warning"]) ?? 75
        criticalAt = Self.number(meter?["critical"]) ?? 90
    }

    private static func limit(_ row: [String: Any]) -> Limit? {
        guard let percent = number(row["percent"]) else { return nil }
        let resetsAt = date(row["resets_at"])

        switch row["kind"] as? String {
        case "session":
            return Limit(kind: .session, name: "Session (5 hours)", percent: percent, resetsAt: resetsAt)
        case "weekly_all":
            return Limit(kind: .week, name: "Week", percent: percent, resetsAt: resetsAt)
        default:
            let model = (row["scope"] as? [String: Any])?["model"] as? [String: Any]
            guard let name = model?["display_name"] as? String else { return nil }
            return Limit(kind: .scoped, name: "Week, \(name)", percent: percent, resetsAt: resetsAt)
        }
    }

    private static func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue }

    static func date(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        let reader = ISO8601DateFormatter()
        if let date = reader.date(from: text) { return date }
        reader.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return reader.date(from: text)
    }
}
