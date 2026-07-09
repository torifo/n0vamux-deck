import AVFoundation
import Foundation
import QuartzCore

struct WallpaperConfiguration: Equatable {
    var videoURL: URL?
    var scalingMode: WallpaperScalingMode
    var alignment: WallpaperAlignment = .center
}

/// Which part of the media stays visible when Fill crops it: e.g. a portrait
/// character standing on the right side of the artwork can be kept on screen
/// by aligning right.
enum WallpaperAlignment: String, CaseIterable, Equatable {
    case center
    case left
    case right
    case top
    case bottom

    /// Aspect-fill rect for media of `mediaSize` inside `bounds`, positioned
    /// so the aligned edge of the media stays visible.
    func fillFrame(mediaSize: CGSize, bounds: CGRect) -> CGRect {
        guard mediaSize.width > 0, mediaSize.height > 0, bounds.width > 0, bounds.height > 0 else {
            return bounds
        }

        let scale = max(bounds.width / mediaSize.width, bounds.height / mediaSize.height)
        let size = CGSize(width: mediaSize.width * scale, height: mediaSize.height * scale)
        var origin = CGPoint(
            x: bounds.midX - size.width / 2,
            y: bounds.midY - size.height / 2
        )

        switch self {
        case .center:
            break
        case .left:
            origin.x = bounds.minX
        case .right:
            origin.x = bounds.maxX - size.width
        case .top:
            origin.y = bounds.maxY - size.height
        case .bottom:
            origin.y = bounds.minY
        }

        return CGRect(origin: origin, size: size)
    }
}

enum WallpaperMedia {
    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "webp", "gif", "bmp", "tiff"]

    static func isImageURL(_ url: URL) -> Bool {
        imageExtensions.contains(url.pathExtension.lowercased())
    }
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

    var layerContentsGravity: CALayerContentsGravity {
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
