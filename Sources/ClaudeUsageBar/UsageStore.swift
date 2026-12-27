import Foundation
import UsageCore

/// Holds the last reading and takes a new one every few minutes.
@MainActor
final class UsageStore {
    private static let every: TimeInterval = 5 * 60
    private static let savedJSON = "lastReading", savedAt = "lastReadingAt"

    private(set) var usage: Usage?
    private(set) var readAt: Date?
    private(set) var error: UsageError?
    var changed: () -> Void = {}

    private let client = UsageClient()
    private var timer: Timer?
    private var reading = false
    private var waitUntil = Date.distantPast

    init() {
        let saved = UserDefaults.standard
        if let data = saved.data(forKey: Self.savedJSON), let at = saved.object(forKey: Self.savedAt) as? Date {
            usage = Usage(json: data)
            readAt = at
        }
    }

    /// Old numbers: the last try failed, or none has worked for a while (the Mac was asleep).
    var isStale: Bool {
        error != nil || readAt.map { Date().timeIntervalSince($0) > Self.every * 2 } ?? true
    }

    func start() {
        // Each minute, so a window that ends is shown as ended without waiting for a reading.
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.changed()
                self?.refresh(olderThan: Self.every - 30)
            }
        }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
    }

    func refresh(olderThan age: TimeInterval = 0) {
        let now = Date()
        guard !reading, now >= waitUntil else { return }
        if error == nil, let readAt, now.timeIntervalSince(readAt) < age { return }

        reading = true
        Task {
            do {
                let data = try await client.read()
                usage = Usage(json: data)
                readAt = Date()
                error = nil
                UserDefaults.standard.set(data, forKey: Self.savedJSON)
                UserDefaults.standard.set(readAt, forKey: Self.savedAt)
            } catch {
                let problem = error as? UsageError ?? .offline
                self.error = problem
                if case .tooMany(let seconds) = problem {
                    waitUntil = Date().addingTimeInterval(max(seconds ?? 0, Self.every))
                }
            }
            reading = false
            changed()
        }
    }
}
