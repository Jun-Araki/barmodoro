import AppKit

enum AlertSound {
    static let none = "None"

    private static var current: NSSound?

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

    /// Plays the chosen sound. Volume is relative to the system output volume.
    static func play() {
        current?.stop()
        let name = Settings.soundName
        guard name != none, let sound = NSSound(named: name) else { return }
        sound.volume = Settings.soundVolume
        sound.play()
        current = sound
    }
}
