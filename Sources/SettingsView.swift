import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(SettingsKey.workMinutes) private var workMinutes = Phase.work.defaultMinutes
    @AppStorage(SettingsKey.shortBreakMinutes) private var shortBreakMinutes = Phase.shortBreak.defaultMinutes
    @AppStorage(SettingsKey.longBreakMinutes) private var longBreakMinutes = Phase.longBreak.defaultMinutes
    @AppStorage(SettingsKey.longBreakEnabled) private var longBreakEnabled = true
    @AppStorage(SettingsKey.sessionsBeforeLongBreak) private var sessions = Settings.defaultSessions
    @AppStorage(SettingsKey.autoStartNext) private var autoStartNext = false
    @AppStorage(SettingsKey.soundName) private var soundName = Settings.defaultSound
    @AppStorage(SettingsKey.soundVolume) private var soundVolume = 1.0
    @AppStorage(SettingsKey.soundRepeat) private var soundRepeat = Settings.defaultSoundRepeat
    @AppStorage(SettingsKey.showNotification) private var showNotification = true
    @AppStorage(SettingsKey.showTimeInMenuBar) private var showTime = true
    @StateObject private var loginItem = LoginItem()

    private let sounds = AlertSound.available

    var body: some View {
        Form {
            Section("Timer") {
                MinutesRow(title: "Work", value: $workMinutes)
                MinutesRow(title: "Short break", value: $shortBreakMinutes)
                Toggle("Take a long break", isOn: $longBreakEnabled)
                if longBreakEnabled {
                    MinutesRow(title: "Long break", value: $longBreakMinutes)
                    NumberRow(title: "Long break after", value: $sessions, range: Settings.sessionsRange, unit: "sessions")
                }
                Toggle("Start the next timer automatically", isOn: $autoStartNext)
            }

            Section("Alert") {
                Picker("Sound", selection: $soundName) {
                    Text(AlertSound.none).tag(AlertSound.none)
                    Divider()
                    ForEach(sounds, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .onChange(of: soundName) { _ in preview() }

                LabeledContent("Volume") {
                    Slider(value: $soundVolume, in: 0...1) { editing in
                        if !editing { preview() }
                    }
                }
                NumberRow(title: "Repeat", value: $soundRepeat, range: Settings.soundRepeatRange, unit: "times")
                    .onChange(of: soundRepeat) { _ in preview() }
                Toggle("Show a notification", isOn: $showNotification)
            }

            Section("General") {
                Toggle("Show remaining time in the menu bar", isOn: $showTime)
                Toggle("Launch at login", isOn: Binding(
                    get: { loginItem.isEnabled },
                    set: { loginItem.set($0) }
                ))
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
        .onDisappear { AlertSound.stop() }
    }

    /// Plays the alert exactly as it will sound when a timer ends.
    private func preview() {
        AlertSound.play(times: Settings.soundRepeat)
    }
}

/// The app's entry in System Settings > General > Login Items.
/// A class instead of @State: the @State macro needs full Xcode, and this builds with the Command Line Tools alone.
private final class LoginItem: ObservableObject {
    // README images show the default, off.
    @Published private(set) var isEnabled = Screenshots.directory == nil && SMAppService.mainApp.status == .enabled

    func set(_ enabled: Bool) {
        let service = SMAppService.mainApp
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            NSLog("Barmodoro: could not change the login item: \(error.localizedDescription)")
        }
        // Show what the system actually has.
        isEnabled = service.status == .enabled
    }
}

private struct MinutesRow: View {
    let title: String
    @Binding var value: Int

    var body: some View {
        NumberRow(title: title, value: $value, range: Settings.minutesRange, unit: "min")
    }
}

/// A number in its own box with a stepper, so the current value stands out.
private struct NumberRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: String

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 6) {
                TextField("", value: $value, format: .number)
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 52)
                Stepper("", value: $value, in: range)
                    .labelsHidden()
                Text(unit)
                    .foregroundStyle(.secondary)
                    .frame(width: 56, alignment: .leading)
            }
        }
    }
}
