import CoreImage

final class FrameRenderer {
    private let context = CIContext(options: [.cacheIntermediates: false])

    func render(_ source: CIImage, region: CGRect?, coverage: Coverage) -> CGImage? {
        guard let region else {
            return context.createCGImage(source, from: source.extent)
        }

        let rect = PreviewGeometry.pixelRect(for: region, in: source.extent)
        let patch: CIImage
        switch coverage {
        case .clear:
            return context.createCGImage(source, from: source.extent)
        case .blurred:
            let radius = max(24, min(rect.width, rect.height) * 0.28)
            patch = source.cropped(to: rect)
                .clampedToExtent()
                .applyingGaussianBlur(sigma: radius)
                .cropped(to: rect)
        case .opaque:
            patch = CIImage(color: .black).cropped(to: rect)
        }
        let result = patch.composited(over: source)
        return context.createCGImage(result, from: source.extent)
    }
}
