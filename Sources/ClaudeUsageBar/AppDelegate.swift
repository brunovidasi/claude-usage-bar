import AppKit
import ServiceManagement
import SwiftUI
import UsageCore

/// The menu bar item and its menu.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = UsageStore()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let details = NSMenuItem()
    private lazy var atLogin = action("Open at login", #selector(toggleLogin))

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.autosaveName = "usage"
        let menu = NSMenu()
        menu.delegate = self
        menu.items = [
            details,
            .separator(),
            action("Refresh", #selector(refresh), key: "r"),
            action("Open usage on claude.ai", #selector(openUsage)),
            atLogin,
            .separator(),
            action("Quit", #selector(quit), key: "q"),
        ]
        item.menu = menu

        store.changed = { [weak self] in self?.draw() }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)

        openAtLoginTheFirstTime()
        draw()
        store.start()
    }

    func menuWillOpen(_ menu: NSMenu) {
        draw()
        store.refresh(olderThan: 60)
    }

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        return item
    }

    private func draw() {
        let now = Date()
        let usage = store.usage
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let title = NSMutableAttributedString(string: Wording.title(usage, now: now), attributes: [.font: font])

        // Each percentage takes its own colour; the rest keeps the menu bar's.
        var from = title.string.startIndex
        for limit in [usage?.session, usage?.week] {
            let text = Wording.percent(limit, now: now)
            guard let range = title.string.range(of: text, range: from..<title.string.endIndex) else { continue }
            from = range.upperBound
            if let limit, !limit.hasReset(by: now), let color = usage?.level(limit.percent).color {
                title.addAttribute(.foregroundColor, value: color, range: NSRange(range, in: title.string))
            }
        }
        item.button?.attributedTitle = title
        item.button?.alphaValue = store.isStale ? 0.5 : 1
        item.button?.toolTip = store.error?.message ?? "Claude usage"

        let view = NSHostingView(rootView: LimitsView(usage: usage, readAt: store.readAt, error: store.error, now: now))
        view.frame.size = view.fittingSize
        details.view = view
        atLogin.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    /// Once only, so switching it off stays off.
    private func openAtLoginTheFirstTime() {
        guard !UserDefaults.standard.bool(forKey: "askedToOpenAtLogin") else { return }
        do {
            try SMAppService.mainApp.register()
            UserDefaults.standard.set(true, forKey: "askedToOpenAtLogin")
        } catch {
            NSLog("Couldn't open at login: \(error.localizedDescription)")
        }
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            SMAppService.openSystemSettingsLoginItems()
        }
        draw()
    }

    @objc private func woke() { store.refresh() }
    @objc private func refresh() { store.refresh() }
    @objc private func openUsage() { NSWorkspace.shared.open(URL(string: "https://claude.ai/settings/usage")!) }
    @objc private func quit() { NSApp.terminate(nil) }
}
