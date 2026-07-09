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
}
