import AppKit
import AVFoundation

@MainActor
final class VideoWallpaperView: NSView {
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    private var playerLooper: AVPlayerLooper?

    init(configuration: WallpaperConfiguration) {
        super.init(frame: .zero)
        autoresizingMask = [.width, .height]
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor

        if let videoURL = configuration.videoURL {
            configurePlayer(videoURL: videoURL, scalingMode: configuration.scalingMode)
        } else {
            configurePlaceholder()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        playerLayer?.frame = bounds
    }

    private func configurePlayer(videoURL: URL, scalingMode: WallpaperScalingMode) {
        let item = AVPlayerItem(url: videoURL)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true

        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = scalingMode.videoGravity
        playerLayer.frame = bounds
        layer?.addSublayer(playerLayer)

        self.player = player
        self.playerLayer = playerLayer
        playerLooper = AVPlayerLooper(player: player, templateItem: item)
        player.play()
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
