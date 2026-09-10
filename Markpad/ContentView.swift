import SwiftUI
import WebKit
import Combine

// MARK: - Preview bridge (editor -> preview scroll sync + content updates)

@MainActor
final class PreviewBridge: ObservableObject {
    weak var webView: WKWebView?
    var isReady = false
    var lastFraction: CGFloat = 0

    /// Editor drives the preview. Scroll the preview to the same vertical fraction.
    func scrollPreview(toFraction f: CGFloat) {
        lastFraction = f
        guard isReady, let webView else { return }
        webView.evaluateJavaScript("window.__scrollTo(\(f))")
    }
}

// MARK: - Root view

struct ContentView: View {
    @Binding var document: MarkdownDocument
    @State private var darkMode = false
    @State private var isEditing: Bool
    @StateObject private var bridge = PreviewBridge()

    init(document: Binding<MarkdownDocument>) {
        self._document = document
        // Fresh, empty documents open straight into the editor.
        self._isEditing = State(initialValue: document.wrappedValue.text.isEmpty)
    }

    var body: some View {
        Group {
            if isEditing {
                HSplitView {
                    MarkdownEditorView(text: $document.text, darkMode: darkMode, bridge: bridge)
                        .frame(minWidth: 320)
                    MarkdownWebView(markdownText: document.text, darkMode: darkMode, bridge: bridge)
                        .frame(minWidth: 320)
                }
            } else {
                MarkdownWebView(markdownText: document.text, darkMode: darkMode, bridge: bridge)
            }
        }
        .frame(minWidth: 860, minHeight: 600)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { isEditing.toggle() }
                } label: {
                    Image(systemName: isEditing ? "eye" : "square.and.pencil")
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
                if let window = NSApp.keyWindow, window.frame.width < 700 {
                    window.setContentSize(NSSize(width: 960, height: 720))
                    window.center()
                }
            }
        }
    }
}

// MARK: - Rendered preview (WKWebView)

@MainActor
struct MarkdownWebView: NSViewRepresentable {
    let markdownText: String
    let darkMode: Bool
    let bridge: PreviewBridge

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        bridge.webView = webView
        webView.loadHTMLString(Self.htmlShell, baseURL: nil)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        bridge.webView = webView
        context.coordinator.parent = self
        context.coordinator.pushState(to: webView)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: MarkdownWebView
        init(_ parent: MarkdownWebView) { self.parent = parent }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.bridge.isReady = true
            pushState(to: webView, force: true)
            if parent.bridge.lastFraction > 0 {
                webView.evaluateJavaScript("window.__scrollTo(\(parent.bridge.lastFraction))")
            }
        }

        func pushState(to webView: WKWebView, force: Bool = false) {
            guard parent.bridge.isReady else { return }
            webView.evaluateJavaScript("window.__setTheme('\(parent.darkMode ? "dark" : "light")')")
            let payload = Self.jsonString(parent.markdownText)
            webView.evaluateJavaScript("window.__render(\(payload))")
        }

        /// Safely encode an arbitrary string as a JS string literal.
        static func jsonString(_ s: String) -> String {
            let data = (try? JSONSerialization.data(withJSONObject: [s])) ?? Data("[\"\"]".utf8)
            let arr = String(decoding: data, as: UTF8.self)
            return "(" + arr + ")[0]"
        }
    }

    static let htmlShell: String = {
        let marked = (Bundle.main.url(forResource: "marked.min", withExtension: "js")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }) ?? ""
        return """
        <!DOCTYPE html>
        <html data-theme="light">
        <head>
        <meta charset="utf-8">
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
            padding: 48px 64px; max-width: 860px; margin: 0 auto;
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
        <script>\(marked)</script>
        </head>
        <body>
        <div id="content"></div>
        <script>
          window.__render = function (md) {
            if (typeof marked === 'undefined') { return; }
            var html = marked.parse(md, { breaks: false, gfm: true });
            document.getElementById('content').innerHTML = html;
          };
          window.__setTheme = function (t) {
            document.documentElement.setAttribute('data-theme', t);
          };
          window.__scrollTo = function (f) {
            var max = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight) - window.innerHeight;
            window.scrollTo(0, Math.max(0, max) * f);
          };
        </script>
        </body>
        </html>
        """
    }()
}

// MARK: - Plain-text editor (NSTextView) with scroll reporting

@MainActor
struct MarkdownEditorView: NSViewRepresentable {
    @Binding var text: String
    let darkMode: Bool
    let bridge: PreviewBridge

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.hasVerticalScroller = true
        let textView = scrollView.documentView as! NSTextView

        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.textContainerInset = NSSize(width: 20, height: 20)
        textView.string = text
        textView.delegate = context.coordinator

        context.coordinator.scrollView = scrollView
        scrollView.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.boundsChanged(_:)),
            name: NSView.boundsDidChangeNotification,
            object: scrollView.contentView
        )

        applyTheme(to: textView)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        let textView = scrollView.documentView as! NSTextView
        if textView.string != text {
            textView.string = text
        }
        applyTheme(to: textView)
    }

    private func applyTheme(to textView: NSTextView) {
        let bg: NSColor
        let fg: NSColor
        if darkMode {
            bg = NSColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
            fg = NSColor(red: 0.86, green: 0.86, blue: 0.86, alpha: 1)
        } else {
            bg = .white
            fg = NSColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
        }
        textView.backgroundColor = bg
        textView.textColor = fg
        textView.insertionPointColor = fg
        textView.enclosingScrollView?.backgroundColor = bg
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditorView
        weak var scrollView: NSScrollView?

        init(_ parent: MarkdownEditorView) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
        }

        @objc nonisolated func boundsChanged(_ note: Notification) {
            // AppKit posts bounds-change notifications on the main thread.
            MainActor.assumeIsolated {
                guard let scrollView else { return }
                let visibleHeight = scrollView.contentView.bounds.height
                let docHeight = scrollView.documentView?.frame.height ?? 0
                let maxOffset = max(docHeight - visibleHeight, 1)
                let y = scrollView.contentView.bounds.origin.y
                let fraction = max(0, min(1, y / maxOffset))
                parent.bridge.scrollPreview(toFraction: fraction)
            }
        }
    }
}
