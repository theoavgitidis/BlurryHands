import AVFoundation
import CoreImage
import Synchronization

struct MaskSettings: Equatable, Sendable {
    var region: CGRect?
    var alwaysHide = false
}

struct PreviewFrame: Sendable {
    let image: CGImage
    let settings: MaskSettings
    let coverage: Coverage
    let capturedAt: TimeInterval

    static var now: TimeInterval {
        CMClockGetTime(CMClockGetHostTimeClock()).seconds
    }

    func displayCoverage(for current: MaskSettings, now: TimeInterval) -> Coverage {
        guard current.region != nil else { return .clear }
        // A new selection must never uncover an older, unprocessed frame.
        guard settings == current, !current.alwaysHide,
              capturedAt.isFinite, now - capturedAt <= MaskPolicy.maximumAge else {
            return .opaque
        }
        return coverage
    }
}

enum CameraError: LocalizedError {
    case unavailable, interrupted

    var errorDescription: String? {
        switch self {
        case .unavailable: "Camera unavailable. Check that a camera is connected and try again."
        case .interrupted: "Camera connection interrupted. Start the camera again."
        }
    }
}

/// All session, Vision and Core Image work is confined to the serial capture
/// queue. Only the settings lock and the stream cross to the main actor.
final class CameraCapture: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.theoavgitidis.BlurryHands.capture", qos: .userInitiated)
    private lazy var session = AVCaptureSession()
    private lazy var output = AVCaptureVideoDataOutput()
    private let settings = Mutex(MaskSettings())
    private lazy var detector = HandDetector()
    private lazy var renderer = FrameRenderer()
    private var policy = MaskPolicy()
    private var previousSettings = MaskSettings()

    let frames: AsyncThrowingStream<PreviewFrame, Error>
    private let continuation: AsyncThrowingStream<PreviewFrame, Error>.Continuation

    override init() {
        (frames, continuation) = AsyncThrowingStream.makeStream(bufferingPolicy: .bufferingNewest(1))
        super.init()
    }

    func update(_ newSettings: MaskSettings) {
        settings.withLock { $0 = newSettings }
    }

    func start() {
        queue.async {
            do {
                try self.configure()
                NotificationCenter.default.addObserver(
                    self, selector: #selector(self.interrupted(_:)),
                    name: AVCaptureSession.didStopRunningNotification, object: self.session
                )
                self.session.startRunning()
                if !self.session.isRunning { throw CameraError.unavailable }
            } catch {
                self.continuation.finish(throwing: error)
            }
        }
    }

    func stop() {
        continuation.finish()
        queue.async {
            NotificationCenter.default.removeObserver(self)
            self.output.setSampleBufferDelegate(nil, queue: nil)
            self.session.stopRunning()
        }
    }

    @objc private func interrupted(_ notification: Notification) {
        continuation.finish(throwing: CameraError.interrupted)
    }

    private func configure() throws {
        guard let device = AVCaptureDevice.default(for: .video) else { throw CameraError.unavailable }
        let input = try AVCaptureDeviceInput(device: device)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }
        guard session.canAddInput(input), session.canAddOutput(output) else {
            throw CameraError.unavailable
        }
        session.addInput(input)
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        session.addOutput(output)
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        dispatchPrecondition(condition: .onQueue(queue))
        guard let buffer = sample.imageBuffer else { return }
        let current = settings.withLock { $0 }
        if current != previousSettings {
            policy = MaskPolicy()
            previousSettings = current
        }

        let capturedAt = session.synchronizationClock.map {
            CMSyncConvertTime(sample.presentationTimeStamp, from: $0, to: CMClockGetHostTimeClock()).seconds
        } ?? .nan

        let coverage: Coverage
        if let region = current.region {
            if current.alwaysHide {
                coverage = .opaque
            } else {
                let hands = detector.detect(in: buffer)
                coverage = policy.update(region: region, hands: hands, capturedAt: capturedAt,
                                         now: PreviewFrame.now)
            }
        } else {
            coverage = .clear
        }

        let source = CIImage(cvPixelBuffer: buffer)
        guard let image = renderer.render(source, region: current.region, coverage: coverage) else {
            continuation.finish(throwing: CameraError.interrupted)
            return
        }
        continuation.yield(PreviewFrame(image: image, settings: current,
                                        coverage: coverage, capturedAt: capturedAt))
    }
}
