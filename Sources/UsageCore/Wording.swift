import Foundation

/// The words and numbers shown in the menu bar and its menu.
public enum Wording {
    /// "21%", or a dash when there's no reading or its window has ended since.
    public static func percent(_ limit: Limit?, now: Date) -> String {
        guard let limit, !limit.hasReset(by: now) else { return "–" }
        return "\(Int(limit.percent.rounded()))%"
    }

    /// The whole line in the menu bar: "5h 21% · 7d 5%".
    public static func title(_ usage: Usage?, now: Date) -> String {
        "5h \(percent(usage?.session, now: now)) · 7d \(percent(usage?.week, now: now))"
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
