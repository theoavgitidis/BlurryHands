import CoreImage
import SwiftUI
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
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }

    @MainActor
    func testPreviewAlignsOpaqueOverlayWithRenderedMaskAfterResizeAndMirror() throws {
        let white = CIImage(color: .white).cropped(to: extent)
        let region = CGRect(x: 0.125, y: 0.125, width: 0.5, height: 0.5)
        let masked = try XCTUnwrap(renderer.render(white, region: region, coverage: .opaque))
        let frame = PreviewFrame(image: masked, settings: MaskSettings(region: region),
                                 coverage: .opaque, capturedAt: 0)
        for mirrored in [false, true] {
            for size in [CGSize(width: 128, height: 128), CGSize(width: 384, height: 256)] {
                let preview = CameraPreview(frame: frame, coverage: .opaque, mirrored: mirrored,
                                            region: .constant(region))
                    .frame(width: size.width, height: size.height)
                let image = try XCTUnwrap(ImageRenderer(content: preview).cgImage)
                let bytes = try pixels(image)
                let scale = image.height / 128
                let left = (image.width - image.height) / 2 + (mirrored ? 48 : 16) * scale
                let right = left + 64 * scale
                let top = 48 * scale
                let bottom = 112 * scale
                // Sample both sides of each edge, clear of the selection outline.
                for x in [left + 3, right - 3] {
                    XCTAssertEqual(bytes[((top + 3) * image.width + x) * 4], 0)
                    XCTAssertEqual(bytes[((bottom - 3) * image.width + x) * 4], 0)
                    XCTAssertEqual(bytes[((top - 3) * image.width + x) * 4], 255)
                    XCTAssertEqual(bytes[((bottom + 3) * image.width + x) * 4], 255)
                }
                for y in [top + 3, bottom - 3] {
                    XCTAssertEqual(bytes[(y * image.width + left - 3) * 4], 255)
                    XCTAssertEqual(bytes[(y * image.width + right + 3) * 4], 255)
                }
            }
        }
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
