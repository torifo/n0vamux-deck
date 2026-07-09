import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowManager: WallpaperWindowManager?
    private var screenMonitor: ScreenTopologyMonitor?
    private var statusBarController: StatusBarController?
    private var wallpaperLibrary: WallpaperLibrary?
    private var remoteWallpaperSource: RemoteWallpaperSource?
    private let settings = AppSettings()
    private let lockScreenPosterExporter = LockScreenPosterExporter()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let wallpaperLibrary = WallpaperLibrary()
        let remoteWallpaperSource = RemoteWallpaperSource()
        var configuration = AppConfiguration.parse(arguments: CommandLine.arguments)
        configuration.scalingMode = settings.scalingMode
        if configuration.videoURL == nil {
            configuration.videoURL = existingURL(settings.globalVideoURL)
        }
        if configuration.videoURL == nil {
            configuration.videoURL = wallpaperLibrary.items().first?.url
        }
        let manager = WallpaperWindowManager(configuration: configuration)
        let statusBarController = StatusBarController(
            wallpapers: wallpaperLibrary.items(),
            remoteWallpapers: [],
            initialScalingMode: configuration.scalingMode,
            selectedShuffleChoiceIDs: settings.selectedShuffleChoiceIDs,
            favoriteChoiceIDs: settings.favoriteChoiceIDs,
            launchAtLoginEnabled: LoginItemController.isEnabled,
            onSelectWallpaper: { [weak self, weak manager] item, screenNumber in
                manager?.setVideoURL(item.url, for: screenNumber)
                self?.saveVideoURL(item.url, for: screenNumber)
            },
            onSelectRemoteWallpaper: { [weak self] item, screenNumber in
                self?.selectRemoteWallpaper(item, for: screenNumber)
            },
            onClearDisplayWallpaper: { [weak self, weak manager] screenNumber in
                manager?.clearConfiguration(for: screenNumber)
                self?.clearDisplaySetting(for: screenNumber)
            },
            onShuffleWallpapers: { [weak self] choices, screenNumber in
                self?.shuffleWallpapers(choices, for: screenNumber)
            },
            onOpenVideo: { [weak self, weak manager] in
                Self.openVideo { url in
                    manager?.setVideoURL(url)
                    self?.settings.globalVideoURL = url
                }
            },
            onImportVideos: { [weak self, weak manager, weak wallpaperLibrary, weak statusBarController] in
                Self.importVideos { urls in
                    guard let wallpaperLibrary else {
                        return
                    }
                    let items = (try? wallpaperLibrary.importVideos(from: urls)) ?? wallpaperLibrary.items()
                    statusBarController?.setWallpapers(items)
                    if let firstItem = items.first {
                        manager?.setVideoURL(firstItem.url)
                        self?.settings.globalVideoURL = firstItem.url
                    }
                }
            },
            onOpenWallpaperFolder: { [weak wallpaperLibrary] in
                wallpaperLibrary?.openPrimaryDirectory()
            },
            onSetLockScreenPoster: { [weak self] in
                self?.setLockScreenPoster()
            },
            onRefreshRemoteCatalog: { [weak self] in
                self?.refreshRemoteCatalog()
            },
            onSetScalingMode: { [weak self, weak manager] scalingMode in
                self?.settings.scalingMode = scalingMode
                manager?.setScalingMode(scalingMode)
            },
            onToggleLaunchAtLogin: { [weak self] in
                self?.toggleLaunchAtLogin()
            },
            onUpdateSelectedShuffleChoices: { [weak self] choiceIDs in
                self?.settings.selectedShuffleChoiceIDs = choiceIDs
            },
            onUpdateFavoriteChoices: { [weak self] choiceIDs in
                self?.settings.favoriteChoiceIDs = choiceIDs
            },
            onResync: { [weak manager] in
                manager?.syncWithCurrentScreens(rebuild: true)
            }
        )
        let monitor = ScreenTopologyMonitor { [weak manager, weak statusBarController] in
            manager?.syncWithCurrentScreens()
            statusBarController?.refreshDisplays()
        }

        windowManager = manager
        screenMonitor = monitor
        self.statusBarController = statusBarController
        self.wallpaperLibrary = wallpaperLibrary
        self.remoteWallpaperSource = remoteWallpaperSource

        applyDisplaySettings(to: manager)
        manager.syncWithCurrentScreens()
        monitor.start()
        refreshRemoteCatalog()
    }

    private func refreshRemoteCatalog() {
        statusBarController?.setRemoteCatalogLoading()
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

    private func selectRemoteWallpaper(_ item: RemoteWallpaperItem, for screenNumber: NSNumber?) {
        statusBarController?.setRemoteDownloadState(title: item.title)
        Task { @MainActor [weak self] in
            guard
                let self,
                let wallpaperLibrary,
                let remoteWallpaperSource
            else {
                return
            }

            do {
                let url = try await remoteWallpaperSource.download(item, to: wallpaperLibrary.remoteDownloadDirectory())
                windowManager?.setVideoURL(url, for: screenNumber)
                saveVideoURL(url, for: screenNumber)
                statusBarController?.setWallpapers(wallpaperLibrary.items())
                statusBarController?.clearRemoteDownloadState()
            } catch {
                statusBarController?.setRemoteDownloadError(title: item.title)
            }
        }
    }

    private func shuffleWallpapers(_ choices: [WallpaperChoice], for screenNumber: NSNumber?) {
        if screenNumber == nil {
            shuffleWallpapersPerDisplay(choices)
            return
        }

        guard let choice = choices.randomElement() else {
            return
        }

        apply(choice, to: screenNumber)
    }

    private func shuffleWallpapersPerDisplay(_ choices: [WallpaperChoice]) {
        guard !choices.isEmpty else {
            return
        }

        var remainingChoices = choices.shuffled()
        for screenNumber in windowManager?.activeScreenNumbers() ?? [] {
            if remainingChoices.isEmpty {
                remainingChoices = choices.shuffled()
            }

            apply(remainingChoices.removeFirst(), to: screenNumber)
        }
    }

    private func setLockScreenPoster() {
        let configurations = windowManager?.currentScreenConfigurations() ?? []
        Task { @MainActor [weak self] in
            do {
                try await self?.lockScreenPosterExporter.setLockScreenPosters(using: configurations)
            } catch {
                NSSound.beep()
            }
        }
    }

    private func apply(_ choice: WallpaperChoice, to screenNumber: NSNumber?) {
        switch choice {
        case .local(let item):
            windowManager?.setVideoURL(item.url, for: screenNumber)
            saveVideoURL(item.url, for: screenNumber)
        case .remote(let item):
            selectRemoteWallpaper(item, for: screenNumber)
        }
    }

    private func applyDisplaySettings(to manager: WallpaperWindowManager) {
        for screen in NSScreen.screens {
            guard
                let screenNumber = DisplayIdentity.screenNumber(for: screen),
                let displayKey = DisplayIdentity.key(for: screen),
                let videoURL = existingURL(settings.videoURL(forDisplayKey: displayKey))
            else {
                continue
            }

            manager.setVideoURL(videoURL, for: screenNumber)
        }
    }

    private func saveVideoURL(_ videoURL: URL, for screenNumber: NSNumber?) {
        guard let screenNumber else {
            settings.globalVideoURL = videoURL
            return
        }

        guard let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber) else {
            return
        }
        settings.setVideoURL(videoURL, forDisplayKey: displayKey)
    }

    private func clearDisplaySetting(for screenNumber: NSNumber) {
        guard let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber) else {
            return
        }
        settings.clearVideoURL(forDisplayKey: displayKey)
    }

    private func toggleLaunchAtLogin() {
        do {
            try LoginItemController.setEnabled(!LoginItemController.isEnabled)
            statusBarController?.setLaunchAtLoginEnabled(LoginItemController.isEnabled)
        } catch {
            NSSound.beep()
        }
    }

    private func existingURL(_ url: URL?) -> URL? {
        guard let url, FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return url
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
