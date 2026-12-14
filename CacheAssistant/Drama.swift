import SwiftUI
import WebKit

// 追剧入口: 内嵌 WebView 全屏加载 souju.ai, 横屏播放
struct DramaView: View {
    var body: some View {
        WebView(url: URL(string: "https://souju.ai")!)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("追剧")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct WebView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        view.load(URLRequest(url: url))
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
}
