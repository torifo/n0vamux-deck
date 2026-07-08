import AppKit

@MainActor
final class ScreenTopologyMonitor {
    private let onChange: @MainActor @Sendable () -> Void
    private var observer: NSObjectProtocol?

    init(onChange: @escaping @MainActor @Sendable () -> Void) {
        self.onChange = onChange
    }

    func start() {
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [onChange] _ in
            Task { @MainActor in
                onChange()
            }
        }
    }

    func stop() {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        observer = nil
    }
}
