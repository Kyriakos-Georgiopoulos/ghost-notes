import SwiftUI
import ScreenCaptureKit

/// Live preview of a display, with a picker to choose which one and
/// click-to-teleport the cursor. Owns its own DisplayMirror so it starts and
/// stops capture with its own lifetime.
struct MirrorView: View {
    @StateObject private var mirror = DisplayMirror()

    var body: some View {
        VStack(spacing: 0) {
            preview
            controls
        }
        .task {
            await mirror.refreshDisplays()
            await mirror.start()
        }
        .onDisappear {
            Task { await mirror.stop() }
        }
    }

    // MARK: - Preview

    @ViewBuilder
    private var preview: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                content
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                let unit = CGPoint(x: location.x / geo.size.width,
                                   y: location.y / geo.size.height)
                mirror.warpCursor(toUnitPoint: unit)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let frame = mirror.frame {
            Image(decorative: frame, scale: 1)
                .resizable()
                .aspectRatio(contentMode: .fit)
        } else if let error = mirror.errorText {
            Text(error)
                .font(.callout)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding()
        } else {
            ProgressView()
        }
    }

    // MARK: - Controls

    private var controls: some View {
        HStack(spacing: 10) {
            Picker("", selection: displaySelection) {
                ForEach(mirror.displays, id: \.displayID) { display in
                    Text(label(for: display)).tag(display.displayID)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 260)

            Button("Refresh") {
                Task {
                    await mirror.refreshDisplays()
                    await mirror.start()
                }
            }

            Spacer()

            Text("Click the preview to jump your cursor there")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(8)
    }

    private var displaySelection: Binding<CGDirectDisplayID> {
        Binding(
            get: { mirror.selectedDisplayID ?? 0 },
            set: { newID in
                mirror.selectedDisplayID = newID
                Task { await mirror.start() }
            }
        )
    }

    private func label(for display: SCDisplay) -> String {
        let isMain = display.displayID == CGMainDisplayID()
        return "\(isMain ? "Built-in" : "External"): \(display.width) x \(display.height)"
    }
}
