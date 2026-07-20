import SwiftUI

/// Top-level layout: sidebar on the left, then the detail pane which holds the
/// optional projector preview beside the notes. The toolbar toggles the mirror,
/// the always-on-top level, and edit vs preview.
struct ContentView: View {
    @ObservedObject private var windowController = WindowController.shared

    @State private var previewing = false
    @State private var showMirror = false

    var body: some View {
        NavigationSplitView {
            NoteListView(onNewNote: { previewing = false })
        } detail: {
            detail
        }
    }

    /// Projector preview on the left when enabled, notes on the right.
    private var detail: some View {
        HSplitView {
            if showMirror {
                MirrorView()
                    .frame(minWidth: 320)
            }
            NoteDetailView(previewing: $previewing)
                .frame(minWidth: 300)
        }
        .toolbar { toolbarContent }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem {
            Button {
                showMirror.toggle()
            } label: {
                Image(systemName: showMirror ? "rectangle.on.rectangle.fill" : "rectangle.on.rectangle")
            }
            .keyboardShortcut("2", modifiers: [.command, .shift])
            .help(showMirror ? "Hide projector preview" : "Show projector preview")
        }
        ToolbarItem {
            Button {
                windowController.toggleFloating()
            } label: {
                Image(systemName: windowController.isFloating ? "pin.fill" : "pin.slash")
            }
            .keyboardShortcut("t", modifiers: [.command, .shift])
            .help(windowController.isFloating ? "Stop floating on top" : "Keep window on top")
        }
        ToolbarItem {
            Button {
                previewing.toggle()
            } label: {
                Image(systemName: previewing ? "pencil" : "eye")
            }
            .keyboardShortcut("m", modifiers: [.command, .shift])
            .help(previewing ? "Edit markdown" : "Preview markdown")
        }
    }
}
