import Vision

final class HandDetector {
    private let request = VNDetectHumanHandPoseRequest()

    init() {
        request.maximumHandCount = 2
    }

    func detect(in buffer: CVPixelBuffer) -> [CGRect]? {
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up)
        do {
            try handler.perform([request])
            guard let observations = request.results else { return nil }
            var hands: [CGRect] = []
            for hand in observations {
                let points = try hand.recognizedPoints(.all).values
                let confident = points.filter { $0.confidence >= 0.3 }
                guard confident.count >= 3 else { return nil }

                // Span the whole pose, including the space between joints. Allow
                // for fingertips that Vision only partially sees at the edge.
                let bounds = confident.reduce(CGRect.null) { bounds, point in
                    bounds.union(CGRect(origin: point.location, size: .zero))
                }
                hands.append(bounds.insetBy(dx: -0.02, dy: -0.02))
            }
            return hands
        } catch {
            return nil
        }
    }
}
