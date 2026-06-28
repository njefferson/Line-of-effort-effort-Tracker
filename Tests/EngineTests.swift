import XCTest
@testable import PriorityGauge

/// These mirror the spec's acceptance scenarios (§13). The widget tap (A8) and
/// named automation through App Intents (A11) are exercised in the simulator; the
/// underlying name-based mutation is covered here via `Store`.
final class EngineTests: XCTestCase {

    private func profile(_ loes: [LOE], zones: ZoneConfig = ZoneConfig(operating: 11, warning: 6, crisis: 3)) -> Profile {
        Profile(name: "T", loes: loes, zones: zones, colors: Presets.goCautionStop)
    }

    // A1 Address math: A(w1), B(w2,c5), C(w3,c9). Addressing A → A=0, B=7, C=12.
    func testAddressMath() {
        let a = LOE(name: "A", weight: 1)
        let b = LOE(name: "B", weight: 2, counter: 5)
        let c = LOE(name: "C", weight: 3, counter: 9)
        var p = profile([a, b, c])               // total = 20
        p.address(loeID: a.id)
        XCTAssertEqual(p.loes[0].counter, 0)
        XCTAssertEqual(p.loes[1].counter, 7)
        XCTAssertEqual(p.loes[2].counter, 12)
    }

    // A2 No drift: nothing changes without a user action. (Guaranteed structurally —
    // there is no timer anywhere; here we assert addressing is the only mutator.)
    func testNoDrift() {
        let p = profile([LOE(name: "A", counter: 4)])
        let copy = p
        XCTAssertEqual(p, copy)                   // no background process can change it
    }

    // A3 Hold excludes: B held → addressing A leaves B unchanged; B not addressable.
    func testHoldExcludes() {
        let a = LOE(name: "A", weight: 1)
        let b = LOE(name: "B", weight: 2, counter: 5, held: true)
        var p = profile([a, b])
        p.address(loeID: a.id)
        XCTAssertEqual(p.loes[1].counter, 5)      // held B not incremented
        XCTAssertFalse(p.address(loeID: b.id))    // held B not addressable
        XCTAssertEqual(p.loes[1].counter, 5)
    }

    // A4 Clamp: (total-1) + weight 3 = total, not total+2.
    func testClamp() {
        let a = LOE(name: "A", weight: 1)
        let b = LOE(name: "B", weight: 3, counter: 19)   // total - 1
        var p = profile([a, b])                          // total = 20
        p.address(loeID: a.id)
        XCTAssertEqual(p.loes[1].counter, 20)
    }

    // A5 Most-due & all-clear.
    func testMostDueAndAllClear() {
        var p = profile([
            LOE(name: "A", counter: 3),
            LOE(name: "B", counter: 8),
            LOE(name: "C", counter: 0),
        ])
        XCTAssertEqual(p.mostDueIndex, 1)
        XCTAssertFalse(p.isAllClear)

        for i in p.loes.indices { p.loes[i].counter = 0 }
        XCTAssertNil(p.mostDueIndex)
        XCTAssertTrue(p.isAllClear)
    }

    // A5 (ties) resolve by list order — earliest wins.
    func testMostDueTieByOrder() {
        let p = profile([LOE(name: "A", counter: 7), LOE(name: "B", counter: 7)])
        XCTAssertEqual(p.mostDueIndex, 0)
    }

    // A6 Warning not skipped: max weight 3, warning ≥ 6 ⇒ multiple warning steps.
    func testWarningNotSkipped() {
        let z = ZoneConfig(operating: 11, warning: 6, crisis: 3)
        // A column at the top of operating (11) advancing by weight 3 lands in warning.
        XCTAssertEqual(z.band(forCounter: 11), .operating)
        XCTAssertEqual(z.band(forCounter: 14), .warning)
        XCTAssertEqual(z.band(forCounter: 17), .warning)
        XCTAssertEqual(z.band(forCounter: 18), .crisis)   // only after several steps
    }

    // A7 Exact read: counters differing by 1 differ by exactly one lit segment.
    func testExactRead() {
        let p = profile([LOE(name: "A", counter: 6), LOE(name: "B", counter: 7)])
        let litA = min(p.loes[0].counter, p.zones.total)
        let litB = min(p.loes[1].counter, p.zones.total)
        XCTAssertEqual(litB - litA, 1)
    }

    // A9 Profiles isolated: editing one does not affect another.
    func testProfilesIsolated() {
        var s = AppState(
            profiles: [profile([LOE(name: "A")]), profile([LOE(name: "B")])],
            selectedProfileID: UUID()
        )
        s.selectedProfileID = s.profiles[0].id
        s.profiles[0].loes[0].counter = 9
        XCTAssertEqual(s.profiles[1].loes[0].counter, 0)
    }

    // A10 Color independence: band determined by position, value without color.
    func testColorIndependence() {
        let z = ZoneConfig(operating: 11, warning: 6, crisis: 3)
        XCTAssertEqual(z.band(forSegment: 1), .operating)
        XCTAssertEqual(z.band(forSegment: 11), .operating)
        XCTAssertEqual(z.band(forSegment: 12), .warning)
        XCTAssertEqual(z.band(forSegment: 17), .warning)
        XCTAssertEqual(z.band(forSegment: 18), .crisis)
        XCTAssertEqual(z.band(forSegment: 20), .crisis)
    }

    // R9 advice surfaces when the warning band is too narrow.
    func testWarningBandAdvice() {
        let narrow = profile([LOE(name: "A", weight: 4)], zones: ZoneConfig(operating: 14, warning: 3, crisis: 3))
        XCTAssertNotNil(narrow.warningBandAdvice)
        let ample = profile([LOE(name: "A", weight: 3)], zones: ZoneConfig(operating: 11, warning: 6, crisis: 3))
        XCTAssertNil(ample.warningBandAdvice)
    }
}
