import AppKit

let app = NSApplication.shared

// Refuse to run alongside another copy of ourselves — a build output, a
// downloaded release, an older install. Two instances stack wallpaper windows
// on the same screens and share one defaults domain, so their saved original
// desktop pictures overwrite each other. Each also reads the other's
// display-sleep assertion as "another app is presenting", so screensaver mode
// never starts for either. Exit before the delegate exists: terminating
// normally would run the teardown that restores desktop pictures and would
// clear the state the surviving instance still needs.
let ownProcessID = ProcessInfo.processInfo.processIdentifier
if
    let bundleID = Bundle.main.bundleIdentifier,
    NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        .contains(where: { $0.processIdentifier != ownProcessID })
{
    NSLog("N0vaMux: another instance of %@ is already running; exiting.", bundleID)
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.run()

