import SwiftUI

/// Renders parsed markdown blocks as SwiftUI views.
///
/// Intentionally has no scroll view of its own: the host provides scrolling.
/// Nesting a ScrollView here inside the host's ScrollView would size the
/// content to fit and break scrolling.
struct MarkdownView: View {
    let source: String

    private var blocks: [MarkdownBlock] { MarkdownParser.parse(source) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .textSelection(.enabled)
    }

    // MARK: - Block rendering

    @ViewBuilder
    private func view(for block: MarkdownBlock) -> some View {
        switch block {
        case let .heading(level, text):
            Text(inline(text))
                .font(headingFont(level))
                .padding(.top, level <= 2 ? 6 : 2)

        case let .bullet(text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").foregroundStyle(.secondary)
                Text(inline(text))
            }
            .padding(.leading, 4)

        case let .numbered(marker, text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(marker).foregroundStyle(.secondary).monospacedDigit()
                Text(inline(text))
            }
            .padding(.leading, 4)

        case let .checkbox(done, text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: done ? "checkmark.square.fill" : "square")
                    .foregroundStyle(done ? Color.accentColor : .secondary)
                Text(inline(text))
                    .strikethrough(done, color: .secondary)
                    .foregroundStyle(done ? .secondary : .primary)
            }
            .padding(.leading, 4)

        case let .quote(text):
            HStack(spacing: 10) {
                Rectangle()
                    .fill(Color.secondary.opacity(0.4))
                    .frame(width: 3)
                Text(inline(text))
                    .foregroundStyle(.secondary)
                    .italic()
            }
            .fixedSize(horizontal: false, vertical: true)

        case let .code(text):
            Text(text)
                .font(.system(.body, design: .monospaced))
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6))

        case .rule:
            Divider().padding(.vertical, 4)

        case let .paragraph(text):
            Text(inline(text))
                .fixedSize(horizontal: false, vertical: true)

        case .blank:
            Spacer().frame(height: 2)
        }
    }

    // MARK: - Inline formatting

    /// Let AttributedString handle **bold**, *italic*, `code`, and [links](url).
    /// Falls back to plain text if the fragment cannot be parsed.
    private func inline(_ text: String) -> AttributedString {
        (try? AttributedString(
            markdown: text,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)
    }

    private func headingFont(_ level: Int) -> Font {
        switch level {
        case 1: return .system(size: 26, weight: .bold)
        case 2: return .system(size: 21, weight: .bold)
        case 3: return .system(size: 18, weight: .semibold)
        default: return .system(size: 15, weight: .semibold)
        }
    }
}
