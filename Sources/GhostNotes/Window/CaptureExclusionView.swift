import SwiftUI
import AppKit

/// A zero-size bridge whose only job is to find its host NSWindow and hand it to
/// WindowController. SwiftUI does not expose the underlying window directly, so
/// this small AppKit shim is the standard way to reach it.
struct CaptureExclusionView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowAttachingView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        // Re-assert exclusion in case the window was recreated by SwiftUI.
        nsView.window?.sharingType = .none
    }
}

private final class WindowAttachingView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        Task { @MainActor in
            WindowController.shared.attach(window)
        }
    }
}
