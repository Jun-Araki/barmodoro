import AppKit

enum AlertSound {
    static let none = "None"

    private static let player = Player()

    /// System sounds plus anything the user dropped into ~/Library/Sounds.
    static var available: [String] {
        let folders = [
            URL(fileURLWithPath: "/System/Library/Sounds"),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Sounds"),
        ]
        let extensions: Set<String> = ["aiff", "aif", "wav", "mp3", "m4a", "caf"]
        var names = Set<String>()
        for folder in folders {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for file in files where extensions.contains(file.pathExtension.lowercased()) {
                names.insert(file.deletingPathExtension().lastPathComponent)
            }
        }
        return names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// Plays the chosen sound `times` times in a row. Volume is relative to the system output volume.
    static func play(times: Int = 1) {
        player.play(times: times)
    }

    static func stop() {
        player.stop()
    }
}

private final class Player: NSObject, NSSoundDelegate {
    private var current: NSSound?
    private var remaining = 0

    func play(times: Int) {
        stop()
        let name = Settings.soundName
        guard name != AlertSound.none, let sound = NSSound(named: name) else { return }
        sound.volume = Settings.soundVolume
        sound.delegate = self
        remaining = max(1, times) - 1
        current = sound
        sound.play()
    }

    func stop() {
        remaining = 0
        current?.delegate = nil
        current?.stop()
        current = nil
    }

    func sound(_ sound: NSSound, didFinishPlaying finished: Bool) {
        guard finished, sound === current, remaining > 0 else { return }
        remaining -= 1
        sound.play()
    }
}
