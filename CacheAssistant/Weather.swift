import SwiftUI

// 天气穿搭: Open-Meteo 免 key, 苍溪坐标
struct WeatherCard: View {
    @State private var text = "苍溪天气加载中…"
    @State private var advice = ""
    @State private var kind = "cloud"
    @State private var anim = false
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(kind == "rain" ? "🌧️" : kind == "sun" ? "☀️" : "🌤️").font(.system(size: 22))
            VStack(alignment: .leading, spacing: 3) {
                Text(text).font(.system(size: 15, weight: .bold)).foregroundStyle(kInk)
                    .lineLimit(1).minimumScaleFactor(0.8)
                if !advice.isEmpty {
                    Text(advice).font(.system(size: 12)).foregroundStyle(kSub)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(.white.opacity(0.38))
                RoundedRectangle(cornerRadius: 20).fill(
                    LinearGradient(colors: [Color(red:0.55,green:0.78,blue:1).opacity(0.20),
                                            Color(red:0.85,green:0.92,blue:1).opacity(0.12)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                if kind == "rain" {
                    // 雨丝动画: 细雨丝循环下落, 半透明不压字
                    ForEach(0..<16, id: \.self) { i in
                        Capsule().fill(Color(red:0.40,green:0.62,blue:1).opacity(0.38))
                            .frame(width: 2, height: 13)
                            .offset(x: CGFloat(i * 13 - 96),
                                    y: anim ? 46 : -46)
                            .animation(.linear(duration: 0.9 + Double(i % 5) * 0.14)
                                        .repeatForever(autoreverses: false)
                                        .delay(Double(i % 7) * 0.13), value: anim)
                    }
                } else if kind == "sun" {
                    // 阳光光晕呼吸
                    Circle().fill(RadialGradient(colors: [Color(red:1,green:0.85,blue:0.35).opacity(0.55), .clear],
                                                 center: .center, startRadius: 4, endRadius: 52))
                        .frame(width: 104, height: 104)
                        .offset(x: 88, y: -34)
                        .scaleEffect(anim ? 1.18 : 0.92)
                        .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: anim)
                } else if kind == "gray" {
                    RoundedRectangle(cornerRadius: 20).fill(Color.gray.opacity(0.14))
                }
            }.clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(
            LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
        .shadow(color: Color(red:0.55,green:0.70,blue:0.90).opacity(0.20), radius: 12, y: 5)
        .onAppear { anim = true }
        .task { await load() }
    }
    func load() async {
        let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=31.73&longitude=105.93&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=Asia%2FShanghai")!
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let cur = obj["current"] as? [String: Any],
              let daily = obj["daily"] as? [String: Any] else {
            text = "苍溪天气暂时拉不到"; return
        }
        let temp = (cur["temperature_2m"] as? Double) ?? 0
        let code = (cur["weather_code"] as? Int) ?? 0
        let maxT = ((daily["temperature_2m_max"] as? [Double])?.first) ?? temp
        let minT = ((daily["temperature_2m_min"] as? [Double])?.first) ?? temp
        let rain = ((daily["precipitation_probability_max"] as? [Int])?.first) ?? 0
        let desc: String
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
        kind = desc.contains("雨") ? "rain" : (desc == "晴" ? "sun" : (desc == "阴" || desc == "雾" ? "gray" : "cloud"))
        text = "苍溪 \(desc) \(Int(temp.rounded()))° · \(Int(minT.rounded()))~\(Int(maxT.rounded()))°"
        var tips: [String] = []
        if maxT < 8 { tips.append("穿厚羽绒服，注意保暖") }
        else if maxT < 15 { tips.append("穿外套加毛衣，早晚凉") }
        else if maxT < 22 { tips.append("薄外套或长袖正好") }
        else if maxT < 28 { tips.append("短袖加薄外套") }
        else { tips.append("短袖短裤，注意防晒") }
        if rain >= 40 || desc.contains("雨") || desc.contains("雷") { tips.append("记得带伞 ☂️") }
        advice = tips.joined(separator: "，")
    }
}

// 每日一句: 本地文案库按日期轮换, 甜美文艺
struct DailyQuoteCard: View {
    static let quotes = [
        "燕宝宝，今天的云朵都为你停留，你笑起来的样子，比阳光还要明媚 ☀️",
        "燕宝宝，愿你的每一天，都被温柔和好运轻轻拥抱 🌸",
        "燕宝宝，你是藏在平凡日子里，最甜的那颗糖 🍬",
        "燕宝宝，风会记得花的香，我会记得你的好 🌷",
        "燕宝宝，今天也要做个快乐的小仙女，烦恼通通退散 ✨",
        "燕宝宝，你眼里的星星，是我见过最美的风景 ⭐",
        "燕宝宝，慢慢来，你想要的都会如约而至 🕊️",
        "燕宝宝，愿你三冬暖，愿你春不寒，愿你天黑有灯，下雨有伞 ☂️",
        "燕宝宝，你的温柔，是这个世界最珍贵的宝藏 💎",
        "燕宝宝，今天的晚霞很美，但不及你万分之一 🌇",
        "燕宝宝，好好吃饭，好好睡觉，好好爱自己 🍚",
        "燕宝宝，你是人间四月天，温暖又明亮 🌿",
        "燕宝宝，所有的幸运，都是你善良的回响 🍀",
        "燕宝宝，愿你的梦里有星星，醒来有阳光 🌙",
        "燕宝宝，你值得被捧在手心里，细心呵护 🤲",
        "燕宝宝，今天也要元气满满，像向日葵一样向阳而生 🌻",
        "燕宝宝，你的笑容，是治愈一切的良药 💊",
        "燕宝宝，山水一程，三生有幸，余生请多指教 🏔️",
        "燕宝宝，愿你所到之处，遍地阳光 ☀️",
        "燕宝宝，你是我的小确幸，是平淡生活里的光 ✨",
        "燕宝宝，天冷了，记得把自己裹成小粽子 🧣",
        "燕宝宝，今天的你，也在闪闪发光呢 💫",
        "燕宝宝，愿你眼里有光，心中有爱，一路向阳 🌈",
        "燕宝宝，你的快乐，就是我最大的快乐 🎈",
        "燕宝宝，岁月静好，只因有你陪伴 🍃",
        "燕宝宝，新的一天，新的开始，你一定可以的 💪",
        "燕宝宝，你是落在我生命里的一束光 🌟",
        "燕宝宝，愿你被世界温柔以待，像你对待世界一样 🌍",
        "燕宝宝，今天也要开开心心，做最可爱的自己 🐰",
        "燕宝宝，余生很长，我想陪你慢慢走 👣",
        "燕宝宝，你是我的今天，也是我的每一个明天 💖",
    ]
    var today: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return Self.quotes[day % Self.quotes.count]
    }
    var dateText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"; return f.string(from: Date())
    }
    var imageURL: URL {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let themes = ["flowers","sunset","garden","sky","coffee","sea","forest","stars","rainbow","cat"]
        let theme = themes[day % themes.count]
        return URL(string: "https://picsum.photos/seed/yanbao\(day)\(theme)/900/520")!
    }
    var body: some View {
        // 意境图铺满整卡, 文字压在图上
        ZStack(alignment: .bottomLeading) {
            GeometryReader { geo in
                AsyncImage(url: imageURL) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    LinearGradient(colors: [Color(red:0.12,green:0.16,blue:0.35),
                                            Color(red:0.29,green:0.23,blue:0.48),
                                            Color(red:0.56,green:0.35,blue:0.56)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }
            LinearGradient(colors: [.black.opacity(0.30), .black.opacity(0.08), .black.opacity(0.45)],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("✦ 每 日 一 句 ✦").font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color(red:1,green:0.85,blue:0.92))
                    Spacer(minLength: 0)
                    Text(dateText).font(.system(size: 11)).foregroundStyle(.white.opacity(0.85))
                }
                Text("“\(today)”")
                    .font(.system(size: 15.5, weight: .bold)).foregroundStyle(.white)
                    .lineSpacing(4).lineLimit(3)
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 132)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(
            LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
        .shadow(color: Color(red:0.55,green:0.45,blue:0.80).opacity(0.28), radius: 14, y: 6)
    }
}
