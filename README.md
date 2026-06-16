# Markdown Viewer

A simple, clean Markdown viewer and editor for macOS.

## Features

- **Viewer mode** — beautifully rendered Markdown
- **Editor mode** — split view with live preview
- **Dark mode** toggle
- Supports headings, code blocks, tables, blockquotes, and more

## Download

Go to the [Releases](../../releases) page and download the latest `MarkdownViewer.zip`.

After downloading:
1. Unzip the file
2. Move `MarkdownViewer.app` to your `/Applications` folder
3. Right-click the app → **Open** (required on first launch due to macOS Gatekeeper)

## Build from source

Requires Xcode 15+ and macOS 13+.

```bash
git clone https://github.com/YOUR_USERNAME/MarkdownViewer.git
cd MarkdownViewer
xcodebuild -project MarkdownViewer.xcodeproj -scheme MarkdownViewer -configuration Release build
```

## Requirements

- macOS 13 Ventura or later
- Internet connection (for Markdown rendering library)
