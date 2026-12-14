import SwiftUI
import WebKit

// AI 整理桌面。思路参考 Facet (huami1314, GPLv3)，代码自写。
// 布局文件 IconState.plist: iconLists=[[页]], buttonBar=Dock 不动。
// 写盘前守恒校验+结构校验，自动快照备份，NeoSpring 注销生效。

enum HomeLayout {
    static let path = kLib + "/SpringBoard/IconState.plist"
    static let desired = kLib + "/SpringBoard/DesiredIconState.plist"

    static func load() -> [String: Any]? {
        Sys.grantTrees()
        return Sys.readPlist(path)
    }
    static func pages(_ state: [String: Any]) -> [[Any]] {
        (state["iconLists"] as? [[Any]]) ?? []
    }
    static func allIDs(_ state: [String: Any]) -> [String] {
        var out: [String] = []
        func walk(_ v: Any) {
            if let s = v as? String { out.append(s) }
            else if let a = v as? [Any] { a.forEach(walk) }
            else if let d = v as? [String: Any], (d["listType"] as? String) == "folder" {
                walk(d["iconLists"] ?? [])
            }
        }
        walk(state["buttonBar"] ?? [])
        walk(state["iconLists"] ?? [])
        return out
    }
    static func widgetCount(_ state: [String: Any]) -> Int {
        var n = 0
        for page in pages(state) {
            for item in page {
                if let d = item as? [String: Any], (d["listType"] as? String) != "folder" { n += 1 }
            }
        }
        return n
    }
    // 校验并写入。任一校验不过不写。
    static func write(newPages: [[Any]], into state: [String: Any]) -> String? {
        var newState = state
        newState["iconLists"] = newPages
        // 结构校验
        guard !newPages.isEmpty, newPages.allSatisfy({ !$0.isEmpty }) else { return "布局为空，已中止" }
        for page in newPages {
            for item in page {
                if item is String { continue }
                guard let d = item as? [String: Any] else { return "布局结构不合法，已中止" }
                if (d["listType"] as? String) == "folder", d["iconLists"] as? [[Any]] == nil {
                    return "文件夹结构不合法，已中止"
                }
            }
        }
        // 守恒校验
        guard allIDs(state).sorted() == allIDs(newState).sorted() else {
            return "App 数量对不上，已中止（没写）"
        }
        guard widgetCount(state) == widgetCount(newState) else {
            return "小组件数量对不上，已中止（没写）"
        }
        // 快照备份
        Sys.backupOnce(name: "iconstate-original", path: path)
        let snap = "iconstate-snap-" + String(Int(Date().timeIntervalSince1970))
        if let cur = FileManager.default.contents(atPath: path) {
            try? FileManager.default.createDirectory(at: Sys.backupRoot, withIntermediateDirectories: true)
            try? cur.write(to: Sys.backupRoot.appendingPathComponent(snap))
            try? path.write(to: Sys.backupRoot.appendingPathComponent(snap + ".path"),
                            atomically: true, encoding: .utf8)
        }
        guard Sys.writePlist(name: "iconstate-original", path: path, dict: newState, binary: true)
        else { return "写入失败" }
        if FileManager.default.fileExists(atPath: desired) {
            _ = Sys.writePlist(name: "desirediconstate", path: desired, dict: newState, binary: true)
        }
        return nil
    }
    static func snapshots() -> [String] {
        Sys.listDir(Sys.backupRoot.path).filter { $0.hasPrefix("iconstate-snap-") && !$0.hasSuffix(".path") }.sorted()
    }
}

