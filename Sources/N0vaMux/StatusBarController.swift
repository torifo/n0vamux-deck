import AppKit

@MainActor
final class StatusBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onSelectWallpaper: (WallpaperItem) -> Void
    private let onSelectRemoteWallpaper: (RemoteWallpaperItem) -> Void
    private let onOpenVideo: () -> Void
    private let onImportVideos: () -> Void
    private let onOpenWallpaperFolder: () -> Void
    private let onSetScalingMode: (WallpaperScalingMode) -> Void
    private let onResync: () -> Void
    private let wallpapersMenu = NSMenu(title: "Wallpapers")
    private var remoteWallpapersByID: [String: RemoteWallpaperItem] = [:]
    private var localWallpapers: [WallpaperItem] = []
    private var remoteWallpapers: [RemoteWallpaperItem] = []
    private var remoteStatusTitle: String?
    private var scalingItems: [WallpaperScalingMode: NSMenuItem] = [:]
    private var currentScalingMode: WallpaperScalingMode

    init(
        wallpapers: [WallpaperItem],
        remoteWallpapers: [RemoteWallpaperItem],
        initialScalingMode: WallpaperScalingMode,
        onSelectWallpaper: @escaping (WallpaperItem) -> Void,
        onSelectRemoteWallpaper: @escaping (RemoteWallpaperItem) -> Void,
        onOpenVideo: @escaping () -> Void,
        onImportVideos: @escaping () -> Void,
        onOpenWallpaperFolder: @escaping () -> Void,
        onSetScalingMode: @escaping (WallpaperScalingMode) -> Void,
        onResync: @escaping () -> Void
    ) {
        currentScalingMode = initialScalingMode
        self.onSelectWallpaper = onSelectWallpaper
        self.onSelectRemoteWallpaper = onSelectRemoteWallpaper
        self.onOpenVideo = onOpenVideo
        self.onImportVideos = onImportVideos
        self.onOpenWallpaperFolder = onOpenWallpaperFolder
        self.onSetScalingMode = onSetScalingMode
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

    private func configure(wallpapers: [WallpaperItem], remoteWallpapers: [RemoteWallpaperItem]) {
        item.button?.title = "N0vaMux"
        item.button?.toolTip = "N0vaMux Deck"

        let menu = NSMenu()
        let wallpapersItem = NSMenuItem(title: "Wallpapers", action: nil, keyEquivalent: "")
        wallpapersItem.submenu = wallpapersMenu
        menu.addItem(wallpapersItem)
        menu.addItem(NSMenuItem(title: "Open Video...", action: #selector(openVideo), keyEquivalent: "o"))
        menu.addItem(NSMenuItem(title: "Import Videos...", action: #selector(importVideos), keyEquivalent: "i"))
        menu.addItem(NSMenuItem(title: "Open Wallpaper Folder", action: #selector(openWallpaperFolder), keyEquivalent: ""))
        menu.addItem(scalingMenuItem())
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
        updateScalingState()
    }

    private func rebuildWallpapersMenu() {
        wallpapersMenu.removeAllItems()
        remoteWallpapersByID = Dictionary(uniqueKeysWithValues: remoteWallpapers.map { ($0.id, $0) })

        if let remoteStatusTitle {
            addDisabledItem(title: remoteStatusTitle, to: wallpapersMenu)
            wallpapersMenu.addItem(.separator())
        }

        if remoteWallpapers.isEmpty {
            addDisabledItem(title: "Loading N0va Desktop wallpapers...", to: wallpapersMenu)
        } else {
            addDisabledItem(title: "N0va Desktop Wallpapers", to: wallpapersMenu)
            for wallpaper in remoteWallpapers {
                let item = NSMenuItem(title: wallpaper.title, action: #selector(selectRemoteWallpaper(_:)), keyEquivalent: "")
                item.representedObject = wallpaper.id
                item.target = self
                wallpapersMenu.addItem(item)
            }
        }

        if !localWallpapers.isEmpty {
            wallpapersMenu.addItem(.separator())
            addDisabledItem(title: "Local Videos", to: wallpapersMenu)
            for wallpaper in localWallpapers {
                let item = NSMenuItem(title: wallpaper.title, action: #selector(selectWallpaper(_:)), keyEquivalent: "")
                item.representedObject = wallpaper.url.path
                item.target = self
                wallpapersMenu.addItem(item)
            }
        }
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

    @objc private func selectWallpaper(_ sender: NSMenuItem) {
        guard let path = sender.representedObject as? String else {
            return
        }

        let url = URL(fileURLWithPath: path)
        onSelectWallpaper(WallpaperItem(title: url.deletingPathExtension().lastPathComponent, url: url))
    }

    @objc private func selectRemoteWallpaper(_ sender: NSMenuItem) {
        guard
            let id = sender.representedObject as? String,
            let wallpaper = remoteWallpapersByID[id]
        else {
            return
        }

        onSelectRemoteWallpaper(wallpaper)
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
}
