import SwiftUI

// 美甲推荐: 拍手 AI 按手型肤色推荐 (智谱) + 款式图实时抓取 (Openverse 按关键词, 每次打开换一批)
// 小红书无公开接口且抓取需登录易封号, 不抓; 抓不到时用内置实物图兜底

struct NailStyle: Identifiable {
    let id = UUID()
    var name: String
    var trait: String
    var category: String
    var url: URL
}

struct NailView: View {
    static let categories = ["全部", "法式", "猫眼", "纯欲", "圣诞"]
    static let queries = [
        "全部": "nail art manicure",
        "法式": "french manicure nails",
        "猫眼": "cat eye nails manicure",
        "纯欲": "pink nails manicure",
        "圣诞": "christmas nails manicure"
    ]
    // 内置兜底实物图 (已验证可打开的 Unsplash 直链)
    static let fallback: [NailStyle] = [
        NailStyle(name: "冰透裸粉法式", trait: "通勤百搭 · 显手干净", category: "法式",
                  url: URL(string: "https://images.unsplash.com/photo-1610992015732-2449b76344bc?w=700&q=80")!),
        NailStyle(name: "银河猫眼", trait: "显白高级 · 灯光下绝美", category: "猫眼",
                  url: URL(string: "https://images.unsplash.com/photo-1604654894610-df63bc536371?w=700&q=80")!),
        NailStyle(name: "粉色渐变", trait: "温柔显嫩 · 纯欲感拉满", category: "纯欲",
                  url: URL(string: "https://images.unsplash.com/photo-1604902396830-aca29e19b067?w=700&q=80")!),
        NailStyle(name: "圣诞红", trait: "节日限定 · 显白气质", category: "圣诞",
                  url: URL(string: "https://images.unsplash.com/photo-1519014816548-bf5fe059798b?w=700&q=80")!),
        NailStyle(name: "奶油粉紫", trait: "软糯治愈 · 冬天也好看", category: "纯欲",
                  url: URL(string: "https://images.unsplash.com/photo-1607779097040-26e80aa78e66?w=700&q=80")!),
        NailStyle(name: "精致手作", trait: "美甲师同款 · 细节满分", category: "全部",
                  url: URL(string: "https://images.unsplash.com/photo-1632345031435-8727f6897d53?w=700&q=80")!)
    ]

