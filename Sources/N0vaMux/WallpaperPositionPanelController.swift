import AppKit

/// Small floating panel with a display picker and two sliders that adjust the
/// Fill crop position continuously. Changes apply to the live wallpaper of
/// the selected target immediately, so the desktop itself acts as the
/// preview. Selecting "All Displays" adjusts the global offset and clears
/// per-display overrides.
@MainActor
final class WallpaperPositionPanelController {
    struct Target {
        let title: String
        let screenNumber: NSNumber
        let currentOffset: CGPoint
    }

    private var panel: NSPanel?
    private var targetPopUp: NSPopUpButton?
    private var horizontalSlider: NSSlider?
    private var verticalSlider: NSSlider?
    private var globalOffset: CGPoint = WallpaperConfiguration.centeredCropOffset
    private var targets: [Target] = []
    private let onChange: (NSNumber?, CGPoint) -> Void

    init(onChange: @escaping (NSNumber?, CGPoint) -> Void) {
        self.onChange = onChange
    }

    func show(globalOffset: CGPoint, targets: [Target], language: WallpaperTitleLanguage, preselecting: NSNumber? = nil) {
        self.globalOffset = globalOffset
        self.targets = targets

        if panel == nil {
            buildPanel(language: language)
        }
        reloadTargetPopUp(language: language)
        if
            let preselecting,
            let index = targets.firstIndex(where: { $0.screenNumber == preselecting })
        {
            targetPopUp?.selectItem(at: index + 1)
        }
        loadSliders(for: selectedScreenNumber())

        panel?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func buildPanel(language: WallpaperTitleLanguage) {
        let isJapanese = language == .japanese
        let title = isJapanese ? "表示位置のカスタム調整" : "Adjust Wallpaper Position"
        let horizontalLabel = isJapanese ? "横位置（左 ↔ 右）" : "Horizontal (left ↔ right)"
        let verticalLabel = isJapanese ? "縦位置（下 ↔ 上）" : "Vertical (bottom ↔ top)"
        let targetLabel = isJapanese ? "対象ディスプレイ" : "Target display"
        let hint = isJapanese
            ? "スライダーは選択したディスプレイの壁紙に即時反映されます（「中央クロップ」表示のとき有効）"
            : "Sliders apply immediately to the selected display (effective in Center Crop scaling)."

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

        let vSlider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(sliderChanged))
        vSlider.frame = NSRect(x: padding, y: y, width: contentWidth, height: 24)
        vSlider.isContinuous = true
        content.addSubview(vSlider)
        y += 28

        let vLabel = NSTextField(labelWithString: verticalLabel)
        vLabel.font = .systemFont(ofSize: 12)
        vLabel.frame = NSRect(x: padding, y: y, width: contentWidth, height: 18)
        content.addSubview(vLabel)
        y += 30

        let hSlider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(sliderChanged))
        hSlider.frame = NSRect(x: padding, y: y, width: contentWidth, height: 24)
        hSlider.isContinuous = true
        content.addSubview(hSlider)
        y += 28

        let hLabel = NSTextField(labelWithString: horizontalLabel)
        hLabel.font = .systemFont(ofSize: 12)
        hLabel.frame = NSRect(x: padding, y: y, width: contentWidth, height: 18)
        content.addSubview(hLabel)
        y += 30

        let popUp = NSPopUpButton(frame: NSRect(x: padding, y: y, width: contentWidth, height: 26), pullsDown: false)
        popUp.target = self
        popUp.action = #selector(targetChanged)
        content.addSubview(popUp)
        y += 30

        let popUpLabel = NSTextField(labelWithString: targetLabel)
        popUpLabel.font = .systemFont(ofSize: 12)
        popUpLabel.frame = NSRect(x: padding, y: y, width: contentWidth, height: 18)
        content.addSubview(popUpLabel)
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
        targetPopUp = popUp
        horizontalSlider = hSlider
        verticalSlider = vSlider
    }

    private func reloadTargetPopUp(language: WallpaperTitleLanguage) {
        guard let targetPopUp else {
            return
        }
        let previousIndex = targetPopUp.indexOfSelectedItem
        targetPopUp.removeAllItems()
        targetPopUp.addItem(withTitle: language == .japanese ? "全ディスプレイ" : "All Displays")
        for target in targets {
            targetPopUp.addItem(withTitle: target.title)
        }
        if previousIndex >= 0, previousIndex < targetPopUp.numberOfItems {
            targetPopUp.selectItem(at: previousIndex)
        }
    }

    /// nil means "All Displays".
    private func selectedScreenNumber() -> NSNumber? {
        guard let index = targetPopUp?.indexOfSelectedItem, index > 0, index - 1 < targets.count else {
            return nil
        }
        return targets[index - 1].screenNumber
    }

    private func loadSliders(for screenNumber: NSNumber?) {
        let offset: CGPoint
        if let screenNumber, let target = targets.first(where: { $0.screenNumber == screenNumber }) {
            offset = target.currentOffset
        } else {
            offset = globalOffset
        }
        horizontalSlider?.doubleValue = Double(offset.x)
        verticalSlider?.doubleValue = Double(offset.y)
    }

    @objc private func targetChanged() {
        loadSliders(for: selectedScreenNumber())
    }

    @objc private func sliderChanged() {
        guard let horizontalSlider, let verticalSlider else {
            return
        }
        let offset = CGPoint(x: horizontalSlider.doubleValue, y: verticalSlider.doubleValue)
        let screenNumber = selectedScreenNumber()

        if let screenNumber {
            if let index = targets.firstIndex(where: { $0.screenNumber == screenNumber }) {
                targets[index] = Target(title: targets[index].title, screenNumber: screenNumber, currentOffset: offset)
            }
        } else {
            globalOffset = offset
        }
        onChange(screenNumber, offset)
    }
}
