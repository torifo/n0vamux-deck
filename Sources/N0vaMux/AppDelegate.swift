import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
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
    private var shuffleAssignments: [String: String] = [:]
    private var lastProfileKey: String?
    private var didRestoreLaunchShuffleMode = false
    private let settings = AppSettings()
    private let lockScreenPosterExporter = LockScreenPosterExporter()
    private var playbackHealthObserver: NSObjectProtocol?
    /// Wallpaper views (desktop or screensaver) currently stuck on a still frame.
    private var degradedPlaybackViewIDs: Set<UUID> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        settings.activeProfile = currentProfileKey()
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
            screenSaverIdleSeconds: settings.screenSaverIdleSeconds,
            shuffleIntervalSeconds: settings.shuffleIntervalSeconds,
            onSelectWallpaper: { [weak self, weak manager] item, screenNumber in
                self?.userPickedFixedWallpaper(for: screenNumber)
                manager?.setVideoURL(item.url, for: screenNumber)
                self?.saveVideoURL(item.url, for: screenNumber)
            },
            onSelectRemoteWallpaper: { [weak self] item, screenNumber in
                self?.userPickedFixedWallpaper(for: screenNumber)
                self?.selectRemoteWallpaper(item, for: screenNumber)
            },
            onClearDisplayWallpaper: { [weak self, weak manager] screenNumber in
                manager?.clearConfiguration(for: screenNumber)
                self?.clearDisplaySetting(for: screenNumber)
            },
            onShuffleWallpapers: { [weak self] choices, screenNumber, sourceKey in
                self?.shuffleWallpapers(choices, for: screenNumber, sourceKey: sourceKey)
            },
            onToggleWallpaperMode: { [weak self] in
                self?.toggleWallpaperMode()
            },
            onRequestScope: { [weak self] isAll in
                self?.requestScope(isAll)
            },
            onSetShuffleInterval: { [weak self] seconds in
                self?.setShuffleInterval(seconds)
            },
            onOpenVideo: { [weak self, weak manager] in
                Self.openVideo { url in
                    self?.userPickedFixedWallpaper(for: nil)
                    manager?.setVideoURL(url)
                    self?.settings.globalVideoURL = url
                    self?.settings.wallpaperScopeIsAll = true
                    self?.statusBarController?.setScopeIsAll(true)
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
                        self?.userPickedFixedWallpaper(for: nil)
                        manager?.setVideoURL(firstItem.url)
                        self?.settings.globalVideoURL = firstItem.url
                        self?.settings.wallpaperScopeIsAll = true
                        self?.statusBarController?.setScopeIsAll(true)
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
            onSetScalingMode: { [weak self, weak manager] scalingMode, screenNumber in
                self?.applyScalingMode(scalingMode, for: screenNumber, manager: manager)
            },
            onSetCropOffset: { [weak self] offset, screenNumber in
                self?.applyCropOffset(offset, for: screenNumber)
            },
            onOpenPositionAdjuster: { [weak self] contextScreenNumber in
                self?.openPositionAdjuster(preselecting: contextScreenNumber)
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
            onSetScreenSaverDelay: { [weak self] seconds in
                self?.settings.screenSaverIdleSeconds = seconds
                self?.screenSaverModeController?.idleThreshold = seconds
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
        screenSaverModeController.idleThreshold = settings.screenSaverIdleSeconds
        let globalShortcutController = GlobalShortcutController { [weak self] in
            self?.startScreenSaverNow()
        }
        let monitor = ScreenTopologyMonitor { [weak self, weak manager, weak statusBarController] in
            guard let manager else {
                return
            }
            manager.syncWithCurrentScreens()
            self?.handleTopologyChange(manager)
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
        observePlaybackHealth()

        statusBarController.setScopeIsAll(settings.wallpaperScopeIsAll)
        applyDisplaySettings(to: manager)
        manager.syncWithCurrentScreens()
        monitor.start()
        lastProfileKey = currentProfileKey()
        sleepPreventionController.startMonitoring()
        screenSaverModeController.startMonitoring()
        globalShortcutController.start()
        refreshRemoteCatalog()
        // Leftover saved originals mean the last session never terminated
        // cleanly (crash / forced reboot); put the real desktop pictures back
        // before fresh posters overwrite what "original" means.
        restoreOriginalDesktopPictures()
        applyAutoLockScreenPosterIfEnabled()
    }

    private func refreshRemoteCatalog() {
        statusBarController?.setRemoteCatalogLoading()
        Task { @MainActor [weak self, weak statusBarController] in
            do {
                let items = try await self?.remoteWallpaperSource?.catalog() ?? []
                statusBarController?.setRemoteWallpapers(items)
                // Restore a remembered shuffle mode once the full catalog is
                // available (local-only shuffles right at launch would be thin).
                if let self, !self.didRestoreLaunchShuffleMode {
                    self.didRestoreLaunchShuffleMode = true
                    self.restoreProfileMode()
                }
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

    private func observePlaybackHealth() {
        playbackHealthObserver = NotificationCenter.default.addObserver(
            forName: WallpaperPlaybackHealth.didChange,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard
                let viewID = notification.userInfo?[WallpaperPlaybackHealth.viewIDKey] as? UUID,
                let degraded = notification.userInfo?[WallpaperPlaybackHealth.degradedKey] as? Bool
            else {
                return
            }
            Task { @MainActor [weak self] in
                self?.updatePlaybackHealth(viewID: viewID, degraded: degraded)
            }
        }
    }

    /// The menu bar warning stays up while any wallpaper is on a still frame.
    /// A resync closes those views, which withdraws their warnings.
    private func updatePlaybackHealth(viewID: UUID, degraded: Bool) {
        if degraded {
            degradedPlaybackViewIDs.insert(viewID)
        } else {
            degradedPlaybackViewIDs.remove(viewID)
        }
        statusBarController?.setPlaybackDegraded(!degradedPlaybackViewIDs.isEmpty)
    }

    /// Puts back the macOS desktop pictures that Set Lock Screen Poster
    /// replaced, so quitting the app returns the desktop to its prior state.
    private func restoreOriginalDesktopPictures() {
        var savedPaths = settings.originalDesktopImagePaths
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

            do {
                try NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: screen, options: [:])
                savedPaths.removeValue(forKey: displayKey)
            } catch {
                NSLog("N0vaMux: failed to restore desktop picture for %@: %@", displayKey, String(describing: error))
            }
        }

        // Keep entries that could not be restored (display disconnected,
        // restore failed) so a later launch or quit can retry them.
        settings.originalDesktopImagePaths = savedPaths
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

    // MARK: - Shuffle assignments
    //
    // Shuffle state is a set of assignments: either one "global" entry, or
    // per-display entries keyed by the stable display key. All assignments
    // rotate on one shared timer, so "shuffle only this display" and
    // "shuffle everything" coexist in a single model.

    private static let globalShuffleKey = "global"

    private func shuffleWallpapers(_ choices: [WallpaperChoice], for screenNumber: NSNumber?, sourceKey: String) {
        if screenNumber == nil {
            shuffleAssignments = [Self.globalShuffleKey: sourceKey]
        } else if let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber!) {
            demoteGlobalAssignmentToPerDisplay(excluding: nil)
            shuffleAssignments[displayKey] = sourceKey
        } else {
            return
        }

        applyShuffledWallpaper(choices, for: screenNumber)
        rescheduleShuffleTimer()
        persistShuffleState()
        statusBarController?.setShuffleRotationActive(true)
    }

    /// A global shuffle covers every display; when one display leaves the
    /// pool (its own shuffle source, or a fixed pick), the global entry is
    /// split into per-display entries so the others keep rotating.
    private func demoteGlobalAssignmentToPerDisplay(excluding excludedDisplayKey: String?) {
        guard let globalSource = shuffleAssignments.removeValue(forKey: Self.globalShuffleKey) else {
            return
        }
        for screen in NSScreen.screens {
            guard
                let displayKey = DisplayIdentity.key(for: screen),
                displayKey != excludedDisplayKey
            else {
                continue
            }
            shuffleAssignments[displayKey] = globalSource
        }
    }

    /// Switches between "all displays" and "per display" scope from the menu.
    /// To per-display: seed each display's current wallpaper as its own
    /// Both the global wallpaper and per-display overrides stay in storage at
    /// all times; switching scope just re-applies the requested one, so each
    /// side's previous setup is restored non-destructively.
    private func requestScope(_ isAll: Bool) {
        guard settings.wallpaperScopeIsAll != isAll else {
            return
        }
        settings.wallpaperScopeIsAll = isAll
        statusBarController?.setScopeIsAll(isAll)
        applyCurrentScope()
    }

    private func applyCurrentScope() {
        guard let manager = windowManager else {
            return
        }

        if settings.wallpaperScopeIsAll {
            if let url = existingURL(settings.globalVideoURL) {
                manager.setVideoURL(url)
            }
        } else {
            // Per display: apply saved overrides; screens without one keep the
            // global wallpaper as a fallback.
            if let url = existingURL(settings.globalVideoURL) {
                manager.setVideoURL(url)
            }
            applyDisplaySettings(to: manager)
        }
        refreshCurrentWallpaperHighlights()
    }

    /// Switches between fixed and shuffle mode from the menu's mode line.
    /// Entering shuffle restores the profile's last shuffle setup (or all).
    private func toggleWallpaperMode() {
        if !shuffleAssignments.isEmpty {
            userPickedFixedWallpaper(for: nil)
            return
        }

        let spec = settings.lastShuffleSpec(forProfile: currentProfileKey()) ?? "shuffle:all"
        applyShuffleSpec(spec)
    }

    /// A deliberate fixed selection. Global picks stop everything; a pick on
    /// one display removes only that display from the rotation.
    private func userPickedFixedWallpaper(for screenNumber: NSNumber?) {
        if let screenNumber, let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber) {
            demoteGlobalAssignmentToPerDisplay(excluding: displayKey)
            shuffleAssignments.removeValue(forKey: displayKey)
        } else {
            shuffleAssignments.removeAll()
        }
        rescheduleShuffleTimer()
        persistShuffleState()
    }

    /// "solo" = built-in display only, "multi" = external displays attached.
    private func currentProfileKey() -> String {
        NSScreen.screens.count > 1 ? "multi" : "solo"
    }

    /// Encodes assignments to the profile store: "fixed", "shuffle:<src>", or
    /// "perdisplay:<displayKey>=<src>|...".
    private func persistShuffleState() {
        let profile = currentProfileKey()
        let spec: String
        if shuffleAssignments.isEmpty {
            spec = "fixed"
        } else if let globalSource = shuffleAssignments[Self.globalShuffleKey], shuffleAssignments.count == 1 {
            spec = "shuffle:\(globalSource)"
        } else {
            let pairs = shuffleAssignments
                .filter { $0.key != Self.globalShuffleKey }
                .map { "\($0.key)=\($0.value)" }
                .sorted()
            spec = "perdisplay:" + pairs.joined(separator: "|")
        }

        settings.setWallpaperMode(spec, forProfile: profile)
        if spec != "fixed" {
            settings.setLastShuffleSpec(spec, forProfile: profile)
        }
        statusBarController?.setShuffleRotationActive(!shuffleAssignments.isEmpty)
    }

    /// Decodes a spec, replaces the assignments, applies an immediate shuffle
    /// for each entry, and restarts the timer.
    private func applyShuffleSpec(_ spec: String) {
        shuffleAssignments.removeAll()

        if spec.hasPrefix("shuffle:") {
            shuffleAssignments[Self.globalShuffleKey] = String(spec.dropFirst("shuffle:".count))
        } else if spec.hasPrefix("perdisplay:") {
            for pair in spec.dropFirst("perdisplay:".count).split(separator: "|") {
                let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
                guard parts.count == 2 else {
                    continue
                }
                shuffleAssignments[parts[0]] = parts[1]
            }
        }

        shuffleTick()
        rescheduleShuffleTimer()
        persistShuffleState()
    }

    /// Softly restores the wallpaper mode remembered for the new display
    /// profile whenever displays are attached/detached. Fixed wallpapers are
    /// already restored by applyDisplaySettings; this only manages shuffle.
    /// Reacts to display attach/detach. When the profile flips (solo⇄multi)
    /// the whole wallpaper world switches with it: that profile's global
    /// wallpaper, per-display overrides, scope, and fixed/shuffle mode are
    /// restored. Within the same profile it just re-applies saved per-display
    /// settings for reattached monitors.
    private func handleTopologyChange(_ manager: WallpaperWindowManager) {
        let profile = currentProfileKey()
        if profile != lastProfileKey {
            lastProfileKey = profile
            settings.activeProfile = profile
            statusBarController?.setScopeIsAll(settings.wallpaperScopeIsAll)
            applyCurrentScope()
            restoreProfileMode()
        } else {
            applyDisplaySettings(to: manager)
        }
        refreshCurrentWallpaperHighlights()
    }

    private func restoreProfileMode() {
        let mode = settings.wallpaperMode(forProfile: currentProfileKey())
        guard let mode, mode != "fixed" else {
            shuffleAssignments.removeAll()
            rescheduleShuffleTimer()
            statusBarController?.setShuffleRotationActive(false)
            return
        }
        applyShuffleSpec(mode)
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

    private func rescheduleShuffleTimer() {
        shuffleRotationTimer?.invalidate()
        shuffleRotationTimer = nil

        guard !shuffleAssignments.isEmpty else {
            statusBarController?.setShuffleRotationActive(false)
            return
        }

        let timer = Timer(timeInterval: settings.shuffleIntervalSeconds, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.shuffleTick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        shuffleRotationTimer = timer
    }

    /// One rotation step: apply every assignment against the current pools.
    private func shuffleTick() {
        for (target, sourceKey) in shuffleAssignments {
            guard
                let choices = statusBarController?.shuffleChoices(forSourceKey: sourceKey),
                !choices.isEmpty
            else {
                continue
            }

            if target == Self.globalShuffleKey {
                shuffleWallpapersPerDisplay(choices)
            } else if let screenNumber = Self.screenNumber(forDisplayKey: target) {
                applyShuffledWallpaper(choices, for: screenNumber)
            }
        }
    }

    private static func screenNumber(forDisplayKey displayKey: String) -> NSNumber? {
        for screen in NSScreen.screens where DisplayIdentity.key(for: screen) == displayKey {
            return DisplayIdentity.screenNumber(for: screen)
        }
        return nil
    }

    func setShuffleInterval(_ seconds: TimeInterval) {
        settings.shuffleIntervalSeconds = seconds
        rescheduleShuffleTimer()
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
        let cropOffsets = settings.displayCropOffsets
        let scalingModes = settings.displayScalingModes
        let applyVideoOverrides = !settings.wallpaperScopeIsAll
        for screen in NSScreen.screens {
            guard
                let screenNumber = DisplayIdentity.screenNumber(for: screen),
                let displayKey = DisplayIdentity.key(for: screen)
            else {
                continue
            }

            if applyVideoOverrides, let videoURL = existingURL(settings.videoURL(forDisplayKey: displayKey)) {
                manager.setVideoURL(videoURL, for: screenNumber)
            }
            if let offset = cropOffsets[displayKey] {
                manager.setCropOffset(offset, for: screenNumber)
            }
            if let mode = scalingModes[displayKey] {
                manager.setScalingMode(mode, for: screenNumber)
            }
        }
        pushPerDisplayAppearanceToMenu()
    }

    private func saveVideoURL(_ videoURL: URL, for screenNumber: NSNumber?) {
        defer {
            refreshCurrentWallpaperHighlights()
            // Keep the lock screen poster in sync with wallpaper changes.
            applyAutoLockScreenPosterIfEnabled()
        }

        guard let screenNumber else {
            // A global pick switches scope to "all" but keeps per-display
            // overrides in storage so the user can toggle back to them.
            settings.globalVideoURL = videoURL
            settings.wallpaperScopeIsAll = true
            statusBarController?.setScopeIsAll(true)
            return
        }

        // A per-display pick switches scope to "per display".
        settings.wallpaperScopeIsAll = false
        statusBarController?.setScopeIsAll(false)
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

    private func applyScalingMode(_ mode: WallpaperScalingMode, for screenNumber: NSNumber?, manager: WallpaperWindowManager?) {
        if let screenNumber {
            if let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber) {
                var modes = settings.displayScalingModes
                modes[displayKey] = mode
                settings.displayScalingModes = modes
            }
            manager?.setScalingMode(mode, for: screenNumber)
        } else {
            settings.scalingMode = mode
            settings.displayScalingModes = [:]
            manager?.setScalingMode(mode)
        }
        pushPerDisplayAppearanceToMenu()
    }

    /// Mirrors persisted per-display appearance into the menu (check states).
    private func pushPerDisplayAppearanceToMenu() {
        var scalingModes: [NSNumber: WallpaperScalingMode] = [:]
        var cropOffsets: [NSNumber: CGPoint] = [:]
        let savedModes = settings.displayScalingModes
        let savedOffsets = settings.displayCropOffsets
        for screen in NSScreen.screens {
            guard
                let screenNumber = DisplayIdentity.screenNumber(for: screen),
                let displayKey = DisplayIdentity.key(for: screen)
            else {
                continue
            }
            if let mode = savedModes[displayKey] {
                scalingModes[screenNumber] = mode
            }
            if let offset = savedOffsets[displayKey] {
                cropOffsets[screenNumber] = offset
            }
        }
        statusBarController?.setPerDisplayAppearance(scalingModes: scalingModes, cropOffsets: cropOffsets)
    }

    private func openPositionAdjuster(preselecting contextScreenNumber: NSNumber?) {
        if positionPanelController == nil {
            positionPanelController = WallpaperPositionPanelController { [weak self] screenNumber, offset in
                self?.applyCropOffset(offset, for: screenNumber)
            }
        }

        var targets: [WallpaperPositionPanelController.Target] = []
        for (index, screen) in NSScreen.screens.enumerated() {
            guard let screenNumber = DisplayIdentity.screenNumber(for: screen) else {
                continue
            }
            let size = "\(Int(screen.frame.width))x\(Int(screen.frame.height))"
            let displayKey = DisplayIdentity.key(for: screen)
            let offset = displayKey.flatMap { settings.displayCropOffsets[$0] } ?? settings.wallpaperCropOffset
            targets.append(.init(
                title: "\(screen == NSScreen.main ? "Main " : "")Display \(index + 1) (\(size))",
                screenNumber: screenNumber,
                currentOffset: offset
            ))
        }

        positionPanelController?.show(
            globalOffset: settings.wallpaperCropOffset,
            targets: targets,
            language: settings.titleLanguage,
            preselecting: contextScreenNumber
        )
    }

    private func applyCropOffset(_ offset: CGPoint, for screenNumber: NSNumber?) {
        if let screenNumber {
            if let displayKey = DisplayIdentity.key(forScreenNumber: screenNumber) {
                var offsets = settings.displayCropOffsets
                offsets[displayKey] = offset
                settings.displayCropOffsets = offsets
            }
            windowManager?.setCropOffset(offset, for: screenNumber)
        } else {
            settings.wallpaperCropOffset = offset
            settings.displayCropOffsets = [:]
            windowManager?.setCropOffset(offset)
            statusBarController?.setCropOffset(offset)
        }
        pushPerDisplayAppearanceToMenu()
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
