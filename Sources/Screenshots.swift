import AppKit

/// Development helper behind `--capture <directory>`: saves the README images and quits.
enum Screenshots {
    /// The folder given after `--capture`, or nil in normal use.
    static var directory: String? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--capture"), arguments.count > index + 1 else { return nil }
        return arguments[index + 1]
    }

    /// Shows default settings in the images without touching the saved ones.
    /// Values in the argument domain win over saved settings and are never written to disk.
    /// A setting passed on the command line (`-longBreakEnabled NO`) still wins over the default.
    static func useDefaultSettingsIfCapturing() {
        guard directory != nil else { return }
        let defaults = UserDefaults.standard
        var values = Settings.defaultValues
        values.merge(defaults.volatileDomain(forName: UserDefaults.argumentDomain)) { _, passed in passed }
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
    }

    static func run(app: AppDelegate, directory: String) {
        let folder = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        app.timer.start()
        app.showSettings()

        after(1.5) {
            if let window = app.settingsWindow {
                capture(window, to: folder.appendingPathComponent("settings.png"))
                window.close()
            }
            // The menu blocks the main run loop while open, so the capture runs from a common-mode timer.
            let shot = Timer(timeInterval: 1.5, repeats: false) { _ in
                if let window = app.statusItem.button?.window {
                    capture(window, to: folder.appendingPathComponent("menubar.png"),
                            backdrop: NSColor(white: 0.16, alpha: 1), cornerRadius: 6)
                }
                for window in NSApp.windows where window.isVisible && window.className.contains("Menu") {
                    capture(window, to: folder.appendingPathComponent("menu.png"),
                            backdrop: NSColor(white: 0.18, alpha: 1), cornerRadius: 12)
                }
                app.menu.cancelTracking()
                after(0.5) { NSApp.terminate(nil) }
            }
            RunLoop.main.add(shot, forMode: .common)
            app.statusItem.button?.performClick(nil)
        }
    }

    private static func after(_ seconds: TimeInterval, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    private static func capture(
        _ window: NSWindow, to url: URL, backdrop: NSColor? = nil, cornerRadius: CGFloat = 0
    ) {
        // Drawn in-process, so no Screen Recording permission is needed.
        // The frame view (the content view's parent) includes the title bar.
        guard let content = window.contentView else { return }
        let view = content.superview ?? content
        // Always 2x, so the images look the same whichever display the capture runs on.
        guard let bitmap = retinaBitmap(size: view.bounds.size),
              let canvas = retinaBitmap(size: view.bounds.size),
              let context = NSGraphicsContext(bitmapImageRep: canvas) else { return }
        view.cacheDisplay(in: view.bounds, to: bitmap)

        // Menus and the menu bar draw their backdrop outside the view, so paint a stand-in behind them.
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        if let backdrop = backdrop {
            backdrop.setFill()
            NSBezierPath(roundedRect: view.bounds, xRadius: cornerRadius, yRadius: cornerRadius).fill()
        }
        bitmap.draw(in: view.bounds, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()

        guard let png = canvas.representation(using: .png, properties: [:]) else { return }
        do {
            try png.write(to: url)
            print("\(window.className) -> \(url.lastPathComponent)")
        } catch {
            print("capture failed: \(error)")
        }
    }

    /// A bitmap with twice the pixels of `size` points.
    private static func retinaBitmap(size: NSSize) -> NSBitmapImageRep? {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )
        rep?.size = size
        return rep
    }
}
