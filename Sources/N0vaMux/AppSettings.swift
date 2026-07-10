import Foundation

final class AppSettings {
    private enum Key {
        static let globalVideoPath = "globalVideoPath"
        static let displayVideoPaths = "displayVideoPaths"
        static let scalingMode = "scalingMode"
        static let selectedShuffleChoiceIDs = "selectedShuffleChoiceIDs"
        static let favoriteChoiceIDs = "favoriteChoiceIDs"
        static let enabledGames = "enabledGames"
        static let originalDesktopImagePaths = "originalDesktopImagePaths"
        static let titleLanguage = "titleLanguage"
        static let preventDisplaySleepOnPower = "preventDisplaySleepOnPower"
        static let autoLockScreenPoster = "autoLockScreenPoster"
        static let screenSaverMode = "screenSaverMode"
        static let favoriteCustomTitles = "favoriteCustomTitles"
        static let wallpaperCustomTitles = "wallpaperCustomTitles"
        static let wallpaperAlignment = "wallpaperAlignment"
        static let wallpaperCropOffsetX = "wallpaperCropOffsetX"
        static let wallpaperCropOffsetY = "wallpaperCropOffsetY"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var globalVideoURL: URL? {
        get {
            guard let path = defaults.string(forKey: Key.globalVideoPath), !path.isEmpty else {
                return nil
            }
            return URL(fileURLWithPath: path)
        }
        set {
            defaults.set(newValue?.standardizedFileURL.path, forKey: Key.globalVideoPath)
        }
    }

    var scalingMode: WallpaperScalingMode {
        get {
            guard
                let rawValue = defaults.string(forKey: Key.scalingMode),
                let mode = WallpaperScalingMode(rawValue: rawValue)
            else {
                return .fill
            }
            return mode
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.scalingMode)
        }
    }

    var selectedShuffleChoiceIDs: Set<String> {
        get {
            Set(defaults.stringArray(forKey: Key.selectedShuffleChoiceIDs) ?? [])
        }
        set {
            defaults.set(Array(newValue).sorted(), forKey: Key.selectedShuffleChoiceIDs)
        }
    }

    var favoriteChoiceIDs: Set<String> {
        get {
            Set(defaults.stringArray(forKey: Key.favoriteChoiceIDs) ?? [])
        }
        set {
            defaults.set(Array(newValue).sorted(), forKey: Key.favoriteChoiceIDs)
        }
    }

    var enabledGames: Set<WallpaperGame> {
        get {
            guard let rawValues = defaults.stringArray(forKey: Key.enabledGames) else {
                return Set(WallpaperGame.allCases)
            }
            return Set(rawValues.compactMap(WallpaperGame.init(rawValue:)))
        }
        set {
            defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.enabledGames)
        }
    }

    var titleLanguage: WallpaperTitleLanguage {
        get {
            guard
                let rawValue = defaults.string(forKey: Key.titleLanguage),
                let language = WallpaperTitleLanguage(rawValue: rawValue)
            else {
                return .english
            }
            return language
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.titleLanguage)
        }
    }

    var preventDisplaySleepOnPower: Bool {
        get {
            defaults.bool(forKey: Key.preventDisplaySleepOnPower)
        }
        set {
            defaults.set(newValue, forKey: Key.preventDisplaySleepOnPower)
        }
    }

    var autoLockScreenPoster: Bool {
        get {
            defaults.bool(forKey: Key.autoLockScreenPoster)
        }
        set {
            defaults.set(newValue, forKey: Key.autoLockScreenPoster)
        }
    }

    var screenSaverMode: Bool {
        get {
            defaults.bool(forKey: Key.screenSaverMode)
        }
        set {
            defaults.set(newValue, forKey: Key.screenSaverMode)
        }
    }

    // User-chosen display names for favorited wallpapers, keyed by choice ID.
    var favoriteCustomTitles: [String: String] {
        get {
            defaults.dictionary(forKey: Key.favoriteCustomTitles) as? [String: String] ?? [:]
        }
        set {
            defaults.set(newValue, forKey: Key.favoriteCustomTitles)
        }
    }

    // User-chosen display names for all wallpaper menus, keyed by choice ID.
    var wallpaperCustomTitles: [String: String] {
        get {
            defaults.dictionary(forKey: Key.wallpaperCustomTitles) as? [String: String] ?? [:]
        }
        set {
            defaults.set(newValue, forKey: Key.wallpaperCustomTitles)
        }
    }

    var wallpaperCropOffset: CGPoint {
        get {
            if defaults.object(forKey: Key.wallpaperCropOffsetX) != nil {
                return CGPoint(
                    x: defaults.double(forKey: Key.wallpaperCropOffsetX),
                    y: defaults.double(forKey: Key.wallpaperCropOffsetY)
                )
            }

            // Migrate from the older five-way alignment preset if present.
            if
                let rawValue = defaults.string(forKey: Key.wallpaperAlignment),
                let alignment = WallpaperAlignment(rawValue: rawValue)
            {
                return alignment.cropOffset
            }

            return WallpaperConfiguration.centeredCropOffset
        }
        set {
            defaults.set(Double(newValue.x), forKey: Key.wallpaperCropOffsetX)
            defaults.set(Double(newValue.y), forKey: Key.wallpaperCropOffsetY)
        }
    }

    // Original macOS desktop pictures, saved before Set Lock Screen Poster
    // overwrites them so they can be restored when the app quits.
    var originalDesktopImagePaths: [String: String] {
        get {
            defaults.dictionary(forKey: Key.originalDesktopImagePaths) as? [String: String] ?? [:]
        }
        set {
            defaults.set(newValue, forKey: Key.originalDesktopImagePaths)
        }
    }

    func videoURL(forDisplayKey displayKey: String) -> URL? {
        guard let path = displayVideoPaths()[displayKey], !path.isEmpty else {
            return nil
        }
        return URL(fileURLWithPath: path)
    }

    func displayVideoURLs() -> [String: URL] {
        displayVideoPaths().compactMapValues { path in
            guard !path.isEmpty else {
                return nil
            }
            return URL(fileURLWithPath: path)
        }
    }

    func setVideoURL(_ videoURL: URL?, forDisplayKey displayKey: String) {
        var paths = displayVideoPaths()
        paths[displayKey] = videoURL?.standardizedFileURL.path
        defaults.set(paths, forKey: Key.displayVideoPaths)
    }

    func clearAllDisplayVideoURLs() {
        defaults.set([String: String](), forKey: Key.displayVideoPaths)
    }

    func clearVideoURL(forDisplayKey displayKey: String) {
        var paths = displayVideoPaths()
        paths.removeValue(forKey: displayKey)
        defaults.set(paths, forKey: Key.displayVideoPaths)
    }

    private func displayVideoPaths() -> [String: String] {
        defaults.dictionary(forKey: Key.displayVideoPaths) as? [String: String] ?? [:]
    }
}
