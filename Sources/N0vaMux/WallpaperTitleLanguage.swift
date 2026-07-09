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

    func alignmentTitle(for alignment: WallpaperAlignment) -> String {
        switch (self, alignment) {
        case (.english, .center):
            return "Center"
        case (.english, .left):
            return "Left"
        case (.english, .right):
            return "Right"
        case (.english, .top):
            return "Top"
        case (.english, .bottom):
            return "Bottom"
        case (.japanese, .center):
            return "中央"
        case (.japanese, .left):
            return "左寄せ"
        case (.japanese, .right):
            return "右寄せ"
        case (.japanese, .top):
            return "上寄せ"
        case (.japanese, .bottom):
            return "下寄せ"
        }
    }
}
