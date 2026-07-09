import AppKit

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

@MainActor
final class StatusBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onSelectWallpaper: (WallpaperItem, NSNumber?) -> Void
    private let onSelectRemoteWallpaper: (RemoteWallpaperItem, NSNumber?) -> Void
    private let onClearDisplayWallpaper: (NSNumber) -> Void
    private let onShuffleWallpapers: ([WallpaperChoice], NSNumber?) -> Void
    private let onOpenVideo: () -> Void
    private let onImportVideos: () -> Void
    private let onOpenWallpaperFolder: () -> Void
    private let onSetLockScreenPoster: () -> Void
    private let onRefreshRemoteCatalog: () -> Void
    private let onSetScalingMode: (WallpaperScalingMode) -> Void
    private let onToggleLaunchAtLogin: () -> Void
    private let onSetTitleLanguage: (WallpaperTitleLanguage) -> Void
    private let onUpdateSelectedShuffleChoices: (Set<String>) -> Void
    private let onUpdateFavoriteChoices: (Set<String>) -> Void
    private let onUpdateEnabledGames: (Set<WallpaperGame>) -> Void
    private let onResync: () -> Void
    private let wallpapersMenu = NSMenu(title: "Wallpapers")
    private let displaysMenu = NSMenu(title: "Displays")
    private let shuffleMenu = NSMenu(title: "Shuffle")
    private let favoritesMenu = NSMenu(title: "Favorites")
    private let gamesMenu = NSMenu(title: "Games")
    private let languageMenu = NSMenu(title: "Language")
    private var choicesByID: [String: WallpaperChoice] = [:]
    private var localWallpapers: [WallpaperItem] = []
    private var remoteWallpapers: [RemoteWallpaperItem] = []
    private var remoteStatusTitle: String?
    private var selectedShuffleChoiceIDs: Set<String> = []
    private var favoriteChoiceIDs: Set<String> = []
    private var enabledGames: Set<WallpaperGame> = Set(WallpaperGame.allCases)
    private var launchAtLoginEnabled: Bool
    private var launchAtLoginItem: NSMenuItem?
    private var titleLanguageItems: [WallpaperTitleLanguage: NSMenuItem] = [:]
    private var currentTitleLanguage: WallpaperTitleLanguage
    private var scalingItems: [WallpaperScalingMode: NSMenuItem] = [:]
    private var currentScalingMode: WallpaperScalingMode

    init(
        wallpapers: [WallpaperItem],
        remoteWallpapers: [RemoteWallpaperItem],
        initialScalingMode: WallpaperScalingMode,
        selectedShuffleChoiceIDs: Set<String>,
        favoriteChoiceIDs: Set<String>,
        enabledGames: Set<WallpaperGame>,
        titleLanguage: WallpaperTitleLanguage,
        launchAtLoginEnabled: Bool,
        onSelectWallpaper: @escaping (WallpaperItem, NSNumber?) -> Void,
        onSelectRemoteWallpaper: @escaping (RemoteWallpaperItem, NSNumber?) -> Void,
        onClearDisplayWallpaper: @escaping (NSNumber) -> Void,
        onShuffleWallpapers: @escaping ([WallpaperChoice], NSNumber?) -> Void,
        onOpenVideo: @escaping () -> Void,
        onImportVideos: @escaping () -> Void,
        onOpenWallpaperFolder: @escaping () -> Void,
        onSetLockScreenPoster: @escaping () -> Void,
        onRefreshRemoteCatalog: @escaping () -> Void,
        onSetScalingMode: @escaping (WallpaperScalingMode) -> Void,
        onToggleLaunchAtLogin: @escaping () -> Void,
        onSetTitleLanguage: @escaping (WallpaperTitleLanguage) -> Void,
        onUpdateSelectedShuffleChoices: @escaping (Set<String>) -> Void,
        onUpdateFavoriteChoices: @escaping (Set<String>) -> Void,
        onUpdateEnabledGames: @escaping (Set<WallpaperGame>) -> Void,
        onResync: @escaping () -> Void
    ) {
        currentScalingMode = initialScalingMode
        self.selectedShuffleChoiceIDs = selectedShuffleChoiceIDs
        self.favoriteChoiceIDs = favoriteChoiceIDs
        self.enabledGames = enabledGames
        self.currentTitleLanguage = titleLanguage
        self.launchAtLoginEnabled = launchAtLoginEnabled
        self.onSelectWallpaper = onSelectWallpaper
        self.onSelectRemoteWallpaper = onSelectRemoteWallpaper
        self.onClearDisplayWallpaper = onClearDisplayWallpaper
        self.onShuffleWallpapers = onShuffleWallpapers
        self.onOpenVideo = onOpenVideo
        self.onImportVideos = onImportVideos
        self.onOpenWallpaperFolder = onOpenWallpaperFolder
        self.onSetLockScreenPoster = onSetLockScreenPoster
        self.onRefreshRemoteCatalog = onRefreshRemoteCatalog
        self.onSetScalingMode = onSetScalingMode
        self.onToggleLaunchAtLogin = onToggleLaunchAtLogin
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

    func setRemoteDownloadState(title: String) {
        remoteStatusTitle = "Downloading \(title)..."
        rebuildWallpapersMenu()
    }

    func clearRemoteDownloadState() {
        remoteStatusTitle = nil
        rebuildWallpapersMenu()
    }

    func setRemoteDownloadError(title: String) {
        remoteStatusTitle = "Download failed: \(title)"
        rebuildWallpapersMenu()
    }

    func setRemoteCatalogError() {
        remoteStatusTitle = "Failed to load N0va Desktop wallpapers"
        rebuildWallpapersMenu()
    }

    func setRemoteCatalogLoading() {
        remoteStatusTitle = "Refreshing wallpaper catalog..."
        rebuildWallpapersMenu()
    }

    func refreshDisplays() {
        rebuildDisplaysMenu()
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) {
        launchAtLoginEnabled = enabled
        launchAtLoginItem?.state = enabled ? .on : .off
    }

    private func configure(wallpapers: [WallpaperItem], remoteWallpapers: [RemoteWallpaperItem]) {
        item.length = NSStatusItem.squareLength
        if let icon = Self.statusBarIcon() {
            item.button?.image = icon
            item.button?.title = ""
        } else {
            item.button?.title = "N0vaMux"
        }
        item.button?.toolTip = "N0vaMux Deck"

        let menu = NSMenu()
        let wallpapersItem = NSMenuItem(title: "All Displays Wallpaper", action: nil, keyEquivalent: "")
        wallpapersItem.submenu = wallpapersMenu
        menu.addItem(wallpapersItem)
        let displaysItem = NSMenuItem(title: "Per-Display Wallpapers", action: nil, keyEquivalent: "")
        displaysItem.submenu = displaysMenu
        menu.addItem(displaysItem)
        let shuffleItem = NSMenuItem(title: "Shuffle", action: nil, keyEquivalent: "")
        shuffleItem.submenu = shuffleMenu
        menu.addItem(shuffleItem)
        let favoritesItem = NSMenuItem(title: "Favorites", action: nil, keyEquivalent: "")
        favoritesItem.submenu = favoritesMenu
        menu.addItem(favoritesItem)
        let gamesItem = NSMenuItem(title: "Games", action: nil, keyEquivalent: "")
        gamesItem.submenu = gamesMenu
        menu.addItem(gamesItem)
        let languageItem = NSMenuItem(title: "Language", action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu
        menu.addItem(languageItem)
        menu.addItem(NSMenuItem(title: "Refresh Wallpaper Catalog", action: #selector(refreshRemoteCatalog), keyEquivalent: "u"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Play Video Once...", action: #selector(openVideo), keyEquivalent: "o"))
        menu.addItem(NSMenuItem(title: "Add Videos to Library...", action: #selector(importVideos), keyEquivalent: "i"))
        menu.addItem(NSMenuItem(title: "Open Wallpaper Folder", action: #selector(openWallpaperFolder), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Set Lock Screen Poster", action: #selector(setLockScreenPoster), keyEquivalent: "l"))
        menu.addItem(scalingMenuItem())
        menu.addItem(launchAtLoginMenuItem())
        menu.addItem(NSMenuItem(title: "Resync Displays", action: #selector(resyncDisplays), keyEquivalent: "r"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit N0vaMux", action: #selector(quit), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        self.item.menu = menu
        localWallpapers = wallpapers
        self.remoteWallpapers = remoteWallpapers
        rebuildWallpapersMenu()
        rebuildDisplaysMenu()
        rebuildShuffleMenu()
        rebuildFavoritesMenu()
        rebuildGamesMenu()
        rebuildLanguageMenu()
        updateScalingState()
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
                let gameItem = NSMenuItem(title: game.displayName, action: nil, keyEquivalent: "")
                let submenu = NSMenu(title: game.displayName)
                for choice in choices {
                    submenu.addItem(makeItem(choice))
                }
                gameItem.submenu = submenu
                menu.addItem(gameItem)
            } else {
                addDisabledItem(title: game.displayName, to: menu)
                for choice in choices {
                    menu.addItem(makeItem(choice))
                }
            }
        }

        if !localWallpapers.isEmpty {
            if !isFirstSection {
                menu.addItem(.separator())
            }
            addDisabledItem(title: "Local Videos", to: menu)
            for wallpaper in localWallpapers {
                menu.addItem(makeItem(.local(wallpaper)))
            }
        }
    }

    private func rebuildWallpapersMenu() {
        wallpapersMenu.removeAllItems()
        rebuildChoiceIndex()

        if let remoteStatusTitle {
            addDisabledItem(title: remoteStatusTitle, to: wallpapersMenu)
            wallpapersMenu.addItem(.separator())
        }

        if remoteWallpapers.isEmpty {
            addDisabledItem(title: "Loading N0va Desktop wallpapers...", to: wallpapersMenu)
            if !localWallpapers.isEmpty {
                wallpapersMenu.addItem(.separator())
            }
        }

        addWallpaperSections(to: wallpapersMenu) { choice in
            let item = NSMenuItem(title: choice.title, action: #selector(self.selectChoice(_:)), keyEquivalent: "")
            item.representedObject = choice.id
            item.target = self
            return item
        }

        selectedShuffleChoiceIDs = selectedShuffleChoiceIDs.filter { choicesByID[$0] != nil }
        favoriteChoiceIDs = favoriteChoiceIDs.filter { choicesByID[$0] != nil }
        rebuildDisplaysMenu()
        rebuildShuffleMenu()
        rebuildFavoritesMenu()
        rebuildGamesMenu()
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
            addDisabledItem(title: "No displays", to: displaysMenu)
            return
        }

        for (index, screen) in screens.enumerated() {
            guard let screenNumber = Self.screenNumber(for: screen) else {
                continue
            }

            let item = NSMenuItem(title: displayTitle(for: screen, index: index), action: nil, keyEquivalent: "")
            item.submenu = displayMenu(for: screenNumber)
            displaysMenu.addItem(item)
        }
    }

    private func displayMenu(for screenNumber: NSNumber) -> NSMenu {
        let menu = NSMenu()

        let useGlobal = NSMenuItem(title: "Use Global Wallpaper", action: #selector(clearDisplayWallpaper(_:)), keyEquivalent: "")
        useGlobal.representedObject = screenNumber
        useGlobal.target = self
        menu.addItem(useGlobal)

        menu.addItem(.separator())
        addShuffleItems(to: menu, screenNumber: screenNumber)

        let favoriteChoices = favoriteChoiceIDs
            .compactMap { choicesByID[$0] }
            .filter(isVisible)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        if !favoriteChoices.isEmpty {
            menu.addItem(.separator())
            addDisabledItem(title: "Favorite Wallpapers", to: menu)
            for choice in favoriteChoices {
                let item = NSMenuItem(title: choice.title, action: #selector(selectDisplayWallpaper(_:)), keyEquivalent: "")
                item.representedObject = DisplayWallpaperSelection(screenNumber: screenNumber, choiceID: choice.id)
                item.target = self
                menu.addItem(item)
            }
        }

        addWallpaperSections(to: menu) { choice in
            let item = NSMenuItem(title: choice.title, action: #selector(self.selectDisplayWallpaper(_:)), keyEquivalent: "")
            item.representedObject = DisplayWallpaperSelection(screenNumber: screenNumber, choiceID: choice.id)
            item.target = self
            return item
        }

        return menu
    }

    private func rebuildShuffleMenu() {
        shuffleMenu.removeAllItems()
        addShuffleItems(to: shuffleMenu, screenNumber: nil)

        shuffleMenu.addItem(.separator())
        let poolMenuItem = NSMenuItem(title: "Selected Pool", action: nil, keyEquivalent: "")
        let poolMenu = NSMenu(title: "Selected Pool")

        if visibleChoices.isEmpty {
            addDisabledItem(title: "No wallpapers available", to: poolMenu)
        } else {
            addWallpaperSections(to: poolMenu) { choice in
                let item = NSMenuItem(title: choice.title, action: #selector(self.toggleShuffleChoice(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                item.state = self.selectedShuffleChoiceIDs.contains(choice.id) ? .on : .off
                return item
            }
        }

        poolMenuItem.submenu = poolMenu
        shuffleMenu.addItem(poolMenuItem)
    }

    private func rebuildGamesMenu() {
        gamesMenu.removeAllItems()
        addDisabledItem(title: "Show Wallpapers From", to: gamesMenu)

        for game in WallpaperGame.allCases {
            let count = remoteWallpapers.filter { $0.game == game }.count
            let title = count > 0 ? "\(game.displayName) (\(count))" : game.displayName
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
            let item = NSMenuItem(title: language.displayName, action: #selector(setTitleLanguage(_:)), keyEquivalent: "")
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
            addDisabledItem(title: "No favorites yet", to: favoritesMenu)
        } else {
            addDisabledItem(title: "Favorite Wallpapers", to: favoritesMenu)
            for choice in favoriteChoices {
                let item = NSMenuItem(title: choice.title, action: #selector(selectFavoriteWallpaper(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                favoritesMenu.addItem(item)
            }
        }

        favoritesMenu.addItem(.separator())
        let manageItem = NSMenuItem(title: "Manage Favorites", action: nil, keyEquivalent: "")
        let manageMenu = NSMenu(title: "Manage Favorites")
        if visibleChoices.isEmpty {
            addDisabledItem(title: "No wallpapers available", to: manageMenu)
        } else {
            addWallpaperSections(to: manageMenu) { choice in
                let item = NSMenuItem(title: choice.title, action: #selector(self.toggleFavoriteChoice(_:)), keyEquivalent: "")
                item.representedObject = choice.id
                item.target = self
                item.state = self.favoriteChoiceIDs.contains(choice.id) ? .on : .off
                return item
            }
        }
        manageItem.submenu = manageMenu
        favoritesMenu.addItem(manageItem)
    }

    private func addShuffleItems(to menu: NSMenu, screenNumber: NSNumber?) {
        let all = NSMenuItem(title: "Shuffle All", action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
        all.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .all)
        all.target = self
        all.isEnabled = !visibleChoices.isEmpty
        menu.addItem(all)

        let selected = NSMenuItem(title: "Shuffle Selected", action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
        selected.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .selected)
        selected.target = self
        selected.isEnabled = !selectedShuffleChoiceIDs.isEmpty
        menu.addItem(selected)

        addShuffleFavoritesItem(to: menu, screenNumber: screenNumber)

        for game in WallpaperGame.allCases where !visibleRemoteWallpapers(for: game).isEmpty {
            let item = NSMenuItem(title: "Shuffle \(game.displayName)", action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
            item.representedObject = DisplayShuffleSelection(screenNumber: screenNumber, source: .game(game))
            item.target = self
            menu.addItem(item)
        }
    }

    private func addShuffleFavoritesItem(to menu: NSMenu, screenNumber: NSNumber?) {
        let favorites = NSMenuItem(title: "Shuffle Favorites", action: #selector(shuffleWallpapers(_:)), keyEquivalent: "")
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

    private func scalingMenuItem() -> NSMenuItem {
        let parent = NSMenuItem(title: "Scaling", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "Scaling")

        for mode in WallpaperScalingMode.allCases {
            let item = NSMenuItem(title: mode.menuTitle, action: #selector(setScalingMode(_:)), keyEquivalent: "")
            item.representedObject = mode.rawValue
            item.target = self
            submenu.addItem(item)
            scalingItems[mode] = item
        }

        parent.submenu = submenu
        return parent
    }

    private func launchAtLoginMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        item.target = self
        item.state = launchAtLoginEnabled ? .on : .off
        launchAtLoginItem = item
        return item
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

        let choices: [WallpaperChoice]
        switch selection.source {
        case .all:
            choices = visibleChoices
        case .selected:
            choices = selectedShuffleChoiceIDs.compactMap { choicesByID[$0] }.filter(isVisible)
        case .favorites:
            choices = favoriteChoiceIDs.compactMap { choicesByID[$0] }.filter(isVisible)
        case .game(let game):
            choices = visibleRemoteWallpapers(for: game).map(WallpaperChoice.remote)
        }

        guard !choices.isEmpty else {
            return
        }

        onShuffleWallpapers(choices, selection.screenNumber)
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
        rebuildShuffleMenu()
        rebuildDisplaysMenu()
    }

    @objc private func toggleFavoriteChoice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else {
            return
        }

        if favoriteChoiceIDs.contains(id) {
            favoriteChoiceIDs.remove(id)
        } else {
            favoriteChoiceIDs.insert(id)
        }

        onUpdateFavoriteChoices(favoriteChoiceIDs)
        rebuildFavoritesMenu()
        rebuildShuffleMenu()
        rebuildDisplaysMenu()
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

        currentScalingMode = scalingMode
        updateScalingState()
        onSetScalingMode(scalingMode)
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        onToggleLaunchAtLogin()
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
        rebuildLanguageMenu()
        onSetTitleLanguage(language)
    }

    @objc private func resyncDisplays() {
        onResync()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func updateScalingState() {
        for (mode, item) in scalingItems {
            item.state = mode == currentScalingMode ? .on : .off
        }
    }

    private func displayTitle(for screen: NSScreen, index: Int) -> String {
        let frame = screen.frame
        let size = "\(Int(frame.width))x\(Int(frame.height))"
        let role = screen == NSScreen.main ? "Main Display" : "Display"
        return "\(role) \(index + 1) - \(size)"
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
