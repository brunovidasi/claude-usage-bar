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
        let title = NSMutableAttributedString()
        func add(_ text: String, _ weight: NSFont.Weight, _ color: NSColor = .labelColor) {
            let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: weight)
            title.append(NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color]))
        }
        // Told apart by weight, not by a grey, which is hard to read over a wallpaper.
        for (index, part) in Wording.parts(usage, now: now).enumerated() {
            if index > 0 { add(" · ", .regular) }
            add(part.percent, .bold, part.level.color ?? .labelColor)
            add(" " + part.left, .regular)
        }
        item.button?.attributedTitle = title
        item.button?.alphaValue = store.isStale ? 0.5 : 1
        item.button?.toolTip = store.error?.message ?? "Claude usage"

        let view = NSHostingView(rootView: LimitsView(usage: usage, readAt: store.readAt, error: store.error, now: now))
        view.frame.size = view.fittingSize
        details.view = view
        atLogin.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    /// Once only, so switching it off stays off. Not before the app is in an Applications folder:
    /// opened from the disk image, it would be the copy in there that opens at login.
    private func openAtLoginTheFirstTime() {
        guard Bundle.main.bundlePath.contains("/Applications/"),
              !UserDefaults.standard.bool(forKey: "askedToOpenAtLogin") else { return }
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
