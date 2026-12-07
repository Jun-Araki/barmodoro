import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    let timer = PomodoroTimer()
    let menu = NSMenu()
    private(set) var statusItem: NSStatusItem!
    private(set) var settingsWindow: NSWindow?

    private let infoItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var toggleItem: NSMenuItem!

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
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

        refresh()

        if let index = CommandLine.arguments.firstIndex(of: "--capture"),
           CommandLine.arguments.count > index + 1 {
            Screenshots.run(app: self, directory: CommandLine.arguments[index + 1])
        }
    }

    // MARK: - Menu

    private func buildMenu() {
        menu.delegate = self
        menu.autoenablesItems = false

        infoItem.isEnabled = false
        menu.addItem(infoItem)
        menu.addItem(.separator())
        toggleItem = addItem("Start", #selector(toggleTimer), key: "s")
        addItem("Skip", #selector(skip), key: "k")
        addItem("Reset", #selector(reset), key: "r")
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

        let session = "Session \(timer.currentSession) of \(Settings.sessionsBeforeLongBreak)"
        infoItem.title = "\(timer.phase.label) · \(time) · \(session)"
        toggleItem.title = timer.isRunning ? "Pause" : "Start"
    }

    // MARK: - Actions

    @objc private func toggleTimer() { timer.toggle() }
    @objc private func skip() { timer.skip() }
    @objc private func reset() { timer.reset() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "Barmodoro Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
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
