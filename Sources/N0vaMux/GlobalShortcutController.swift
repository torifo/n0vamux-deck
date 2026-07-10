import Carbon
import Foundation

@MainActor
final class GlobalShortcutController {
    private static let signature: OSType = 0x4E305653 // N0VS
    private static let screenSaverHotKeyID: UInt32 = 1
    private static weak var activeController: GlobalShortcutController?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private let onStartScreenSaver: @MainActor () -> Void

    init(onStartScreenSaver: @escaping @MainActor () -> Void) {
        self.onStartScreenSaver = onStartScreenSaver
    }

    func start() {
        stop()
        Self.activeController = self

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        var handlerRef: EventHandlerRef?
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                guard let event else {
                    return noErr
                }

                var hotKeyID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                if hotKeyID.signature == GlobalShortcutController.signature,
                   hotKeyID.id == GlobalShortcutController.screenSaverHotKeyID {
                    Task { @MainActor in
                        GlobalShortcutController.activeController?.onStartScreenSaver()
                    }
                }

                return noErr
            },
            1,
            &eventType,
            nil,
            &handlerRef
        )
        eventHandlerRef = handlerRef

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: Self.screenSaverHotKeyID)
        RegisterEventHotKey(
            UInt32(kVK_ANSI_L),
            UInt32(cmdKey | optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func stop() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
        if Self.activeController === self {
            Self.activeController = nil
        }
    }
}
