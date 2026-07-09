import Foundation

enum WallpaperTitleLanguage: String, CaseIterable, Sendable {
    case english
    case japanese

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .japanese:
            return "Japanese"
        }
    }

    func displayName(in interfaceLanguage: WallpaperTitleLanguage) -> String {
        switch (self, interfaceLanguage) {
        case (.english, .english):
            return "English"
        case (.japanese, .english):
            return "Japanese"
        case (.english, .japanese):
            return "英語"
        case (.japanese, .japanese):
            return "日本語"
        }
    }

    func scalingTitle(for mode: WallpaperScalingMode) -> String {
        switch (self, mode) {
        case (.english, .fill):
            return "Center Crop"
        case (.english, .fit):
            return "Fit"
        case (.english, .stretch):
            return "Stretch"
        case (.japanese, .fill):
            return "中央クロップ"
        case (.japanese, .fit):
            return "全体表示"
        case (.japanese, .stretch):
            return "引き伸ばし"
        }
    }
}
