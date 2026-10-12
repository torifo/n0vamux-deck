import AppKit

/// Forwards NSMenu open events; StatusBarController isn't an NSObject so it
/// can't be a delegate directly.
@MainActor
final class MenuOpenObserver: NSObject, NSMenuDelegate {
    private let onOpen: (NSMenu) -> Void
    init(onOpen: @escaping (NSMenu) -> Void) {
        self.onOpen = onOpen
    }
    func menuWillOpen(_ menu: NSMenu) {
        onOpen(menu)
    }
}

enum WallpaperChoice: Equatable {
    case local(WallpaperItem)
    case remote(RemoteWallpaperItem)

    var id: String {
        switch self {
        case .local(let item):
            return "local:\(item.url.standardizedFileURL.path)"
        case .remote(let item):
            return "remote:\(item.id)"
        }
    }

    var title: String {
        switch self {
        case .local(let item):
            return item.title
        case .remote(let item):
            return item.title
        }
    }

    var game: WallpaperGame? {
        switch self {
        case .local:
            return nil
        case .remote(let item):
            return item.game
        }
    }
}

private struct DisplayWallpaperSelection {
    let screenNumber: NSNumber
    let choiceID: String
}

private struct DisplayShuffleSelection {
    let screenNumber: NSNumber?
    let source: ShuffleSource
}

private enum ShuffleSource {
    case all
    case selected
    case favorites
    case game(WallpaperGame)
}

private enum MenuText {
    case allDisplaysWallpaper
    case perDisplayWallpapers
    case shuffle
    case favorites
    case displayNames
    case games
    case language
    case refreshCatalog
    case playVideoOnce
    case addVideosToLibrary
    case openWallpaperFolder
    case setLockScreenPoster
    case autoLockScreenPoster
    case screenSaverMode
    case startScreenSaverNow
    case screenSaverDelay
    case resyncDisplays
    case playbackStillFallback
    case quit
    case localVideos
    case loadingCatalog
    case noDisplays
    case useGlobalWallpaper
    case favoriteWallpapers
    case selectedPool
    case noWallpapersAvailable
    case showWallpapersFrom
    case noFavoritesYet
    case manageFavorites
    case editDisplayNames
    case shuffleAll
    case shuffleSelected
    case shuffleFavorites
    case scaling
    case position
    case positionCustom
    case renameFavoritePrompt
    case renameWallpaperPrompt
    case launchAtLogin
    case preventDisplaySleepOnPower
    case mainDisplay
    case display
    case downloading
    case downloadFailed
    case catalogLoadFailed
    case refreshingCatalog
}

