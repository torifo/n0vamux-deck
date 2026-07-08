import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowManager: WallpaperWindowManager?
    private var screenMonitor: ScreenTopologyMonitor?
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let configuration = AppConfiguration.parse(arguments: CommandLine.arguments)
        let manager = WallpaperWindowManager(configuration: configuration)
        let monitor = ScreenTopologyMonitor { [weak manager] in
            manager?.syncWithCurrentScreens()
        }
        let statusBarController = StatusBarController(
            initialScalingMode: configuration.scalingMode,
            onOpenVideo: { [weak manager] in
                Self.openVideo { url in
                    manager?.setVideoURL(url)
                }
            },
            onSetScalingMode: { [weak manager] scalingMode in
                manager?.setScalingMode(scalingMode)
            },
            onResync: { [weak manager] in
                manager?.syncWithCurrentScreens(rebuild: true)
            }
        )

        windowManager = manager
        screenMonitor = monitor
        self.statusBarController = statusBarController

        manager.syncWithCurrentScreens()
        monitor.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        screenMonitor?.stop()
        windowManager?.closeAll()
    }

    private static func openVideo(onSelect: (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.movie, .video, .mpeg4Movie, .quickTimeMovie]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        onSelect(url)
    }
}
