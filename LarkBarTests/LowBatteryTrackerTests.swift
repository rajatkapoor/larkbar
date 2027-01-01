import Testing
@testable import LarkBar

struct LowBatteryTrackerTests {
    private func mic(_ index: Int, _ battery: Int, on: Bool = true) -> Transmitter {
        Transmitter(index: index, isConnected: on, battery: battery, isMuted: false)
    }

    private func mic(_ battery: Int) -> Transmitter { mic(1, battery) }

    @Test("Warns once at 20% and once more at 10%")
    func warnsOncePerThreshold() {
        var tracker = LowBatteryTracker()
        let warnedAt = [60, 21, 20, 19, 11, 10, 9, 1].filter { !tracker.newWarnings(for: [mic($0)]).isEmpty }
        #expect(warnedAt == [20, 10])
    }

    @Test("A mic that's nearly empty when it connects gets one warning, not two")
    func startsNearlyEmpty() {
        var tracker = LowBatteryTracker()
        #expect(tracker.newWarnings(for: [mic(7)]).map(\.battery) == [7])
        #expect(tracker.newWarnings(for: [mic(6)]).isEmpty)
    }

    @Test("Wavering around a threshold doesn't repeat the warning; charging allows it again")
    func rearmsAfterCharging() {
        var tracker = LowBatteryTracker()
        let warnedAt = [20, 22, 20, 24, 19].filter { !tracker.newWarnings(for: [mic($0)]).isEmpty }
        #expect(warnedAt == [20])
        #expect(tracker.newWarnings(for: [mic(25)]).isEmpty)
        #expect(!tracker.newWarnings(for: [mic(20)]).isEmpty)
    }

    @Test("Mics are tracked separately, and ones that are off are ignored")
    func tracksEachMic() {
        var tracker = LowBatteryTracker()
        #expect(tracker.newWarnings(for: [mic(1, 15), mic(2, 0, on: false)]).map(\.index) == [1])
        #expect(tracker.newWarnings(for: [mic(1, 15), mic(2, 15)]).map(\.index) == [2])
        // Going off and on again isn't a recharge.
        #expect(tracker.newWarnings(for: [mic(1, 0, on: false), mic(2, 15)]).isEmpty)
        #expect(tracker.newWarnings(for: [mic(1, 14), mic(2, 15)]).isEmpty)
    }
}
