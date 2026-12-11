import Foundation

enum Phase: String {
    case work, shortBreak, longBreak

    var label: String {
        switch self {
        case .work: return "Work"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }

    var icon: String {
        self == .work ? "🍅" : "☕"
    }

    var minutesKey: String {
        switch self {
        case .work: return SettingsKey.workMinutes
        case .shortBreak: return SettingsKey.shortBreakMinutes
        case .longBreak: return SettingsKey.longBreakMinutes
        }
    }

    var defaultMinutes: Int {
        switch self {
        case .work: return 25
        case .shortBreak: return 5
        case .longBreak: return 15
        }
    }
}

enum SettingsKey {
    static let workMinutes = "workMinutes"
    static let shortBreakMinutes = "shortBreakMinutes"
    static let longBreakMinutes = "longBreakMinutes"
    static let longBreakEnabled = "longBreakEnabled"
    static let sessionsBeforeLongBreak = "sessionsBeforeLongBreak"
    static let autoStartNext = "autoStartNext"
    static let soundName = "soundName"
    static let soundVolume = "soundVolume"
    static let soundRepeat = "soundRepeat"
    static let showNotification = "showNotification"
    static let showTimeInMenuBar = "showTimeInMenuBar"
}

enum Settings {
    static let minutesRange = 1...180
    static let sessionsRange = 2...10
    static let defaultSessions = 4
    static let defaultSound = "Glass"
    static let soundRepeatRange = 1...10
    static let defaultSoundRepeat = 3

    private static let defaults = UserDefaults.standard

    static let defaultValues: [String: Any] = [
        SettingsKey.workMinutes: Phase.work.defaultMinutes,
        SettingsKey.shortBreakMinutes: Phase.shortBreak.defaultMinutes,
        SettingsKey.longBreakMinutes: Phase.longBreak.defaultMinutes,
        SettingsKey.longBreakEnabled: true,
        SettingsKey.sessionsBeforeLongBreak: defaultSessions,
        SettingsKey.autoStartNext: false,
        SettingsKey.soundName: defaultSound,
        SettingsKey.soundVolume: 1.0,
        SettingsKey.soundRepeat: defaultSoundRepeat,
        SettingsKey.showNotification: true,
        SettingsKey.showTimeInMenuBar: true,
    ]

    static func registerDefaults() {
        defaults.register(defaults: defaultValues)
    }

    static var longBreakEnabled: Bool { defaults.bool(forKey: SettingsKey.longBreakEnabled) }

    static func duration(of phase: Phase) -> TimeInterval {
        let minutes = defaults.integer(forKey: phase.minutesKey)
        return TimeInterval(clamp(minutes, to: minutesRange) * 60)
    }

    static var sessionsBeforeLongBreak: Int {
        clamp(defaults.integer(forKey: SettingsKey.sessionsBeforeLongBreak), to: sessionsRange)
    }

    static var autoStartNext: Bool { defaults.bool(forKey: SettingsKey.autoStartNext) }
    static var showNotification: Bool { defaults.bool(forKey: SettingsKey.showNotification) }
    static var showTimeInMenuBar: Bool { defaults.bool(forKey: SettingsKey.showTimeInMenuBar) }
    static var soundName: String { defaults.string(forKey: SettingsKey.soundName) ?? defaultSound }
    static var soundVolume: Float { Float(min(1, max(0, defaults.double(forKey: SettingsKey.soundVolume)))) }

    static var soundRepeat: Int {
        clamp(defaults.integer(forKey: SettingsKey.soundRepeat), to: soundRepeatRange)
    }

    private static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}
