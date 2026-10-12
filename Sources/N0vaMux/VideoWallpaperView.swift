import AppKit
import AVFoundation

/// Posted when a wallpaper view gives up on video and falls back to a still
/// frame (`degraded` true), and withdrawn when that view stops (`degraded`
/// false), so the menu bar can ask the user to resync.
enum WallpaperPlaybackHealth {
    static let didChange = Notification.Name("N0vaMuxWallpaperPlaybackHealthDidChange")
    static let viewIDKey = "viewID"
    static let degradedKey = "degraded"
}

@MainActor
final class VideoWallpaperView: NSView {
    /// How often the playhead is sampled, to catch playback that has silently
    /// stopped while every status still reads fine.
    private static let watchdogInterval: TimeInterval = 2
    /// Player rebuilds tried before settling on a still frame.
    private static let maxPlayerRebuilds = 2
    private static let rebuildDelay: Duration = .seconds(1)
    /// About a minute of healthy playback while visible restores the rebuild
    /// budget, so a rare hiccup days apart is still retried, while a file that
    /// keeps stalling cannot loop through rebuilds forever.
    private static let rebuildBudgetResetSamples = 30

    private let healthID = UUID()
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    private var playerLooper: AVPlayerLooper?
    private var imageLayer: CALayer?
    private var scalingMode: WallpaperScalingMode = .fill
    private var cropOffset: CGPoint = WallpaperConfiguration.centeredCropOffset
    private var mediaSize: CGSize?
    private var videoURL: URL?
    private var looperStatusObservation: NSKeyValueObservation?
    private var watchdog: Timer?
    private var stallDetector = PlaybackStallDetector()
    private var rebuildsUsed = 0
    private var isRecovering = false
    private var isShowingStillFallback = false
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

    /// Stops playback for good and withdraws any still-frame warning. Runs when
    /// the view leaves its window, and when that window closes (closing does
    /// not detach the view, so the window controllers call this themselves).
    func stopPlayback() {
        guard !isStopped else {
            return
        }
        isStopped = true
        tearDownPlayer()
        if isShowingStillFallback {
            isShowingStillFallback = false
            postPlaybackHealth(degraded: false)
        }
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

        showStill(cgImage)
    }

    /// Shows a single image with the same scaling and alignment a video
    /// would get, for image wallpapers and for the still fallback.
    private func showStill(_ cgImage: CGImage) {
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
        self.videoURL = videoURL
        let item = AVPlayerItem(url: videoURL)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true

        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = usesAlignedFill ? .resize : scalingMode.videoGravity
        // A rebuild already knows the media size, so place it correctly now.
        playerLayer.frame = mediaFrame()
        layer?.masksToBounds = true
        layer?.addSublayer(playerLayer)

        self.player = player
        self.playerLayer = playerLayer
        let looper = AVPlayerLooper(player: player, templateItem: item)
        playerLooper = looper
        // An unplayable file fails here at once; the watchdog covers playback
        // that stops later without any status change.
        looperStatusObservation = looper.observe(\.status, options: [.new]) { [weak self] looper, _ in
            guard looper.status == .failed else {
                return
            }
            let reason = looper.error.map { String(describing: $0) } ?? "unknown error"
            Task { @MainActor [weak self] in
                self?.handlePlaybackFailure(reason: "looper failed: \(reason)")
            }
        }
        player.play()

        if usesAlignedFill {
            loadVideoSize(from: item.asset)
        }
        startWatchdog()
    }

    private func startWatchdog() {
        watchdog?.invalidate()
        stallDetector.reset()
        let timer = Timer(timeInterval: Self.watchdogInterval, repeats: true) { [weak self] timer in
            guard self != nil else {
                timer.invalidate()
                return
            }
            Task { @MainActor [weak self] in
                self?.watchdogTick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        watchdog = timer
    }

    private func watchdogTick() {
        guard let player, !isRecovering else {
            return
        }

        let isVisible = window?.occlusionState.contains(.visible) ?? false
        let position = CMTimeGetSeconds(player.currentTime())
        switch stallDetector.record(position: position, isVisible: isVisible) {
        case .stalled:
            handlePlaybackFailure(reason: String(format: "playhead stuck at %.2fs", position))
        case .playing where stallDetector.advancingSamples >= Self.rebuildBudgetResetSamples:
            rebuildsUsed = 0
        case .playing, .undecided:
            break
        }
    }

    /// Playback failed or silently stopped. A fresh player is the cheapest
    /// thing to try, so rebuild a couple of times; if it keeps failing, show a
    /// still frame and raise the resync warning rather than leave it black.
    private func handlePlaybackFailure(reason: String) {
        guard !isRecovering, !isStopped, let videoURL else {
            return
        }
        isRecovering = true
        tearDownPlayer()

        guard rebuildsUsed < Self.maxPlayerRebuilds else {
            NSLog("N0vaMux: playback of %@ failed (%@); showing a still frame.", videoURL.lastPathComponent, reason)
            fallBackToStill(from: videoURL)
            return
        }

        rebuildsUsed += 1
        NSLog(
            "N0vaMux: playback of %@ failed (%@); rebuilding player (%ld/%ld).",
            videoURL.lastPathComponent, reason, rebuildsUsed, Self.maxPlayerRebuilds
        )
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.rebuildDelay)
            // The view may have left its window while waiting; don't start a
            // player nobody can see.
            guard let self, !self.isStopped else {
                return
            }
            self.isRecovering = false
            self.configurePlayer(videoURL: videoURL)
        }
    }

    private func tearDownPlayer() {
        watchdog?.invalidate()
        watchdog = nil
        looperStatusObservation?.invalidate()
        looperStatusObservation = nil
        playerLooper?.disableLooping()
        playerLooper = nil
        player?.pause()
        player = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
    }

    private func fallBackToStill(from videoURL: URL) {
        Task { @MainActor [weak self] in
            let frame = try? await VideoFrameGrabber.frame(from: videoURL)
            // A warning raised after the view stopped could never be withdrawn.
            guard let self, !self.isStopped else {
                return
            }
            if let frame {
                self.showStill(frame)
            } else {
                self.configurePlaceholder()
            }
            self.isShowingStillFallback = true
            self.postPlaybackHealth(degraded: true)
        }
    }

    private func postPlaybackHealth(degraded: Bool) {
        NotificationCenter.default.post(
            name: WallpaperPlaybackHealth.didChange,
            object: nil,
            userInfo: [WallpaperPlaybackHealth.viewIDKey: healthID, WallpaperPlaybackHealth.degradedKey: degraded]
        )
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
