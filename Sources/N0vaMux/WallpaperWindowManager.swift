import AppKit

@MainActor
final class WallpaperWindowManager {
    private var configuration: WallpaperConfiguration
    private var configurationsByScreenNumber: [NSNumber: WallpaperConfiguration] = [:]
    private var controllersByScreenNumber: [NSNumber: WallpaperWindowController] = [:]
    // Per-display crop offsets layered over whatever configuration applies;
    // kept separate so they never pin a display to a stale video URL.
    private var cropOffsetsByScreenNumber: [NSNumber: CGPoint] = [:]
    private var scalingModesByScreenNumber: [NSNumber: WallpaperScalingMode] = [:]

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
                controller.updateConfiguration(configuration(for: screenNumber))
                controller.show()
            } else {
                let controller = WallpaperWindowController(screen: screen, configuration: configuration(for: screenNumber))
                controllersByScreenNumber[screenNumber] = controller
                controller.show()
            }
        }
    }

    func setVideoURL(_ videoURL: URL?) {
        configuration.videoURL = videoURL
        // A global selection must win everywhere: drop per-display overrides,
        // otherwise displays with an override never visibly change.
        configurationsByScreenNumber.removeAll()
        rebuildAll()
    }

    func setVideoURL(_ videoURL: URL?, for screenNumber: NSNumber?) {
        guard let screenNumber else {
            setVideoURL(videoURL)
            return
        }

        var screenConfiguration = configuration(for: screenNumber)
        screenConfiguration.videoURL = videoURL
        configurationsByScreenNumber[screenNumber] = screenConfiguration
        controllersByScreenNumber[screenNumber]?.updateConfiguration(screenConfiguration)
    }

    func clearConfiguration(for screenNumber: NSNumber) {
        configurationsByScreenNumber.removeValue(forKey: screenNumber)
        controllersByScreenNumber[screenNumber]?.updateConfiguration(configuration)
    }

    func activeScreenNumbers() -> [NSNumber] {
        NSScreen.screens.compactMap(DisplayIdentity.screenNumber(for:))
    }

    func currentScreenConfigurations() -> [(screen: NSScreen, configuration: WallpaperConfiguration)] {
        NSScreen.screens.compactMap { screen in
            guard let screenNumber = DisplayIdentity.screenNumber(for: screen) else {
                return nil
            }

            return (screen, configuration(for: screenNumber))
        }
    }

    func setScalingMode(_ scalingMode: WallpaperScalingMode, for screenNumber: NSNumber? = nil) {
        if let screenNumber {
            scalingModesByScreenNumber[screenNumber] = scalingMode
            controllersByScreenNumber[screenNumber]?.updateConfiguration(configuration(for: screenNumber))
            return
        }

        // Global: applies everywhere and clears per-display overrides.
        configuration.scalingMode = scalingMode
        scalingModesByScreenNumber.removeAll()
        for key in configurationsByScreenNumber.keys {
            configurationsByScreenNumber[key]?.scalingMode = scalingMode
        }
        rebuildAll()
    }

    func setCropOffset(_ offset: CGPoint, for screenNumber: NSNumber? = nil) {
        if let screenNumber {
            cropOffsetsByScreenNumber[screenNumber] = offset
            controllersByScreenNumber[screenNumber]?.updateCropOffset(offset)
            return
        }

        // Global: applies everywhere and clears per-display overrides.
        configuration.cropOffset = offset
        cropOffsetsByScreenNumber.removeAll()
        for key in configurationsByScreenNumber.keys {
            configurationsByScreenNumber[key]?.cropOffset = offset
        }
        // Applied in place: no window rebuild, so live slider dragging is smooth.
        for controller in controllersByScreenNumber.values {
            controller.updateCropOffset(offset)
        }
    }

    func closeAll() {
        controllersByScreenNumber.values.forEach { $0.close() }
        controllersByScreenNumber.removeAll()
    }

    private func rebuildAll() {
        closeAll()
        syncWithCurrentScreens()
    }

    private func configuration(for screenNumber: NSNumber) -> WallpaperConfiguration {
        var resolved = configurationsByScreenNumber[screenNumber] ?? configuration
        if let offset = cropOffsetsByScreenNumber[screenNumber] {
            resolved.cropOffset = offset
        }
        if let scalingMode = scalingModesByScreenNumber[screenNumber] {
            resolved.scalingMode = scalingMode
        }
        return resolved
    }

    private static func screenNumber(for screen: NSScreen) -> NSNumber? {
        DisplayIdentity.screenNumber(for: screen)
    }
}