@MainActor
final class StatusBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onSelectWallpaper: (WallpaperItem, NSNumber?) -> Void
    private let onSelectRemoteWallpaper: (RemoteWallpaperItem, NSNumber?) -> Void
    private let onClearDisplayWallpaper: (NSNumber) -> Void
    private let onShuffleWallpapers: ([WallpaperChoice], NSNumber?, String) -> Void
    private let onToggleWallpaperMode: () -> Void
    private let onRequestScope: (Bool) -> Void
    private let onSetShuffleInterval: (TimeInterval) -> Void
    private let onOpenVideo: () -> Void
    private let onImportVideos: () -> Void
    private let onOpenWallpaperFolder: () -> Void
    private let onSetLockScreenPoster: () -> Void
    private let onRefreshRemoteCatalog: () -> Void
    private let onSetScalingMode: (WallpaperScalingMode, NSNumber?) -> Void
    private let onSetCropOffset: (CGPoint, NSNumber?) -> Void
    private let onOpenPositionAdjuster: (NSNumber?) -> Void
    private let onUpdateFavoriteCustomTitles: ([String: String]) -> Void
    private let onUpdateWallpaperCustomTitles: ([String: String]) -> Void
    private let onToggleLaunchAtLogin: () -> Void
    private let onTogglePreventDisplaySleepOnPower: () -> Void
    private let onToggleAutoLockScreenPoster: () -> Void
    private let onToggleScreenSaverMode: () -> Void
    private let onStartScreenSaverNow: () -> Void
    private let onSetScreenSaverDelay: (TimeInterval) -> Void
    private let onSetTitleLanguage: (WallpaperTitleLanguage) -> Void
    private let onUpdateSelectedShuffleChoices: (Set<String>) -> Void
    private let onUpdateFavoriteChoices: (Set<String>) -> Void
    private let onUpdateEnabledGames: (Set<WallpaperGame>) -> Void
    private let onResync: () -> Void
    private let wallpapersMenu = NSMenu(title: "Wallpapers")
    private let displaysMenu = NSMenu(title: "Displays")
    private let favoritesMenu = NSMenu(title: "Favorites")
    private let displayNamesMenu = NSMenu(title: "Display Names")
    private let gamesMenu = NSMenu(title: "Games")
    private let languageMenu = NSMenu(title: "Language")
    private var wallpapersMenuItem: NSMenuItem?
    private var modeIndicatorItem: NSMenuItem?
    private var pickerMenuObserver: MenuOpenObserver?
    private var mainMenuObserver: MenuOpenObserver?
    /// The display whose menu bar hosted the last menu open; appearance
    /// settings (scaling / position) target this display when several are
    /// connected.
    private var contextScreenNumber: NSNumber?
    private var settingsTargetItem: NSMenuItem?
    private var displayScalingModes: [NSNumber: WallpaperScalingMode] = [:]
    private var displayCropOffsets: [NSNumber: CGPoint] = [:]
    private var shuffleRotationActive = false
    private var scopeIsAll = true
    private var currentShuffleIntervalSeconds: TimeInterval
    private var shuffleIntervalItems: [TimeInterval: NSMenuItem] = [:]
    private var shuffleIntervalCustomItem: NSMenuItem?
    private var displaysMenuItem: NSMenuItem?
    private var choicesByID: [String: WallpaperChoice] = [:]
    private var localWallpapers: [WallpaperItem] = []
    private var remoteWallpapers: [RemoteWallpaperItem] = []
    private let remoteDownloadDirectory: URL
    private var globalVideoURL: URL?
    private var displayVideoURLs: [NSNumber: URL]
    private var remoteStatusTitle: String?
    private var remoteStatusMenuItem: NSMenuItem?
    private var isDownloading = false
    private var isPlaybackDegraded = false
    private var playbackWarningItem: NSMenuItem?
    private var playbackWarningSeparator: NSMenuItem?
    private var selectedShuffleChoiceIDs: Set<String> = []
    private var favoriteChoiceIDs: Set<String> = []
    private var enabledGames: Set<WallpaperGame> = Set(WallpaperGame.allCases)
    private var launchAtLoginEnabled: Bool
    private var launchAtLoginItem: NSMenuItem?
    private var preventDisplaySleepOnPowerEnabled: Bool
    private var preventDisplaySleepOnPowerItem: NSMenuItem?
    private var autoLockScreenPosterEnabled: Bool
    private var autoLockScreenPosterItem: NSMenuItem?
    private var screenSaverModeEnabled: Bool
    private var screenSaverModeItem: NSMenuItem?
    private var screenSaverDelayItems: [TimeInterval: NSMenuItem] = [:]
    private var screenSaverDelayCustomItem: NSMenuItem?
    private var screenSaverDelayParentItem: NSMenuItem?
    private var currentScreenSaverIdleSeconds: TimeInterval
    private var titleLanguageItems: [WallpaperTitleLanguage: NSMenuItem] = [:]
    private var currentTitleLanguage: WallpaperTitleLanguage
    private var scalingItems: [WallpaperScalingMode: NSMenuItem] = [:]
    private var currentScalingMode: WallpaperScalingMode
    private var alignmentItems: [WallpaperAlignment: NSMenuItem] = [:]
    private var customPositionItem: NSMenuItem?
    private var currentCropOffset: CGPoint
    private var favoriteCustomTitles: [String: String]
    private var wallpaperCustomTitles: [String: String]

    init(
        wallpapers: [WallpaperItem],
        remoteWallpapers: [RemoteWallpaperItem],
        initialScalingMode: WallpaperScalingMode,
        initialCropOffset: CGPoint,
        favoriteCustomTitles: [String: String],
        wallpaperCustomTitles: [String: String],
        remoteDownloadDirectory: URL,
        globalVideoURL: URL?,
        displayVideoURLs: [NSNumber: URL],
        selectedShuffleChoiceIDs: Set<String>,
        favoriteChoiceIDs: Set<String>,
        enabledGames: Set<WallpaperGame>,
        titleLanguage: WallpaperTitleLanguage,
        launchAtLoginEnabled: Bool,
        preventDisplaySleepOnPowerEnabled: Bool,
        autoLockScreenPosterEnabled: Bool,
        screenSaverModeEnabled: Bool,
        screenSaverIdleSeconds: TimeInterval,
        shuffleIntervalSeconds: TimeInterval,
        onSelectWallpaper: @escaping (WallpaperItem, NSNumber?) -> Void,
        onSelectRemoteWallpaper: @escaping (RemoteWallpaperItem, NSNumber?) -> Void,
        onClearDisplayWallpaper: @escaping (NSNumber) -> Void,
        onShuffleWallpapers: @escaping ([WallpaperChoice], NSNumber?, String) -> Void,
        onToggleWallpaperMode: @escaping () -> Void,
        onRequestScope: @escaping (Bool) -> Void,
        onSetShuffleInterval: @escaping (TimeInterval) -> Void,
        onOpenVideo: @escaping () -> Void,
        onImportVideos: @escaping () -> Void,
        onOpenWallpaperFolder: @escaping () -> Void,
        onSetLockScreenPoster: @escaping () -> Void,
        onRefreshRemoteCatalog: @escaping () -> Void,
        onSetScalingMode: @escaping (WallpaperScalingMode, NSNumber?) -> Void,
        onSetCropOffset: @escaping (CGPoint, NSNumber?) -> Void,
        onOpenPositionAdjuster: @escaping (NSNumber?) -> Void,
        onUpdateFavoriteCustomTitles: @escaping ([String: String]) -> Void,
        onUpdateWallpaperCustomTitles: @escaping ([String: String]) -> Void,
        onToggleLaunchAtLogin: @escaping () -> Void,
        onTogglePreventDisplaySleepOnPower: @escaping () -> Void,
        onToggleAutoLockScreenPoster: @escaping () -> Void,
        onToggleScreenSaverMode: @escaping () -> Void,
        onStartScreenSaverNow: @escaping () -> Void,
        onSetScreenSaverDelay: @escaping (TimeInterval) -> Void,
        onSetTitleLanguage: @escaping (WallpaperTitleLanguage) -> Void,
        onUpdateSelectedShuffleChoices: @escaping (Set<String>) -> Void,
        onUpdateFavoriteChoices: @escaping (Set<String>) -> Void,
        onUpdateEnabledGames: @escaping (Set<WallpaperGame>) -> Void,
        onResync: @escaping () -> Void
    ) {
        currentScalingMode = initialScalingMode
        currentCropOffset = initialCropOffset
        self.favoriteCustomTitles = favoriteCustomTitles
        self.wallpaperCustomTitles = wallpaperCustomTitles
        self.remoteDownloadDirectory = remoteDownloadDirectory
        self.globalVideoURL = globalVideoURL
        self.displayVideoURLs = displayVideoURLs
        self.selectedShuffleChoiceIDs = selectedShuffleChoiceIDs
        self.favoriteChoiceIDs = favoriteChoiceIDs
        self.enabledGames = enabledGames
        self.currentTitleLanguage = titleLanguage
        self.launchAtLoginEnabled = launchAtLoginEnabled
        self.preventDisplaySleepOnPowerEnabled = preventDisplaySleepOnPowerEnabled
        self.autoLockScreenPosterEnabled = autoLockScreenPosterEnabled
        self.screenSaverModeEnabled = screenSaverModeEnabled
        self.currentScreenSaverIdleSeconds = screenSaverIdleSeconds
        self.currentShuffleIntervalSeconds = shuffleIntervalSeconds
        self.onSelectWallpaper = onSelectWallpaper
        self.onSelectRemoteWallpaper = onSelectRemoteWallpaper
        self.onClearDisplayWallpaper = onClearDisplayWallpaper
        self.onShuffleWallpapers = onShuffleWallpapers
        self.onToggleWallpaperMode = onToggleWallpaperMode
        self.onRequestScope = onRequestScope
        self.onSetShuffleInterval = onSetShuffleInterval
        self.onOpenVideo = onOpenVideo
        self.onImportVideos = onImportVideos
        self.onOpenWallpaperFolder = onOpenWallpaperFolder
        self.onSetLockScreenPoster = onSetLockScreenPoster
        self.onRefreshRemoteCatalog = onRefreshRemoteCatalog
        self.onSetScalingMode = onSetScalingMode
        self.onSetCropOffset = onSetCropOffset
        self.onOpenPositionAdjuster = onOpenPositionAdjuster
        self.onUpdateFavoriteCustomTitles = onUpdateFavoriteCustomTitles
        self.onUpdateWallpaperCustomTitles = onUpdateWallpaperCustomTitles
        self.onToggleLaunchAtLogin = onToggleLaunchAtLogin
        self.onTogglePreventDisplaySleepOnPower = onTogglePreventDisplaySleepOnPower
        self.onToggleAutoLockScreenPoster = onToggleAutoLockScreenPoster
        self.onToggleScreenSaverMode = onToggleScreenSaverMode
        self.onStartScreenSaverNow = onStartScreenSaverNow
        self.onSetScreenSaverDelay = onSetScreenSaverDelay
        self.onSetTitleLanguage = onSetTitleLanguage
        self.onUpdateSelectedShuffleChoices = onUpdateSelectedShuffleChoices
        self.onUpdateFavoriteChoices = onUpdateFavoriteChoices
        self.onUpdateEnabledGames = onUpdateEnabledGames
        self.onResync = onResync
        configure(wallpapers: wallpapers, remoteWallpapers: remoteWallpapers)
    }

    func setWallpapers(_ wallpapers: [WallpaperItem]) {
        localWallpapers = wallpapers
        rebuildWallpapersMenu()
    }

    func setRemoteWallpapers(_ wallpapers: [RemoteWallpaperItem]) {
        remoteWallpapers = wallpapers
        remoteStatusTitle = nil
        rebuildWallpapersMenu()
    }

    func setCurrentWallpaperURLs(globalVideoURL: URL?, displayVideoURLs: [NSNumber: URL]) {
        self.globalVideoURL = globalVideoURL
        self.displayVideoURLs = displayVideoURLs
        rebuildWallpapersMenu()
        updateModeIndicatorTitle()
    }

    func setRemoteDownloadState(title: String) {
        remoteStatusTitle = "\(text(.downloading)) \(title)..."
        rebuildWallpapersMenu()
        setStatusIconDownloading(true)
    }

    /// Lightweight progress update: rewrites the status line in place instead
    /// of rebuilding the whole menu on every tick.
    func setRemoteDownloadProgress(title: String, fraction: Double?) {
        let percent = fraction.map { " \(Int($0 * 100))%" } ?? ""
        let newTitle = "\(text(.downloading)) \(title)...\(percent)"
        remoteStatusTitle = newTitle
        if let remoteStatusMenuItem {
            remoteStatusMenuItem.title = newTitle
        } else {
            rebuildWallpapersMenu()
        }
    }

    func clearRemoteDownloadState() {
        remoteStatusTitle = nil
        rebuildWallpapersMenu()
        setStatusIconDownloading(false)
    }

    func setRemoteDownloadError(title: String) {
        remoteStatusTitle = "\(text(.downloadFailed)): \(title)"
        rebuildWallpapersMenu()
        setStatusIconDownloading(false)
    }

    /// Swaps the menu bar icon for a download arrow while a wallpaper is
    /// downloading, so there is visible feedback outside the open menu.
    private func setStatusIconDownloading(_ downloading: Bool) {
        isDownloading = downloading
        refreshStatusIcon()
    }

    /// Shows or clears the warning that a wallpaper fell back to a still
    /// frame. The menu line runs the same resync as "Resync Displays".
    func setPlaybackDegraded(_ degraded: Bool) {
        guard degraded != isPlaybackDegraded else {
            return
        }
        isPlaybackDegraded = degraded
        playbackWarningItem?.isHidden = !degraded
        playbackWarningSeparator?.isHidden = !degraded
        refreshStatusIcon()
    }

    /// The menu bar icon doubles as a status light: a download arrow while a
    /// wallpaper downloads, a warning while any wallpaper is stuck on a still
    /// frame, the usual stack otherwise.
    private func refreshStatusIcon() {
        let symbolName: String
        if isDownloading {
            symbolName = "arrow.down.circle"
        } else if isPlaybackDegraded {
            symbolName = "exclamationmark.triangle"
        } else {
            symbolName = "rectangle.stack"
        }
        if let icon = NSImage(systemSymbolName: symbolName, accessibilityDescription: "N0vaMux Deck") {
            icon.size = NSSize(width: 17, height: 17)
            icon.isTemplate = true
            item.button?.image = icon
        }
        item.button?.appearsDisabled = isDownloading
        item.button?.toolTip = isPlaybackDegraded ? text(.playbackStillFallback) : "N0vaMux Deck"
    }

    func setRemoteCatalogError() {
        remoteStatusTitle = text(.catalogLoadFailed)
        rebuildWallpapersMenu()
    }

    func setRemoteCatalogLoading() {
        remoteStatusTitle = text(.refreshingCatalog)
        rebuildWallpapersMenu()
    }

    func refreshDisplays() {
        rebuildDisplaysMenu()
        updateSingleDisplayVisibility()
        updateModeIndicatorTitle()
    }

    /// With one display, "per-display wallpapers" duplicates the global
    /// picker; hide it until a second display shows up.
    private func updateSingleDisplayVisibility() {
        displaysMenuItem?.isHidden = NSScreen.screens.count <= 1
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) {
        launchAtLoginEnabled = enabled
        launchAtLoginItem?.state = enabled ? .on : .off
    }

    func setPreventDisplaySleepOnPowerEnabled(_ enabled: Bool) {
        preventDisplaySleepOnPowerEnabled = enabled
        preventDisplaySleepOnPowerItem?.state = enabled ? .on : .off
    }

    private func configure(wallpapers: [WallpaperItem], remoteWallpapers: [RemoteWallpaperItem]) {
        scalingItems.removeAll()
        wallpapersMenu.title = text(.allDisplaysWallpaper)
        displaysMenu.title = text(.perDisplayWallpapers)
        favoritesMenu.title = text(.favorites)
        displayNamesMenu.title = text(.displayNames)
        gamesMenu.title = text(.games)
        languageMenu.title = text(.language)
        item.length = NSStatusItem.squareLength
        if let icon = Self.statusBarIcon() {
            item.button?.image = icon
            item.button?.title = ""
        } else {
            item.button?.title = "N0vaMux"
        }
        item.button?.toolTip = "N0vaMux Deck"
        // configure() also runs on a language change; keep any warning shown.
        refreshStatusIcon()

        let menu = NSMenu()
        // Hidden unless a wallpaper fell back to a still frame. Clicking it
        // resyncs, which rebuilds every wallpaper with a fresh player.
        let warningItem = NSMenuItem(title: text(.playbackStillFallback), action: #selector(resyncDisplays), keyEquivalent: "")
        warningItem.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
        warningItem.isHidden = !isPlaybackDegraded
        menu.addItem(warningItem)
        playbackWarningItem = warningItem
        let warningSeparator = NSMenuItem.separator()
        warningSeparator.isHidden = !isPlaybackDegraded
        menu.addItem(warningSeparator)
        playbackWarningSeparator = warningSeparator
        let wallpapersItem = NSMenuItem(title: text(.allDisplaysWallpaper), action: nil, keyEquivalent: "")
        wallpapersItem.submenu = wallpapersMenu
        wallpapersMenuItem = wallpapersItem
        menu.addItem(wallpapersItem)
        let displaysItem = NSMenuItem(title: text(.perDisplayWallpapers), action: nil, keyEquivalent: "")
        displaysItem.submenu = displaysMenu
        displaysMenuItem = displaysItem
        displaysItem.isHidden = NSScreen.screens.count <= 1
        menu.addItem(displaysItem)
        // Opening a picker switches to its scope, so the pickers double as the
        // scope switch (with the wallpaper change as immediate feedback).
        let observer = MenuOpenObserver { [weak self] menu in
            guard let self else { return }
            if menu === self.wallpapersMenu {
                self.onRequestScope(true)
            } else if menu === self.displaysMenu {
                self.onRequestScope(false)
            }
        }
        wallpapersMenu.delegate = observer
        displaysMenu.delegate = observer
        pickerMenuObserver = observer
        // Single read-out line: shows both axes; clicking toggles playback.
        let modeItem = NSMenuItem(title: "", action: #selector(toggleWallpaperMode), keyEquivalent: "")
        modeItem.target = self
        menu.addItem(modeItem)
        modeIndicatorItem = modeItem
        updateModeIndicatorTitle()
        let favoritesItem = NSMenuItem(title: text(.favorites), action: nil, keyEquivalent: "")
        favoritesItem.submenu = favoritesMenu
        menu.addItem(favoritesItem)
        let displayNamesItem = NSMenuItem(title: text(.displayNames), action: nil, keyEquivalent: "")
        displayNamesItem.submenu = displayNamesMenu
        menu.addItem(displayNamesItem)
        let gamesItem = NSMenuItem(title: text(.games), action: nil, keyEquivalent: "")
        gamesItem.submenu = gamesMenu
        menu.addItem(gamesItem)
        let languageItem = NSMenuItem(title: text(.language), action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu
        menu.addItem(languageItem)
        menu.addItem(NSMenuItem(title: text(.refreshCatalog), action: #selector(refreshRemoteCatalog), keyEquivalent: "u"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: text(.playVideoOnce), action: #selector(openVideo), keyEquivalent: "o"))
        menu.addItem(NSMenuItem(title: text(.addVideosToLibrary), action: #selector(importVideos), keyEquivalent: "i"))
        menu.addItem(NSMenuItem(title: text(.openWallpaperFolder), action: #selector(openWallpaperFolder), keyEquivalent: "f"))
        menu.addItem(autoLockScreenPosterMenuItem())
        menu.addItem(screenSaverModeMenuItem())
        menu.addItem(screenSaverDelayMenuItem())
        menu.addItem(startScreenSaverNowMenuItem())
        let targetItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        targetItem.isEnabled = false
        targetItem.isHidden = true
        menu.addItem(targetItem)
        settingsTargetItem = targetItem
        menu.addItem(scalingMenuItem())
        menu.addItem(alignmentMenuItem())
        menu.addItem(launchAtLoginMenuItem())
        menu.addItem(preventDisplaySleepOnPowerMenuItem())
        menu.addItem(NSMenuItem(title: text(.resyncDisplays), action: #selector(resyncDisplays), keyEquivalent: "r"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: text(.quit), action: #selector(quit), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        let mainObserver = MenuOpenObserver { [weak self] _ in
            self?.refreshMenuContext()
        }
        menu.delegate = mainObserver
        mainMenuObserver = mainObserver
        self.item.menu = menu
        localWallpapers = wallpapers
        self.remoteWallpapers = remoteWallpapers
        rebuildWallpapersMenu()
        rebuildDisplaysMenu()
        rebuildFavoritesMenu()
        rebuildDisplayNamesMenu()
        rebuildGamesMenu()
        rebuildLanguageMenu()
        updateScalingState()
        updateWallpaperSummaryTitles()
    }

    // MARK: - Game filtering

    private var visibleRemoteWallpapers: [RemoteWallpaperItem] {
        remoteWallpapers.filter { enabledGames.contains($0.game) }
    }

    private var visibleChoices: [WallpaperChoice] {
        visibleRemoteWallpapers.map(WallpaperChoice.remote) + localWallpapers.map(WallpaperChoice.local)
    }

    private func isVisible(_ choice: WallpaperChoice) -> Bool {
        guard let game = choice.game else {
            return true
        }
        return enabledGames.contains(game)
    }

    private func visibleRemoteWallpapers(for game: WallpaperGame) -> [RemoteWallpaperItem] {
        guard enabledGames.contains(game) else {
            return []
        }
        return remoteWallpapers.filter { $0.game == game }
    }

    // MARK: - Shared wallpaper section builder

    /// Adds game-grouped wallpaper sections (then Local Videos) to a menu.
    /// Sections with more than 10 items collapse into a game submenu.
    private func addWallpaperSections(to menu: NSMenu, makeItem: (WallpaperChoice) -> NSMenuItem) {
        var isFirstSection = menu.items.isEmpty

        for game in WallpaperGame.allCases {
            let wallpapers = visibleRemoteWallpapers(for: game)
            guard !wallpapers.isEmpty else {
                continue
            }

            if !isFirstSection {
                menu.addItem(.separator())
            }
            isFirstSection = false

            let choices = wallpapers.map(WallpaperChoice.remote)
            if choices.count > 10 {
                let gameName = game.displayName(language: currentTitleLanguage)
                let gameItem = NSMenuItem(title: gameName, action: nil, keyEquivalent: "")
                let submenu = NSMenu(title: gameName)
                for choice in choices {
                    submenu.addItem(makeItem(choice))
                }
                gameItem.submenu = submenu
                menu.addItem(gameItem)
            } else {
                addDisabledItem(title: game.displayName(language: currentTitleLanguage), to: menu)
                for choice in choices {
                    menu.addItem(makeItem(choice))
                }
            }
        }

        if !localWallpapers.isEmpty {
            if !isFirstSection {
                menu.addItem(.separator())
            }
            addDisabledItem(title: text(.localVideos), to: menu)
            for wallpaper in localWallpapers {
                menu.addItem(makeItem(.local(wallpaper)))
            }
        }
    }

    private func rebuildWallpapersMenu() {
        wallpapersMenu.removeAllItems()
        rebuildChoiceIndex()

        remoteStatusMenuItem = nil
        if let remoteStatusTitle {
            let statusItem = NSMenuItem(title: remoteStatusTitle, action: nil, keyEquivalent: "")
            statusItem.isEnabled = false
            wallpapersMenu.addItem(statusItem)
            remoteStatusMenuItem = statusItem
            wallpapersMenu.addItem(.separator())
        }

        // Global shuffle actions live in this "all displays" submenu, so the
        // top-level menu no longer needs a separate Shuffle entry.
        addShuffleItems(to: wallpapersMenu, screenNumber: nil)
        wallpapersMenu.addItem(.separator())

        if remoteWallpapers.isEmpty {
            addDisabledItem(title: text(.loadingCatalog), to: wallpapersMenu)
            if !localWallpapers.isEmpty {
                wallpapersMenu.addItem(.separator())
            }
        }

        addWallpaperSections(to: wallpapersMenu) { choice in
            let item = NSMenuItem(title: self.displayTitle(for: choice), action: #selector(self.selectChoice(_:)), keyEquivalent: "")
            item.representedObject = choice.id
            item.target = self
            self.applyCurrentWallpaperHighlight(to: item, choice: choice, screenNumber: nil)
            return item
        }

        wallpapersMenu.addItem(.separator())
        wallpapersMenu.addItem(shufflePoolMenuItem())
        wallpapersMenu.addItem(shuffleIntervalMenuItem())

        rebuildDisplaysMenu()
        rebuildFavoritesMenu()
        rebuildDisplayNamesMenu()
        rebuildGamesMenu()
        updateWallpaperSummaryTitles()
    }

    private func shufflePoolMenuItem() -> NSMenuItem {
        let poolMenuItem = NSMenuItem(title: text(.selectedPool), action: nil, keyEquivalent: "")
        let poolMenu = NSMenu(title: text(.selectedPool))

        if visibleChoices.isEmpty {
            addDisabledItem(title: text(.noWallpapersAvailable), to: poolMenu)
        } else {
            addWallpaperSections(to: poolMenu) { choice in
                let item = NSMenuItem(title: self.displayTitle(for: choice), action: #selector(self.toggleShuffleChoice(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                item.state = self.selectedShuffleChoiceIDs.contains(choice.id) ? .on : .off
                return item
            }
        }

        poolMenuItem.submenu = poolMenu
        return poolMenuItem
    }

    private func rebuildChoiceIndex() {
        let remoteChoices = remoteWallpapers.map(WallpaperChoice.remote)
        let localChoices = localWallpapers.map(WallpaperChoice.local)
        choicesByID = Dictionary(uniqueKeysWithValues: (remoteChoices + localChoices).map { ($0.id, $0) })
    }

    private func rebuildDisplaysMenu() {
        displaysMenu.removeAllItems()

        let screens = NSScreen.screens
        guard !screens.isEmpty else {
            addDisabledItem(title: text(.noDisplays), to: displaysMenu)
            return
        }

        for (index, screen) in screens.enumerated() {
            guard let screenNumber = Self.screenNumber(for: screen) else {
                continue
            }

            let item = NSMenuItem(title: displayMenuTitle(for: screen, index: index), action: nil, keyEquivalent: "")
            item.submenu = displayMenu(for: screenNumber)
            displaysMenu.addItem(item)
        }
    }

    private func displayMenu(for screenNumber: NSNumber) -> NSMenu {
        let menu = NSMenu()

        let useGlobal = NSMenuItem(title: text(.useGlobalWallpaper), action: #selector(clearDisplayWallpaper(_:)), keyEquivalent: "")
        useGlobal.representedObject = screenNumber
        useGlobal.target = self
        if displayVideoURLs[screenNumber] == nil {
            applyCurrentWallpaperHighlight(to: useGlobal)
        }
        menu.addItem(useGlobal)

        menu.addItem(.separator())
        addShuffleItems(to: menu, screenNumber: screenNumber)

        let favoriteChoices = favoriteChoiceIDs
            .compactMap { choicesByID[$0] }
            .filter(isVisible)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        if !favoriteChoices.isEmpty {
            menu.addItem(.separator())
            addDisabledItem(title: text(.favoriteWallpapers), to: menu)
            for choice in favoriteChoices {
                let item = NSMenuItem(title: favoriteDisplayTitle(for: choice), action: #selector(selectDisplayWallpaper(_:)), keyEquivalent: "")
                item.representedObject = DisplayWallpaperSelection(screenNumber: screenNumber, choiceID: choice.id)
                item.target = self
                applyCurrentWallpaperHighlight(to: item, choice: choice, screenNumber: screenNumber)
                menu.addItem(item)
            }
        }

        addWallpaperSections(to: menu) { choice in
            let item = NSMenuItem(title: self.displayTitle(for: choice), action: #selector(self.selectDisplayWallpaper(_:)), keyEquivalent: "")
            item.representedObject = DisplayWallpaperSelection(screenNumber: screenNumber, choiceID: choice.id)
            item.target = self
            self.applyCurrentWallpaperHighlight(to: item, choice: choice, screenNumber: screenNumber)
            return item
        }

        return menu
    }


    private static let shuffleIntervalPresets: [TimeInterval] = [180, 600, 900, 1800]

    private func shuffleIntervalMenuItem() -> NSMenuItem {
        let isJapanese = currentTitleLanguage == .japanese
        let parent = NSMenuItem(title: isJapanese ? "シャッフル間隔" : "Shuffle Interval", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: parent.title)
        shuffleIntervalItems.removeAll()

        for seconds in Self.shuffleIntervalPresets {
            let minutes = Int(seconds / 60)
            let title = isJapanese ? "\(minutes)分" : (minutes == 1 ? "1 minute" : "\(minutes) minutes")
            let item = NSMenuItem(title: title, action: #selector(setShuffleInterval(_:)), keyEquivalent: "")
            item.representedObject = seconds
            item.target = self
            submenu.addItem(item)
            shuffleIntervalItems[seconds] = item
        }

        let customItem = NSMenuItem(
            title: isJapanese ? "ユーザ入力..." : "Custom...",
            action: #selector(promptShuffleInterval),
            keyEquivalent: ""
        )
        customItem.target = self
        submenu.addItem(customItem)
        shuffleIntervalCustomItem = customItem

        parent.submenu = submenu
        updateShuffleIntervalState()
        return parent
    }

    private func updateShuffleIntervalState() {
        var matchedPreset = false
        for (value, item) in shuffleIntervalItems {
            let matches = value == currentShuffleIntervalSeconds
            item.state = matches ? .on : .off
            matchedPreset = matchedPreset || matches
        }

        if let shuffleIntervalCustomItem {
            shuffleIntervalCustomItem.state = matchedPreset ? .off : .on
            let base = currentTitleLanguage == .japanese ? "ユーザ入力..." : "Custom..."
            if !matchedPreset {
                let minutes = Int((currentShuffleIntervalSeconds / 60).rounded())
                shuffleIntervalCustomItem.title = currentTitleLanguage == .japanese
                    ? "\(base) (\(minutes)分)"
                    : "\(base) (\(minutes) min)"
            } else {
                shuffleIntervalCustomItem.title = base
            }
        }
    }

    @objc private func setShuffleInterval(_ sender: NSMenuItem) {
        guard let seconds = sender.representedObject as? TimeInterval else {
            return
        }
        currentShuffleIntervalSeconds = seconds
        updateShuffleIntervalState()
        onSetShuffleInterval(seconds)
    }

    @objc private func promptShuffleInterval() {
        let isJapanese = currentTitleLanguage == .japanese
        let alert = NSAlert()
        alert.messageText = isJapanese ? "シャッフル間隔（分）" : "Shuffle interval (minutes)"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 120, height: 24))
        field.stringValue = String(Int((currentShuffleIntervalSeconds / 60).rounded()))
        alert.accessoryView = field
        alert.window.initialFirstResponder = field

        NSApp.activate(ignoringOtherApps: true)
        guard
            alert.runModal() == .alertFirstButtonReturn,
            let minutes = Double(field.stringValue.trimmingCharacters(in: .whitespaces)),
            minutes > 0
        else {
            return
        }

        currentShuffleIntervalSeconds = minutes * 60
        updateShuffleIntervalState()
        onSetShuffleInterval(minutes * 60)
    }

    private func rebuildGamesMenu() {
        gamesMenu.removeAllItems()
        addDisabledItem(title: text(.showWallpapersFrom), to: gamesMenu)

        for game in WallpaperGame.allCases {
            let count = remoteWallpapers.filter { $0.game == game }.count
            let gameName = game.displayName(language: currentTitleLanguage)
            let title = count > 0 ? "\(gameName) (\(count))" : gameName
            let item = NSMenuItem(title: title, action: #selector(toggleGame(_:)), keyEquivalent: "")
            item.representedObject = game.rawValue
            item.target = self
            item.state = enabledGames.contains(game) ? .on : .off
            gamesMenu.addItem(item)
        }
    }

    private func rebuildLanguageMenu() {
        languageMenu.removeAllItems()
        titleLanguageItems.removeAll()

        for language in WallpaperTitleLanguage.allCases {
            let item = NSMenuItem(title: language.displayName(in: currentTitleLanguage), action: #selector(setTitleLanguage(_:)), keyEquivalent: "")
            item.representedObject = language.rawValue
            item.target = self
            item.state = language == currentTitleLanguage ? .on : .off
            titleLanguageItems[language] = item
            languageMenu.addItem(item)
        }
    }

    private func rebuildFavoritesMenu() {
        favoritesMenu.removeAllItems()

        addShuffleFavoritesItem(to: favoritesMenu, screenNumber: nil)

        favoritesMenu.addItem(.separator())
        let favoriteChoices = favoriteChoiceIDs
            .compactMap { choicesByID[$0] }
            .filter(isVisible)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }

        if favoriteChoices.isEmpty {
            addDisabledItem(title: text(.noFavoritesYet), to: favoritesMenu)
        } else {
            addDisabledItem(title: text(.favoriteWallpapers), to: favoritesMenu)
            for choice in favoriteChoices {
                let item = NSMenuItem(title: favoriteDisplayTitle(for: choice), action: #selector(selectFavoriteWallpaper(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                favoritesMenu.addItem(item)
            }
        }

        favoritesMenu.addItem(.separator())
        let manageItem = NSMenuItem(title: text(.manageFavorites), action: nil, keyEquivalent: "")
        let manageMenu = NSMenu(title: text(.manageFavorites))
        if visibleChoices.isEmpty {
            addDisabledItem(title: text(.noWallpapersAvailable), to: manageMenu)
        } else {
            addWallpaperSections(to: manageMenu) { choice in
                let item = NSMenuItem(title: self.favoriteDisplayTitle(for: choice), action: #selector(self.toggleFavoriteChoice(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                item.state = self.favoriteChoiceIDs.contains(choice.id) ? .on : .off
                return item
            }
        }
        manageItem.submenu = manageMenu
        favoritesMenu.addItem(manageItem)
    }

    private func rebuildDisplayNamesMenu() {
        displayNamesMenu.removeAllItems()

        addDisabledItem(title: text(.editDisplayNames), to: displayNamesMenu)

        if visibleChoices.isEmpty {
            displayNamesMenu.addItem(.separator())
            addDisabledItem(title: text(.noWallpapersAvailable), to: displayNamesMenu)
            return
        }

        displayNamesMenu.addItem(.separator())
        addWallpaperSections(to: displayNamesMenu) { choice in
            let item = NSMenuItem(title: self.displayTitle(for: choice), action: #selector(self.renameWallpaper(_:)), keyEquivalent: "")
            item.representedObject = choice.id
            item.target = self
            item.state = self.wallpaperCustomTitles[choice.id] == nil ? .off : .on
            return item
        }
    }

    private func addShuffleItems(to menu: NSMenu, screenNumber: NSNumber?) {
        let all = NSMenuItem(title: text(.shuffleAll), action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
        all.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .all)
        all.target = self
        all.isEnabled = !visibleChoices.isEmpty
        menu.addItem(all)

        let selected = NSMenuItem(title: text(.shuffleSelected), action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
        selected.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .selected)
        selected.target = self
        selected.isEnabled = !selectedShuffleChoiceIDs.isEmpty
        menu.addItem(selected)

        addShuffleFavoritesItem(to: menu, screenNumber: screenNumber)

        for game in WallpaperGame.allCases where !visibleRemoteWallpapers(for: game).isEmpty {
            let item = NSMenuItem(title: "\(text(.shuffle)) \(game.displayName(language: currentTitleLanguage))", action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
            item.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .game(game))
            item.target = self
            menu.addItem(item)
        }
    }

    private func addShuffleFavoritesItem(to menu: NSMenu, screenNumber: NSNumber?) {
        let favorites = NSMenuItem(title: text(.shuffleFavorites), action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
        favorites.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .favorites)
        favorites.target = self
        favorites.isEnabled = !favoriteChoiceIDs.isEmpty
        menu.addItem(favorites)
    }

    private func addDisabledItem(title: String, to menu: NSMenu) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        menu.addItem(item)
    }

    private func applyCurrentWallpaperHighlight(to item: NSMenuItem, choice: WallpaperChoice, screenNumber: NSNumber?) {
        guard
            let selectedURL = selectedVideoURL(for: screenNumber),
            choiceMatchesSelectedURL(choice, selectedURL: selectedURL)
        else {
            return
        }

        applyCurrentWallpaperHighlight(to: item)
    }

    private func applyCurrentWallpaperHighlight(to item: NSMenuItem) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: NSFont.systemFontSize),
            .backgroundColor: NSColor.selectedContentBackgroundColor.withAlphaComponent(0.22),
            .foregroundColor: NSColor.labelColor
        ]
        item.attributedTitle = NSAttributedString(string: item.title, attributes: attributes)
    }

    private func updateWallpaperSummaryTitles() {
        wallpapersMenuItem?.title = summaryTitle(
            base: text(.allDisplaysWallpaper),
            detail: selectedVideoURL(for: nil).flatMap(displayNameForSelectedURL) ?? "-"
        )

        let overrideCount = displayVideoURLs.count
        let displaysDetail: String
        if overrideCount == 0 {
            displaysDetail = text(.useGlobalWallpaper)
        } else {
            displaysDetail = currentTitleLanguage == .japanese
                ? "\(overrideCount)画面を個別設定"
                : "\(overrideCount) display override\(overrideCount == 1 ? "" : "s")"
        }
        displaysMenuItem?.title = summaryTitle(base: text(.perDisplayWallpapers), detail: displaysDetail)
    }

    private func summaryTitle(base: String, detail: String) -> String {
        "\(base): \(shortened(detail, limit: 28))"
    }

    private func displayNameForSelectedURL(_ url: URL) -> String {
        for choice in visibleChoices where choiceMatchesSelectedURL(choice, selectedURL: url) {
            return displayTitle(for: choice)
        }
        return url.deletingPathExtension().lastPathComponent
    }

    private func selectedVideoURL(for screenNumber: NSNumber?) -> URL? {
        guard let screenNumber else {
            return globalVideoURL
        }
        return displayVideoURLs[screenNumber] ?? globalVideoURL
    }

    private func choiceMatchesSelectedURL(_ choice: WallpaperChoice, selectedURL: URL) -> Bool {
        let selectedPath = selectedURL.standardizedFileURL.path
        switch choice {
        case .local(let item):
            return item.url.standardizedFileURL.path == selectedPath
        case .remote(let item):
            return expectedDownloadedPaths(for: item).contains(selectedPath)
                || expectedExtractionDirectories(for: item).contains { selectedPath.hasPrefix($0) }
        }
    }

    private func expectedDownloadedPaths(for item: RemoteWallpaperItem) -> Set<String> {
        let filename = officialFilename(for: item)
        switch item.source {
        case .legacyMirror:
            return [remoteDownloadDirectory.appendingPathComponent("\(safeFilename(item.title)).mp4").standardizedFileURL.path]
        case .directVideo(let url):
            let extensionName = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
            return [remoteDownloadDirectory.appendingPathComponent("\(filename).\(extensionName)").standardizedFileURL.path]
        case .officialNDF:
            return [remoteDownloadDirectory.appendingPathComponent("\(filename).mp4").standardizedFileURL.path]
        case .webImage(let url):
            let extensionName = url.pathExtension.isEmpty ? "png" : url.pathExtension
            return [remoteDownloadDirectory.appendingPathComponent("\(filename).\(extensionName)").standardizedFileURL.path]
        case .webZip:
            return []
        }
    }

    private func expectedExtractionDirectories(for item: RemoteWallpaperItem) -> [String] {
        guard case .webZip = item.source else {
            return []
        }
        return [remoteDownloadDirectory.appendingPathComponent(officialFilename(for: item), isDirectory: true).standardizedFileURL.path + "/"]
    }

    private func officialFilename(for item: RemoteWallpaperItem) -> String {
        safeFilename("\(item.game.displayName) - \(item.title)")
    }

    private func safeFilename(_ title: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = title
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "N0va Wallpaper" : cleaned
    }

    private func shortened(_ text: String, limit: Int) -> String {
        guard text.count > limit else {
            return text
        }
        return String(text.prefix(limit - 1)) + "..."
    }

    private func text(_ key: MenuText) -> String {
        switch (currentTitleLanguage, key) {
        case (.english, .allDisplaysWallpaper): return "All Displays Wallpaper"
        case (.japanese, .allDisplaysWallpaper): return "全ディスプレイの壁紙"
        case (.english, .perDisplayWallpapers): return "Per-Display Wallpapers"
        case (.japanese, .perDisplayWallpapers): return "ディスプレイごとの壁紙"
        case (.english, .shuffle): return "Shuffle"
        case (.japanese, .shuffle): return "シャッフル"
        case (.english, .favorites): return "Favorites"
        case (.japanese, .favorites): return "お気に入り"
        case (.english, .displayNames): return "Display Names"
        case (.japanese, .displayNames): return "表示名"
        case (.english, .games): return "Games"
        case (.japanese, .games): return "ゲーム"
        case (.english, .language): return "Language"
        case (.japanese, .language): return "言語"
        case (.english, .refreshCatalog): return "Refresh Wallpaper Catalog"
        case (.japanese, .refreshCatalog): return "壁紙カタログを更新"
        case (.english, .playVideoOnce): return "Play Video Once..."
        case (.japanese, .playVideoOnce): return "動画を一度だけ再生..."
        case (.english, .addVideosToLibrary): return "Add Videos to Library..."
        case (.japanese, .addVideosToLibrary): return "動画をライブラリに追加..."
        case (.english, .openWallpaperFolder): return "Open Wallpaper Folder"
        case (.japanese, .openWallpaperFolder): return "壁紙フォルダを開く"
        case (.english, .setLockScreenPoster): return "Set Lock Screen Wallpaper"
        case (.japanese, .setLockScreenPoster): return "ロック画面に壁紙を設定"
        case (.english, .autoLockScreenPoster): return "Auto-Apply Lock Screen Wallpaper"
        case (.japanese, .autoLockScreenPoster): return "ロック画面にも壁紙を適用"
        case (.english, .screenSaverMode): return "Screen Saver Mode When Idle"
        case (.japanese, .screenSaverMode): return "アイドル時にスクリーンセーバーモード"
        case (.english, .screenSaverDelay): return "Screen Saver Starts After"
        case (.japanese, .screenSaverDelay): return "スクリーンセーバーまでの時間"
        case (.english, .startScreenSaverNow): return "Screen Saver Mode Now"
        case (.japanese, .startScreenSaverNow): return "今すぐスクリーンセーバーモード"
        case (.english, .resyncDisplays): return "Resync Displays"
        case (.japanese, .resyncDisplays): return "ディスプレイを再同期"
        case (.english, .playbackStillFallback): return "Playback stopped, showing a still frame — click to resync"
        case (.japanese, .playbackStillFallback): return "再生が止まったため静止画を表示中 — クリックで再同期"
        case (.english, .quit): return "Quit N0vaMux"
        case (.japanese, .quit): return "N0vaMux を終了"
        case (.english, .localVideos): return "Local Videos"
        case (.japanese, .localVideos): return "ローカル動画"
        case (.english, .loadingCatalog): return "Loading N0va Desktop wallpapers..."
        case (.japanese, .loadingCatalog): return "N0va Desktop 壁紙を読み込み中..."
        case (.english, .noDisplays): return "No displays"
        case (.japanese, .noDisplays): return "ディスプレイがありません"
        case (.english, .useGlobalWallpaper): return "Use Global Wallpaper"
        case (.japanese, .useGlobalWallpaper): return "全体設定の壁紙を使う"
        case (.english, .favoriteWallpapers): return "Favorite Wallpapers"
        case (.japanese, .favoriteWallpapers): return "お気に入りの壁紙"
        case (.english, .selectedPool): return "Choose Shuffle Pool"
        case (.japanese, .selectedPool): return "シャッフル対象を選ぶ"
        case (.english, .noWallpapersAvailable): return "No wallpapers available"
        case (.japanese, .noWallpapersAvailable): return "利用できる壁紙がありません"
        case (.english, .showWallpapersFrom): return "Show Wallpapers From"
        case (.japanese, .showWallpapersFrom): return "表示する壁紙"
        case (.english, .noFavoritesYet): return "No favorites yet"
        case (.japanese, .noFavoritesYet): return "お気に入りはまだありません"
        case (.english, .manageFavorites): return "Manage Favorites"
        case (.japanese, .manageFavorites): return "お気に入りを管理"
        case (.english, .editDisplayNames): return "Edit Wallpaper Display Names"
        case (.japanese, .editDisplayNames): return "壁紙の表示名を編集"
        case (.english, .shuffleAll): return "Shuffle All"
        case (.japanese, .shuffleAll): return "すべてからシャッフル"
        case (.english, .shuffleSelected): return "Shuffle Checked Wallpapers"
        case (.japanese, .shuffleSelected): return "チェックした壁紙からシャッフル"
        case (.english, .shuffleFavorites): return "Shuffle Favorites"
        case (.japanese, .shuffleFavorites): return "お気に入りからシャッフル"
        case (.english, .scaling): return "Scaling"
        case (.japanese, .scaling): return "表示方法"
        case (.english, .position): return "Position"
        case (.japanese, .position): return "表示位置"
        case (.english, .positionCustom): return "Custom Adjustment..."
        case (.japanese, .positionCustom): return "カスタム調整..."
        case (.english, .renameFavoritePrompt): return "Name this favorite:"
        case (.japanese, .renameFavoritePrompt): return "お気に入りの表示名を入力:"
        case (.english, .renameWallpaperPrompt): return "Edit wallpaper display name:"
        case (.japanese, .renameWallpaperPrompt): return "壁紙の表示名を入力:"
        case (.english, .launchAtLogin): return "Launch at Login"
        case (.japanese, .launchAtLogin): return "ログイン時に起動"
        case (.english, .preventDisplaySleepOnPower): return "Prevent Display Sleep on Power"
        case (.japanese, .preventDisplaySleepOnPower): return "電源接続中は画面を消灯しない"
        case (.english, .mainDisplay): return "Main Display"
        case (.japanese, .mainDisplay): return "メインディスプレイ"
        case (.english, .display): return "Display"
        case (.japanese, .display): return "ディスプレイ"
        case (.english, .downloading): return "Downloading"
        case (.japanese, .downloading): return "ダウンロード中"
        case (.english, .downloadFailed): return "Download failed"
        case (.japanese, .downloadFailed): return "ダウンロード失敗"
        case (.english, .catalogLoadFailed): return "Failed to load N0va Desktop wallpapers"
        case (.japanese, .catalogLoadFailed): return "N0va Desktop 壁紙を読み込めませんでした"
        case (.english, .refreshingCatalog): return "Refreshing wallpaper catalog..."
        case (.japanese, .refreshingCatalog): return "壁紙カタログを更新中..."
        }
    }

    private func scalingMenuItem() -> NSMenuItem {
        let parent = NSMenuItem(title: text(.scaling), action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: text(.scaling))

        for mode in WallpaperScalingMode.allCases {
            let item = NSMenuItem(title: currentTitleLanguage.scalingTitle(for: mode), action: #selector(setScalingMode(_:)), keyEquivalent: "")
            item.representedObject = mode.rawValue
            item.target = self
            submenu.addItem(item)
            scalingItems[mode] = item
        }

        parent.submenu = submenu
        return parent
    }

    private func alignmentMenuItem() -> NSMenuItem {
        let parent = NSMenuItem(title: text(.position), action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: text(.position))

        for alignment in WallpaperAlignment.allCases {
            let item = NSMenuItem(title: currentTitleLanguage.alignmentTitle(for: alignment), action: #selector(setAlignment(_:)), keyEquivalent: "")
            item.representedObject = alignment.rawValue
            item.target = self
            submenu.addItem(item)
            alignmentItems[alignment] = item
        }

        submenu.addItem(.separator())
        let customItem = NSMenuItem(title: text(.positionCustom), action: #selector(openPositionAdjuster), keyEquivalent: "")
        customItem.target = self
        submenu.addItem(customItem)
        customPositionItem = customItem

        parent.submenu = submenu
        updateAlignmentState()
        return parent
    }

    private func updateAlignmentState() {
        let effective = appearanceTargetScreenNumber().flatMap { displayCropOffsets[$0] } ?? currentCropOffset
        var matchedPreset = false
        for (alignment, item) in alignmentItems {
            let matches = alignment.cropOffset == effective
            item.state = matches ? .on : .off
            matchedPreset = matchedPreset || matches
        }
        customPositionItem?.state = matchedPreset ? .off : .on
    }

    /// Called back when the position adjuster panel moves the crop offset.
    func setCropOffset(_ offset: CGPoint) {
        currentCropOffset = offset
        updateAlignmentState()
    }

    @objc private func setAlignment(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let alignment = WallpaperAlignment(rawValue: rawValue)
        else {
            return
        }

        if let target = appearanceTargetScreenNumber() {
            displayCropOffsets[target] = alignment.cropOffset
        } else {
            currentCropOffset = alignment.cropOffset
            displayCropOffsets.removeAll()
        }
        updateAlignmentState()
        onSetCropOffset(alignment.cropOffset, appearanceTargetScreenNumber())
    }

    @objc private func openPositionAdjuster() {
        onOpenPositionAdjuster(appearanceTargetScreenNumber())
    }

    private func launchAtLoginMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: text(.launchAtLogin), action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        item.target = self
        item.state = launchAtLoginEnabled ? .on : .off
        launchAtLoginItem = item
        return item
    }

    private func preventDisplaySleepOnPowerMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: text(.preventDisplaySleepOnPower), action: #selector(togglePreventDisplaySleepOnPower), keyEquivalent: "")
        item.target = self
        item.state = preventDisplaySleepOnPowerEnabled ? .on : .off
        preventDisplaySleepOnPowerItem = item
        return item
    }

    private func autoLockScreenPosterMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: text(.autoLockScreenPoster), action: #selector(toggleAutoLockScreenPoster), keyEquivalent: "")
        item.target = self
        item.state = autoLockScreenPosterEnabled ? .on : .off
        autoLockScreenPosterItem = item
        return item
    }

    func setAutoLockScreenPosterEnabled(_ enabled: Bool) {
        autoLockScreenPosterEnabled = enabled
        autoLockScreenPosterItem?.state = enabled ? .on : .off
    }

    private static let screenSaverDelayPresets: [TimeInterval] = [60, 180, 300, 600]

    private func screenSaverDelayMenuItem() -> NSMenuItem {
        let parent = NSMenuItem(title: text(.screenSaverDelay), action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: text(.screenSaverDelay))
        screenSaverDelayItems.removeAll()

        for seconds in Self.screenSaverDelayPresets {
            let minutes = Int(seconds / 60)
            let title = currentTitleLanguage == .japanese ? "\(minutes)分" : (minutes == 1 ? "1 minute" : "\(minutes) minutes")
            let item = NSMenuItem(title: title, action: #selector(setScreenSaverDelay(_:)), keyEquivalent: "")
            item.representedObject = seconds
            item.target = self
            submenu.addItem(item)
            screenSaverDelayItems[seconds] = item
        }

        let customItem = NSMenuItem(
            title: currentTitleLanguage == .japanese ? "ユーザ入力..." : "Custom...",
            action: #selector(promptScreenSaverDelay),
            keyEquivalent: ""
        )
        customItem.target = self
        submenu.addItem(customItem)
        screenSaverDelayCustomItem = customItem

        parent.submenu = submenu
        screenSaverDelayParentItem = parent
        parent.isHidden = !screenSaverModeEnabled
        updateScreenSaverDelayState()
        return parent
    }

    private func updateScreenSaverDelayState() {
        var matchedPreset = false
        for (value, item) in screenSaverDelayItems {
            let matches = value == currentScreenSaverIdleSeconds
            item.state = matches ? .on : .off
            matchedPreset = matchedPreset || matches
        }

        if let screenSaverDelayCustomItem {
            screenSaverDelayCustomItem.state = matchedPreset ? .off : .on
            let base = currentTitleLanguage == .japanese ? "ユーザ入力..." : "Custom..."
            if !matchedPreset, currentScreenSaverIdleSeconds.isFinite {
                let minutes = Int((currentScreenSaverIdleSeconds / 60).rounded())
                screenSaverDelayCustomItem.title = currentTitleLanguage == .japanese
                    ? "\(base) (\(minutes)分)"
                    : "\(base) (\(minutes) min)"
            } else {
                screenSaverDelayCustomItem.title = base
            }
        }
    }

    @objc private func setScreenSaverDelay(_ sender: NSMenuItem) {
        guard let seconds = sender.representedObject as? TimeInterval else {
            return
        }

        currentScreenSaverIdleSeconds = seconds
        updateScreenSaverDelayState()
        onSetScreenSaverDelay(seconds)
    }

    /// Free-form minutes input for the screensaver delay.
    @objc private func promptScreenSaverDelay() {
        let isJapanese = currentTitleLanguage == .japanese
        let alert = NSAlert()
        alert.messageText = isJapanese ? "スクリーンセーバーまでの時間（分）" : "Minutes until screen saver starts"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 120, height: 24))
        if currentScreenSaverIdleSeconds.isFinite {
            field.stringValue = String(Int((currentScreenSaverIdleSeconds / 60).rounded()))
        }
        alert.accessoryView = field
        alert.window.initialFirstResponder = field

        NSApp.activate(ignoringOtherApps: true)
        guard
            alert.runModal() == .alertFirstButtonReturn,
            let minutes = Double(field.stringValue.trimmingCharacters(in: .whitespaces)),
            minutes > 0
        else {
            return
        }

        currentScreenSaverIdleSeconds = minutes * 60
        updateScreenSaverDelayState()
        onSetScreenSaverDelay(minutes * 60)
    }

    private func screenSaverModeMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: text(.screenSaverMode), action: #selector(toggleScreenSaverMode), keyEquivalent: "")
        item.target = self
        item.state = screenSaverModeEnabled ? .on : .off
        screenSaverModeItem = item
        return item
    }

    private func startScreenSaverNowMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: text(.startScreenSaverNow), action: #selector(startScreenSaverNow), keyEquivalent: "l")
        item.keyEquivalentModifierMask = [.command, .option]
        item.target = self
        return item
    }

    func setScreenSaverModeEnabled(_ enabled: Bool) {
        screenSaverModeEnabled = enabled
        screenSaverModeItem?.state = enabled ? .on : .off
        // The delay setting is meaningless while auto-start is off.
        screenSaverDelayParentItem?.isHidden = !enabled
    }

    @objc private func toggleScreenSaverMode(_ sender: NSMenuItem) {
        onToggleScreenSaverMode()
    }

    @objc private func toggleAutoLockScreenPoster(_ sender: NSMenuItem) {
        onToggleAutoLockScreenPoster()
    }

    @objc private func startScreenSaverNow(_ sender: NSMenuItem) {
        onStartScreenSaverNow()
    }

    @objc private func selectChoice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, let choice = choicesByID[id] else {
            return
        }

        switch choice {
        case .local(let wallpaper):
            onSelectWallpaper(wallpaper, nil)
        case .remote(let wallpaper):
            onSelectRemoteWallpaper(wallpaper, nil)
        }
    }

    @objc private func toggleGame(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let game = WallpaperGame(rawValue: rawValue)
        else {
            return
        }

        if enabledGames.contains(game) {
            enabledGames.remove(game)
        } else {
            enabledGames.insert(game)
        }

        onUpdateEnabledGames(enabledGames)
        rebuildWallpapersMenu()
    }

    @objc private func selectDisplayWallpaper(_ sender: NSMenuItem) {
        guard
            let selection = sender.representedObject as? DisplayWallpaperSelection,
            let choice = choicesByID[selection.choiceID]
        else {
            return
        }

        switch choice {
        case .local(let wallpaper):
            onSelectWallpaper(wallpaper, selection.screenNumber)
        case .remote(let wallpaper):
            onSelectRemoteWallpaper(wallpaper, selection.screenNumber)
        }
    }

    @objc private func clearDisplayWallpaper(_ sender: NSMenuItem) {
        guard let screenNumber = sender.representedObject as? NSNumber else {
            return
        }

        onClearDisplayWallpaper(screenNumber)
    }

    @objc private func shuffleWallpapers(_ sender: NSMenuItem) {
        guard let selection = sender.representedObject as? DisplayShuffleSelection else {
            return
        }

        let choices = shuffleChoices(for: selection.source)
        guard !choices.isEmpty else {
            return
        }

        onShuffleWallpapers(choices, selection.screenNumber, Self.sourceKey(for: selection.source))
    }

    private func shuffleChoices(for source: ShuffleSource) -> [WallpaperChoice] {
        switch source {
        case .all:
            return visibleChoices
        case .selected:
            return selectedShuffleChoiceIDs.compactMap { choicesByID[$0] }.filter(isVisible)
        case .favorites:
            return favoriteChoiceIDs.compactMap { choicesByID[$0] }.filter(isVisible)
        case .game(let game):
            return visibleRemoteWallpapers(for: game).map(WallpaperChoice.remote)
        }
    }

    private static func sourceKey(for source: ShuffleSource) -> String {
        switch source {
        case .all:
            return "all"
        case .selected:
            return "selected"
        case .favorites:
            return "favorites"
        case .game(let game):
            return "game:\(game.rawValue)"
        }
    }

    /// Resolves a persisted shuffle-source key back into the current choice
    /// pool, so a remembered shuffle mode can be restored later.
    func shuffleChoices(forSourceKey key: String) -> [WallpaperChoice] {
        if key.hasPrefix("game:"), let game = WallpaperGame(rawValue: String(key.dropFirst(5))) {
            return shuffleChoices(for: .game(game))
        }
        switch key {
        case "selected":
            return shuffleChoices(for: .selected)
        case "favorites":
            return shuffleChoices(for: .favorites)
        default:
            return shuffleChoices(for: .all)
        }
    }

    func setShuffleRotationActive(_ active: Bool) {
        shuffleRotationActive = active
        updateModeIndicatorTitle()
    }

    /// Emphasizes the active token of an "A / B" pair (accent + bold),
    /// dimming the other.
    private func appendPair(to title: NSMutableAttributedString, optionA: String, optionB: String, isAActive: Bool) {
        let menuFont = NSFont.menuFont(ofSize: 0)
        let inactive: [NSAttributedString.Key: Any] = [.font: menuFont, .foregroundColor: NSColor.secondaryLabelColor]
        let active: [NSAttributedString.Key: Any] = [
            .font: NSFont.menuBarFont(ofSize: menuFont.pointSize),
            .foregroundColor: NSColor.controlAccentColor
        ]
        title.append(NSAttributedString(string: optionA, attributes: isAActive ? active : inactive))
        title.append(NSAttributedString(string: "・", attributes: inactive))
        title.append(NSAttributedString(string: optionB, attributes: isAActive ? inactive : active))
    }

    /// Single line: "全体・個別 / 固定・シャッフル" with the two active tokens
    /// emphasized. Clicking toggles playback (fixed ⇄ shuffle).
    private func updateModeIndicatorTitle() {
        guard let modeIndicatorItem else {
            return
        }
        let isJapanese = currentTitleLanguage == .japanese
        let menuFont = NSFont.menuFont(ofSize: 0)
        let sep: [NSAttributedString.Key: Any] = [.font: menuFont, .foregroundColor: NSColor.secondaryLabelColor]

        let title = NSMutableAttributedString(string: isJapanese ? "モード: " : "Mode: ", attributes: [.font: menuFont])
        // With a single display the scope axis is meaningless; show only
        // playback.
        if NSScreen.screens.count > 1 {
            appendPair(
                to: title,
                optionA: isJapanese ? "全体" : "All",
                optionB: isJapanese ? "個別" : "Per",
                isAActive: scopeIsAll
            )
            title.append(NSAttributedString(string: "  /  ", attributes: sep))
        }
        appendPair(
            to: title,
            optionA: isJapanese ? "固定" : "Fixed",
            optionB: isJapanese ? "シャッフル" : "Shuffle",
            isAActive: !shuffleRotationActive
        )
        modeIndicatorItem.attributedTitle = title
    }

    func setScopeIsAll(_ isAll: Bool) {
        scopeIsAll = isAll
        updateModeIndicatorTitle()
    }

    @objc private func toggleWallpaperMode() {
        onToggleWallpaperMode()
    }

    @objc private func toggleShuffleChoice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else {
            return
        }

        if selectedShuffleChoiceIDs.contains(id) {
            selectedShuffleChoiceIDs.remove(id)
        } else {
            selectedShuffleChoiceIDs.insert(id)
        }

        onUpdateSelectedShuffleChoices(selectedShuffleChoiceIDs)
        rebuildWallpapersMenu()
        rebuildDisplaysMenu()
        rebuildDisplayNamesMenu()
    }

    @objc private func toggleFavoriteChoice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else {
            return
        }

        if favoriteChoiceIDs.contains(id) {
            favoriteChoiceIDs.remove(id)
            favoriteCustomTitles.removeValue(forKey: id)
            onUpdateFavoriteCustomTitles(favoriteCustomTitles)
        } else {
            favoriteChoiceIDs.insert(id)
            promptFavoriteName(for: id)
        }

        onUpdateFavoriteChoices(favoriteChoiceIDs)
        rebuildFavoritesMenu()
        rebuildWallpapersMenu()
        rebuildDisplaysMenu()
        rebuildDisplayNamesMenu()
    }

    /// Lets the user pick their own display name when favoriting a wallpaper.
    private func promptFavoriteName(for id: String) {
        guard let choice = choicesByID[id] else {
            return
        }

        let alert = NSAlert()
        alert.messageText = text(.renameFavoritePrompt)
        alert.informativeText = choice.title
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        field.stringValue = favoriteCustomTitles[id] ?? displayTitle(for: choice)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field

        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else {
            return
        }

        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty || name == choice.title {
            favoriteCustomTitles.removeValue(forKey: id)
        } else {
            favoriteCustomTitles[id] = name
        }
        onUpdateFavoriteCustomTitles(favoriteCustomTitles)
    }

    @objc private func renameWallpaper(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else {
            return
        }

        promptWallpaperName(for: id)
        rebuildWallpapersMenu()
    }

    /// Lets the user edit the general display name without adding a favorite.
    private func promptWallpaperName(for id: String) {
        guard let choice = choicesByID[id] else {
            return
        }

        let alert = NSAlert()
        alert.messageText = text(.renameWallpaperPrompt)
        alert.informativeText = choice.title
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        field.stringValue = wallpaperCustomTitles[id] ?? choice.title
        alert.accessoryView = field
        alert.window.initialFirstResponder = field

        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else {
            return
        }

        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty || name == choice.title {
            wallpaperCustomTitles.removeValue(forKey: id)
        } else {
            wallpaperCustomTitles[id] = name
        }
        onUpdateWallpaperCustomTitles(wallpaperCustomTitles)
    }

    /// Display title honoring the user's general custom name.
    private func displayTitle(for choice: WallpaperChoice) -> String {
        wallpaperCustomTitles[choice.id] ?? choice.title
    }

    /// Display title inside Favorites, where favorite-specific names win.
    private func favoriteDisplayTitle(for choice: WallpaperChoice) -> String {
        favoriteCustomTitles[choice.id] ?? displayTitle(for: choice)
    }

    @objc private func selectFavoriteWallpaper(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, let choice = choicesByID[id] else {
            return
        }

        switch choice {
        case .local(let wallpaper):
            onSelectWallpaper(wallpaper, nil)
        case .remote(let wallpaper):
            onSelectRemoteWallpaper(wallpaper, nil)
        }
    }

    @objc private func openVideo() {
        onOpenVideo()
    }

    @objc private func importVideos() {
        onImportVideos()
    }

    @objc private func openWallpaperFolder() {
        onOpenWallpaperFolder()
    }

    @objc private func setLockScreenPoster() {
        onSetLockScreenPoster()
    }

    @objc private func refreshRemoteCatalog() {
        onRefreshRemoteCatalog()
    }

    @objc private func setScalingMode(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let scalingMode = WallpaperScalingMode(rawValue: rawValue)
        else {
            return
        }

        if let target = appearanceTargetScreenNumber() {
            displayScalingModes[target] = scalingMode
        } else {
            currentScalingMode = scalingMode
            displayScalingModes.removeAll()
        }
        updateScalingState()
        onSetScalingMode(scalingMode, appearanceTargetScreenNumber())
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        onToggleLaunchAtLogin()
    }

    @objc private func togglePreventDisplaySleepOnPower(_ sender: NSMenuItem) {
        onTogglePreventDisplaySleepOnPower()
    }

    @objc private func setTitleLanguage(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let language = WallpaperTitleLanguage(rawValue: rawValue),
            language != currentTitleLanguage
        else {
            return
        }

        currentTitleLanguage = language
        // Rebuilding the status item menu while it is still tracking the click
        // can be silently ignored; defer to the next runloop turn.
        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }
            self.configure(wallpapers: self.localWallpapers, remoteWallpapers: self.remoteWallpapers)
        }
        onSetTitleLanguage(language)
    }

    @objc private func resyncDisplays() {
        onResync()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func updateScalingState() {
        let effective = appearanceTargetScreenNumber().flatMap { displayScalingModes[$0] } ?? currentScalingMode
        for (mode, item) in scalingItems {
            item.state = mode == effective ? .on : .off
        }
    }

    /// The display appearance settings should act on: the menu's host display
    /// when several are connected, or nil (= global) with a single display.
    private func appearanceTargetScreenNumber() -> NSNumber? {
        NSScreen.screens.count > 1 ? contextScreenNumber : nil
    }

    /// Mirrors of the persisted per-display appearance, for menu check states.
    func setPerDisplayAppearance(scalingModes: [NSNumber: WallpaperScalingMode], cropOffsets: [NSNumber: CGPoint]) {
        displayScalingModes = scalingModes
        displayCropOffsets = cropOffsets
        updateScalingState()
        updateAlignmentState()
    }

    /// Recomputes the context display and refreshes the target label and
    /// check states. Called when the status bar menu opens.
    private func refreshMenuContext() {
        contextScreenNumber = item.button?.window?.screen.flatMap(DisplayIdentity.screenNumber(for:))

        if let settingsTargetItem {
            let screens = NSScreen.screens
            if screens.count > 1,
               let contextScreenNumber,
               let index = screens.firstIndex(where: { DisplayIdentity.screenNumber(for: $0) == contextScreenNumber }) {
                let name = displayTitle(for: screens[index], index: index)
                settingsTargetItem.title = currentTitleLanguage == .japanese
                    ? "設定対象: \(name)"
                    : "Settings target: \(name)"
                settingsTargetItem.isHidden = false
            } else {
                settingsTargetItem.isHidden = true
            }
        }

        updateScalingState()
        updateAlignmentState()
    }

    private func displayTitle(for screen: NSScreen, index: Int) -> String {
        let frame = screen.frame
        let size = "\(Int(frame.width))x\(Int(frame.height))"
        let role = screen == NSScreen.main ? text(.mainDisplay) : text(.display)
        return "\(role) \(index + 1) - \(size)"
    }

    private func displayMenuTitle(for screen: NSScreen, index: Int) -> String {
        let base = displayTitle(for: screen, index: index)
        guard
            let screenNumber = Self.screenNumber(for: screen),
            let url = selectedVideoURL(for: screenNumber)
        else {
            return base
        }

        return summaryTitle(base: base, detail: displayNameForSelectedURL(url))
    }

    private static func screenNumber(for screen: NSScreen) -> NSNumber? {
        DisplayIdentity.screenNumber(for: screen)
    }

    private static func statusBarIcon() -> NSImage? {
        let image = NSImage(
            systemSymbolName: "rectangle.stack",
            accessibilityDescription: "N0vaMux Deck"
        ) ?? fallbackStatusBarIcon()

        image.size = NSSize(width: 17, height: 17)
        image.isTemplate = true
        return image
    }

    private static func fallbackStatusBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()

        NSColor.black.setFill()
        let back = NSBezierPath(roundedRect: NSRect(x: 3, y: 8, width: 10, height: 7), xRadius: 1.8, yRadius: 1.8)
        let front = NSBezierPath(roundedRect: NSRect(x: 6, y: 3, width: 10, height: 8), xRadius: 1.8, yRadius: 1.8)
        back.fill()
        front.fill()

        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}
