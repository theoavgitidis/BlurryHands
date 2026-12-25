import CoreGraphics

/// The selection lives in Vision's unmirrored, bottom-left unit coordinates.
/// SwiftUI lays out the preview from the top left, in points.
struct PreviewGeometry {
    let imageBounds: CGRect
    let visibleBounds: CGRect
    let mirrored: Bool

    init(imageSize: CGSize, viewport: CGSize, mirrored: Bool, fill: Bool = false) {
        let horizontal = viewport.width / imageSize.width
        let vertical = viewport.height / imageSize.height
        let scale = fill ? max(horizontal, vertical) : min(horizontal, vertical)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        imageBounds = CGRect(x: (viewport.width - width) / 2,
                             y: (viewport.height - height) / 2,
                             width: width, height: height)
        visibleBounds = imageBounds.intersection(CGRect(origin: .zero, size: viewport))
        self.mirrored = mirrored
    }

    func selection(from start: CGPoint, to end: CGPoint) -> CGRect {
        let drag = CGRect(x: start.x, y: start.y, width: end.x - start.x, height: end.y - start.y)
        let rect = drag.standardized.intersection(visibleBounds)
        guard !rect.isEmpty else { return .zero }
        let x = mirrored ? imageBounds.maxX - rect.maxX : rect.minX - imageBounds.minX
        return CGRect(x: x / imageBounds.width,
                      y: (imageBounds.maxY - rect.maxY) / imageBounds.height,
                      width: rect.width / imageBounds.width,
                      height: rect.height / imageBounds.height)
    }

    func displayRect(for selection: CGRect) -> CGRect {
        let x = mirrored ? 1 - selection.maxX : selection.minX
        return CGRect(x: imageBounds.minX + x * imageBounds.width,
                      y: imageBounds.maxY - selection.maxY * imageBounds.height,
                      width: selection.width * imageBounds.width,
                      height: selection.height * imageBounds.height)
    }

    static func pixelRect(for selection: CGRect, in extent: CGRect) -> CGRect {
        CGRect(x: extent.minX + selection.minX * extent.width,
               y: extent.minY + selection.minY * extent.height,
               width: selection.width * extent.width,
               height: selection.height * extent.height)
            .integral.intersection(extent)
    }
}