// NeoSpring: WebKit 压力逼 SpringBoard 重启 (思路参考 rooootdev/NeoSpring, Facet 集成方式)
struct RespringView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let wv = WKWebView()
        let html = """
        <html><body><script>
        const payload = () => {
          for (let i = 0; i < 500; i++) {
            const d = document.createElement('div');
            d.style.cssText = 'position:fixed;inset:0;backdrop-filter:blur(100px);' +
              'transform:perspective(1px) translate3d(100000px,0,0) rotateY(90deg)';
            document.body.appendChild(d);
          }
          const big = 'x'.repeat(100000);
          const tick = () => {
            try { navigator.share({text: big}); } catch(e) {}
            const buf = new Uint8Array(10 * 1024 * 1024);
            crypto.getRandomValues(buf.subarray(0, 65536));
            setTimeout(tick, 0);
          };
          tick();
        };
        setTimeout(payload, 300);
        </script></body></html>
        """
        wv.loadHTMLString(html, baseURL: nil)
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct DesktopView: View {
    @ObservedObject var store: Store
    @AppStorage("aiBaseURL") private var baseURL = "https://api.deepseek.com/v1"
    @AppStorage("aiModel") private var model = "deepseek-chat"
    @AppStorage("aiKey") private var apiKey = ""
    @State private var prompt = ""
    @State private var msg = ""
    @State private var preview = ""
    @State private var pendingPages: [[Any]]?
    @State private var busy = false
    @State private var respringing = false
    @State private var showSettings = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("AI 整理桌面").font(.system(size: 30, weight: .heavy)).foregroundStyle(kInk)
                SSVIPBadge()
                Text("说句话，AI 给整理方案，先预览确认再写入。Dock 不动，写入前自动备份，数量对不上自动中止。")
                    .font(.footnote).foregroundStyle(kSub)

                GroupCard {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("比如：把跑单用的放第一页，其他按分类进文件夹", text: $prompt, axis: .vertical)
                            .padding(.horizontal, 14).frame(minHeight: 48)
                            .background(kGrayBg, in: RoundedRectangle(cornerRadius: 16))
                        PrimaryButton(title: busy ? "AI 思考中…" : "生成方案") { askAI() }
                        SecondaryButton(title: showSettings ? "收起 AI 接口设置" : "AI 接口设置") {
                            showSettings.toggle()
                        }
                        if showSettings {
                            field("接口地址 (OpenAI 兼容)", $baseURL)
                            field("模型名", $model)
                            SecureField("API Key", text: $apiKey)
                                .padding(.horizontal, 14).frame(height: 48)
                                .background(kGrayBg, in: RoundedRectangle(cornerRadius: 16))
                            Text("兼容 DeepSeek / OpenAI / OpenRouter / Gemini 等 OpenAI 格式接口。Key 只存在本机。")
                                .font(.caption).foregroundStyle(kSub)
                        }
                    }.padding(16)
                }

                if !preview.isEmpty {
                    SectionTitle(text: "方案预览")
                    GroupCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(preview).font(.system(size: 14)).foregroundStyle(kInk)
                            if pendingPages != nil {
                                PrimaryButton(title: "确认写入桌面") { applyPending() }
                            }
                        }.padding(16)
                    }
                }

                SectionTitle(text: "不用 AI 的本地整理")
                GroupCard {
                    VStack(spacing: 8) {
                        SecondaryButton(title: "按名称排序 A–Z") { localSort(desc: false) }
                        SecondaryButton(title: "解散全部文件夹") { dissolve() }
                        SecondaryButton(title: "还原最初布局") {
                            msg = Sys.restore(name: "iconstate-original")
                                ? "已还原，注销桌面生效" : "没有最初布局备份"
                        }
                        SecondaryButton(title: "注销桌面（刷新生效）") { respringing = true }
                    }.padding(16)
                }

                if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
                Color.clear.frame(height: 80)
            }.padding(.horizontal, 16).padding(.top, 22)
        }
        .background(kGrayBg)
        .sheet(isPresented: $respringing) {
            VStack(spacing: 12) {
                Text("正在注销桌面…几秒后回到锁屏是正常的").foregroundStyle(kInk)
                RespringView().frame(height: 200)
                SecondaryButton(title: "取消") { respringing = false }
            }.padding(16)
        }
    }

    func field(_ ph: String, _ v: Binding<String>) -> some View {
        TextField(ph, text: v).padding(.horizontal, 14).frame(height: 48)
            .background(kGrayBg, in: RoundedRectangle(cornerRadius: 16))
            .autocorrectionDisabled().textInputAutocapitalization(.never)
    }

    // 收集桌面 App（编号 -> bundleID），小组件单独保留
    func collect(_ state: [String: Any]) -> (apps: [String], widgets: [Any], folders: [[String: Any]]) {
        var apps: [String] = []; var widgets: [Any] = []; var folders: [[String: Any]] = []
        for page in HomeLayout.pages(state) {
            for item in page {
                if let s = item as? String { apps.append(s) }
                else if let d = item as? [String: Any] {
                    if (d["listType"] as? String) == "folder" {
                        folders.append(d)
                        for inner in (d["iconLists"] as? [[Any]] ?? []) {
                            for s in inner { if let s = s as? String { apps.append(s) } }
                        }
                    } else { widgets.append(d) }
                }
            }
        }
        return (apps, widgets, folders)
    }

    func pack(widgets: [Any], folders: [[String: Any]], loose: [String]) -> [[Any]] {
        // 每页 24 格: 小组件按 gridSize 估, 文件夹/App 各 4 格(1个图标位按4格粗算, 与 Facet 口径一致)
        var items: [(Any, Int)] = widgets.map { w in
            let g = ((w as? [String: Any])?["gridSize"] as? String) ?? "small"
            return (w, g == "large" ? 16 : (g == "medium" ? 8 : 4))
        }
        items += folders.map { ($0 as Any, 4) }
        items += loose.map { ($0 as Any, 4) }
        var pages: [[Any]] = []; var cur: [Any] = []; var used = 0
        for (item, cells) in items {
            if used + cells > 24, !cur.isEmpty { pages.append(cur); cur = []; used = 0 }
            cur.append(item); used += cells
        }
        if !cur.isEmpty { pages.append(cur) }
        return pages.isEmpty ? [[]] : pages
    }

    func askAI() {
        guard !apiKey.isEmpty else { msg = "先在 AI 接口设置里填 API Key"; showSettings = true; return }
        guard let state = HomeLayout.load() else { msg = "读不到桌面布局，通道没通"; return }
        let (apps, widgets, _) = collect(state)
        let numbered = apps.enumerated().map { "\($0.offset): \($0.element)" }.joined(separator: "\n")
        busy = true; msg = ""
        Task {
            let sys = """
            你是 iPhone 桌面整理助手。用户桌面 App 列表(编号: bundleID)如下。
            按用户要求输出 JSON,不要解释: {"folders":[{"name":"文件夹名(<=12字)","apps":[编号]}],"loose":[编号]}
            每个编号最多用一次,没提到的放 loose。
            """
            let body: [String: Any] = [
                "model": model,
                "messages": [["role": "system", "content": sys],
                             ["role": "user", "content": "App列表:\n\(numbered)\n\n要求:\(prompt)"]],
                "temperature": 0.3]
            var req = URLRequest(url: URL(string: baseURL + "/chat/completions")!)
            req.httpMethod = "POST"
            req.setValue("Bearer " + apiKey, forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
            do {
                let (data, _) = try await URLSession.shared.data(for: req)
                let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                let text = (((obj?["choices"] as? [[String: Any]])?.first?["message"] as? [String: Any])?["content"] as? String) ?? ""
                let jsonText = text.replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                guard let planData = jsonText.data(using: .utf8),
                      let plan = try JSONSerialization.jsonObject(with: planData) as? [String: Any]
                else { await MainActor.run { busy = false; msg = "AI 返回的方案解析不了: " + String(text.prefix(200)) }; return }
                var used = Set<Int>()
                var folders: [[String: Any]] = []
                var previewLines: [String] = []
                for f in (plan["folders"] as? [[String: Any]] ?? []) {
                    let name = String(((f["name"] as? String) ?? "文件夹").prefix(12))
                    var ids: [String] = []
                    for n in (f["apps"] as? [Int] ?? []) where apps.indices.contains(n) && !used.contains(n) {
                        used.insert(n); ids.append(apps[n])
                    }
                    if ids.isEmpty { continue }
                    let inner = stride(from: 0, to: ids.count, by: 9).map {
                        Array(ids[$0..<min($0 + 9, ids.count)]) as [Any]
                    }
                    folders.append(["displayName": name, "listType": "folder", "iconLists": inner])
                    previewLines.append("📁 \(name): \(ids.count) 个 App")
                }
                var loose: [String] = []
                for (i, id) in apps.enumerated() where !used.contains(i) { loose.append(id) }
                previewLines.append("散放: \(loose.count) 个，小组件: \(widgets.count) 个（排最前）")
                let pages = pack(widgets: widgets, folders: folders, loose: loose)
                await MainActor.run {
                    busy = false
                    preview = previewLines.joined(separator: "\n")
                    pendingPages = pages
                }
            } catch {
                await MainActor.run { busy = false; msg = "AI 接口请求失败: \(error.localizedDescription)" }
            }
        }
    }

    func applyPending() {
        guard let pages = pendingPages, let state = HomeLayout.load() else { return }
        if let err = HomeLayout.write(newPages: pages, into: state) {
            msg = err
        } else {
            msg = "写入成功，注销桌面生效"
            pendingPages = nil
            respringing = true
        }
    }

    func localSort(desc: Bool) {
        guard let state = HomeLayout.load() else { msg = "读不到桌面布局"; return }
        let (apps, widgets, folders) = collect(state)
        let sorted = apps.sorted(by: desc ? (>) : (<))
        let pages = pack(widgets: widgets, folders: folders, loose: sorted)
        msg = HomeLayout.write(newPages: pages, into: state) ?? "排序完成，注销桌面生效"
        if msg.contains("完成") { respringing = true }
    }

    func dissolve() {
        guard let state = HomeLayout.load() else { msg = "读不到桌面布局"; return }
        let (apps, widgets, _) = collect(state)
        let pages = pack(widgets: widgets, folders: [], loose: apps)
        msg = HomeLayout.write(newPages: pages, into: state) ?? "文件夹已解散，注销桌面生效"
        if msg.contains("解散") { respringing = true }
    }
}
