import AppKit
import AVFoundation

@MainActor
final class VideoWallpaperView: NSView {
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    private var playerLooper: AVPlayerLooper?
    private var imageLayer: CALayer?
    private var scalingMode: WallpaperScalingMode = .fill
    private var cropOffset: CGPoint = WallpaperConfiguration.centeredCropOffset
    private var mediaSize: CGSize?
    private var isStopped = false

    init(configuration: WallpaperConfiguration) {
        super.init(frame: .zero)
        autoresizingMask = [.width, .height]
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        scalingMode = configuration.scalingMode
        cropOffset = configuration.cropOffset

        if let videoURL = configuration.videoURL {
            if WallpaperMedia.isImageURL(videoURL) {
                configureImage(imageURL: videoURL)
            } else {
                configurePlayer(videoURL: videoURL)
            }
        } else {
            configurePlaceholder()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // AppKit can keep a removed view alive long after it leaves the
        // window, so don't wait for deallocation: stop decoding now.
        if window == nil {
            stopPlayback()
        }
    }

    /// Stops playback for good. Runs when the view leaves its window, and
    /// when that window closes (closing does not detach the view, so the
    /// window controllers call this themselves).
    func stopPlayback() {
        guard !isStopped else {
            return
        }
        isStopped = true
        tearDownPlayer()
    }

    override func layout() {
        super.layout()
        playerLayer?.frame = mediaFrame()
        imageLayer?.frame = mediaFrame()
    }

    /// The frame the media layer should occupy. For Fill with a non-center
    /// alignment (and a known media size) the layer itself is sized to the
    /// aspect-fill rect and stretched into it, so the chosen edge stays
    /// visible instead of always cropping around the center.
    private func mediaFrame() -> CGRect {
        guard
            scalingMode == .fill,
            cropOffset != WallpaperConfiguration.centeredCropOffset,
            let mediaSize
        else {
            return bounds
        }

        return WallpaperConfiguration.fillFrame(mediaSize: mediaSize, bounds: bounds, offset: cropOffset)
    }

    private var usesAlignedFill: Bool {
        scalingMode == .fill && cropOffset != WallpaperConfiguration.centeredCropOffset
    }

    /// Lightweight live update for the position adjuster: repositions the
    /// media layer without recreating the player or crossfading.
    func updateCropOffset(_ offset: CGPoint) {
        cropOffset = offset

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let imageLayer {
            imageLayer.contentsGravity = usesAlignedFill ? .resize : scalingMode.layerContentsGravity
            imageLayer.frame = mediaFrame()
        }
        if let playerLayer {
            playerLayer.videoGravity = usesAlignedFill ? .resize : scalingMode.videoGravity
            playerLayer.frame = mediaFrame()
            if usesAlignedFill, mediaSize == nil, let asset = player?.currentItem?.asset {
                loadVideoSize(from: asset)
            }
        }
        CATransaction.commit()
    }

    private func configureImage(imageURL: URL) {
        guard let image = NSImage(contentsOf: imageURL) else {
            configurePlaceholder()
            return
        }

        var proposedRect = NSRect(origin: .zero, size: image.size)
        guard let cgImage = image.cgImage(forProposedRect: &proposedRect, context: nil, hints: nil) else {
            configurePlaceholder()
            return
        }

        mediaSize = CGSize(width: cgImage.width, height: cgImage.height)
        let imageLayer = CALayer()
        imageLayer.contents = cgImage
        imageLayer.contentsGravity = usesAlignedFill ? .resize : scalingMode.layerContentsGravity
        imageLayer.frame = mediaFrame()
        layer?.masksToBounds = true
        layer?.addSublayer(imageLayer)
        self.imageLayer = imageLayer
    }

    private func configurePlayer(videoURL: URL) {
        let item = AVPlayerItem(url: videoURL)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true

        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = usesAlignedFill ? .resize : scalingMode.videoGravity
        playerLayer.frame = bounds
        layer?.masksToBounds = true
        layer?.addSublayer(playerLayer)

        self.player = player
        self.playerLayer = playerLayer
        playerLooper = AVPlayerLooper(player: player, templateItem: item)
        player.play()

        if usesAlignedFill {
            loadVideoSize(from: item.asset)
        }
    }

    private func tearDownPlayer() {
        playerLooper?.disableLooping()
        playerLooper = nil
        player?.pause()
        player = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
    }

    private func loadVideoSize(from asset: AVAsset) {
        Task { [weak self] in
            guard
                let track = try? await asset.loadTracks(withMediaType: .video).first,
                let naturalSize = try? await track.load(.naturalSize),
                naturalSize.width > 0, naturalSize.height > 0
            else {
                return
            }

            await MainActor.run { [weak self] in
                guard let self else {
                    return
                }
                self.mediaSize = naturalSize
                self.playerLayer?.frame = self.mediaFrame()
            }
        }
    }

    private func configurePlaceholder() {
        let text = NSTextField(labelWithString: "N0vaMux")
        text.font = .systemFont(ofSize: 48, weight: .semibold)
        text.textColor = .white
        text.translatesAutoresizingMaskIntoConstraints = false
        addSubview(text)

        NSLayoutConstraint.activate([
            text.centerXAnchor.constraint(equalTo: centerXAnchor),
            text.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
}
