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
    private let remoteWallpapersMenu = NSMenu(title: "N0va Desktop Wallpapers")
    private var remoteWallpapersByID: [String: RemoteWallpaperItem] = [:]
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
        rebuildWallpapersMenu(wallpapers: wallpapers)
    }

    func setRemoteWallpapers(_ wallpapers: [RemoteWallpaperItem]) {
        rebuildRemoteWallpapersMenu(wallpapers: wallpapers)
    }

    func setRemoteDownloadState(title: String) {
        replaceRemoteStatusItem(title: "Downloading \(title)...")
    }

    func clearRemoteDownloadState() {
        rebuildRemoteWallpapersMenu(wallpapers: Array(remoteWallpapersByID.values).sorted { $0.title < $1.title })
    }

    func setRemoteDownloadError(title: String) {
        replaceRemoteStatusItem(title: "Download failed: \(title)")
    }

    func setRemoteCatalogError() {
        replaceRemoteStatusItem(title: "Failed to load default wallpapers")
    }

    private func configure(wallpapers: [WallpaperItem], remoteWallpapers: [RemoteWallpaperItem]) {
        item.button?.title = "N0vaMux"
        item.button?.toolTip = "N0vaMux Deck"

        let menu = NSMenu()
        let remoteWallpapersItem = NSMenuItem(title: "N0va Desktop Wallpapers", action: nil, keyEquivalent: "")
        remoteWallpapersItem.submenu = remoteWallpapersMenu
        menu.addItem(remoteWallpapersItem)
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
        rebuildWallpapersMenu(wallpapers: wallpapers)
        rebuildRemoteWallpapersMenu(wallpapers: remoteWallpapers)
        updateScalingState()
    }

    private func rebuildWallpapersMenu(wallpapers: [WallpaperItem]) {
        wallpapersMenu.removeAllItems()

        guard !wallpapers.isEmpty else {
            let emptyItem = NSMenuItem(title: "No wallpapers found", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            wallpapersMenu.addItem(emptyItem)
            return
        }

        for wallpaper in wallpapers {
            let item = NSMenuItem(title: wallpaper.title, action: #selector(selectWallpaper(_:)), keyEquivalent: "")
            item.representedObject = wallpaper.url.path
            item.target = self
            wallpapersMenu.addItem(item)
        }
    }

    private func rebuildRemoteWallpapersMenu(wallpapers: [RemoteWallpaperItem]) {
        remoteWallpapersMenu.removeAllItems()
        remoteWallpapersByID = Dictionary(uniqueKeysWithValues: wallpapers.map { ($0.id, $0) })

        guard !wallpapers.isEmpty else {
            let emptyItem = NSMenuItem(title: "Loading default wallpapers...", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            remoteWallpapersMenu.addItem(emptyItem)
            return
        }

        for wallpaper in wallpapers {
            let item = NSMenuItem(title: wallpaper.title, action: #selector(selectRemoteWallpaper(_:)), keyEquivalent: "")
            item.representedObject = wallpaper.id
            item.target = self
            remoteWallpapersMenu.addItem(item)
        }
    }

    private func replaceRemoteStatusItem(title: String) {
        remoteWallpapersMenu.removeAllItems()
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        remoteWallpapersMenu.addItem(item)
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
