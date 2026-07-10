import AppKit

/// Small floating panel with two sliders that adjust the Fill crop position
/// continuously. Changes apply to the live wallpaper immediately, so the
/// desktop itself acts as the preview.
@MainActor
final class WallpaperPositionPanelController {
    private var panel: NSPanel?
    private var horizontalSlider: NSSlider?
    private var verticalSlider: NSSlider?
    private let onChange: (CGPoint) -> Void

    init(onChange: @escaping (CGPoint) -> Void) {
        self.onChange = onChange
    }

    func show(currentOffset: CGPoint, language: WallpaperTitleLanguage) {
        if let panel {
            horizontalSlider?.doubleValue = Double(currentOffset.x)
            verticalSlider?.doubleValue = Double(currentOffset.y)
            panel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let isJapanese = language == .japanese
        let title = isJapanese ? "表示位置のカスタム調整" : "Adjust Wallpaper Position"
        let horizontalLabel = isJapanese ? "横位置（左 ↔ 右）" : "Horizontal (left ↔ right)"
        let verticalLabel = isJapanese ? "縦位置（下 ↔ 上）" : "Vertical (bottom ↔ top)"
        let hint = isJapanese
            ? "スライダーを動かすと壁紙に即時反映されます（表示方法が「中央クロップ」のとき有効）"
            : "Changes apply to the wallpaper immediately (effective in Center Crop scaling)."

        let contentWidth: CGFloat = 340
        let padding: CGFloat = 16
        var y: CGFloat = padding

        let content = NSView(frame: NSRect(x: 0, y: 0, width: contentWidth + padding * 2, height: 0))

        let hintField = NSTextField(wrappingLabelWithString: hint)
        hintField.font = .systemFont(ofSize: 11)
        hintField.textColor = .secondaryLabelColor
        hintField.frame = NSRect(x: padding, y: y, width: contentWidth, height: 42)
        content.addSubview(hintField)
        y += 50

        let vSlider = NSSlider(value: Double(currentOffset.y), minValue: 0, maxValue: 1, target: nil, action: nil)
        vSlider.frame = NSRect(x: padding, y: y, width: contentWidth, height: 24)
        vSlider.target = self
        vSlider.action = #selector(sliderChanged)
        vSlider.isContinuous = true
        content.addSubview(vSlider)
        y += 28

        let vLabel = NSTextField(labelWithString: verticalLabel)
        vLabel.font = .systemFont(ofSize: 12)
        vLabel.frame = NSRect(x: padding, y: y, width: contentWidth, height: 18)
        content.addSubview(vLabel)
        y += 30

        let hSlider = NSSlider(value: Double(currentOffset.x), minValue: 0, maxValue: 1, target: nil, action: nil)
        hSlider.frame = NSRect(x: padding, y: y, width: contentWidth, height: 24)
        hSlider.target = self
        hSlider.action = #selector(sliderChanged)
        hSlider.isContinuous = true
        content.addSubview(hSlider)
        y += 28

        let hLabel = NSTextField(labelWithString: horizontalLabel)
        hLabel.font = .systemFont(ofSize: 12)
        hLabel.frame = NSRect(x: padding, y: y, width: contentWidth, height: 18)
        content.addSubview(hLabel)
        y += 24

        content.frame.size.height = y + padding

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: content.frame.size),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        panel.title = title
        panel.contentView = content
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.center()

        self.panel = panel
        horizontalSlider = hSlider
        verticalSlider = vSlider

        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func sliderChanged(_ sender: NSSlider) {
        guard let horizontalSlider, let verticalSlider else {
            return
        }
        onChange(CGPoint(x: horizontalSlider.doubleValue, y: verticalSlider.doubleValue))
    }
}
