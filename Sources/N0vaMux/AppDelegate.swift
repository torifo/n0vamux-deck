import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowManager: WallpaperWindowManager?
    private var screenMonitor: ScreenTopologyMonitor?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let videoURL = CommandLine.arguments.dropFirst().first.map(URL.init(fileURLWithPath:))
        let manager = WallpaperWindowManager(videoURL: videoURL)
        let monitor = ScreenTopologyMonitor { [weak manager] in
            manager?.syncWithCurrentScreens()
        }

        windowManager = manager
        screenMonitor = monitor

        manager.syncWithCurrentScreens()
        monitor.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        screenMonitor?.stop()
        windowManager?.closeAll()
    }
}
