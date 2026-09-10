# Markpad

A simple, clean Markdown **editor and viewer** for macOS.

## Features

- **Viewer** — cleanly rendered Markdown (headings, code blocks, tables, blockquotes, …)
- **Editor** — split view with live preview
- **Synced scrolling** — the preview follows the editor as you scroll
- **Dark mode** toggle
- **Works offline** — the Markdown renderer is bundled, no network needed
- Opens a blank document on launch — start typing right away (`⌘N` for another, `⌘O` to open a file)

## Download

Grab the latest `Markpad.zip` from the [Releases](../../releases) page.

1. Unzip it
2. Move `Markpad.app` to `/Applications`
3. First launch: the app isn't code-signed, so macOS blocks it. Clear the quarantine flag once:

   ```bash
   xattr -cr /Applications/Markpad.app
   ```

   Then open it normally.

## Build from source

Requires Xcode 15+ and macOS 13+.

```bash
git clone https://github.com/minzzun99/Markpad.git
cd Markpad
scripts/build.sh Release   # builds, sets the icon, produces Markpad.zip
```

Or open `Markpad.xcodeproj` in Xcode and run (`⌘R`).

## Requirements

- macOS 13 Ventura or later
