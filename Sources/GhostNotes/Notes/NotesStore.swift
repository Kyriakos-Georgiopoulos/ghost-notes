import AppKit
import Combine

/// The app's notes state, observed by SwiftUI. Single shared instance so the
/// menu, the views, and the app delegate all see the same data.
///
/// Only ever touched from the main thread (SwiftUI views and AppKit delegate
/// callbacks), which is why it is a plain ObservableObject rather than an actor.
///
/// Edits update memory immediately (so the UI and title react at once) but
/// coalesce disk writes: instead of encoding the whole file on every keystroke,
/// a save is scheduled a short moment after the last edit. Structural changes
/// (add, delete) and app termination flush right away so nothing is lost.
final class NotesStore: ObservableObject {
    static let shared = NotesStore()

    @Published private(set) var notes: [Note] = []
    @Published var selectedID: UUID?

    private let persistence = NotePersistence()
    private var pendingSave: DispatchWorkItem?

    private init() {
        notes = persistence.load()
        if notes.isEmpty { notes.append(Note()) }
        selectedID = notes.first?.id

        // Last line of defense so a debounced edit is not lost on quit.
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.flush()
        }
    }

    // MARK: - Mutations

    func addNote() {
        let note = Note()
        notes.insert(note, at: 0)
        selectedID = note.id
        flush()
    }

    func deleteNote(_ id: UUID) {
        notes.removeAll { $0.id == id }
        if selectedID == id { selectedID = notes.first?.id }
        if notes.isEmpty {
            let note = Note()
            notes.append(note)
            selectedID = note.id
        }
        flush()
    }

    func text(for id: UUID) -> String {
        notes.first(where: { $0.id == id })?.text ?? ""
    }

    func update(_ id: UUID, text: String) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[index].text = text
        notes[index].modified = Date()
        scheduleSave()
    }

    // MARK: - Persistence timing

    /// Write immediately and cancel any pending debounced save.
    func flush() {
        pendingSave?.cancel()
        pendingSave = nil
        persistence.save(notes)
    }

    /// Push the disk write out to `saveDebounce` after the latest edit.
    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.persistence.save(self.notes)
            self.pendingSave = nil
        }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConfiguration.saveDebounce, execute: work)
    }
}
