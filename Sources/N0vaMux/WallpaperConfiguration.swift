import AVFoundation
import Foundation

struct WallpaperConfiguration: Equatable {
    var videoURL: URL?
    var scalingMode: WallpaperScalingMode
}

enum WallpaperScalingMode: String, CaseIterable, Equatable {
    case fill
    case fit
    case stretch

    var videoGravity: AVLayerVideoGravity {
        switch self {
        case .fill:
            return .resizeAspectFill
        case .fit:
            return .resizeAspect
        case .stretch:
            return .resize
        }
    }

    var menuTitle: String {
        switch self {
        case .fill:
            return "Center Crop"
        case .fit:
            return "Fit"
        case .stretch:
            return "Stretch"
        }
    }
}
