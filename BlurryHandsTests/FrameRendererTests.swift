import CoreImage
import XCTest
@testable import BlurryHands

final class FrameRendererTests: XCTestCase {
    private let renderer = FrameRenderer()
    private let extent = CGRect(x: 0, y: 0, width: 128, height: 128)
    private let region = CGRect(x: 0.25, y: 0.125, width: 0.5, height: 0.5)

    private func pixels(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = try XCTUnwrap(CGContext(
            data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: extent)
        return bytes
    }

    func testOpaqueMaskMatchesEveryPixelOfTheSelection() throws {
        let white = CIImage(color: .white).cropped(to: extent)
        let image = try XCTUnwrap(renderer.render(white, region: region, coverage: .opaque))
        let bytes = try pixels(image)
        for y in 0..<128 {
            for x in 0..<128 {
                let offset = (y * 128 + x) * 4
                let inside = (32..<96).contains(x) && (48..<112).contains(y)
                XCTAssertEqual(bytes[offset], inside ? 0 : 255)
                XCTAssertEqual(bytes[offset + 3], 255)
            }
        }
    }

    func testBlurChangesBothEndsOfTheRegionAndPreservesOutsidePixels() throws {
        let stripes = CIFilter(name: "CIStripesGenerator", parameters: [
            "inputWidth": 4, "inputSharpness": 1
        ])!.outputImage!.cropped(to: extent)
        let original = try pixels(XCTUnwrap(renderer.render(stripes, region: region, coverage: .clear)))
        let blurred = try pixels(XCTUnwrap(renderer.render(stripes, region: region, coverage: .blurred)))
        for y in 0..<128 {
            for x in 0..<128 {
                let offset = (y * 128 + x) * 4
                if (32..<96).contains(x) && (48..<112).contains(y) {
                    XCTAssertNotEqual(blurred[offset], original[offset])
                } else {
                    XCTAssertEqual(blurred[offset], original[offset])
                }
            }
        }
    }
}
