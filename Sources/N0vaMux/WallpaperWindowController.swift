import AppKit
import CoreGraphics

@MainActor
final class WallpaperWindowController {
    let screenNumber: NSNumber
    private let window: NSWindow
    private var currentConfiguration: WallpaperConfiguration

    init(screen: NSScreen, configuration: WallpaperConfiguration) {
        currentConfiguration = configuration
        screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber ?? -1

        window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )

        configureWindow()
        let container = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        container.autoresizesSubviews = true
        window.contentView = container
        let wallpaperView = VideoWallpaperView(configuration: configuration)
        wallpaperView.frame = container.bounds
        container.addSubview(wallpaperView)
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
        guard configuration != currentConfiguration, let container = window.contentView else {
            return
        }
        currentConfiguration = configuration

        let oldViews = container.subviews
        let newView = VideoWallpaperView(configuration: configuration)
        newView.frame = container.bounds
        newView.alphaValue = 0
        container.addSubview(newView)

        // Crossfade so wallpaper switches don't hard-cut.
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.4
            newView.animator().alphaValue = 1
        }, completionHandler: {
            Task { @MainActor in
                oldViews.forEach { $0.removeFromSuperview() }
            }
        })
    }

    /// In-place crop offset update: no view recreation, no crossfade.
    func updateCropOffset(_ offset: CGPoint) {
        currentConfiguration.cropOffset = offset
        for case let wallpaperView as VideoWallpaperView in window.contentView?.subviews ?? [] {
            wallpaperView.updateCropOffset(offset)
        }
    }

    func close() {
        // Closing leaves the views attached, so stop their players explicitly.
        for case let wallpaperView as VideoWallpaperView in window.contentView?.subviews ?? [] {
            wallpaperView.stopPlayback()
        }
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
