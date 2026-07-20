import Foundation

/// One parsed block of markdown. Inline formatting (bold, italic, code, links)
/// is deliberately not modeled here: it is handled at render time by
/// AttributedString, so this only needs to describe block-level structure.
enum MarkdownBlock: Equatable {
    case heading(level: Int, text: String)
    case bullet(text: String)
    case numbered(marker: String, text: String)
    case checkbox(done: Bool, text: String)
    case quote(text: String)
    case code(text: String)
    case rule
    case paragraph(text: String)
    case blank
}

/// Turns raw markdown text into an ordered list of blocks.
///
/// Kept free of any UI type so it is trivial to unit test and so the renderer
/// can stay a thin, dumb view over the block list (single responsibility).
enum MarkdownParser {

    static func parse(_ source: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var codeBuffer: [String] = []
        var inCodeFence = false

        for line in source.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Code fences toggle a verbatim mode where nothing else is parsed.
            if trimmed.hasPrefix("```") {
                if inCodeFence {
                    blocks.append(.code(text: codeBuffer.joined(separator: "\n")))
                    codeBuffer.removeAll()
                }
                inCodeFence.toggle()
                continue
            }
            if inCodeFence {
                codeBuffer.append(line)
                continue
            }

            blocks.append(block(for: trimmed))
        }

        // Flush an unterminated code fence so its text is not dropped.
        if inCodeFence, !codeBuffer.isEmpty {
            blocks.append(.code(text: codeBuffer.joined(separator: "\n")))
        }

        return blocks
    }

    // MARK: - Line classification

    private static func block(for trimmed: String) -> MarkdownBlock {
        if trimmed.isEmpty {
            return .blank
        }
        if trimmed == "---" || trimmed == "***" || trimmed == "___" {
            return .rule
        }
        if let heading = heading(trimmed) {
            return .heading(level: heading.level, text: heading.text)
        }
        if let checkbox = checkbox(trimmed) {
            return .checkbox(done: checkbox.done, text: checkbox.text)
        }
        if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ") {
            return .bullet(text: String(trimmed.dropFirst(2)))
        }
        if let numbered = numbered(trimmed) {
            return .numbered(marker: numbered.marker, text: numbered.text)
        }
        if trimmed.hasPrefix("> ") {
            return .quote(text: String(trimmed.dropFirst(2)))
        }
        return .paragraph(text: trimmed)
    }

    private static func heading(_ line: String) -> (level: Int, text: String)? {
        var level = 0
        var index = line.startIndex
        while index < line.endIndex, line[index] == "#", level < 6 {
            level += 1
            index = line.index(after: index)
        }
        guard level > 0, index < line.endIndex, line[index] == " " else { return nil }
        return (level, String(line[line.index(after: index)...]))
    }

    private static func checkbox(_ line: String) -> (done: Bool, text: String)? {
        let markers: [(prefix: String, done: Bool)] = [
            ("- [x] ", true), ("- [X] ", true), ("* [x] ", true), ("* [X] ", true),
            ("- [ ] ", false), ("* [ ] ", false),
        ]
        for marker in markers where line.hasPrefix(marker.prefix) {
            return (marker.done, String(line.dropFirst(marker.prefix.count)))
        }
        return nil
    }

    private static func numbered(_ line: String) -> (marker: String, text: String)? {
        let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        let marker = String(parts[0])
        guard marker.hasSuffix("."), Int(marker.dropLast()) != nil else { return nil }
        return (marker, String(parts[1]))
    }
}
