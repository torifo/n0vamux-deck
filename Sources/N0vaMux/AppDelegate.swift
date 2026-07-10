import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let shuffleRotationInterval: TimeInterval = 10 * 60

    private var windowManager: WallpaperWindowManager?
    private var screenMonitor: ScreenTopologyMonitor?
    private var statusBarController: StatusBarController?
    private var wallpaperLibrary: WallpaperLibrary?
    private var remoteWallpaperSource: RemoteWallpaperSource?
    private var sleepPreventionController: SleepPreventionController?
    private var screenSaverModeController: ScreenSaverModeController?
    private var globalShortcutController: GlobalShortcutController?
    private var positionPanelController: WallpaperPositionPanelController?
    private var shuffleRotationTimer: Timer?
    private let settings = AppSettings()
    private let lockScreenPosterExporter = LockScreenPosterExporter()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let wallpaperLibrary = WallpaperLibrary()
        let remoteWallpaperSource = RemoteWallpaperSource(titleLanguage: settings.titleLanguage)
        var configuration = AppConfiguration.parse(arguments: CommandLine.arguments)
        configuration.scalingMode = settings.scalingMode
        configuration.cropOffset = settings.wallpaperCropOffset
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
            initialCropOffset: configuration.cropOffset,
            favoriteCustomTitles: settings.favoriteCustomTitles,
            wallpaperCustomTitles: settings.wallpaperCustomTitles,
            remoteDownloadDirectory: wallpaperLibrary.remoteDownloadDirectory(),
            globalVideoURL: settings.globalVideoURL,
            displayVideoURLs: currentDisplayVideoURLsByScreenNumber(),
            selectedShuffleChoiceIDs: settings.selectedShuffleChoiceIDs,
            favoriteChoiceIDs: settings.favoriteChoiceIDs,
            enabledGames: settings.enabledGames,
            titleLanguage: settings.titleLanguage,
            launchAtLoginEnabled: LoginItemController.isEnabled,
            preventDisplaySleepOnPowerEnabled: settings.preventDisplaySleepOnPower,
            autoLockScreenPosterEnabled: settings.autoLockScreenPoster,
            screenSaverModeEnabled: settings.screenSaverMode,
            onSelectWallpaper: { [weak self, weak manager] item, screenNumber in
                self?.stopShuffleRotation()
                manager?.setVideoURL(item.url, for: screenNumber)
                self?.saveVideoURL(item.url, for: screenNumber)
            },
            onSelectRemoteWallpaper: { [weak self] item, screenNumber in
                self?.stopShuffleRotation()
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
                    self?.stopShuffleRotation()
                    manager?.setVideoURL(url)
                    self?.settings.globalVideoURL = url
                    self?.settings.clearAllDisplayVideoURLs()
                    self?.refreshCurrentWallpaperHighlights()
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
                        self?.stopShuffleRotation()
                        manager?.setVideoURL(firstItem.url)
                        self?.settings.globalVideoURL = firstItem.url
                        self?.settings.clearAllDisplayVideoURLs()
                        self?.refreshCurrentWallpaperHighlights()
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
            onSetCropOffset: { [weak self, weak manager] offset in
                self?.settings.wallpaperCropOffset = offset
                manager?.setCropOffset(offset)
            },
            onOpenPositionAdjuster: { [weak self] in
                self?.openPositionAdjuster()
            },
            onUpdateFavoriteCustomTitles: { [weak self] titles in
                self?.settings.favoriteCustomTitles = titles
            },
            onUpdateWallpaperCustomTitles: { [weak self] titles in
                self?.settings.wallpaperCustomTitles = titles
            },
            onToggleLaunchAtLogin: { [weak self] in
                self?.toggleLaunchAtLogin()
            },
            onTogglePreventDisplaySleepOnPower: { [weak self] in
                self?.togglePreventDisplaySleepOnPower()
            },
            onToggleAutoLockScreenPoster: { [weak self] in
                self?.toggleAutoLockScreenPoster()
            },
            onToggleScreenSaverMode: { [weak self] in
                self?.toggleScreenSaverMode()
            },
            onStartScreenSaverNow: { [weak self] in
                self?.startScreenSaverNow()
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
                self?.refreshCurrentWallpaperHighlights()
            }
        )
        let sleepPreventionController = SleepPreventionController(isEnabled: settings.preventDisplaySleepOnPower)
        let screenSaverModeController = ScreenSaverModeController(
            isEnabled: settings.screenSaverMode,
            currentConfigurations: { [weak manager] in
                manager?.currentScreenConfigurations() ?? []
            }
        )
        let globalShortcutController = GlobalShortcutController { [weak self] in
            self?.startScreenSaverNow()
        }
        let monitor = ScreenTopologyMonitor { [weak self, weak manager, weak statusBarController] in
            guard let manager else {
                return
            }
            manager.syncWithCurrentScreens()
            // Reapply saved per-display wallpapers so a reattached monitor
            // gets its own wallpaper back instead of the global one.
            self?.applyDisplaySettings(to: manager)
            self?.refreshCurrentWallpaperHighlights()
            statusBarController?.refreshDisplays()
        }

        windowManager = manager
        screenMonitor = monitor
        self.statusBarController = statusBarController
        self.wallpaperLibrary = wallpaperLibrary
        self.remoteWallpaperSource = remoteWallpaperSource
        self.sleepPreventionController = sleepPreventionController
        self.screenSaverModeController = screenSaverModeController
        self.globalShortcutController = globalShortcutController

        applyDisplaySettings(to: manager)
        manager.syncWithCurrentScreens()
        monitor.start()
        sleepPreventionController.startMonitoring()
        screenSaverModeController.startMonitoring()
        globalShortcutController.start()
        refreshRemoteCatalog()
        applyAutoLockScreenPosterIfEnabled()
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
        globalShortcutController?.stop()
        screenSaverModeController?.stop()
        sleepPreventionController?.stop()
        screenMonitor?.stop()
        windowManager?.closeAll()
        restoreOriginalDesktopPictures()
    }

    private func startScreenSaverNow() {
        screenSaverModeController?.presentNow()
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
        var statusTitle = item.title
        if let sizeBytes = item.sizeBytes {
            let formatted = ByteCountFormatter.string(fromByteCount: Int64(sizeBytes), countStyle: .file)
            statusTitle += " (\(formatted))"
        }
        statusBarController?.setRemoteDownloadState(title: statusTitle)
        Task { @MainActor [weak self] in
            guard
                let self,
                let wallpaperLibrary,
                let remoteWallpaperSource
            else {
                return
            }

            do {
                let progressTitle = statusTitle
                let url = try await remoteWallpaperSource.download(
                    item,
                    to: wallpaperLibrary.remoteDownloadDirectory(),
                    onProgress: { fraction in
                        Task { @MainActor [weak self] in
                            self?.statusBarController?.setRemoteDownloadProgress(title: progressTitle, fraction: fraction)
                        }
                    }
                )
                windowManager?.setVideoURL(url, for: screenNumber)
                saveVideoURL(url, for: screenNumber)
                statusBarController?.setWallpapers(wallpaperLibrary.items())
                statusBarController?.clearRemoteDownloadState()
            } catch {
                NSLog("N0vaMux: download failed for %@ (%@): %@", item.id, item.title, String(describing: error))
                statusBarController?.setRemoteDownloadError(title: item.title)
            }
        }
    }

    private func shuffleWallpapers(_ choices: [WallpaperChoice], for screenNumber: NSNumber?) {
        scheduleShuffleRotation(choices, for: screenNumber)
        applyShuffledWallpaper(choices, for: screenNumber)
    }

    private func applyShuffledWallpaper(_ choices: [WallpaperChoice], for screenNumber: NSNumber?) {
        if screenNumber == nil {
            shuffleWallpapersPerDisplay(choices)
            return
        }

        guard let choice = choices.randomElement() else {
            return
        }

        apply(choice, to: screenNumber)
    }

    private func scheduleShuffleRotation(_ choices: [WallpaperChoice], for screenNumber: NSNumber?) {
        shuffleRotationTimer?.invalidate()
        let timer = Timer(timeInterval: Self.shuffleRotationInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.applyShuffledWallpaper(choices, for: screenNumber)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        shuffleRotationTimer = timer
    }

    private func stopShuffleRotation() {
        shuffleRotationTimer?.invalidate()
        shuffleRotationTimer = nil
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
        defer {
            refreshCurrentWallpaperHighlights()
            // Keep the lock screen poster in sync with wallpaper changes.
            applyAutoLockScreenPosterIfEnabled()
        }

        guard let screenNumber else {
            settings.globalVideoURL = videoURL
            settings.clearAllDisplayVideoURLs()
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
        refreshCurrentWallpaperHighlights()
    }

    private func refreshCurrentWallpaperHighlights() {
        statusBarController?.setCurrentWallpaperURLs(
            globalVideoURL: settings.globalVideoURL,
            displayVideoURLs: currentDisplayVideoURLsByScreenNumber()
        )
    }

    private func currentDisplayVideoURLsByScreenNumber() -> [NSNumber: URL] {
        var urls: [NSNumber: URL] = [:]
        let displayURLs = settings.displayVideoURLs()
        for screen in NSScreen.screens {
            guard
                let screenNumber = DisplayIdentity.screenNumber(for: screen),
                let displayKey = DisplayIdentity.key(for: screen),
                let url = displayURLs[displayKey]
            else {
                continue
            }
            urls[screenNumber] = url
        }
        return urls
    }

    private func toggleLaunchAtLogin() {
        do {
            try LoginItemController.setEnabled(!LoginItemController.isEnabled)
            statusBarController?.setLaunchAtLoginEnabled(LoginItemController.isEnabled)
        } catch {
            NSSound.beep()
        }
    }

    private func toggleAutoLockScreenPoster() {
        let isEnabled = !settings.autoLockScreenPoster
        settings.autoLockScreenPoster = isEnabled
        statusBarController?.setAutoLockScreenPosterEnabled(isEnabled)
        if isEnabled {
            setLockScreenPoster()
        }
    }

    private func applyAutoLockScreenPosterIfEnabled() {
        guard settings.autoLockScreenPoster else {
            return
        }
        setLockScreenPoster()
    }

    private func openPositionAdjuster() {
        if positionPanelController == nil {
            positionPanelController = WallpaperPositionPanelController { [weak self] offset in
                self?.settings.wallpaperCropOffset = offset
                self?.windowManager?.setCropOffset(offset)
                self?.statusBarController?.setCropOffset(offset)
            }
        }
        positionPanelController?.show(currentOffset: settings.wallpaperCropOffset, language: settings.titleLanguage)
    }

    private func toggleScreenSaverMode() {
        let isEnabled = !settings.screenSaverMode
        settings.screenSaverMode = isEnabled
        screenSaverModeController?.isEnabled = isEnabled
        statusBarController?.setScreenSaverModeEnabled(isEnabled)
    }

    private func togglePreventDisplaySleepOnPower() {
        let isEnabled = !settings.preventDisplaySleepOnPower
        settings.preventDisplaySleepOnPower = isEnabled
        sleepPreventionController?.isEnabled = isEnabled
        statusBarController?.setPreventDisplaySleepOnPowerEnabled(isEnabled)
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
