import XCTest
@testable import BlurryHands

final class MaskPolicyTests: XCTestCase {
    private let keyboard = CGRect(x: 0.25, y: 0.125, width: 0.5, height: 0.25)
    private let typing = CGRect(x: 0.3, y: 0.2, width: 0.1, height: 0.1)
    private let gesturing = CGRect(x: 0.4, y: 0.6, width: 0.2, height: 0.2)
    private var policy = MaskPolicy()

    private func detect(_ hands: [CGRect]?, at time: TimeInterval) -> Coverage {
        policy.update(region: keyboard, hands: hands, capturedAt: time, now: time)
    }

    func testEitherHandKeepsTheWholeRegionCovered() {
        XCTAssertEqual(detect([gesturing], at: 0), .clear)
        XCTAssertEqual(detect([typing, gesturing], at: 0.1), .blurred)
        XCTAssertEqual(detect([gesturing, typing], at: 0.2), .blurred)
        XCTAssertEqual(detect([gesturing], at: 0.5), .blurred)
        XCTAssertEqual(detect([], at: 0.75), .blurred)
        XCTAssertEqual(detect([], at: 1), .blurred)
        XCTAssertEqual(detect([], at: 1.249), .blurred)
        XCTAssertEqual(detect([], at: 1.25), .clear)
    }

    func testBriefMissAndEdgeContactRestartTheTimer() {
        XCTAssertEqual(detect([typing], at: 0), .blurred)
        XCTAssertEqual(detect([], at: 0.1), .blurred)
        let touching = CGRect(x: 0.75, y: 0.25, width: 0.1, height: 0.2)
        XCTAssertEqual(detect([touching], at: 0.2), .blurred)
        XCTAssertEqual(detect([touching.offsetBy(dx: -0.01, dy: 0)], at: 0.3), .blurred)
        XCTAssertEqual(detect([touching.offsetBy(dx: 0.01, dy: 0)], at: 0.5), .blurred)
        XCTAssertEqual(detect([], at: 0.75), .blurred)
        XCTAssertEqual(detect([], at: 1), .blurred)
        XCTAssertEqual(detect([], at: 1.25), .clear)
    }

    func testFailureAndStaleResultsCoverUntilRecovery() {
        XCTAssertEqual(detect([], at: 0), .clear)
        XCTAssertEqual(detect(nil, at: 0.1), .opaque)
        XCTAssertEqual(detect([], at: 0.25), .blurred)
        XCTAssertEqual(detect([], at: 0.5), .blurred)
        XCTAssertEqual(policy.update(region: keyboard, hands: [], capturedAt: 0.6, now: 1), .opaque)
        XCTAssertEqual(detect([], at: 1.25), .blurred)
        XCTAssertEqual(detect([], at: 1.5), .blurred)
        XCTAssertEqual(detect([], at: 1.75), .blurred)
        XCTAssertEqual(detect([], at: 2), .clear)
        XCTAssertEqual(detect([], at: 3), .blurred)
    }
}
