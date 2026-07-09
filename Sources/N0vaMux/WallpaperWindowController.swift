import AppKit
import CoreGraphics

@MainActor
final class WallpaperWindowController {
    let screenNumber: NSNumber
    private let window: NSWindow

    init(screen: NSScreen, configuration: WallpaperConfiguration) {
        screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber ?? -1

        window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )

        configureWindow()
        window.contentView = VideoWallpaperView(configuration: configuration)
        updateFrame(screen.frame)
    }

    func show() {
        window.orderBack(nil)
    }

    func updateFrame(_ frame: NSRect) {
        window.setFrame(frame, display: true)
        window.contentView?.frame = NSRect(origin: .zero, size: frame.size)
    }

    func updateConfiguration(_ configuration: WallpaperConfiguration) {
        window.contentView = VideoWallpaperView(configuration: configuration)
    }

    func close() {
        window.close()
    }

    private func configureWindow() {
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = .black
        window.isOpaque = true
        window.hasShadow = false
    }
}