    @State private var category = "全部"
    @State private var styles: [NailStyle] = NailView.fallback
    @State private var loading = false
    @State private var liveNote = ""
    @State private var selected: NailStyle?
    @State private var aiBusy = false
    @State private var aiResult = ""
    @State private var handImage: UIImage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("💅 美甲推荐").font(.system(size: 24, weight: .heavy)).foregroundStyle(kInk)
                        Text("实时更新款式 · 智谱AI不用翻墙")
                            .font(.system(size: 12.5)).foregroundStyle(kSub)
                    }
                    Spacer(minLength: 0)
                    SettingsGear()
                }
                if !ZhipuAI.hasKey { NoKeyBanner() }
                // AI 拍手卡
                VStack(alignment: .leading, spacing: 10) {
                    Text("拍手，AI 按手型肤色推荐")
                        .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    Text("分析手型 · 肤色 · 适合的款式和颜色")
                        .font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.92))
                    HStack(spacing: 10) {
                        PhotoPickButtons { img in analyze(img) }
                        if let handImage {
                            Image(uiImage: handImage).resizable().scaledToFill()
                                .frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12)
                                    .stroke(.white.opacity(0.9), lineWidth: 1.2))
                        }
                        Spacer(minLength: 0)
                    }
                    if aiBusy {
                        HStack(spacing: 8) {
                            ProgressView().tint(.white)
                            Text("AI 正在看燕宝宝的手…")
                                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                    Color(red:0.65,green:0.55,blue:0.98)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.65), lineWidth: 1.2))
                .shadow(color: Color(red:0.85,green:0.55,blue:0.80).opacity(0.35), radius: 14, y: 6)

                if !aiResult.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("✨ AI 给燕宝宝的推荐")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                        Text(aiResult).font(.system(size: 14)).foregroundStyle(kInk).lineSpacing(4)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(corner: 18, tint: [Color(red:1,green:0.85,blue:0.90).opacity(0.30),
                                                  Color(red:0.92,green:0.86,blue:1).opacity(0.24)])
                }
                // 分类 chips + 换一批
                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Self.categories, id: \.self) { c in
                                Button(c) {
                                    category = c
                                    Task { await loadLive() }
                                }
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(category == c ? .white : kInk)
                                .padding(.horizontal, 16).frame(height: 34)
                                .background {
                                    if category == c {
                                        Capsule().fill(LinearGradient(
                                            colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                     Color(red:0.65,green:0.55,blue:0.98)],
                                            startPoint: .leading, endPoint: .trailing))
                                    } else {
                                        Capsule().fill(.white.opacity(0.75))
                                    }
                                }
                            }
                        }
                    }
                    Button {
                        Task { await loadLive() }
                    } label: {
                        Text(loading ? "抓取中" : "换一批 ↻")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                            .padding(.horizontal, 12).frame(height: 34)
                            .background(.white.opacity(0.85), in: Capsule())
                    }.buttonStyle(PressStyle()).disabled(loading)
                }
                if !liveNote.isEmpty {
                    Text(liveNote).font(.system(size: 12)).foregroundStyle(kSub)
                }
                // 2 列款式网格 (懒加载)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                    GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(styles) { s in
                        Button { selected = s } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                CachedRemoteImage(url: s.url)
                                    .frame(height: 150)
                                    .frame(maxWidth: .infinity)
                                    .clipped()
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(kInk).lineLimit(1)
                                    Text(s.trait).font(.system(size: 12))
                                        .foregroundStyle(kSub).lineLimit(1)
                                }.padding(10)
                            }
                            .background(.white.opacity(0.80), in: RoundedRectangle(cornerRadius: 18))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.9), lineWidth: 1))
                            .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.16), radius: 10, y: 4)
                        }.buttonStyle(PressStyle())
                    }
                }
                Text("点开大图可保存，拿给美甲师看")
                    .font(.system(size: 12)).foregroundStyle(kSub)
                    .frame(maxWidth: .infinity, alignment: .center)
                Color.clear.frame(height: 90)
            }.padding(.horizontal, 16).padding(.top, 8)
        }
        .background(WenYanBackground())
        .toolbar(.hidden, for: .navigationBar)
        .task { await loadLive() }
        .sheet(item: $selected) { s in NailDetail(style: s) }
    }

    func loadLive() async {
        loading = true
        let query = Self.queries[category] ?? "nail art manicure"
        let items = await LiveImageFetcher.fetch(query: query, count: 12)
        loading = false
        if items.isEmpty {
            styles = category == "全部" ? Self.fallback
                : Self.fallback.filter { $0.category == category || $0.category == "全部" }
            liveNote = "实时抓取没成功，先看精选款式，点「换一批」重试"
        } else {
            let names = ["热门款式", "人气推荐", "小众高级", "显白必选", "温柔百搭", "精致细节",
                         "氛围感拉满", "通勤友好", "约会必备", "仙女同款", "质感满分", "回头率超高"]
            styles = items.enumerated().map { i, it in
                NailStyle(name: "\(category == "全部" ? "美甲" : category) · \(names[i % names.count])",
                          trait: it.title.isEmpty ? "实时更新 · 点开看大图" : String(it.title.prefix(28)),
                          category: category, url: it.url)
            }
            liveNote = "已实时更新 \(items.count) 款 · 每次打开都是新图"
        }
    }

    func analyze(_ img: UIImage) {
        handImage = img
        aiBusy = true; aiResult = ""
        Task {
            do {
                let text = try await ZhipuAI.analyze(
                    image: img,
                    prompt: """
                    你是专业美甲师。照片是燕宝宝的手。请分析她的手型（手指长短粗细、甲床形状）和肤色冷暖深浅，\
                    然后推荐3款最适合她的美甲：每款写款式名、颜色、为什么适合她、适合的场合。\
                    语气亲切甜美，称呼她燕宝宝，不要用表格，简洁分段。
                    """)
                await MainActor.run { aiResult = text; aiBusy = false }
            } catch {
                await MainActor.run {
                    aiResult = error.localizedDescription; aiBusy = false
                }
            }
        }
    }
}

struct NailDetail: View {
    var style: NailStyle
    @Environment(\.dismiss) var dismiss
    @State private var savedText = ""
    var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.name).font(.system(size: 19, weight: .bold)).foregroundStyle(kInk)
                    Text(style.trait).font(.system(size: 13)).foregroundStyle(kSub).lineLimit(2)
                }
                Spacer()
                Button("关闭") { dismiss() }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
            }
            CachedRemoteImage(url: style.url)
                .frame(maxWidth: .infinity).frame(height: 420)
                .clipShape(RoundedRectangle(cornerRadius: 20))
            Button {
                saveImageToAlbum(url: style.url) { ok in
                    savedText = ok ? "已保存到相册 ✓ 拿给美甲师看吧" : "保存失败，检查网络再试"
                }
            } label: {
                Text("保存到相册").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                        Color(red:0.65,green:0.55,blue:0.98)],
                                               startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 16))
            }.buttonStyle(PressStyle())
            if !savedText.isEmpty {
                Text(savedText).font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
            }
            Spacer(minLength: 0)
        }.padding(16)
        .background(WenYanBackground())
    }
}
