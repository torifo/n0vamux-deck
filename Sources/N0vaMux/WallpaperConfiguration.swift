import AVFoundation
import Foundation
import QuartzCore

struct WallpaperConfiguration: Equatable {
    var videoURL: URL?
    var scalingMode: WallpaperScalingMode
    /// Which part of the media stays visible when Fill crops it, as a
    /// normalized offset: x 0=left edge, 1=right edge; y 0=bottom, 1=top.
    /// (0.5, 0.5) is a centered crop.
    var cropOffset: CGPoint = CGPoint(x: 0.5, y: 0.5)

    static let centeredCropOffset = CGPoint(x: 0.5, y: 0.5)

    /// Aspect-fill rect for media of `mediaSize` inside `bounds`, shifted so
    /// the normalized `offset` part of the media stays visible.
    static func fillFrame(mediaSize: CGSize, bounds: CGRect, offset: CGPoint) -> CGRect {
        guard mediaSize.width > 0, mediaSize.height > 0, bounds.width > 0, bounds.height > 0 else {
            return bounds
        }

        let scale = max(bounds.width / mediaSize.width, bounds.height / mediaSize.height)
        let size = CGSize(width: mediaSize.width * scale, height: mediaSize.height * scale)
        let clampedX = min(max(offset.x, 0), 1)
        let clampedY = min(max(offset.y, 0), 1)
        let origin = CGPoint(
            x: bounds.minX + (bounds.width - size.width) * clampedX,
            y: bounds.minY + (bounds.height - size.height) * clampedY
        )
        return CGRect(origin: origin, size: size)
    }
}

/// Preset crop positions; each maps to a normalized crop offset.
enum WallpaperAlignment: String, CaseIterable, Equatable {
    case center
    case left
    case right
    case top
    case bottom

    var cropOffset: CGPoint {
        switch self {
        case .center:
            return CGPoint(x: 0.5, y: 0.5)
        case .left:
            return CGPoint(x: 0, y: 0.5)
        case .right:
            return CGPoint(x: 1, y: 0.5)
        case .top:
            return CGPoint(x: 0.5, y: 1)
        case .bottom:
            return CGPoint(x: 0.5, y: 0)
        }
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
