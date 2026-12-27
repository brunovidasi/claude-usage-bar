import Foundation

/// The words and numbers shown in the menu bar and its menu.
public enum Wording {
    /// "21%", or a dash when there's no reading or its window has ended since.
    public static func percent(_ limit: Limit?, now: Date) -> String {
        guard let limit, !limit.hasReset(by: now) else { return "–" }
        return "\(Int(limit.percent.rounded()))%"
    }

    /// The time left until a limit resets, short for the menu bar: "3h 40m", and in whole days for
    /// more than one ("6d"). With no time to count down to, the window's own length instead.
    public static func left(_ limit: Limit?, length: String, now: Date) -> String {
        guard let at = limit?.resetsAt, at > now else { return length }
        let seconds = at.timeIntervalSince(now)
        if seconds >= 86_400 { return "\(Int(seconds / 86_400))d" }
        return seconds < 60 ? "1m" : duration(seconds)
    }

    /// One limit in the menu bar: the time it has left, and how much of it is used.
    public struct Part: Equatable, Sendable {
        public let left: String
        public let percent: String
        public let level: Level
    }

    /// The session and the week, as the menu bar shows them.
    public static func parts(_ usage: Usage?, now: Date) -> [Part] {
        [(usage?.session, "5h"), (usage?.week, "7d")].map { limit, length in
            let level = limit.flatMap { $0.hasReset(by: now) ? nil : usage?.level($0.percent) } ?? .normal
            return Part(left: left(limit, length: length, now: now), percent: percent(limit, now: now), level: level)
        }
    }

    /// The whole line in the menu bar as text: "3h 40m 21% · 6d 5%".
    public static func title(_ usage: Usage?, now: Date) -> String {
        parts(usage, now: now).map { "\($0.left) \($0.percent)" }.joined(separator: " · ")
    }

    /// "6d 19h", "3h 40m", "12m", or "under a minute".
    public static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        let (days, hours, rest) = (minutes / 1440, minutes % 1440 / 60, minutes % 60)
        if days > 0 { return hours > 0 ? "\(days)d \(hours)h" : "\(days)d" }
        if hours > 0 { return rest > 0 ? "\(hours)h \(rest)m" : "\(hours)h" }
        return minutes > 0 ? "\(minutes)m" : "under a minute"
    }

    public static func reset(_ limit: Limit, now: Date, timeZone: TimeZone = .current, locale: Locale = .current) -> String {
        guard let at = limit.resetsAt else { return "Not started" }
        if at <= now { return "Has reset since the last reading" }
        let clock = DateFormatter()
        clock.locale = locale
        clock.timeZone = timeZone
        clock.setLocalizedDateFormatFromTemplate(at.timeIntervalSince(now) < 86_400 ? "jmm" : "EEEdMMMjmm")
        return "Resets in \(duration(at.timeIntervalSince(now))), \(clock.string(from: at))"
    }

    public static func updated(_ at: Date, now: Date) -> String {
        let gap = now.timeIntervalSince(at)
        return gap < 60 ? "Updated just now" : "Updated \(duration(gap)) ago"
    }
}
