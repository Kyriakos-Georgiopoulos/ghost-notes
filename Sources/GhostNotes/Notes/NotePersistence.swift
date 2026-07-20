import Foundation

/// Reads and writes notes as a single JSON file in Application Support.
///
/// Kept separate from `NotesStore` so the store owns state and lifecycle while
/// this owns file format and I/O. Swapping in iCloud or a database later would
/// touch only this type. Errors are logged rather than swallowed silently.
struct NotePersistence {
    private let fileURL: URL

    init(directoryName: String = "GhostNotes", fileName: String = "notes.json") {
        let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(directoryName, isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        } catch {
            AppLog.notes.error("Could not create storage directory: \(error.localizedDescription)")
        }

        fileURL = base.appendingPathComponent(fileName)
    }

    /// Load saved notes. Returns an empty array on first run or on any read
    /// error, so a corrupt file degrades to a clean start rather than a crash.
    func load() -> [Note] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode([Note].self, from: data)
        } catch {
            AppLog.notes.error("Failed to load notes: \(error.localizedDescription)")
            return []
        }
    }

    /// Write notes atomically so a crash mid-write cannot leave a half file.
    func save(_ notes: [Note]) {
        do {
            let data = try JSONEncoder().encode(notes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            AppLog.notes.error("Failed to save notes: \(error.localizedDescription)")
        }
    }
}
