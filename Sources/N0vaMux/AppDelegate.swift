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
        let remoteWallpaperSource = RemoteWallpaperSource(titleLanguage: settings.titleLanguage)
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
            enabledGames: settings.enabledGames,
            titleLanguage: settings.titleLanguage,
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
            onSetTitleLanguage: { [weak self] language in
                self?.setTitleLanguage(language)
            },
            onUpdateSelectedShuffleChoices: { [weak self] choiceIDs in
                self?.settings.selectedShuffleChoiceIDs = choiceIDs
            },
            onUpdateFavoriteChoices: { [weak self] choiceIDs in
                self?.settings.favoriteChoiceIDs = choiceIDs
            },
            onUpdateEnabledGames: { [weak self] games in
                self?.settings.enabledGames = games
            },
            onResync: { [weak self, weak manager] in
                guard let manager else {
                    return
                }
                manager.syncWithCurrentScreens(rebuild: true)
                self?.applyDisplaySettings(to: manager)
            }
        )
        let monitor = ScreenTopologyMonitor { [weak self, weak manager, weak statusBarController] in
            guard let manager else {
                return
            }
            manager.syncWithCurrentScreens()
            // Reapply saved per-display wallpapers so a reattached monitor
            // gets its own wallpaper back instead of the global one.
            self?.applyDisplaySettings(to: manager)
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
        Task { @MainActor [weak self, weak statusBarController] in
            do {
                let items = try await self?.remoteWallpaperSource?.catalog() ?? []
                statusBarController?.setRemoteWallpapers(items)
            } catch {
                statusBarController?.setRemoteCatalogError()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        screenMonitor?.stop()
        windowManager?.closeAll()
        restoreOriginalDesktopPictures()
    }

    /// Puts back the macOS desktop pictures that Set Lock Screen Poster
    /// replaced, so quitting the app returns the desktop to its prior state.
    private func restoreOriginalDesktopPictures() {
        let savedPaths = settings.originalDesktopImagePaths
        guard !savedPaths.isEmpty else {
            return
        }

        for screen in NSScreen.screens {
            guard
                let displayKey = DisplayIdentity.key(for: screen),
                let path = savedPaths[displayKey],
                FileManager.default.fileExists(atPath: path)
            else {
                continue
            }

            try? NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: screen, options: [:])
        }

        settings.originalDesktopImagePaths = [:]
    }

    /// Remembers the current desktop picture per display, unless it is one of
    /// our own generated posters (which would overwrite the real original).
    private func saveOriginalDesktopPictures() {
        var savedPaths = settings.originalDesktopImagePaths

        for screen in NSScreen.screens {
            guard
                let displayKey = DisplayIdentity.key(for: screen),
                savedPaths[displayKey] == nil,
                let currentURL = NSWorkspace.shared.desktopImageURL(for: screen),
                !currentURL.path.contains("N0vaMux Deck/Lock Screen Posters")
            else {
                continue
            }

            savedPaths[displayKey] = currentURL.path
        }

        settings.originalDesktopImagePaths = savedPaths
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
        saveOriginalDesktopPictures()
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

    private func setTitleLanguage(_ language: WallpaperTitleLanguage) {
        settings.titleLanguage = language
        remoteWallpaperSource = RemoteWallpaperSource(titleLanguage: language)
        refreshRemoteCatalog()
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
