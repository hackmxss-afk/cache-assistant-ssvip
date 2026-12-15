import SwiftUI

// 穿搭助手: 拍照一件衣服 AI 配整套 (智谱) + 今日穿搭 (苍溪天气) + 自定义搭配 (本地保存)
// 单品图按关键词实时抓取 (Openverse), 抓不到显示渐变占位, 不用表情包

struct OutfitPiece: Identifiable {
    let id = UUID()
    var slot: String      // 外套/上衣/裙子下装/袜子/鞋子/配饰
    var name: String
    var reason: String
    var keyword: String   // 英文抓图关键词
    var imageURL: URL?
}

struct OutfitView: View {
    @State private var aiBusy = false
    @State private var recognized = ""
    @State private var pieces: [OutfitPiece] = []
    @State private var aiError = ""
    @State private var clothImage: UIImage?
    // 今日穿搭
    @State private var weatherText = "苍溪天气加载中…"
    @State private var todayPieces: [OutfitPiece] = []
    // 自定义搭配
    @State private var customCoat = "奶油白短款羽绒"
    @State private var customBottom = "雾粉针织长裙"
    @State private var customShoes = "黑色厚底短靴"
    @State private var savedSets: [String] = UserDefaults.standard.stringArray(forKey: "savedOutfits") ?? []
    @State private var customNote = ""

