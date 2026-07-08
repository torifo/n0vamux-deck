import AppKit

@MainActor
final class StatusBarController {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onOpenVideo: () -> Void
    private let onSetScalingMode: (WallpaperScalingMode) -> Void
    private let onResync: () -> Void
    private var scalingItems: [WallpaperScalingMode: NSMenuItem] = [:]
    private var currentScalingMode: WallpaperScalingMode

    init(
        initialScalingMode: WallpaperScalingMode,
        onOpenVideo: @escaping () -> Void,
        onSetScalingMode: @escaping (WallpaperScalingMode) -> Void,
        onResync: @escaping () -> Void
    ) {
        currentScalingMode = initialScalingMode
        self.onOpenVideo = onOpenVideo
        self.onSetScalingMode = onSetScalingMode
        self.onResync = onResync
        configure()
    }

    private func configure() {
        item.button?.title = "N0vaMux"
        item.button?.toolTip = "N0vaMux Deck"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Video...", action: #selector(openVideo), keyEquivalent: "o"))
        menu.addItem(scalingMenuItem())
        menu.addItem(NSMenuItem(title: "Resync Displays", action: #selector(resyncDisplays), keyEquivalent: "r"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit N0vaMux", action: #selector(quit), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        self.item.menu = menu
        updateScalingState()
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

    @objc private func openVideo() {
        onOpenVideo()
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
