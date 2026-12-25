import SwiftUI
import WebKit

final class WebHostView: UIView {
    weak var currentWebView: WKWebView?
}

struct WebContainerView: UIViewRepresentable {
    let engine: BrowserEngine
    let tabID: UUID
    var bottomInset: CGFloat = 0

    func makeUIView(context: Context) -> WebHostView {
        let host = WebHostView()
        host.backgroundColor = .clear
        return host
    }

    func updateUIView(_ host: WebHostView, context: Context) {
        let webView = engine.webView(for: tabID)
        if host.currentWebView !== webView {
            host.currentWebView?.removeFromSuperview()
            webView.removeFromSuperview()
            host.addSubview(webView)
            webView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                webView.leadingAnchor.constraint(equalTo: host.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: host.trailingAnchor),
                webView.topAnchor.constraint(equalTo: host.topAnchor),
                webView.bottomAnchor.constraint(equalTo: host.bottomAnchor)
            ])
            host.currentWebView = webView
        }
        if abs(webView.scrollView.contentInset.bottom - bottomInset) > 0.5 {
            webView.scrollView.contentInset.bottom = bottomInset
            webView.scrollView.verticalScrollIndicatorInsets.bottom = bottomInset
        }
    }
}
