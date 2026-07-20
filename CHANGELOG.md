# Changelog

All notable changes to this project are documented here. The format is based on
Keep a Changelog, and this project uses semantic versioning.

## [1.1.0]

### Changed
- Modernized the notes store to Swift structured concurrency. The debounced save
  now uses a cancellable `Task` with `Task.sleep` instead of a GCD work item.
- Isolated the notes store and the app delegate to the main actor, removing
  scattered `Task { @MainActor }` hops in the delegate and making the threading
  model explicit.
- Marked the value types (`Note`, `HotKeyModifiers`, `PresenterTarget`) as
  `Sendable` for clean concurrency checking.

### Notes
- No behavior or feature changes. Notes, hotkeys, mirroring, and capture
  exclusion all work exactly as before.

## [1.0.0]

### Added
- Markdown presenter notes with an editable source and a rendered preview.
- Exclusion from the standard macOS screen-capture path.
- Always-on-top floating window.
- Side Mirror: a live preview of any display with click-to-teleport cursor.
- Global hotkeys that work while another app is focused.
- Local-only JSON persistence with debounced saves.
- Bundled app icon and one-command build script.
