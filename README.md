<p align="center">
  <img src="assets/ghost-notes-wordmark.svg" width="440" alt="Ghost Notes">
</p>

<p align="center">
  Presenter notes for macOS that stay on your screen and out of your screen share.
</p>

Ghost Notes is a small, native SwiftUI app for people who present live: a
markdown notes window that floats above your demo, is excluded from screen
capture, and can show you a live preview of what is on the projector so you
never have to turn around.

It was built for conference talks and live coding, where you want your talking
points in front of you without the audience seeing them.

## Features

- Markdown notes with a rendered preview (headings, lists, checkboxes, quotes,
  code blocks, and inline bold / italic / code / links).
- Excluded from screen capture on the standard macOS capture path (Zoom, Meet,
  Teams, QuickTime, and similar). See [Limitations](#limitations) for the honest
  version of what this does and does not do.
- Always on top, so the notes sit above a full-screen demo.
- Side Mirror: a live, 60 fps preview of any display in a pane next to your
  notes, so you can watch the projector on your laptop. Click the preview to
  teleport your cursor to that spot on the projector.
- Global hotkeys that work while another app is focused, so you can scroll your
  notes or jump between apps mid-demo without losing focus in your IDE.
- Local only. No network calls, no accounts, no telemetry.

## Requirements

- macOS 13 Ventura or later.
- Apple's Command Line Tools (for building). No Xcode and no Apple ID needed.

## Build and run

Install the compiler once:

```bash
xcode-select --install
```

Then build:

```bash
bash build.sh            # build for this Mac
bash build.sh --universal   # build a universal arm64 + x86_64 binary
bash build.sh --install     # build and copy into /Applications
open GhostNotes.app
```

The app icon is bundled and applied automatically, so the built app shows it in
the Dock and Finder with no extra steps.

The first time you use the Side Mirror, macOS asks for Screen Recording
permission. Approve it, then relaunch the app.

## Shortcuts

Global (work from any app while Ghost Notes is running):

| Shortcut | Action |
| --- | --- |
| Control Option Command N | Bring the notes window to the front |
| Control Option Command T | Toggle always-on-top |
| Control Option Command Down | Scroll notes down |
| Control Option Command Up | Scroll notes up |
| Control Option Command 1 | Jump to Chrome |
| Control Option Command 2 | Jump to Android Studio |

In-app (when Ghost Notes is focused):

| Shortcut | Action |
| --- | --- |
| Command Shift M | Toggle edit / preview |
| Command Shift 2 | Toggle the Side Mirror pane |
| Command Shift T | Toggle always-on-top |
| Command N | New note |
| Arrows / Page / Home / End | Scroll the preview |

## Configuration

The apps reached by the jump hotkeys, the modifier combination, scroll step, and
save timing all live in one file:
`Sources/GhostNotes/Configuration/AppConfiguration.swift`.

To change which apps the number keys jump to, edit `presenterTargets`. Find an
app's bundle identifier with:

```bash
osascript -e 'id of app "App Name"'
```

## Architecture

Each folder has one responsibility.

```
Sources/GhostNotes/
  App/            Entry point, app delegate, app activation
  Configuration/  Tunables, key codes, presenter targets
  Hotkeys/        Carbon global hotkey manager
  Notes/          Model, persistence, observable store
  Markdown/       Parser (logic) and view (rendering), kept separate
  Mirror/         ScreenCaptureKit display capture and its preview UI
  Scrolling/      Hotkey-driven and keyboard-driven scrolling
  Window/         Capture exclusion and always-on-top control
  Support/        Logging
  UI/             Sidebar, detail, and top-level layout
Resources/        App icon (AppIcon.icns and the source iconset)
assets/           Logo files used in this README
```

Notable choices:

- Notes save is debounced. Edits update memory immediately but disk writes are
  coalesced to avoid encoding the whole file on every keystroke. Structural
  changes and app quit flush right away, so nothing is lost.
- Markdown parsing is a pure function with no UI types, so it is easy to test
  and the renderer stays a thin view over the parsed blocks.
- The global hotkey manager keeps its state on the instance and reaches it from
  the Carbon C callback through a context pointer, rather than using global
  mutable state.

## Security and privacy

- No network. The app makes zero network requests. There is no analytics SDK
  and no phone-home.
- Local storage only. Notes are a single JSON file at
  `~/Library/Application Support/GhostNotes/notes.json`. They are plain
  markdown text, yours to back up or delete.
- Permissions. Only Screen Recording is requested, and only for the Side Mirror
  feature. If you never open the mirror, it is never needed. The cursor
  teleport uses `CGWarpMouseCursorPosition`, which does not require Accessibility
  access.
- Signing. Local builds are ad-hoc signed so they run on your machine. For wide
  distribution you would sign with a Developer ID and notarize with Apple.

## Limitations

The screen-capture exclusion is a privacy convenience, not a security boundary.
Be aware:

- It hides the window from the standard macOS capture path, which is what Zoom,
  Meet, Teams, QuickTime, and most tools use. Some tools and some macOS versions
  can still capture the window; behavior varies, so test your exact setup before
  relying on it.
- It does not hide anything from a mirrored external display. When you mirror,
  the same pixels go to both screens. Use an extended display instead, and keep
  Ghost Notes on your laptop screen.
- It does not defeat a phone camera pointed at your screen, HDMI capture
  hardware, or someone reading over your shoulder.

The recommended presenter setup is: extended display (not mirrored), your demo
on the external screen, Ghost Notes on your laptop screen, and the Side Mirror
pane open so you can see the projector.

## License

MIT. See [LICENSE](LICENSE).
