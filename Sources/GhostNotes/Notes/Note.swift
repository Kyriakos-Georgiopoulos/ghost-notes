import Foundation

/// A single note. The text is the source of truth; `title` and `preview` are
/// derived on demand so there is nothing to keep in sync.
struct Note: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var text: String
    var modified: Date

    init(id: UUID = UUID(), text: String = "", modified: Date = Date()) {
        self.id = id
        self.text = text
        self.modified = modified
    }

    /// First non-empty line, shown as the list title.
    var title: String {
        let firstLine = text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .first
            .map(String.init) ?? ""
        let trimmed = firstLine.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "New Note" : trimmed
    }

    /// Second line, shown as the list subtitle.
    var preview: String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        guard lines.count > 1 else { return "No additional text" }
        return String(lines[1]).trimmingCharacters(in: .whitespaces)
    }
}
