import AppKit
import AVFoundation

@MainActor
final class LockScreenPosterExporter {
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func setLockScreenPosters(using configurations: [(screen: NSScreen, configuration: WallpaperConfiguration)]) async throws {
        let outputDirectory = try posterDirectory()

        for (index, entry) in configurations.enumerated() {
            guard let videoURL = entry.configuration.videoURL else {
                continue
            }

            let image = try await posterImage(from: videoURL, for: entry.screen)
            let destinationURL = outputDirectory.appendingPathComponent("Lock Screen Poster \(index + 1).png")
            try writePNG(image, to: destinationURL)
            try NSWorkspace.shared.setDesktopImageURL(destinationURL, for: entry.screen, options: desktopImageOptions())
        }
    }

    private func posterDirectory() throws -> URL {
        let applicationSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        let directory = applicationSupport.appendingPathComponent("N0vaMux Deck/Lock Screen Posters", isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func posterImage(from videoURL: URL, for screen: NSScreen) async throws -> NSImage {
        if WallpaperMedia.isImageURL(videoURL) {
            guard
                let source = CGImageSourceCreateWithURL(videoURL as CFURL, nil),
                let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
            else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let targetSize = pixelSize(for: screen)
            let croppedImage = centerCroppedImage(cgImage, targetSize: targetSize)
            return NSImage(cgImage: croppedImage, size: NSSize(width: targetSize.width, height: targetSize.height))
        }

        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        let time = CMTime(seconds: 1, preferredTimescale: 600)
        let cgImage = try await Task.detached(priority: .userInitiated) {
            try generator.copyCGImage(at: time, actualTime: nil)
        }.value

        let targetSize = pixelSize(for: screen)
        let croppedImage = centerCroppedImage(cgImage, targetSize: targetSize)
        return NSImage(cgImage: croppedImage, size: NSSize(width: targetSize.width, height: targetSize.height))
    }

    private func pixelSize(for screen: NSScreen) -> CGSize {
        let scale = screen.backingScaleFactor
        return CGSize(width: screen.frame.width * scale, height: screen.frame.height * scale)
    }

    private func centerCroppedImage(_ image: CGImage, targetSize: CGSize) -> CGImage {
        let sourceWidth = CGFloat(image.width)
        let sourceHeight = CGFloat(image.height)
        let sourceAspect = sourceWidth / sourceHeight
        let targetAspect = targetSize.width / targetSize.height

        let cropRect: CGRect
        if sourceAspect > targetAspect {
            let width = sourceHeight * targetAspect
            cropRect = CGRect(x: (sourceWidth - width) / 2, y: 0, width: width, height: sourceHeight)
        } else {
            let height = sourceWidth / targetAspect
            cropRect = CGRect(x: 0, y: (sourceHeight - height) / 2, width: sourceWidth, height: height)
        }

        let cropped = image.cropping(to: cropRect.integral) ?? image
        guard
            let context = CGContext(
                data: nil,
                width: Int(targetSize.width),
                height: Int(targetSize.height),
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else {
            return cropped
        }

        context.interpolationQuality = .high
        context.draw(cropped, in: CGRect(origin: .zero, size: targetSize))
        return context.makeImage() ?? cropped
    }

    private func writePNG(_ image: NSImage, to url: URL) throws {
        guard
            let tiffData = image.tiffRepresentation,
            let bitmap = NSBitmapImageRep(data: tiffData),
            let pngData = bitmap.representation(using: .png, properties: [:])
        else {
            throw CocoaError(.fileWriteUnknown)
        }

        try pngData.write(to: url, options: .atomic)
    }

    private func desktopImageOptions() -> [NSWorkspace.DesktopImageOptionKey: Any] {
        [
            .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
            .allowClipping: true
        ]
    }
}
