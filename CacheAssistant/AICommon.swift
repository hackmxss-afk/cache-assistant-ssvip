import SwiftUI
import PhotosUI
import UIKit

// MARK: - 智谱 AI (国内接口, 不用翻墙) + 设置 + 实时抓图 + 图片缓存
// 接口: https://open.bigmodel.cn/api/paas/v4/chat/completions
// 模型: glm-4.6v-flash (免费视觉模型), 图片 base64 传入
// API Key 只存本机 UserDefaults, 绝不硬编码进安装包

enum ZhipuAI {
    static let keyName = "zhipuAPIKey"
    static var apiKey: String {
        (UserDefaults.standard.string(forKey: keyName) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static var hasKey: Bool { !apiKey.isEmpty }

    enum AIError: LocalizedError {
        case noKey, badResponse(String), network
        var errorDescription: String? {
            switch self {
            case .noKey: return "还没填智谱 API Key，点右上角齿轮去设置里填一次就好。"
            case .badResponse(let m): return m
            case .network: return "网络连不上，检查一下网络再试。"
            }
        }
    }

    /// 拍照识别: 图片压缩后 base64 传入, 返回 AI 文字结果
    static func analyze(image: UIImage, prompt: String) async throws -> String {
        guard hasKey else { throw AIError.noKey }
        let small = image.resized(maxSide: 1024)
        guard let jpg = small.jpegData(compressionQuality: 0.72) else {
            throw AIError.badResponse("图片处理失败，换一张试试。")
        }
        let b64 = jpg.base64EncodedString()
        let body: [String: Any] = [
            "model": "glm-4.6v-flash",
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image_url",
                     "image_url": ["url": "data:image/jpeg;base64,\(b64)"]],
                    ["type": "text", "text": prompt]
                ]
            ]],
            "temperature": 0.7
        ]
        var req = URLRequest(url: URL(string: "https://open.bigmodel.cn/api/paas/v4/chat/completions")!,
                             timeoutInterval: 60)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw AIError.network
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AIError.badResponse("AI 返回看不懂，稍后再试。")
        }
        if code != 200 {
            let msg = ((obj["error"] as? [String: Any])?["message"] as? String) ?? "请求失败（\(code)）"
            if code == 401 { throw AIError.badResponse("API Key 不对，去设置里检查一下重新填。") }
            throw AIError.badResponse("AI 出错了：\(msg)")
        }
        guard let choices = obj["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String, !content.isEmpty else {
            throw AIError.badResponse("AI 没给出结果，再试一次。")
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension UIImage {
    func resized(maxSide: CGFloat) -> UIImage {
        let scale = min(1, maxSide / max(size.width, size.height))
        if scale >= 1 { return self }
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

// MARK: - 设置页 (填智谱 Key, 存本机)
struct SettingsView: View {
    @State private var key = ZhipuAI.apiKey
    @State private var saved = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("智谱 AI 设置").font(.system(size: 22, weight: .bold)).foregroundStyle(kInk)
                Text("美甲和穿搭的拍照识别用智谱 AI（国内接口，不用翻墙，免费模型）。Key 只存在这台手机里，不会上传到别处。")
                    .font(.system(size: 13.5)).foregroundStyle(kSub).lineSpacing(3)
                GroupCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("API Key").font(.system(size: 14, weight: .bold)).foregroundStyle(kInk)
                        SecureField("粘贴你的智谱 API Key", text: $key)
                            .font(.system(size: 14))
                            .padding(12)
                            .background(Color(red: 0.98, green: 0.95, blue: 0.98),
                                        in: RoundedRectangle(cornerRadius: 12))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        Button {
                            UserDefaults.standard.set(
                                key.trimmingCharacters(in: .whitespacesAndNewlines),
                                forKey: ZhipuAI.keyName)
                            saved = true
                        } label: {
                            Text(saved ? "已保存 ✓" : "保存到本机")
                                .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity).frame(height: 44)
                                .background(LinearGradient(
                                    colors: [Color(red:0.96,green:0.60,blue:0.76),
                                             Color(red:0.65,green:0.55,blue:0.98)],
                                    startPoint: .leading, endPoint: .trailing),
                                    in: RoundedRectangle(cornerRadius: 14))
                        }.buttonStyle(PressStyle())
                        if ZhipuAI.hasKey {
                            Button("清除已保存的 Key", role: .destructive) {
                                UserDefaults.standard.removeObject(forKey: ZhipuAI.keyName)
                                key = ""; saved = false
                            }.font(.system(size: 13.5))
                        }
                    }.padding(16)
                }
                GroupCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Key 怎么拿（一次就行）").font(.system(size: 14, weight: .bold)).foregroundStyle(kInk)
                        Text("1. 打开 bigmodel.cn，手机号注册登录\n2. 进控制台 → API Keys → 新建 API Key\n3. 复制完整 Key（只显示一次），粘贴到上面保存")
                            .font(.system(size: 13.5)).foregroundStyle(kSub).lineSpacing(4)
                        Link("打开 bigmodel.cn ›", destination: URL(string: "https://bigmodel.cn")!)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                    }.padding(16)
                }
                Color.clear.frame(height: 90)
            }.padding(16)
        }
        .background(WenYanBackground())
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 右上角齿轮 (进设置)
struct SettingsGear: View {
    var body: some View {
        NavigationLink { SettingsView() } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color(red:0.55,green:0.40,blue:0.75))
                .frame(width: 38, height: 38)
                .background(.white.opacity(0.75), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 1))
                .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.20), radius: 8, y: 3)
        }.buttonStyle(PressStyle())
    }
}

