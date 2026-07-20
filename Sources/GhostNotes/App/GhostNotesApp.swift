import SwiftUI

@main
struct GhostNotesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(NotesStore.shared)
                .frame(minWidth: AppConfiguration.mainWindowMinSize.width,
                       minHeight: AppConfiguration.mainWindowMinSize.height)
                .background(CaptureExclusionView())
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(after: .newItem) {
                Button("New Note") { NotesStore.shared.addNote() }
                    .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .windowList) {
                Divider()
                OpenMirrorWindowButton()
            }
        }

        // Optional standalone mirror window, reachable from the Window menu.
        // The inline preview (Cmd+Shift+2) is the primary way to use it; this
        // exists for when a separate, freely resizable window is preferred.
        Window("Side Mirror", id: "mirror") {
            MirrorView()
                .frame(minWidth: AppConfiguration.mirrorWindowMinSize.width,
                       minHeight: AppConfiguration.mirrorWindowMinSize.height)
        }
    }
}

/// Menu item that opens the standalone mirror window. Split out so it can read
/// the openWindow action from the environment.
private struct OpenMirrorWindowButton: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Show Side Mirror in Separate Window") {
            openWindow(id: "mirror")
        }
    }
}
