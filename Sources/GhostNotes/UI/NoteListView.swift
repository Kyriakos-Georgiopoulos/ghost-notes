import SwiftUI

/// Sidebar list of notes with a new-note button. Selection is bound to the
/// store so the detail pane follows.
struct NoteListView: View {
    @EnvironmentObject private var store: NotesStore

    /// Reset to edit mode when a new note is created.
    let onNewNote: () -> Void

    var body: some View {
        List(selection: $store.selectedID) {
            ForEach(store.notes) { note in
                row(for: note)
                    .tag(note.id)
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            store.deleteNote(note.id)
                        }
                    }
            }
        }
        .navigationTitle("Ghost Notes")
        .toolbar {
            ToolbarItem {
                Button {
                    store.addNote()
                    onNewNote()
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .help("New Note")
            }
        }
        .frame(minWidth: 200)
    }

    private func row(for note: Note) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title)
                .font(.headline)
                .lineLimit(1)
            HStack(spacing: 4) {
                Text(note.modified, style: .time)
                Text(note.preview).lineLimit(1)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
