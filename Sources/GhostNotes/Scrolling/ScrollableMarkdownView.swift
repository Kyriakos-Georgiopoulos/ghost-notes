import SwiftUI

/// Markdown preview that scrolls three ways: trackpad and mouse (the plain
/// SwiftUI ScrollView), arrow and page keys when the notes are focused (the
/// local key catcher), and global hotkeys while another app is focused (the
/// ScrollCommander).
///
/// Scrolling is driven by moving to invisible per-line anchors rather than by
/// AppKit scroll-view plumbing, which proved fragile. Anchors are simple and
/// reliable.
struct ScrollableMarkdownView: View {
    let source: String

    @State private var anchor = 0
    @ObservedObject private var commander = ScrollCommander.shared

    /// One stop per line. More lines means finer steps.
    private var stopCount: Int {
        max(1, source.components(separatedBy: .newlines).count)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ZStack(alignment: .topLeading) {
                    anchors
                    MarkdownView(source: source)
                }
            }
            .onChange(of: anchor) { newValue in
                withAnimation(.easeOut(duration: 0.12)) {
                    proxy.scrollTo(newValue, anchor: .top)
                }
            }
            .onChange(of: commander.pulse) { _ in
                move(by: commander.delta)
            }
            .background(keyCatcher)
            .overlay(alignment: .bottomTrailing) {
                Text("Up / Down to scroll")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(6)
            }
        }
    }

    /// Invisible one-point anchors, one per line, to scroll between.
    private var anchors: some View {
        VStack(spacing: 0) {
            ForEach(0 ..< stopCount, id: \.self) { index in
                Color.clear.frame(height: 1).id(index)
                Spacer(minLength: 0)
            }
        }
    }

    private var keyCatcher: some View {
        KeyboardScrollCatcher(
            onLineStep: { move(by: $0) },
            onPageStep: { move(by: $0 * 15) },
            onHome: { anchor = 0 },
            onEnd: { anchor = stopCount - 1 }
        )
    }

    private func move(by steps: Int) {
        anchor = min(max(0, anchor + steps), stopCount - 1)
    }
}

/// Captures arrow, page, home, and end keys for the notes pane using a local
/// event monitor. A monitor is used instead of first-responder handling so it
/// never fights the scroll view for focus. It stays out of the way while the
/// user is typing in a text field.
private struct KeyboardScrollCatcher: NSViewRepresentable {
    let onLineStep: (Int) -> Void
    let onPageStep: (Int) -> Void
    let onHome: () -> Void
    let onEnd: () -> Void

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configure(onLineStep: onLineStep, onPageStep: onPageStep, onHome: onHome, onEnd: onEnd)
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.configure(onLineStep: onLineStep, onPageStep: onPageStep, onHome: onHome, onEnd: onEnd)
    }

    final class MonitorView: NSView {
        private var onLineStep: ((Int) -> Void)?
        private var onPageStep: ((Int) -> Void)?
        private var onHome: (() -> Void)?
        private var onEnd: (() -> Void)?
        private var monitor: Any?

        func configure(onLineStep: @escaping (Int) -> Void,
                       onPageStep: @escaping (Int) -> Void,
                       onHome: @escaping () -> Void,
                       onEnd: @escaping () -> Void) {
            self.onLineStep = onLineStep
            self.onPageStep = onPageStep
            self.onHome = onHome
            self.onEnd = onEnd
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard window != nil else { return }

            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handle(event) ?? event
            }
        }

        /// Returns nil to swallow a handled key, or the event to pass it on.
        private func handle(_ event: NSEvent) -> NSEvent? {
            guard window?.isKeyWindow == true else { return event }
            // Do not hijack keys while the user is typing.
            if window?.firstResponder is NSTextView { return event }

            switch KeyCode(rawValue: event.keyCode) {
            case .arrowUp: onLineStep?(-2); return nil
            case .arrowDown: onLineStep?(2); return nil
            case .pageUp: onPageStep?(-1); return nil
            case .pageDown, .space: onPageStep?(1); return nil
            case .home: onHome?(); return nil
            case .end: onEnd?(); return nil
            default: return event
            }
        }

        private func removeMonitor() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }

        deinit { removeMonitor() }
    }
}
