import SwiftUI

/// Bridges a global hotkey to the notes scroll position.
///
/// The point is to scroll the notes while another app (an IDE, a browser) keeps
/// keyboard focus. Nothing here activates Ghost Notes, so the app you are
/// demoing never loses focus. The preview observes `pulse` and applies `delta`.
@MainActor
final class ScrollCommander: ObservableObject {
    static let shared = ScrollCommander()
    private init() {}

    /// Incremented on each command so observers get a distinct change to react
    /// to even when two consecutive scrolls share the same delta.
    @Published private(set) var pulse = 0
    private(set) var delta = 0

    func scroll(by steps: Int) {
        delta = steps
        pulse += 1
    }
}
