import XCTest
@testable import BlurryHands

final class PreviewGeometryTests: XCTestCase {
    private let size = CGSize(width: 1280, height: 720)

    func testSelectionFollowsResizeAndMirror() {
        let original = PreviewGeometry(imageSize: size, viewport: CGSize(width: 640, height: 500),
                                       mirrored: true)
        let selection = original.selection(from: CGPoint(x: 560, y: 385), to: CGPoint(x: 320, y: 250))
        XCTAssertEqual(selection, CGRect(x: 0.125, y: 0.125, width: 0.375, height: 0.375))
        let resized = PreviewGeometry(imageSize: size, viewport: CGSize(width: 1280, height: 720),
                                      mirrored: false)
        XCTAssertEqual(resized.displayRect(for: selection), CGRect(x: 160, y: 360, width: 480, height: 270))
        XCTAssertEqual(PreviewGeometry.pixelRect(for: selection, in: CGRect(origin: .zero, size: size)),
                       CGRect(x: 160, y: 90, width: 480, height: 270))
    }

    func testCropAndLetterbox() {
        let cropped = PreviewGeometry(imageSize: size, viewport: CGSize(width: 640, height: 720),
                                      mirrored: true, fill: true)
        let selection = cropped.selection(from: .zero, to: CGPoint(x: 160, y: 360))
        XCTAssertEqual(selection, CGRect(x: 0.625, y: 0.5, width: 0.125, height: 0.5))
        XCTAssertEqual(cropped.displayRect(for: selection), CGRect(x: 0, y: 0, width: 160, height: 360))

        let fit = PreviewGeometry(imageSize: size, viewport: CGSize(width: 640, height: 500),
                                  mirrored: false)
        XCTAssertEqual(fit.selection(from: .zero, to: CGPoint(x: 640, y: 500)),
                       CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertEqual(fit.selection(from: .zero, to: CGPoint(x: 50, y: 60)), .zero)
    }
}
