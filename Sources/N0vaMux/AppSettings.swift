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
        static let screenSaverIdleSeconds = "screenSaverIdleSeconds"
        static let wallpaperModeByProfile = "wallpaperModeByProfile"
        static let lastShuffleSpecByProfile = "lastShuffleSpecByProfile"
        static let shuffleIntervalSeconds = "shuffleIntervalSeconds"
        static let displayCropOffsets = "displayCropOffsets"
        static let displayScalingModes = "displayScalingModes"
        static let wallpaperScope = "wallpaperScope"
        static let favoriteCustomTitles = "favoriteCustomTitles"
        static let wallpaperCustomTitles = "wallpaperCustomTitles"
        static let wallpaperAlignment = "wallpaperAlignment"
        static let wallpaperCropOffsetX = "wallpaperCropOffsetX"
        static let wallpaperCropOffsetY = "wallpaperCropOffsetY"
    }

    private let defaults: UserDefaults

    /// Display profile that scopes the wallpaper state ("solo" = built-in
    /// only, "multi" = external displays attached). The app sets this before
    /// reading wallpaper state, so each profile keeps its own wallpapers,
    /// scope, and per-display assignments.
    var activeProfile: String = "solo"

    private func profiledKey(_ base: String) -> String {
        "\(base).\(activeProfile)"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var globalVideoURL: URL? {
        get {
            let path = defaults.string(forKey: profiledKey(Key.globalVideoPath))
                ?? defaults.string(forKey: Key.globalVideoPath)
            guard let path, !path.isEmpty else {
                return nil
            }
            return URL(fileURLWithPath: path)
        }
        set {
            defaults.set(newValue?.standardizedFileURL.path, forKey: profiledKey(Key.globalVideoPath))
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

    // Last-used wallpaper mode per display profile ("solo" = built-in display
    // only, "multi" = external displays attached). Values are "fixed" or
    // "shuffle:<sourceKey>". Restored softly when the profile changes.
    func wallpaperMode(forProfile profile: String) -> String? {
        (defaults.dictionary(forKey: Key.wallpaperModeByProfile) as? [String: String])?[profile]
    }

    func setWallpaperMode(_ mode: String, forProfile profile: String) {
        var modes = defaults.dictionary(forKey: Key.wallpaperModeByProfile) as? [String: String] ?? [:]
        modes[profile] = mode
        defaults.set(modes, forKey: Key.wallpaperModeByProfile)
    }

    // Last shuffle spec per profile, kept even while mode is "fixed" so the
    // mode toggle can jump back to the previous shuffle setup.
    func lastShuffleSpec(forProfile profile: String) -> String? {
        (defaults.dictionary(forKey: Key.lastShuffleSpecByProfile) as? [String: String])?[profile]
    }

    func setLastShuffleSpec(_ spec: String, forProfile profile: String) {
        var specs = defaults.dictionary(forKey: Key.lastShuffleSpecByProfile) as? [String: String] ?? [:]
        specs[profile] = spec
        defaults.set(specs, forKey: Key.lastShuffleSpecByProfile)
    }

    var shuffleIntervalSeconds: TimeInterval {
        get {
            let value = defaults.double(forKey: Key.shuffleIntervalSeconds)
            return value > 0 ? value : 600
        }
        set {
            defaults.set(newValue, forKey: Key.shuffleIntervalSeconds)
        }
    }

    // Per-display crop offsets ("x,y" strings keyed by display key); the
    // global wallpaperCropOffset is the fallback.
    var displayCropOffsets: [String: CGPoint] {
        get {
            let raw = defaults.dictionary(forKey: Key.displayCropOffsets) as? [String: String] ?? [:]
            var offsets: [String: CGPoint] = [:]
            for (key, value) in raw {
                let parts = value.split(separator: ",").compactMap { Double($0) }
                guard parts.count == 2 else {
                    continue
                }
                offsets[key] = CGPoint(x: parts[0], y: parts[1])
            }
            return offsets
        }
        set {
            let raw = newValue.mapValues { "\($0.x),\($0.y)" }
            defaults.set(raw, forKey: Key.displayCropOffsets)
        }
    }

    // -1 is the stored sentinel for "never" (property lists cannot hold
    // infinity); the API surface uses TimeInterval.infinity.
    var screenSaverIdleSeconds: TimeInterval {
        get {
            let value = defaults.double(forKey: Key.screenSaverIdleSeconds)
            if value < 0 {
                return .infinity
            }
            return value > 0 ? value : 180
        }
        set {
            defaults.set(newValue.isFinite ? newValue : -1, forKey: Key.screenSaverIdleSeconds)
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

    // Per-display scaling modes keyed by display key; the global scalingMode
    // is the fallback for displays without an entry.
    var displayScalingModes: [String: WallpaperScalingMode] {
        get {
            let raw = defaults.dictionary(forKey: Key.displayScalingModes) as? [String: String] ?? [:]
            return raw.compactMapValues(WallpaperScalingMode.init(rawValue:))
        }
        set {
            defaults.set(newValue.mapValues(\.rawValue), forKey: Key.displayScalingModes)
        }
    }

    // "all" = one wallpaper on every display; "perDisplay" = each display
    // uses its own. Both the global URL and per-display overrides are kept in
    // storage at all times, so toggling scope restores the previous setup.
    var wallpaperScopeIsAll: Bool {
        get {
            let value = defaults.string(forKey: profiledKey(Key.wallpaperScope))
                ?? defaults.string(forKey: Key.wallpaperScope)
            return (value ?? "all") == "all"
        }
        set {
            defaults.set(newValue ? "all" : "perDisplay", forKey: profiledKey(Key.wallpaperScope))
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
        defaults.set(paths, forKey: profiledKey(Key.displayVideoPaths))
    }


    func clearVideoURL(forDisplayKey displayKey: String) {
        var paths = displayVideoPaths()
        paths.removeValue(forKey: displayKey)
        defaults.set(paths, forKey: profiledKey(Key.displayVideoPaths))
    }

    private func displayVideoPaths() -> [String: String] {
        (defaults.dictionary(forKey: profiledKey(Key.displayVideoPaths)) as? [String: String])
            ?? (defaults.dictionary(forKey: Key.displayVideoPaths) as? [String: String])
            ?? [:]
    }
}
