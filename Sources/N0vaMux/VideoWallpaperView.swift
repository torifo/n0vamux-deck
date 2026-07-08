import AppKit
import AVFoundation

@MainActor
final class VideoWallpaperView: NSView {
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?

    init(videoURL: URL?) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor

        if let videoURL {
            configurePlayer(videoURL: videoURL)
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

    private func configurePlayer(videoURL: URL) {
        let player = AVPlayer(url: videoURL)
        player.isMuted = true

        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(playerLayer)

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak player] _ in
            player?.seek(to: .zero)
            player?.play()
        }

        self.player = player
        self.playerLayer = playerLayer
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
