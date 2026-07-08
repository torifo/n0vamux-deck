import AppKit

@MainActor
final class WallpaperWindowManager {
    private let videoURL: URL?
    private var controllersByScreenNumber: [NSNumber: WallpaperWindowController] = [:]

    init(videoURL: URL?) {
        self.videoURL = videoURL
    }

    func syncWithCurrentScreens() {
        let screens = NSScreen.screens
        let activeScreenNumbers = Set(screens.compactMap(Self.screenNumber(for:)))

        for (screenNumber, controller) in controllersByScreenNumber where !activeScreenNumbers.contains(screenNumber) {
            controller.close()
            controllersByScreenNumber.removeValue(forKey: screenNumber)
        }

        for screen in screens {
            guard let screenNumber = Self.screenNumber(for: screen) else {
                continue
            }

            if let controller = controllersByScreenNumber[screenNumber] {
                controller.updateFrame(screen.frame)
                controller.show()
            } else {
                let controller = WallpaperWindowController(screen: screen, videoURL: videoURL)
                controllersByScreenNumber[screenNumber] = controller
                controller.show()
            }
        }
    }

    func closeAll() {
        controllersByScreenNumber.values.forEach { $0.close() }
        controllersByScreenNumber.removeAll()
    }

    private static func screenNumber(for screen: NSScreen) -> NSNumber? {
        screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
    }
}
