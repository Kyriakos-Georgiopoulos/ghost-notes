import AppKit
import SwiftUI

/// Owns the main window's presentation behavior: exclusion from screen capture
/// and the always-on-top (floating) level.
///
/// A single shared instance because there is one main window, and the app
/// delegate, hotkeys, and toolbar all need to reach it.
@MainActor
final class WindowController: ObservableObject {
    static let shared = WindowController()
    private init() {}

    /// Floating keeps the notes above other apps, including a full-screen demo.
    /// On by default so the notes are usable the moment the app launches.
    @Published var isFloating = true {
        didSet { applyLevel() }
    }

    /// Held so the window survives Cmd+W and can be shown again later.
    private var window: NSWindow?

    /// Called once the SwiftUI window exists (see CaptureExclusionView).
    func attach(_ window: NSWindow) {
        self.window = window

        // The core privacy behavior: exclude this window from screen capture.
        // See README for the real-world limits of this flag.
        window.sharingType = .none

        // Closing the window hides it instead of tearing it down, so global
        // hotkeys keep working with no visible window.
        window.isReleasedWhenClosed = false

        applyLevel()
        AppLog.window.debug("Main window attached")
    }

    func toggleFloating() {
        isFloating.toggle()
    }

    /// Bring the window back, whatever state it is in.
    func showWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let window {
            window.makeKeyAndOrderFront(nil)
        } else {
            NSApp.windows.forEach { $0.makeKeyAndOrderFront(nil) }
        }
    }

    private func applyLevel() {
        window?.level = isFloating ? .floating : .normal
    }
}
