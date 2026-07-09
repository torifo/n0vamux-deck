import Foundation
import IOKit.ps
import IOKit.pwr_mgt

final class SleepPreventionController: NSObject {
    var isEnabled: Bool {
        didSet {
            updateSleepPrevention()
        }
    }

    private var assertionID: IOPMAssertionID = 0
    private var isPreventing = false
    private var timer: Timer?

    init(isEnabled: Bool) {
        self.isEnabled = isEnabled
        super.init()
    }

    func startMonitoring() {
        updateSleepPrevention()
        timer = Timer.scheduledTimer(
            timeInterval: 30,
            target: self,
            selector: #selector(timerFired),
            userInfo: nil,
            repeats: true
        )
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        stopPreventing()
    }

    private func updateSleepPrevention() {
        guard isEnabled, isConnectedToPower else {
            stopPreventing()
            return
        }

        startPreventing()
    }

    @objc private func timerFired(_ timer: Timer) {
        updateSleepPrevention()
    }

    private var isConnectedToPower: Bool {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]

        for source in sources {
            guard
                let description = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any],
                let powerSourceState = description[kIOPSPowerSourceStateKey] as? String
            else {
                continue
            }

            if powerSourceState == kIOPSACPowerValue {
                return true
            }
        }

        return false
    }

    private func startPreventing() {
        guard !isPreventing else {
            return
        }

        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypeNoDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Keep N0vaMux Deck visible while connected to power" as CFString,
            &assertionID
        )

        guard result == kIOReturnSuccess else {
            return
        }

        isPreventing = true
        NSLog("N0vaMux: display sleep prevention started")
    }

    private func stopPreventing() {
        guard isPreventing else {
            return
        }

        let result = IOPMAssertionRelease(assertionID)
        guard result == kIOReturnSuccess else {
            return
        }

        isPreventing = false
        assertionID = 0
        NSLog("N0vaMux: display sleep prevention stopped")
    }
}
