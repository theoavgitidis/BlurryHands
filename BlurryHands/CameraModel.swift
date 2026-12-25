import AVFoundation
import Observation

@MainActor
@Observable
final class CameraModel {
    private(set) var frame: PreviewFrame?
    private(set) var coverage: Coverage = .clear
    private(set) var errorMessage: String?
    private(set) var running = false
    var settings = MaskSettings() {
        didSet {
            capture?.update(settings)
            refreshCoverage()
        }
    }

    @ObservationIgnored private var capture: CameraCapture?
    @ObservationIgnored private var cameraTask: Task<Void, Never>?
    @ObservationIgnored private var watchdog: Task<Void, Never>?

    func start() {
        guard !running else { return }
        errorMessage = nil
        running = true
        cameraTask = Task {
            let allowed = await AVCaptureDevice.requestAccess(for: .video)
            guard !Task.isCancelled else { return }
            guard allowed else {
                stop()
                errorMessage = "Allow BlurryHands in System Settings → Privacy & Security → Camera, then try again."
                return
            }

            let camera = CameraCapture()
            capture = camera
            camera.start()
            monitorFreshness()
            do {
                for try await next in camera.frames {
                    guard !Task.isCancelled else { return }
                    frame = next
                    refreshCoverage()
                }
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = error.localizedDescription
            }
            if !Task.isCancelled { stop() }
        }
    }

    func stop() {
        cameraTask?.cancel()
        watchdog?.cancel()
        capture?.stop()
        capture = nil
        frame = nil
        settings = MaskSettings()
        running = false
    }

    private func refreshCoverage() {
        coverage = frame?.displayCoverage(for: settings, now: PreviewFrame.now) ?? .clear
    }

    // A stalled camera or detector delivers no new frame to trigger a redraw.
    private func monitorFreshness() {
        watchdog = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(40))
                refreshCoverage()
            }
        }
    }
}
