import SwiftUI
import UsageCore

extension Level {
    var color: NSColor? {
        switch self {
        case .normal: nil
        case .warning: .systemOrange
        case .critical: .systemRed
        }
    }
}

/// The top of the menu: each limit with its bar and when it resets.
struct LimitsView: View {
    let usage: Usage?
    let readAt: Date?
    let error: UsageError?
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array((usage?.limits ?? []).enumerated()), id: \.offset) { _, limit in
                row(limit)
            }
            VStack(alignment: .leading, spacing: 2) {
                if let error {
                    Text(error.message).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                Text(readAt.map { Wording.updated($0, now: now) } ?? "No reading yet").foregroundStyle(.secondary)
            }
            .font(.caption)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: 280, alignment: .leading)
    }

    private func row(_ limit: Limit) -> some View {
        let ended = limit.hasReset(by: now)
        let color = ended ? nil : usage?.level(limit.percent).color
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(limit.name)
                Spacer()
                Text(Wording.percent(limit, now: now)).monospacedDigit().fontWeight(.semibold)
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule()
                        // Not the accent colour: an orange or red one would look like a warning.
                        .fill(Color(nsColor: color ?? .systemBlue))
                        .frame(width: ended ? 0 : box.size.width * min(max(limit.percent, 0), 100) / 100)
                }
            }
            .frame(height: 5)
            Text(Wording.reset(limit, now: now)).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
