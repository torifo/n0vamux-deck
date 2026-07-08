import AppKit

@MainActor
final class WallpaperWindowManager {
    private var configuration: WallpaperConfiguration
    private var controllersByScreenNumber: [NSNumber: WallpaperWindowController] = [:]

    init(configuration: WallpaperConfiguration) {
        self.configuration = configuration
    }

    func syncWithCurrentScreens(rebuild: Bool = false) {
        if rebuild {
            closeAll()
        }

        let screens = NSScreen.screens
        let activeScreenNumbers = Set(screens.compactMap(Self.screenNumber(for:)))
        let staleScreenNumbers = controllersByScreenNumber.keys.filter { !activeScreenNumbers.contains($0) }

        for screenNumber in staleScreenNumbers {
            controllersByScreenNumber.removeValue(forKey: screenNumber)?.close()
        }

        for screen in screens {
            guard let screenNumber = Self.screenNumber(for: screen) else {
                continue
            }

            if let controller = controllersByScreenNumber[screenNumber] {
                controller.updateFrame(screen.frame)
                controller.show()
            } else {
                let controller = WallpaperWindowController(screen: screen, configuration: configuration)
                controllersByScreenNumber[screenNumber] = controller
                controller.show()
            }
        }
    }

    func setVideoURL(_ videoURL: URL?) {
        configuration.videoURL = videoURL
        rebuildAll()
    }

    func setScalingMode(_ scalingMode: WallpaperScalingMode) {
        configuration.scalingMode = scalingMode
        rebuildAll()
    }

    func closeAll() {
        controllersByScreenNumber.values.forEach { $0.close() }
        controllersByScreenNumber.removeAll()
    }

    private func rebuildAll() {
        closeAll()
        syncWithCurrentScreens()
    }

    private static func screenNumber(for screen: NSScreen) -> NSNumber? {
        screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
    }
}
