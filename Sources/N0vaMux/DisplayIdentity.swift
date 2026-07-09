import AppKit
import CoreGraphics

enum DisplayIdentity {
    static func key(for screen: NSScreen) -> String? {
        guard let displayID = displayID(for: screen) else {
            return nil
        }

        if let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() {
            return CFUUIDCreateString(nil, uuid) as String
        }

        let frame = screen.frame
        return "display-\(displayID)-\(Int(frame.width))x\(Int(frame.height))"
    }

    static func key(forScreenNumber screenNumber: NSNumber) -> String? {
        NSScreen.screens
            .first { displayID(for: $0) == CGDirectDisplayID(screenNumber.uint32Value) }
            .flatMap(key(for:))
    }

    static func screenNumber(for screen: NSScreen) -> NSNumber? {
        guard let displayID = displayID(for: screen) else {
            return nil
        }
        return NSNumber(value: displayID)
    }

    private static func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        return CGDirectDisplayID(number.uint32Value)
    }
}
