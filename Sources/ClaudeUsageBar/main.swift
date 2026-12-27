import AppKit
import UsageCore

// `ClaudeUsageBar --print` says the menu bar's line and leaves, to check a build without opening it.
if CommandLine.arguments.contains("--print") {
    do {
        let usage = Usage(json: try await UsageClient().read())
        print(Wording.title(usage, now: Date()))
        for limit in usage?.limits ?? [] {
            print("\(limit.name): \(Wording.percent(limit, now: Date())). \(Wording.reset(limit, now: Date()))")
        }
        exit(0)
    } catch {
        print((error as? UsageError)?.message ?? error.localizedDescription)
        exit(1)
    }
}

let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
