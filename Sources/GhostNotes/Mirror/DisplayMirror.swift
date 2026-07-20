import SwiftUI
import ScreenCaptureKit
import AppKit

/// Captures one display with ScreenCaptureKit and publishes the latest frame.
///
/// This is what lets you watch the projector in a window on your laptop instead
/// of turning around. It never touches the network and only reads the display
/// the user selects.
@MainActor
final class DisplayMirror: NSObject, ObservableObject {
    @Published var frame: CGImage?
    @Published var displays: [SCDisplay] = []
    @Published var selectedDisplayID: CGDirectDisplayID?
    @Published var errorText: String?

    private var stream: SCStream?
    private let sampleQueue = DispatchQueue(label: "com.ghostnotes.mirror.capture", qos: .userInteractive)

    // MARK: - Display discovery

    /// Ask the system what can be captured. Also triggers the one-time Screen
    /// Recording permission prompt. Defaults the selection to an external
    /// display if there is one, since that is what you present on.
    func refreshDisplays() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(
                false, onScreenWindowsOnly: true)
            displays = content.displays
            errorText = nil

            if selectedDisplayID == nil {
                let external = displays.first { $0.displayID != CGMainDisplayID() }
                selectedDisplayID = external?.displayID ?? displays.first?.displayID
            }
        } catch {
            errorText = """
            Screen Recording permission is needed to mirror a display. Enable \
            Ghost Notes under System Settings > Privacy & Security > Screen & \
            System Audio Recording, then relaunch.
            """
            AppLog.mirror.error("Shareable content query failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Capture lifecycle

    func start() async {
        await stop()

        guard let id = selectedDisplayID,
              let display = displays.first(where: { $0.displayID == id }) else { return }

        let filter = SCContentFilter(display: display,
                                     excludingApplications: await ownApplications(),
                                     exceptingWindows: [])

        let config = streamConfiguration(for: display)

        do {
            let stream = SCStream(filter: filter, configuration: config, delegate: nil)
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: sampleQueue)
            try await stream.startCapture()
            self.stream = stream
            errorText = nil
            AppLog.mirror.debug("Started mirroring display \(id)")
        } catch {
            errorText = "Could not start capture: \(error.localizedDescription)"
            AppLog.mirror.error("startCapture failed: \(error.localizedDescription)")
        }
    }

    func stop() async {
        guard let stream else { return }
        try? await stream.stopCapture()
        self.stream = nil
    }

    // MARK: - Cursor teleport

    /// Move the real cursor to the point on the mirrored display that matches a
    /// unit point (0...1 on each axis) in the preview. This is the click-through
    /// behavior: tap where you want to go on the preview and the pointer jumps
    /// there on the projector. Note: CGWarpMouseCursorPosition needs no special
    /// permission.
    func warpCursor(toUnitPoint unit: CGPoint) {
        guard let id = selectedDisplayID else { return }
        let bounds = CGDisplayBounds(id)
        let target = CGPoint(x: bounds.origin.x + unit.x * bounds.width,
                             y: bounds.origin.y + unit.y * bounds.height)
        CGWarpMouseCursorPosition(target)
        CGAssociateMouseAndMouseCursorPosition(1)
    }

    // MARK: - Helpers

    /// Exclude Ghost Notes from its own capture so the mirror never films itself.
    private func ownApplications() async -> [SCRunningApplication] {
        let bundleID = Bundle.main.bundleIdentifier
        let content = try? await SCShareableContent.excludingDesktopWindows(
            false, onScreenWindowsOnly: true)
        return content?.applications.filter { $0.bundleIdentifier == bundleID } ?? []
    }

    private func streamConfiguration(for display: SCDisplay) -> SCStreamConfiguration {
        let scale = backingScale(for: display.displayID)

        let config = SCStreamConfiguration()
        // display.width/height are in points. Multiply by the backing scale so
        // Retina displays capture at true pixel resolution rather than half.
        config.width = Int(CGFloat(display.width) * scale)
        config.height = Int(CGFloat(display.height) * scale)
        config.minimumFrameInterval = CMTime(value: 1, timescale: 60)
        config.queueDepth = 6
        config.showsCursor = true
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.scalesToFit = false
        if #available(macOS 14.0, *) {
            config.captureResolution = .best
        }
        return config
    }

    private func backingScale(for id: CGDirectDisplayID) -> CGFloat {
        let screen = NSScreen.screens.first { screen in
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
            return (number as? CGDirectDisplayID) == id
        }
        return screen?.backingScaleFactor ?? 2.0
    }
}

// MARK: - Frame delivery

/// Reused across frames. Building a CIContext per frame is expensive and
/// pointless; one GPU-backed context handles all conversions.
private let sharedCIContext = CIContext(options: [
    .useSoftwareRenderer: false,
    .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB) as Any,
])

extension DisplayMirror: SCStreamOutput {
    /// Runs on the capture queue, off the main thread. Converts the pixel buffer
    /// to a CGImage there, then hops to the main actor only to publish.
    nonisolated func stream(_ stream: SCStream,
                            didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                            of type: SCStreamOutputType) {
        guard type == .screen,
              sampleBuffer.isValid,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = sharedCIContext.createCGImage(ciImage, from: ciImage.extent) else { return }

        Task { @MainActor [weak self] in
            self?.frame = cgImage
        }
    }
}
