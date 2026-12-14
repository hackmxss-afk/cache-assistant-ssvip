import SwiftUI

// 天气穿搭: Open-Meteo 免 key, 苍溪坐标
struct WeatherCard: View {
    @State private var text = "苍溪天气加载中…"
    @State private var advice = ""
    var body: some View {
        HStack(spacing: 12) {
            Text("🌤️").font(.system(size: 30))
            VStack(alignment: .leading, spacing: 3) {
                Text(text).font(.system(size: 16, weight: .bold)).foregroundStyle(kInk)
                if !advice.isEmpty {
                    Text(advice).font(.system(size: 12.5)).foregroundStyle(kSub)
                }
            }
            Spacer()
        }
        .padding(16)
        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.9), lineWidth: 1))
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
        text = "苍溪 \(desc) \(Int(temp.rounded()))° · \(Int(minT.rounded()))~\(Int(maxT.rounded()))°"
        var tips: [String] = []
        if maxT < 8 { tips.append("穿厚外套/羽绒服，文燕注意保暖") }
        else if maxT < 15 { tips.append("穿外套加毛衣，早晚凉") }
        else if maxT < 22 { tips.append("薄外套或长袖正好") }
        else if maxT < 28 { tips.append("短袖加薄外套") }
        else { tips.append("短袖短裤，注意防晒") }
        if rain >= 40 || desc.contains("雨") || desc.contains("雷") { tips.append("记得带伞 ☂️") }
        advice = tips.joined(separator: "，")
    }
}

// 每日一句: 本地文案库按日期轮换
struct DailyQuoteCard: View {
    static let quotes = [
        "文燕，今天也要开开心心的，你笑起来最好看。",
        "文燕，累了就歇会儿，剩下的交给我。",
        "文燕，你是这个家里最亮的光。",
        "文燕，今天的风很温柔，就像你一样。",
        "文燕，记得吃早饭，胃要好好养。",
        "文燕，不管多忙，都要留一点时间给自己。",
        "文燕，你的努力我都看在眼里，辛苦了。",
        "文燕，今天也要做自己的小太阳。",
        "文燕，天冷加衣，别让我担心。",
        "文燕，你值得所有美好的东西。",
        "文燕，慢慢来，日子会越来越好的。",
        "文燕，今天的你也闪闪发光。",
        "文燕，喝杯热水，抱抱自己。",
        "文燕，有你在，家才叫家。",
        "文燕，心情不好就跟我说，我一直都在。",
        "文燕，今天也要元气满满呀。",
        "文燕，你的笑容能治愈一切不开心。",
        "文燕，早点休息，梦里也要甜甜的。",
        "文燕，你是我的骄傲，一直都是。",
        "文燕，新的一天，新的好运气在等你。",
        "文燕，别太累着自己，身体最重要。",
        "文燕，今天想吃什么，我给你做。",
        "文燕，你认真生活的样子真美。",
        "文燕，愿你被这个世界温柔以待。",
        "文燕，今天也要相信自己，你很棒。",
        "文燕，雨天路滑，出门慢一点。",
        "文燕，你的快乐就是我的快乐。",
        "文燕，记得抬头看看天，心情会变好。",
        "文燕，余生很长，慢慢陪你走。",
        "文燕，今天也是爱你的一天。",
        "文燕，好运正在来的路上。",
    ]
    var today: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return Self.quotes[day % Self.quotes.count]
    }
    var body: some View {
        HStack(spacing: 12) {
            Text("💌").font(.system(size: 26))
            Text(today).font(.system(size: 15, weight: .medium)).foregroundStyle(kInk)
            Spacer()
        }
        .padding(16)
        .background(LinearGradient(colors: [Color(red:1,green:0.93,blue:0.96).opacity(0.85),
                                           Color(red:0.94,green:0.92,blue:1).opacity(0.85)],
                                   startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.9), lineWidth: 1))
    }
}
