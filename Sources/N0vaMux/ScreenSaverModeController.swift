import AppKit
import CoreGraphics
import IOKit.ps

/// Screensaver-like mode: after the user has been idle for a while (and, by
/// default, only while on AC power), the current wallpapers are shown again
/// as fullscreen windows ABOVE everything else, so the desktop looks like an
/// ambient display. Any mouse or key activity dismisses the overlay — until
/// you touch the machine, you can't tell it is "locked".
///
/// The display never sleeps while the overlay is up (the app's separate
/// sleep-prevention assertion handles that); this controller only manages the
/// overlay windows and idle detection.
@MainActor
final class ScreenSaverModeController {
    var isEnabled: Bool {
        didSet {
            if !isEnabled {
                dismissOverlay()
            }
        }
    }

    /// Seconds of no keyboard/mouse input before the overlay appears.
    var idleThreshold: TimeInterval = 180

    private var timer: Timer?
    private var overlayControllers: [OverlayWindowController] = []
    private var activityMonitor: Any?
    private let currentConfigurations: () -> [(screen: NSScreen, configuration: WallpaperConfiguration)]

    init(isEnabled: Bool, currentConfigurations: @escaping () -> [(screen: NSScreen, configuration: WallpaperConfiguration)]) {
        self.isEnabled = isEnabled
        self.currentConfigurations = currentConfigurations
    }

    func startMonitoring() {
        let timer = Timer(timeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        dismissOverlay()
    }

    func presentNow() {
        guard overlayControllers.isEmpty else {
            return
        }
        presentOverlay()
    }

    private func tick() {
        guard isEnabled, overlayControllers.isEmpty, isConnectedToPower else {
            return
        }

        // A video call or presentation (Zoom, Meet, Keynote, ...) holds a
        // display-sleep assertion even though the user isn't typing; never
        // start the screensaver over it.
        guard idleThreshold.isFinite else {
            return
        }

        guard !otherAppPreventsDisplaySleep() else {
            return
        }

        if systemIdleSeconds() >= idleThreshold {
            presentOverlay()
        }
    }

    /// True when another process (not N0vaMux itself) holds an assertion that
    /// keeps the display awake — the standard signal for active calls,
    /// screen sharing, and video playback.
    private func otherAppPreventsDisplaySleep() -> Bool {
        var assertionsByProcess: Unmanaged<CFDictionary>?
        guard
            IOPMCopyAssertionsByProcess(&assertionsByProcess) == kIOReturnSuccess,
            let dictionary = assertionsByProcess?.takeRetainedValue() as? [NSNumber: [[String: Any]]]
        else {
            return false
        }

        let ownPID = NSNumber(value: ProcessInfo.processInfo.processIdentifier)
        let blockingTypes: Set<String> = [
            kIOPMAssertionTypeNoDisplaySleep as String,
            kIOPMAssertionTypePreventUserIdleDisplaySleep as String
        ]

        for (pid, assertions) in dictionary where pid != ownPID {
            for assertion in assertions {
                if
                    let type = assertion[kIOPMAssertionTypeKey as String] as? String,
                    blockingTypes.contains(type)
                {
                    return true
                }
            }
        }

        return false
    }

    /// Seconds since the last user input event, system-wide.
    private func systemIdleSeconds() -> TimeInterval {
        let types: [CGEventType] = [.mouseMoved, .leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel, .otherMouseDown]
        return types
            .map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }
            .min() ?? 0
    }

    private func presentOverlay() {
        overlayControllers = currentConfigurations().map { entry in
            OverlayWindowController(screen: entry.screen, configuration: entry.configuration)
        }
        overlayControllers.forEach { $0.show() }

        // Dismiss on the first global input event. Global monitors don't need
        // accessibility permission just to observe that events occurred.
        activityMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.dismissOverlay()
            }
        }
    }

    private func dismissOverlay() {
        if let activityMonitor {
            NSEvent.removeMonitor(activityMonitor)
            self.activityMonitor = nil
        }
        overlayControllers.forEach { $0.close() }
        overlayControllers.removeAll()
    }

    private var isConnectedToPower: Bool {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]

        for source in sources {
            guard
                let description = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any],
                let powerSourceState = description[kIOPSPowerSourceStateKey] as? String
            else {
                continue
            }
            if powerSourceState == kIOPSACPowerValue {
                return true
            }
        }

        // Desktops report no battery power source at all: treat as AC.
        return sources.isEmpty
    }
}

/// A fullscreen wallpaper window at screen-saver level, shown above all apps.
@MainActor
private final class OverlayWindowController {
    private let window: NSWindow

    init(screen: NSScreen, configuration: WallpaperConfiguration) {
        window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = .black
        window.isOpaque = true
        window.hasShadow = false
        window.contentView = VideoWallpaperView(configuration: configuration)
        window.setFrame(screen.frame, display: true)
    }

    func show() {
        window.orderFrontRegardless()
    }

    func close() {
        (window.contentView as? VideoWallpaperView)?.stopPlayback()
        window.close()
    }
}
