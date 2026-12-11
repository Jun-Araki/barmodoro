import Foundation

/// The work / break cycle. Knows nothing about the UI.
final class PomodoroTimer {
    private(set) var phase: Phase = .work
    private(set) var remaining: TimeInterval = Settings.duration(of: .work)
    /// Work sessions finished since the last long break, or since the last start over when long breaks are off.
    private(set) var sessionsInCycle = 0

    var onChange: () -> Void = {}
    var onFinish: (_ finished: Phase, _ next: Phase) -> Void = { _, _ in }

    private var endDate: Date?
    private var ticker: Timer?
    /// False until the current phase has been started once.
    private var phaseStarted = false

    var isRunning: Bool { endDate != nil }

    /// 1-based number of the work session the user is in or just finished.
    var currentSession: Int {
        phase == .work ? sessionsInCycle + 1 : max(1, sessionsInCycle)
    }

    func start() {
        guard !isRunning else { return }
        phaseStarted = true
        endDate = Date().addingTimeInterval(remaining)
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        // .common keeps the countdown moving while the menu is open.
        RunLoop.main.add(t, forMode: .common)
        ticker = t
        onChange()
    }

    func pause() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        stopTicker()
        onChange()
    }

    func toggle() {
        if isRunning { pause() } else { start() }
    }

    /// Jumps to the next phase. Keeps running if it was running.
    func skip() {
        let wasRunning = isRunning
        advance()
        if wasRunning { start() } else { onChange() }
    }

    /// Runs the current work session or break again from its full length, right away.
    func restartPhase() {
        stopTicker()
        enterPhase()
        start()
    }

    /// Clears the session count and starts the first work session right away.
    func startOver() {
        stopTicker()
        phase = .work
        sessionsInCycle = 0
        enterPhase()
        start()
    }

    /// A new length applies at once only to a phase that has not been started.
    func settingsChanged() {
        if !phaseStarted {
            remaining = Settings.duration(of: phase)
        }
    }

    // MARK: - Keeping the timer across quit and shutdown

    private static let savedKey = "savedTimer"

    /// Pauses and saves where the timer is, so the next launch picks it up.
    func save() {
        pause()
        UserDefaults.standard.set([
            "phase": phase.rawValue,
            "remaining": remaining,
            "sessionsInCycle": sessionsInCycle,
            "started": phaseStarted,
        ], forKey: Self.savedKey)
    }

    /// Picks up the timer saved by `save()`, paused.
    func restore() {
        let defaults = UserDefaults.standard
        guard let saved = defaults.dictionary(forKey: Self.savedKey) else { return }
        defaults.removeObject(forKey: Self.savedKey)
        guard let raw = saved["phase"] as? String, let savedPhase = Phase(rawValue: raw),
              let left = saved["remaining"] as? Double,
              let sessions = saved["sessionsInCycle"] as? Int,
              let started = saved["started"] as? Bool else { return }
        phase = savedPhase
        sessionsInCycle = max(0, sessions)
        if started && left > 0 {
            phaseStarted = true
            remaining = left
        } else {
            enterPhase()
        }
        onChange()
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        guard remaining <= 0 else {
            onChange()
            return
        }
        let finished = phase
        advance()
        onFinish(finished, phase)
        if Settings.autoStartNext { start() } else { onChange() }
    }

    private func advance() {
        stopTicker()
        switch phase {
        case .work:
            sessionsInCycle += 1
            let longBreakDue = Settings.longBreakEnabled && sessionsInCycle >= Settings.sessionsBeforeLongBreak
            phase = longBreakDue ? .longBreak : .shortBreak
        case .shortBreak:
            phase = .work
        case .longBreak:
            sessionsInCycle = 0
            phase = .work
        }
        enterPhase()
    }

    private func enterPhase() {
        phaseStarted = false
        remaining = Settings.duration(of: phase)
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
        endDate = nil
    }
}
