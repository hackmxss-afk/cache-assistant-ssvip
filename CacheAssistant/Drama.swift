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

// MARK: - 热播海报实时抓取 (豆瓣热门电视剧接口, 实测可达; 失败回退内置海报)
struct PosterItem: Identifiable {
    let id = UUID()
    var title: String
    var image: UIImage?
}

final class PosterFetcher: ObservableObject {
    static let shared = PosterFetcher()
    @Published var items: [PosterItem] = []
    private var loading = false
    private init() {}

    func loadIfNeeded() {
        guard items.isEmpty, !loading else { return }
        loading = true
        Task { await load() }
    }

    private func load() async {
        defer { loading = false }
        let urlStr = "https://movie.douban.com/j/search_subjects?type=tv&tag=%E7%83%AD%E9%97%A8&sort=recommend&page_limit=8&page_start=0"
        guard let url = URL(string: urlStr) else { return }
        var req = URLRequest(url: url, timeoutInterval: 12)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
        req.setValue("https://movie.douban.com/", forHTTPHeaderField: "Referer")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let subjects = obj["subjects"] as? [[String: Any]] else { return }
        var result: [PosterItem] = []
        for s in subjects.prefix(8) {
            guard let title = s["title"] as? String,
                  let cover = s["cover"] as? String,
                  let imgURL = URL(string: cover) else { continue }
            var ireq = URLRequest(url: imgURL, timeoutInterval: 12)
            ireq.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
            ireq.setValue("https://movie.douban.com/", forHTTPHeaderField: "Referer")
            if let (idata, _) = try? await URLSession.shared.data(for: ireq),
               let img = UIImage(data: idata) {
                result.append(PosterItem(title: title, image: img))
            }
        }
        if !result.isEmpty {
            await MainActor.run { self.items = result }
        }
    }
}
