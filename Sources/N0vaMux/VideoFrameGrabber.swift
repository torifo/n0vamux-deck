import AVFoundation

/// Pulls a single still frame out of a video file. Shared by the lock screen
/// poster and the wallpaper's still fallback, so both show the same frame.
enum VideoFrameGrabber {
    static func frame(from videoURL: URL, atSeconds seconds: Double = 1) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: videoURL))
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        return try await generator.image(at: time).image
    }
}