    static let coats = ["奶油白短款羽绒", "雾蓝长款大衣", "酒红毛呢外套", "香芋紫针织开衫", "黑色小香风外套", "焦糖色风衣"]
    static let bottoms = ["雾粉针织长裙", "白色A字短裙", "浅蓝直筒牛仔裤", "米色阔腿裤", "黑色百褶裙", "格纹半身裙"]
    static let shoesList = ["黑色厚底短靴", "白色老爹鞋", "米色玛丽珍鞋", "棕色乐福鞋", "粉色运动鞋", "黑色长筒靴"]
    static let coatKW = ["奶油白短款羽绒": "white puffer jacket women", "雾蓝长款大衣": "blue wool coat women",
                         "酒红毛呢外套": "burgundy coat women", "香芋紫针织开衫": "purple cardigan women",
                         "黑色小香风外套": "black tweed jacket women", "焦糖色风衣": "camel trench coat women"]
    static let bottomKW = ["雾粉针织长裙": "pink knit skirt", "白色A字短裙": "white skirt women",
                           "浅蓝直筒牛仔裤": "blue jeans women", "米色阔腿裤": "beige wide leg pants women",
                           "黑色百褶裙": "black pleated skirt", "格纹半身裙": "plaid skirt women"]
    static let shoesKW = ["黑色厚底短靴": "black ankle boots women", "白色老爹鞋": "white sneakers women",
                          "米色玛丽珍鞋": "mary jane shoes women", "棕色乐福鞋": "brown loafers women",
                          "粉色运动鞋": "pink sneakers women", "黑色长筒靴": "black knee boots women"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("👗 穿搭助手").font(.system(size: 24, weight: .heavy)).foregroundStyle(kInk)
                        Text("拍照配整套 · 智谱AI不用翻墙")
                            .font(.system(size: 12.5)).foregroundStyle(kSub)
                    }
                    Spacer(minLength: 0)
                    SettingsGear()
                }
                if !ZhipuAI.hasKey { NoKeyBanner() }
                // 拍照配整套
                VStack(alignment: .leading, spacing: 10) {
                    Text("拍一件衣服，AI 配整套")
                        .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    Text("裙子 / 外套 / 上衣 / 鞋子都可以")
                        .font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.92))
                    HStack(spacing: 10) {
                        PhotoPickButtons { img in analyze(img) }
                        if let clothImage {
                            Image(uiImage: clothImage).resizable().scaledToFill()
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
                            Text("AI 正在给燕宝宝配衣服…")
                                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        }
                    }
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                    Color(red:0.65,green:0.55,blue:0.98)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.65), lineWidth: 1.2))
                .shadow(color: Color(red:0.85,green:0.55,blue:0.80).opacity(0.35), radius: 14, y: 6)

                if !aiError.isEmpty {
                    Text(aiError).font(.system(size: 13.5)).foregroundStyle(kInk).lineSpacing(3)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(corner: 18, tint: [Color(red:1,green:0.85,blue:0.60).opacity(0.28),
                                                      Color(red:1,green:0.92,blue:0.78).opacity(0.20)])
                }
                if !recognized.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("✨ AI 识别结果").font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                        Text(recognized).font(.system(size: 14)).foregroundStyle(kInk).lineSpacing(3)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(corner: 18, tint: [Color(red:1,green:0.85,blue:0.90).opacity(0.30),
                                                  Color(red:0.92,green:0.86,blue:1).opacity(0.24)])
                }
                if !pieces.isEmpty {
                    Text("AI 推荐整套（单品图实时抓取）")
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(kInk)
                    pieceGrid(pieces)
                }
                // 今日穿搭
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("🌤️ 今日穿搭").font(.system(size: 17, weight: .bold)).foregroundStyle(kInk)
                        Spacer(minLength: 0)
                        Text(weatherText).font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(red:0.29,green:0.48,blue:0.78))
                    }
                    Text("按苍溪今天的天气温度给燕宝宝配的整套")
                        .font(.system(size: 12.5)).foregroundStyle(kSub)
                }
                if !todayPieces.isEmpty { pieceGrid(todayPieces) }
                // 自定义搭配
                VStack(alignment: .leading, spacing: 10) {
                    Text("🎨 自定义搭配").font(.system(size: 17, weight: .bold)).foregroundStyle(kInk)
                    chipRow(title: "外套", options: Self.coats, selection: $customCoat)
                    chipRow(title: "下装", options: Self.bottoms, selection: $customBottom)
                    chipRow(title: "鞋子", options: Self.shoesList, selection: $customShoes)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("燕宝宝的搭配预览").font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                        Text("\(customCoat) + \(customBottom) + \(customShoes)")
                            .font(.system(size: 14.5, weight: .semibold)).foregroundStyle(kInk)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 14))
                    HStack(spacing: 8) {
                        Button {
                            let set = "\(customCoat) + \(customBottom) + \(customShoes)"
                            if !savedSets.contains(set) {
                                savedSets.insert(set, at: 0)
                                UserDefaults.standard.set(savedSets, forKey: "savedOutfits")
                            }
                            customNote = "已保存这套 ✓"
                        } label: {
                            Text("保存这套").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity).frame(height: 42)
                                .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                                    Color(red:0.65,green:0.55,blue:0.98)],
                                                           startPoint: .leading, endPoint: .trailing),
                                            in: Capsule())
                        }.buttonStyle(PressStyle())
                        Button {
                            customCoat = Self.coats.randomElement() ?? customCoat
                            customBottom = Self.bottoms.randomElement() ?? customBottom
                            customShoes = Self.shoesList.randomElement() ?? customShoes
                            customNote = "随机配了一套，看看喜不喜欢"
                        } label: {
                            Text("🎲 随机一套").font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                                .frame(maxWidth: .infinity).frame(height: 42)
                                .background(.white.opacity(0.85), in: Capsule())
                        }.buttonStyle(PressStyle())
                    }
                    if !customNote.isEmpty {
                        Text(customNote).font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red:0.77,green:0.35,blue:0.54))
                    }
                    if !savedSets.isEmpty {
                        Text("保存过的搭配").font(.system(size: 13, weight: .bold)).foregroundStyle(kSub)
                        ForEach(savedSets.prefix(6), id: \.self) { s in
                            HStack {
                                Text(s).font(.system(size: 13.5)).foregroundStyle(kInk).lineLimit(1)
                                Spacer(minLength: 0)
                                Button("删") {
                                    savedSets.removeAll { $0 == s }
                                    UserDefaults.standard.set(savedSets, forKey: "savedOutfits")
                                }.font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color(red:0.85,green:0.35,blue:0.40))
                            }
                            .padding(.horizontal, 12).frame(height: 38)
                            .background(.white.opacity(0.60), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(corner: 20, tint: [Color(red:0.92,green:0.86,blue:1).opacity(0.26),
                                              Color(red:1,green:0.88,blue:0.93).opacity(0.22)])
                Color.clear.frame(height: 90)
            }.padding(.horizontal, 16).padding(.top, 8)
        }
        .background(WenYanBackground())
        .toolbar(.hidden, for: .navigationBar)
        .task { await loadToday() }
    }

    func pieceGrid(_ list: [OutfitPiece]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(list) { p in
                VStack(alignment: .leading, spacing: 0) {
                    if let url = p.imageURL {
                        CachedRemoteImage(url: url)
                            .frame(height: 120).frame(maxWidth: .infinity).clipped()
                    } else {
                        LinearGradient(colors: [Color(red:0.98,green:0.88,blue:0.92),
                                                Color(red:0.90,green:0.85,blue:0.99)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                            .frame(height: 120).frame(maxWidth: .infinity)
                            .overlay(Text(p.slot).font(.system(size: 20, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.9)))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(p.slot) · \(p.name)").font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(kInk).lineLimit(2)
                        if !p.reason.isEmpty {
                            Text(p.reason).font(.system(size: 12)).foregroundStyle(kSub).lineLimit(3)
                        }
                    }.padding(10)
                }
                .background(.white.opacity(0.80), in: RoundedRectangle(cornerRadius: 18))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.9), lineWidth: 1))
                .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.16), radius: 10, y: 4)
            }
        }
    }

    func chipRow(title: String, options: [String], selection: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .bold)).foregroundStyle(kSub)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { o in
                        Button(o) { selection.wrappedValue = o }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(selection.wrappedValue == o ? .white : kInk)
                            .padding(.horizontal, 14).frame(height: 34)
                            .background {
                                if selection.wrappedValue == o {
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
        }
    }

    // MARK: AI 拍照配整套
    func analyze(_ img: UIImage) {
        clothImage = img
        aiBusy = true; aiError = ""; recognized = ""; pieces = []
        Task {
            do {
                let text = try await ZhipuAI.analyze(
                    image: img,
                    prompt: """
                    你是专业穿搭师。照片是燕宝宝的一件衣服。请严格按下面格式输出，不要多余的话：
                    识别:颜色、款式、风格、适合季节，一句话
                    外套:名称-理由[english image search keyword]
                    上衣:名称-理由[english image search keyword]
                    裙子下装:名称-理由[english image search keyword]
                    袜子:名称-理由[english image search keyword]
                    鞋子:名称-理由[english image search keyword]
                    配饰:名称-理由[english image search keyword]
                    如果照片里的就是外套，外套一行写它本身。理由简短亲切。
                    """)
                let parsed = Self.parse(text)
                var withImages = parsed.pieces
                for i in withImages.indices {
                    let imgs = await LiveImageFetcher.fetch(query: withImages[i].keyword, count: 1)
                    withImages[i].imageURL = imgs.first?.url
                }
                await MainActor.run {
                    recognized = parsed.recognized.isEmpty ? text : parsed.recognized
                    pieces = withImages
                    aiBusy = false
                }
            } catch {
                await MainActor.run { aiError = error.localizedDescription; aiBusy = false }
            }
        }
    }

    static func parse(_ text: String) -> (recognized: String, pieces: [OutfitPiece]) {
        var recognized = ""
        var pieces: [OutfitPiece] = []
        let slots = ["外套", "上衣", "裙子下装", "袜子", "鞋子", "配饰"]
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: "：", with: ":")
            if line.hasPrefix("识别:") {
                recognized = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                continue
            }
            for slot in slots where line.hasPrefix(slot + ":") {
                var rest = String(line.dropFirst(slot.count + 1)).trimmingCharacters(in: .whitespaces)
                var keyword = ""
                if let open = rest.lastIndex(of: "["),
                   let close = rest.lastIndex(of: "]"), open < close {
                    keyword = String(rest[rest.index(after: open)..<close])
                    rest = String(rest[..<open]).trimmingCharacters(in: .whitespaces)
                }
                let parts = rest.components(separatedBy: "-")
                let name = parts.first?.trimmingCharacters(in: .whitespaces) ?? rest
                let reason = parts.count > 1
                    ? parts.dropFirst().joined(separator: "-").trimmingCharacters(in: .whitespaces) : ""
                pieces.append(OutfitPiece(slot: slot, name: name, reason: reason,
                                          keyword: keyword.isEmpty ? name : keyword))
            }
        }
        return (recognized, pieces)
    }

    // MARK: 今日穿搭 (复用 Weather.swift 的 Open-Meteo 苍溪坐标逻辑)
    func loadToday() async {
        let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=31.73&longitude=105.93&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=Asia%2FShanghai")!
        var maxT = 12.0, rain = 0, desc = "多云"
        if let (data, _) = try? await URLSession.shared.data(from: url),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let cur = obj["current"] as? [String: Any],
           let daily = obj["daily"] as? [String: Any] {
            let temp = (cur["temperature_2m"] as? Double) ?? 0
            let code = (cur["weather_code"] as? Int) ?? 0
            maxT = ((daily["temperature_2m_max"] as? [Double])?.first) ?? temp
            let minT = ((daily["temperature_2m_min"] as? [Double])?.first) ?? temp
            rain = ((daily["precipitation_probability_max"] as? [Int])?.first) ?? 0
            switch code {
            case 0: desc = "晴"
            case 1, 2: desc = "多云"
            case 3: desc = "阴"
            case 45, 48: desc = "雾"
            case 51...67, 80...82: desc = "雨"
            case 71...77, 85, 86: desc = "雪"
            case 95...99: desc = "雷雨"
            default: desc = "多云"
            }
            weatherText = "苍溪 \(desc) \(Int(temp.rounded()))° · \(Int(minT.rounded()))~\(Int(maxT.rounded()))°"
        } else {
            weatherText = "苍溪天气暂时拉不到"
        }
        var list: [OutfitPiece]
        if maxT < 8 {
            list = [
                OutfitPiece(slot: "外套", name: "奶油白短款羽绒", reason: "今天冷，羽绒最保暖又显白", keyword: "white puffer jacket women"),
                OutfitPiece(slot: "上衣", name: "白色高领针织", reason: "护住脖子，温柔百搭", keyword: "white turtleneck sweater women"),
                OutfitPiece(slot: "裙子下装", name: "雾粉针织长裙", reason: "长裙保暖，和奶油白绝配", keyword: "pink knit skirt"),
                OutfitPiece(slot: "袜子", name: "米白加绒打底袜", reason: "加绒不冻腿", keyword: "fleece tights women"),
                OutfitPiece(slot: "鞋子", name: rain >= 40 ? "黑色厚底短靴（防水）" : "黑色厚底短靴",
                            reason: rain >= 40 ? "下雨防滑防水" : "增高显腿长", keyword: "black ankle boots women"),
                OutfitPiece(slot: "配饰", name: "奶白围巾+金色小耳钉", reason: "保暖又精致", keyword: "white scarf women winter")
            ]
        } else if maxT < 15 {
            list = [
                OutfitPiece(slot: "外套", name: "雾蓝长款大衣", reason: "早晚凉，大衣有气质", keyword: "blue wool coat women"),
                OutfitPiece(slot: "上衣", name: "米色针织毛衣", reason: "软糯亲肤", keyword: "beige knit sweater women"),
                OutfitPiece(slot: "裙子下装", name: "白色A字裙", reason: "清爽显腿长", keyword: "white skirt women"),
                OutfitPiece(slot: "袜子", name: "肤色薄绒打底袜", reason: "保暖不臃肿", keyword: "skin color tights women"),
                OutfitPiece(slot: "鞋子", name: "米色玛丽珍鞋", reason: "甜美百搭", keyword: "mary jane shoes women"),
                OutfitPiece(slot: "配饰", name: "珍珠发夹", reason: "点睛小配饰", keyword: "pearl hair clip women")
            ]
        } else if maxT < 22 {
            list = [
                OutfitPiece(slot: "外套", name: "香芋紫针织开衫", reason: "薄外套正好，温柔显白", keyword: "purple cardigan women"),
                OutfitPiece(slot: "上衣", name: "白色内搭T恤", reason: "干净清爽", keyword: "white t-shirt women"),
                OutfitPiece(slot: "裙子下装", name: "格纹半身裙", reason: "学院风减龄", keyword: "plaid skirt women"),
                OutfitPiece(slot: "袜子", name: "白色中筒袜", reason: "配裙子最甜", keyword: "white socks women"),
                OutfitPiece(slot: "鞋子", name: "白色老爹鞋", reason: "舒服好走", keyword: "white sneakers women"),
                OutfitPiece(slot: "配饰", name: "粉色蝴蝶结发夹", reason: "可爱加分", keyword: "pink bow hair clip")
            ]
        } else {
            list = [
                OutfitPiece(slot: "外套", name: "薄款防晒衣", reason: "防晒又透气", keyword: "sun protection jacket women"),
                OutfitPiece(slot: "上衣", name: "浅粉短袖", reason: "显气色", keyword: "pink t-shirt women"),
                OutfitPiece(slot: "裙子下装", name: "白色短裙", reason: "清凉显腿长", keyword: "white mini skirt women"),
                OutfitPiece(slot: "袜子", name: "白色船袜", reason: "隐形不闷脚", keyword: "white ankle socks women"),
                OutfitPiece(slot: "鞋子", name: "粉色运动鞋", reason: "活力满满", keyword: "pink sneakers women"),
                OutfitPiece(slot: "配饰", name: "遮阳帽+墨镜", reason: "防晒也要美美的", keyword: "sun hat women summer")
            ]
        }
        for i in list.indices {
            let imgs = await LiveImageFetcher.fetch(query: list[i].keyword, count: 1)
            list[i].imageURL = imgs.first?.url
        }
        await MainActor.run { todayPieces = list }
    }
}
