import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    let timer = PomodoroTimer()
    let menu = NSMenu()
    private(set) var statusItem: NSStatusItem!
    private(set) var settingsWindow: NSWindow?

    private let infoItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var toggleItem: NSMenuItem!
    private var backItem: NSMenuItem!

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        Screenshots.useDefaultSettingsIfCapturing()
        Settings.registerDefaults()
        timer.settingsChanged()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        buildMenu()
        statusItem.menu = menu

        timer.onChange = { [weak self] in self?.refresh() }
        timer.onFinish = { [weak self] finished, next in self?.phaseFinished(finished, next: next) }

        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.timer.settingsChanged()
            self?.refresh()
        }

        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert]) { _, _ in }

        // Sleep (lid closed, Apple menu > Sleep, idle sleep) pauses the timer where it is.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.timer.pause()
        }

        refresh()

        if let directory = Screenshots.directory {
            Screenshots.run(app: self, directory: directory)
        } else {
            // A timer left by a quit or shutdown comes back paused.
            timer.restore()
        }
    }

    /// Runs on Quit and on shut down or restart.
    func applicationWillTerminate(_ notification: Notification) {
        guard Screenshots.directory == nil else { return }
        timer.save()
    }

    // MARK: - Menu

    private func buildMenu() {
        menu.delegate = self
        menu.autoenablesItems = false

        toggleItem = addItem("Start", #selector(toggleTimer), key: "s")
        addItem("Restart", #selector(restartPhase), key: "r")
        addItem("Skip", #selector(skip), key: "k")
        backItem = addItem("Back", #selector(back), key: "b")
        let startOver = addItem("New Day", #selector(startOver), key: "r")
        startOver.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(.separator())
        infoItem.isEnabled = false
        menu.addItem(infoItem)
        menu.addItem(.separator())
        addItem("Settings…", #selector(showSettings), key: ",")
        addItem("Quit Barmodoro", #selector(quit), key: "q")
    }

    @discardableResult
    private func addItem(_ title: String, _ action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
        return item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
    }

    /// Opening the menu silences a repeating alert.
    func menuWillOpen(_ menu: NSMenu) {
        AlertSound.stop()
    }

    private func refresh() {
        let total = Int(timer.remaining.rounded(.up))
        let time = String(format: "%02d:%02d", total / 60, total % 60)
        statusItem.button?.title = Settings.showTimeInMenuBar ? "\(timer.phase.icon) \(time)" : timer.phase.icon

        var session = "Session \(timer.currentSession)"
        if Settings.longBreakEnabled {
            session += " of \(Settings.sessionsBeforeLongBreak)"
        }
        infoItem.title = "\(timer.phase.label) · \(time) · \(session) · Total \(timer.completedSessions)"
        toggleItem.title = timer.isRunning ? "Pause" : "Start"
        backItem.isEnabled = timer.canGoBack
    }

    // MARK: - Actions

    @objc private func toggleTimer() { timer.toggle() }
    @objc private func back() { timer.back() }
    @objc private func skip() { timer.skip() }
    @objc private func restartPhase() { timer.restartPhase() }
    @objc private func startOver() { timer.startOver() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc func showSettings() {
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView())
            // The window follows the form when rows appear or disappear.
            host.sizingOptions = [.preferredContentSize]
            let window = NSWindow(contentViewController: host)
            window.title = "Barmodoro Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Clicking outside the settings window closes it, like a popover.
    /// Settings are saved as they change, so nothing is lost.
    func windowDidResignKey(_ notification: Notification) {
        guard Screenshots.directory == nil,
              let window = notification.object as? NSWindow,
              window === settingsWindow else { return }
        window.close()
    }

    // MARK: - Alerts

    private func phaseFinished(_ finished: Phase, next: Phase) {
        AlertSound.play(times: Settings.soundRepeat)
        guard Settings.showNotification else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(finished.label) finished"
        content.body = "Next: \(next.label)"
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner])
    }
}
