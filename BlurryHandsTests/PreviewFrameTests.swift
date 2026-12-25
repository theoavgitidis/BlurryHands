import CoreImage
import XCTest
@testable import BlurryHands

final class PreviewFrameTests: XCTestCase {
    func testStallAndSelectionChangesCoverTheLastFrame() throws {
        let area = CGRect(x: 0.1, y: 0.1, width: 0.4, height: 0.3)
        let settings = MaskSettings(region: area)
        let source = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 32, height: 32))
        let image = try XCTUnwrap(FrameRenderer().render(source, region: area, coverage: .clear))
        let frame = PreviewFrame(image: image, settings: settings, coverage: .clear, capturedAt: 1)
        XCTAssertEqual(frame.displayCoverage(for: settings, now: 1.1), .clear)
        XCTAssertEqual(frame.displayCoverage(for: settings, now: 1.36), .opaque)
        XCTAssertEqual(frame.displayCoverage(for: MaskSettings(region: area, alwaysHide: true), now: 1.1),
                       .opaque)
        XCTAssertEqual(frame.displayCoverage(for: MaskSettings(region: area.offsetBy(dx: 0.1, dy: 0)),
                                             now: 1.1), .opaque)
    }
}
