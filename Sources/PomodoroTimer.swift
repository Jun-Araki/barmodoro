import Foundation

/// The work / break cycle. Knows nothing about the UI.
final class PomodoroTimer {
    private(set) var phase: Phase = .work
    private(set) var remaining: TimeInterval = Settings.duration(of: .work)
    /// Work sessions finished since the last long break, or since the last start over when long breaks are off.
    private(set) var sessionsInCycle = 0

    /// Work sessions that ran to the end since the last New Day.
    private(set) var completedSessions = 0

    /// Where the timer was before each move to the next phase, newest last. Back pops it.
    private var history: [(phase: Phase, sessions: Int, completed: Int)] = []
    private let historyLimit = 50

    var canGoBack: Bool { previous != nil }

    /// Where Back goes: the recorded step, or with nothing recorded (an older version, or the
    /// record ran out), the step the cycle implies. Nothing before the first work session.
    private var previous: (phase: Phase, sessions: Int, completed: Int)? {
        if let last = history.last { return last }
        switch phase {
        case .work:
            // Session 1 of the day, or right after a long break: the cycle cannot tell.
            guard sessionsInCycle > 0 else { return nil }
            return (.shortBreak, sessionsInCycle, completedSessions)
        case .shortBreak, .longBreak:
            // Whether that work session ran to the end is unknown, so the total is left as it is.
            guard sessionsInCycle > 0 else { return nil }
            return (.work, sessionsInCycle - 1, completedSessions)
        }
    }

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

    /// Goes back to the previous work session or break, from its full length.
    /// A work session that had run to the end no longer counts as completed. Keeps running if it was running.
    func back() {
        guard let previous = previous else { return }
        if !history.isEmpty { history.removeLast() }
        let wasRunning = isRunning
        stopTicker()
        phase = previous.phase
        sessionsInCycle = previous.sessions
        completedSessions = previous.completed
        enterPhase()
        if wasRunning { start() } else { onChange() }
    }

    /// Runs the current work session or break again from its full length, right away.
    func restartPhase() {
        stopTicker()
        enterPhase()
        start()
    }

    /// Clears the session count and the totals, and starts the first work session right away.
    func startOver() {
        stopTicker()
        phase = .work
        sessionsInCycle = 0
        completedSessions = 0
        history.removeAll()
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
            "completedSessions": completedSessions,
            "history": history.map { ["phase": $0.phase.rawValue, "sessions": $0.sessions, "completed": $0.completed] },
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
        // Missing in state saved by older versions: start from zero.
        completedSessions = max(0, saved["completedSessions"] as? Int ?? 0)
        let entries = saved["history"] as? [[String: Any]] ?? []
        history = entries.compactMap { entry in
            guard let raw = entry["phase"] as? String, let p = Phase(rawValue: raw),
                  let s = entry["sessions"] as? Int, let c = entry["completed"] as? Int else { return nil }
            return (p, s, c)
        }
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
        // After advance(), so the history entry holds the count from before this session.
        advance()
        if finished == .work { completedSessions += 1 }
        onFinish(finished, phase)
        if Settings.autoStartNext { start() } else { onChange() }
    }

    private func advance() {
        stopTicker()
        history.append((phase, sessionsInCycle, completedSessions))
        if history.count > historyLimit { history.removeFirst() }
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