/// 没填 Key 时的提示条
struct NoKeyBanner: View {
    var body: some View {
        NavigationLink { SettingsView() } label: {
            HStack(spacing: 8) {
                Text("🔑").font(.system(size: 16))
                Text("拍照识别还没开通：点这里去设置填智谱 Key（免费）")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(kInk)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Text("去填 ›").font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
            }
            .padding(12)
            .glassCard(corner: 16, tint: [Color(red:1,green:0.85,blue:0.60).opacity(0.30),
                                          Color(red:1,green:0.92,blue:0.78).opacity(0.22)])
        }.buttonStyle(PressStyle())
    }
}

// MARK: - 拍照 / 选相册
struct CameraPicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.image = info[.originalImage] as? UIImage
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

/// 拍照 + 选相册两个按钮, 选好回调图片
struct PhotoPickButtons: View {
    var onPick: (UIImage) -> Void
    @State private var showCamera = false
    @State private var item: PhotosPickerItem?
    @State private var cameraImage: UIImage?
    var body: some View {
        HStack(spacing: 8) {
            Button { showCamera = true } label: {
                Text("拍照").font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                    .padding(.horizontal, 24).frame(height: 38)
                    .background(.white, in: Capsule())
            }.buttonStyle(PressStyle())
            PhotosPicker(selection: $item, matching: .images) {
                Text("选相册").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .padding(.horizontal, 24).frame(height: 38)
                    .background(.white.opacity(0.28), in: Capsule())
                    .overlay(Capsule().stroke(.white.opacity(0.7), lineWidth: 1))
            }.buttonStyle(PressStyle())
        }
        .sheet(isPresented: $showCamera) { CameraPicker(image: $cameraImage) }
        .onChange(of: cameraImage) { img in if let img { onPick(img) } }
        .onChange(of: item) { it in
            Task {
                if let data = try? await it?.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) { onPick(img) }
            }
        }
    }
}

// MARK: - 实时抓图 (Openverse 公开接口, 免 Key 按关键词搜图; 小红书无公开接口不抓)
struct RemoteImageItem: Identifiable {
    let id = UUID()
    var title: String
    var url: URL
}

enum LiveImageFetcher {
    /// 按关键词实时抓图, 随机页码+打乱, 每次打开有新图; 失败返回空走兜底
    static func fetch(query: String, count: Int = 12) async -> [RemoteImageItem] {
        var comps = URLComponents(string: "https://api.openverse.org/v1/images/")!
        comps.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "page_size", value: "20"),
            URLQueryItem(name: "page", value: String(Int.random(in: 1...4))),
            URLQueryItem(name: "filter_dead", value: "false")
        ]
        guard let url = comps.url else { return [] }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("YanBaoToolbox/6.0", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = obj["results"] as? [[String: Any]] else { return [] }
        var items: [RemoteImageItem] = []
        for r in results.shuffled() {
            guard (r["mature"] as? Bool) != true,
                  let u = r["url"] as? String, let imgURL = URL(string: u),
                  u.lowercased().hasSuffix(".jpg") || u.lowercased().hasSuffix(".jpeg")
                    || u.lowercased().hasSuffix(".png") else { continue }
            let w = (r["width"] as? Int) ?? 0, h = (r["height"] as? Int) ?? 0
            if w > 0 && h > 0 && (w < 300 || h < 300) { continue }
            items.append(RemoteImageItem(title: (r["title"] as? String) ?? "", url: imgURL))
            if items.count >= count { break }
        }
        return items
    }
}

// MARK: - 带缓存的异步图片 (占位渐变, 不卡列表)
final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSURL, UIImage>()
    func image(for url: URL) async -> UIImage? {
        if let hit = cache.object(forKey: url as NSURL) { return hit }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)",
                     forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let img = UIImage(data: data) else { return nil }
        cache.setObject(img, forKey: url as NSURL)
        return img
    }
}

struct CachedRemoteImage: View {
    var url: URL
    @State private var image: UIImage?
    @State private var failed = false
    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else if failed {
                LinearGradient(colors: [Color(red:0.98,green:0.85,blue:0.90),
                                        Color(red:0.88,green:0.82,blue:0.98)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(Text("💅").font(.system(size: 30)))
            } else {
                LinearGradient(colors: [Color(red:0.98,green:0.90,blue:0.94),
                                        Color(red:0.92,green:0.88,blue:0.99)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(ProgressView().tint(Color(red:0.77,green:0.35,blue:0.54)))
            }
        }
        .task(id: url) {
            if let img = await ImageCache.shared.image(for: url) { image = img }
            else { failed = true }
        }
    }
}

/// 保存图片到相册
func saveImageToAlbum(url: URL, done: @escaping (Bool) -> Void) {
    Task {
        if let img = await ImageCache.shared.image(for: url) {
            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
            await MainActor.run { done(true) }
        } else {
            await MainActor.run { done(false) }
        }
    }
}
