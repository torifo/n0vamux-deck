import AppKit

@MainActor
final class ScreenTopologyMonitor {
    private let onChange: @MainActor @Sendable () -> Void
    private var observer: NSObjectProtocol?
    private var pendingTask: Task<Void, Never>?

    init(onChange: @escaping @MainActor @Sendable () -> Void) {
        self.onChange = onChange
    }

    func start() {
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self, onChange] _ in
            Task { @MainActor [weak self] in
                self?.pendingTask?.cancel()
                self?.pendingTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(200))
                    guard !Task.isCancelled else {
                        return
                    }
                    onChange()
                }
            }
        }
    }

    func stop() {
        pendingTask?.cancel()
        pendingTask = nil
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        observer = nil
    }
}
