import WidgetKit
import SwiftUI

// 燕宝桌面小组件: 每日一句 + 经期天数
struct YanBaoEntry: TimelineEntry {
    let date: Date
    let quote: String
    let periodDays: Int?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> YanBaoEntry {
        YanBaoEntry(date: Date(), quote: Self.quote(for: Date()), periodDays: nil)
    }
    func getSnapshot(in context: Context, completion: @escaping (YanBaoEntry) -> Void) {
        completion(entry())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<YanBaoEntry>) -> Void) {
        let next = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400)
        completion(Timeline(entries: [entry()], policy: .after(next)))
    }
    func entry() -> YanBaoEntry {
        let days = UserDefaults(suiteName: "group.com.songjunliang.cacheassistant")?
            .object(forKey: "periodDaysUntil") as? Int
        return YanBaoEntry(date: Date(), quote: Self.quote(for: Date()), periodDays: days)
    }
    static func quote(for date: Date) -> String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        return quotes[day % quotes.count]
    }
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
}

struct YanBaoWidgetView: View {
    var entry: YanBaoEntry
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1, green: 0.93, blue: 0.96),
                                    Color(red: 0.94, green: 0.92, blue: 1)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Text("👑").font(.system(size: 14))
                    Text("燕宝宝").font(.custom("STXingkai", size: 20))
                        .foregroundStyle(LinearGradient(colors: [Color(red: 0.93, green: 0.45, blue: 0.65),
                                                                 Color(red: 0.58, green: 0.45, blue: 0.95)],
                                                        startPoint: .leading, endPoint: .trailing))
                    Spacer()
                    if let d = entry.periodDays {
                        Text("🌸 \(d)天后").font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.96, green: 0.45, blue: 0.65))
                    }
                }
                Text(entry.quote)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.12))
                    .lineSpacing(3)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text("— 每日一句 💌").font(.system(size: 11))
                    .foregroundStyle(Color(red: 0.54, green: 0.54, blue: 0.56))
            }
            .padding(14)
        }
    }
}

@main
struct YanBaoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "YanBaoWidget", provider: Provider()) { entry in
            YanBaoWidgetView(entry: entry)
        }
        .configurationDisplayName("燕宝每日一句")
        .description("燕宝宝专属每日一句和经期提醒")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
