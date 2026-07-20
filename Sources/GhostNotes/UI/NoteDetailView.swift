import SwiftUI

/// The selected note, shown either as an editable markdown source (edit mode)
/// or a rendered, scrollable preview.
struct NoteDetailView: View {
    @EnvironmentObject private var store: NotesStore
    @Binding var previewing: Bool

    var body: some View {
        if let id = store.selectedID {
            NoteEditor(id: id, previewing: $previewing)
                .id(id)
        } else {
            Text("No note selected")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Editing binds a local string to the store. `.id(note.id)` on the parent
/// gives each note a fresh editor, so switching notes cannot carry text over.
private struct NoteEditor: View {
    @EnvironmentObject private var store: NotesStore
    let id: UUID
    @Binding var previewing: Bool

    @State private var text = ""

    var body: some View {
        Group {
            if previewing {
                ScrollableMarkdownView(source: text)
            } else {
                TextEditor(text: $text)
                    .font(.system(size: 15, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(12)
            }
        }
        .onAppear { text = store.text(for: id) }
        .onChange(of: text) { newValue in
            store.update(id, text: newValue)
        }
    }
}
