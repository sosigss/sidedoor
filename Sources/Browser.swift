import SwiftUI
import WebKit

enum Site {
    case messages, instagram, youtube

    var home: URL {
        switch self {
        case .messages: return URL(string: "https://www.instagram.com/direct/inbox/")!
        case .instagram: return URL(string: "https://www.instagram.com/")!
        case .youtube: return URL(string: "https://m.youtube.com/")!
        }
    }

    var domain: String { self == .youtube ? "youtube.com" : "instagram.com" }

    func contains(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        if host == "l.instagram.com" { return false } // Instagram's redirector for outside links
        return host == domain || host.hasSuffix("." + domain)
    }
}

/// One web view and the filter that runs in it. Sign-ins are kept by iOS between launches.
@MainActor
final class Browser: NSObject, ObservableObject {
    let site: Site
    @Published var errorMessage: String?
    private(set) var webView: WKWebView?

    init(site: Site) {
        self.site = site
        super.init()
    }

    func start(_ options: FilterOptions) {
        guard webView == nil else { return }
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = .all
        // Without this suffix the sites treat the page as an unsupported browser.
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"

        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pulledToRefresh(_:)), for: .valueChanged)
        view.scrollView.refreshControl = refresh

        webView = view
        installFilter(options)
        view.load(URLRequest(url: site.home))
        objectWillChange.send()
    }

    func apply(_ options: FilterOptions) {
        guard webView != nil else { return } // not opened yet; start() will pick the options up
        installFilter(options)
        reload()
    }

    func reload() {
        errorMessage = nil
        if webView?.url == nil {
            webView?.load(URLRequest(url: site.home))
        } else {
            webView?.reload()
        }
    }

    private func installFilter(_ options: FilterOptions) {
        guard let controller = webView?.configuration.userContentController,
              let file = Bundle.main.url(forResource: "filter", withExtension: "js"),
              let filter = try? String(contentsOf: file, encoding: .utf8),
              let data = try? JSONEncoder().encode(options)
        else {
            errorMessage = "The blocking rules could not be loaded."
            return
        }
        let source = "window.__sidedoorOptions = \(String(decoding: data, as: UTF8.self));\n" + filter
        controller.removeAllUserScripts()
        controller.addUserScript(
            WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true)
        )
    }

    @objc private func pulledToRefresh(_ control: UIRefreshControl) {
        reload()
        control.endRefreshing()
    }

    private func report(_ error: Error) {
        let error = error as NSError
        // Redirects and cancelled loads arrive here too; they are not failures.
        if error.domain == NSURLErrorDomain && error.code != NSURLErrorCancelled {
            errorMessage = error.localizedDescription
        }
    }
}

extension Browser: WKNavigationDelegate {
    /// "Allow, but stay here." Plain `.allow` lets iOS hand instagram.com links to the
    /// Instagram app. The value is undocumented, so an App Store release should drop it.
    private static let allowInApp =
        WKNavigationActionPolicy(rawValue: WKNavigationActionPolicy.allow.rawValue + 2) ?? .allow

    func webView(
        _ webView: WKWebView,
        decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = action.request.url, let frame = action.targetFrame, frame.isMainFrame else {
            return decisionHandler(.allow) // embedded frames, and new windows (handled below)
        }
        guard ["http", "https", "about"].contains(url.scheme?.lowercased() ?? "") else {
            return decisionHandler(.cancel) // "open in app" prompts
        }
        let isOutsideLink = action.navigationType == .linkActivated && !site.contains(url)
        if isOutsideLink || url.host == "l.instagram.com" {
            UIApplication.shared.open(url)
            return decisionHandler(.cancel)
        }
        decisionHandler(Self.allowInApp)
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { errorMessage = nil }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        report(error)
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        report(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { reload() }
}

extension Browser: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = action.request.url {
            if site.contains(url) {
                webView.load(action.request)
            } else if ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                UIApplication.shared.open(url)
            }
        }
        return nil
    }
}

struct BrowserScreen: View {
    @EnvironmentObject private var settings: FilterSettings
    @ObservedObject var browser: Browser

    var body: some View {
        ZStack {
            if let webView = browser.webView {
                WebViewHost(webView: webView)
            }
            if let message = browser.errorMessage {
                ContentUnavailableView {
                    Label("Page didn't load", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try again") { browser.reload() }.buttonStyle(.borderedProminent)
                }
                .background(Color(.systemBackground))
            }
        }
        .onAppear { browser.start(settings.options) }
    }
}

private struct WebViewHost: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}
