import SwiftUI
import WebKit

struct ContentView: View {
    @Binding var document: MarkdownDocument
    @State private var darkMode = false
    @State private var isEditing = false

    var body: some View {
        Group {
            if isEditing {
                HSplitView {
                    MarkdownEditorView(text: $document.text, darkMode: darkMode)
                        .frame(minWidth: 300)

                    MarkdownWebView(markdownText: document.text, darkMode: darkMode)
                        .frame(minWidth: 300)
                }
            } else {
                MarkdownWebView(markdownText: document.text, darkMode: darkMode)
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    withAnimation { isEditing.toggle() }
                } label: {
                    Image(systemName: isEditing ? "eye" : "pencil")
                }
                .help(isEditing ? "뷰어로 전환" : "편집 모드")

                Button {
                    darkMode.toggle()
                } label: {
                    Image(systemName: darkMode ? "sun.max" : "moon")
                }
                .help(darkMode ? "라이트 모드" : "다크 모드")
            }
        }
        .onAppear {
            DispatchQueue.main.async {
                if let window = NSApp.keyWindow {
                    window.setContentSize(NSSize(width: 900, height: 700))
                    window.center()
                }
            }
        }
    }
}

@MainActor
struct MarkdownWebView: NSViewRepresentable {
    let markdownText: String
    let darkMode: Bool

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.setValue(false, forKey: "drawsBackground")
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(buildHTML(from: markdownText), baseURL: nil)
    }

    private func buildHTML(from markdown: String) -> String {
        let escaped = markdown
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "`", with: "\\`")
            .replacingOccurrences(of: "$", with: "\\$")

        let theme = darkMode ? "dark" : "light"

        return """
        <!DOCTYPE html>
        <html data-theme="\(theme)">
        <head>
        <meta charset="utf-8">
        <script src="https://cdn.jsdelivr.net/npm/marked/marked.min.js"></script>
        <style>
          *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
          :root[data-theme="light"] {
            --bg: #ffffff; --fg: #1a1a1a; --subtle: #666;
            --border: #e0e0e0; --code-bg: #f4f4f4; --pre-bg: #f7f7f7;
            --blockquote-border: #d0d0d0; --link: #0066cc;
            --h2-border: #e8e8e8; --th-bg: #f8f8f8;
          }
          :root[data-theme="dark"] {
            --bg: #1c1c1e; --fg: #dcdcdc; --subtle: #8e8e93;
            --border: #3a3a3c; --code-bg: #2c2c2e; --pre-bg: #252527;
            --blockquote-border: #48484a; --link: #5ac8fa;
            --h2-border: #3a3a3c; --th-bg: #2c2c2e;
          }
          html, body { background: var(--bg); }
          body {
            font-family: -apple-system, "Helvetica Neue", sans-serif;
            font-size: 15px; line-height: 1.75; color: var(--fg);
            padding: 52px 72px; max-width: 840px; margin: 0 auto;
            transition: background 0.2s, color 0.2s;
          }
          h1, h2, h3, h4, h5, h6 {
            font-weight: 600; letter-spacing: -0.02em;
            line-height: 1.3; margin-top: 2em; margin-bottom: 0.5em;
          }
          h1 { font-size: 2em; margin-top: 0; }
          h2 { font-size: 1.45em; padding-bottom: 0.3em; border-bottom: 1px solid var(--h2-border); }
          h3 { font-size: 1.15em; }
          p { margin: 0.9em 0; }
          a { color: var(--link); text-decoration: none; }
          a:hover { text-decoration: underline; }
          strong { font-weight: 600; }
          code {
            font-family: "SF Mono", Menlo, monospace; font-size: 0.875em;
            background: var(--code-bg); padding: 0.15em 0.45em; border-radius: 5px;
          }
          pre {
            background: var(--pre-bg); border: 1px solid var(--border);
            border-radius: 8px; padding: 18px 22px; overflow-x: auto; margin: 1.4em 0;
          }
          pre code { background: none; padding: 0; font-size: 0.84em; line-height: 1.65; }
          blockquote {
            border-left: 3px solid var(--blockquote-border);
            color: var(--subtle); margin: 1.2em 0; padding: 0.25em 1.1em;
          }
          ul, ol { padding-left: 1.6em; margin: 0.9em 0; }
          li { margin: 0.35em 0; }
          li > ul, li > ol { margin: 0.2em 0; }
          table { border-collapse: collapse; width: 100%; margin: 1.2em 0; font-size: 0.93em; }
          th, td { border: 1px solid var(--border); padding: 8px 14px; text-align: left; }
          th { background: var(--th-bg); font-weight: 600; }
          hr { border: none; border-top: 1px solid var(--border); margin: 2.5em 0; }
          img { max-width: 100%; border-radius: 6px; display: block; margin: 1em 0; }
        </style>
        </head>
        <body>
        <div id="content"></div>
        <script>
          document.getElementById('content').innerHTML = marked.parse(`\(escaped)`);
        </script>
        </body>
        </html>
        """
    }
}

@MainActor
struct MarkdownEditorView: NSViewRepresentable {
    @Binding var text: String
    let darkMode: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        let textView = scrollView.documentView as! NSTextView

        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.textContainerInset = NSSize(width: 20, height: 20)
        textView.delegate = context.coordinator

        applyTheme(to: textView, darkMode: darkMode)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        let textView = scrollView.documentView as! NSTextView
        if textView.string != text {
            textView.string = text
        }
        applyTheme(to: textView, darkMode: darkMode)
    }

    private func applyTheme(to textView: NSTextView, darkMode: Bool) {
        if darkMode {
            textView.backgroundColor = NSColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
            textView.textColor = NSColor(red: 0.86, green: 0.86, blue: 0.86, alpha: 1)
            textView.insertionPointColor = NSColor(red: 0.86, green: 0.86, blue: 0.86, alpha: 1)
            textView.enclosingScrollView?.backgroundColor = NSColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
        } else {
            textView.backgroundColor = .white
            textView.textColor = NSColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
            textView.insertionPointColor = .black
            textView.enclosingScrollView?.backgroundColor = .white
        }
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditorView
        init(_ parent: MarkdownEditorView) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
        }
    }
}
