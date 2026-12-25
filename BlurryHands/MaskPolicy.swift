import Foundation

enum Coverage: Equatable {
    case clear, blurred, opaque
}

struct MaskPolicy {
    static let clearInterval = 0.75
    static let maximumAge = 0.35

    private var lastReliableTime: TimeInterval?
    private var clearSince: TimeInterval?
    private var covered = false

    /// A successful detection can report zero hands. A nil result means the
    /// detector failed or the observations were too uncertain to use.
    mutating func update(region: CGRect, hands: [CGRect]?, capturedAt: TimeInterval,
                         now: TimeInterval) -> Coverage {
        guard let hands, capturedAt.isFinite, now - capturedAt <= Self.maximumAge,
              capturedAt <= now else {
            covered = true
            clearSince = nil
            lastReliableTime = nil
            return .opaque
        }

        if let previous = lastReliableTime, capturedAt - previous > Self.maximumAge {
            covered = true
            clearSince = nil
        }
        lastReliableTime = capturedAt

        // Include edge contact, even if the overlap has zero area.
        if hands.contains(where: {
            $0.minX <= region.maxX && $0.maxX >= region.minX &&
            $0.minY <= region.maxY && $0.maxY >= region.minY
        }) {
            covered = true
            clearSince = nil
        } else if covered {
            if clearSince == nil { clearSince = capturedAt }
            if let clearSince, capturedAt - clearSince >= Self.clearInterval {
                covered = false
            }
        }
        return covered ? .blurred : .clear
    }
}
