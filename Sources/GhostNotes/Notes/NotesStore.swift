import Foundation
import Combine

/// The app's notes state, observed by SwiftUI. Single shared instance so the
/// menu, the views, and the app delegate all see the same data.
///
/// Isolated to the main actor. Every mutation happens where SwiftUI reads it,
/// so there is no cross-thread access to reason about and no need for locks.
///
/// Edits update memory immediately (so the UI and title react at once) but
/// coalesce disk writes: instead of encoding the whole file on every keystroke,
/// a save is scheduled a short moment after the last edit. Structural changes
/// (add, delete) and app termination flush right away so nothing is lost.
@MainActor
final class NotesStore: ObservableObject {
    static let shared = NotesStore()

    @Published private(set) var notes: [Note] = []
    @Published var selectedID: UUID?

    private let persistence = NotePersistence()

    /// The in-flight debounced save. Replaced (and cancelled) on every edit, so
    /// only the last edit in a burst actually reaches disk.
    private var saveTask: Task<Void, Never>?

    private init() {
        notes = persistence.load()
        if notes.isEmpty { notes.append(Note()) }
        selectedID = notes.first?.id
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

    /// Write immediately and cancel any pending debounced save. Used for
    /// structural changes and on quit, where losing the last edit is not
    /// acceptable.
    func flush() {
        saveTask?.cancel()
        saveTask = nil
        persistence.save(notes)
    }

    /// Push the disk write out to `saveDebounce` after the latest edit.
    ///
    /// The write runs on the main actor on purpose. The notes file is a few KB,
    /// so the atomic write is sub-millisecond, and staying on the actor keeps it
    /// serialized with `flush()`. Moving it to a background task would buy
    /// nothing measurable and open a window where a late background write could
    /// clobber a newer `flush()`.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppConfiguration.saveDebounce))
            guard !Task.isCancelled, let self else { return }
            self.persistence.save(self.notes)
        }
    }
}
