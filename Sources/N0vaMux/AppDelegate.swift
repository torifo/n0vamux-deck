import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowManager: WallpaperWindowManager?
    private var screenMonitor: ScreenTopologyMonitor?
    private var statusBarController: StatusBarController?
    private var wallpaperLibrary: WallpaperLibrary?
    private var remoteWallpaperSource: RemoteWallpaperSource?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let wallpaperLibrary = WallpaperLibrary()
        let remoteWallpaperSource = RemoteWallpaperSource()
        var configuration = AppConfiguration.parse(arguments: CommandLine.arguments)
        if configuration.videoURL == nil {
            configuration.videoURL = wallpaperLibrary.items().first?.url
        }
        let manager = WallpaperWindowManager(configuration: configuration)
        let monitor = ScreenTopologyMonitor { [weak manager] in
            manager?.syncWithCurrentScreens()
        }
        let statusBarController = StatusBarController(
            wallpapers: wallpaperLibrary.items(),
            remoteWallpapers: [],
            initialScalingMode: configuration.scalingMode,
            onSelectWallpaper: { [weak manager] item in
                manager?.setVideoURL(item.url)
            },
            onSelectRemoteWallpaper: { [weak manager, weak wallpaperLibrary, weak remoteWallpaperSource, weak statusBarController] item in
                statusBarController?.setRemoteDownloadState(title: item.title)
                Task { @MainActor in
                    guard let wallpaperLibrary, let remoteWallpaperSource else {
                        return
                    }
                    do {
                        let url = try await remoteWallpaperSource.download(item, to: wallpaperLibrary.remoteDownloadDirectory())
                        manager?.setVideoURL(url)
                        statusBarController?.setWallpapers(wallpaperLibrary.items())
                        statusBarController?.clearRemoteDownloadState()
                    } catch {
                        statusBarController?.setRemoteDownloadError(title: item.title)
                    }
                }
            },
            onOpenVideo: { [weak manager] in
                Self.openVideo { url in
                    manager?.setVideoURL(url)
                }
            },
            onImportVideos: { [weak manager, weak wallpaperLibrary, weak statusBarController] in
                Self.importVideos { urls in
                    guard let wallpaperLibrary else {
                        return
                    }
                    let items = (try? wallpaperLibrary.importVideos(from: urls)) ?? wallpaperLibrary.items()
                    statusBarController?.setWallpapers(items)
                    if let firstItem = items.first {
                        manager?.setVideoURL(firstItem.url)
                    }
                }
            },
            onOpenWallpaperFolder: { [weak wallpaperLibrary] in
                wallpaperLibrary?.openPrimaryDirectory()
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
        self.wallpaperLibrary = wallpaperLibrary
        self.remoteWallpaperSource = remoteWallpaperSource

        manager.syncWithCurrentScreens()
        monitor.start()

        Task { @MainActor [weak remoteWallpaperSource, weak statusBarController] in
            do {
                let items = try await remoteWallpaperSource?.catalog() ?? []
                statusBarController?.setRemoteWallpapers(items)
            } catch {
                statusBarController?.setRemoteCatalogError()
            }
        }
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

    private static func importVideos(onSelect: ([URL]) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.movie, .video, .mpeg4Movie, .quickTimeMovie]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        guard panel.runModal() == .OK else {
            return
        }

        onSelect(panel.urls)
    }
}
