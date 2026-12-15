import SwiftUI
import PhotosUI

// 缓存助手 · 燕宝宝专属超级 SSVIP 版
// 界面: Liquid Glass 规范; 沙盒逃逸 hotd0g (lostfnm) GPLv3; 美化思路参考 Facet (huami1314) GPLv3

struct ContentView: View {
    @StateObject var store = Store()
    @StateObject var shake = ShakeDetector()
    @State private var tab = 0
    @State private var splash = true
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                NavigationStack { HomeView(store: store) }
                    .opacity(tab == 0 ? 1 : 0)
                    .allowsHitTesting(tab == 0)
                NavigationStack { NailView() }
                    .opacity(tab == 1 ? 1 : 0)
                    .allowsHitTesting(tab == 1)
                NavigationStack { OutfitView() }
                    .opacity(tab == 2 ? 1 : 0)
                    .allowsHitTesting(tab == 2)
                NavigationStack { BeautifyView(store: store) }
                    .opacity(tab == 3 ? 1 : 0)
                    .allowsHitTesting(tab == 3)
            }
            if splash {
                SplashView()
                    .transition(.opacity)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                            withAnimation(.easeOut(duration: 0.5)) { splash = false }
                        }
                    }
            }
            HStack(spacing: 4) {
                ForEach(Array(["首页", "美甲", "穿搭", "美化"].enumerated()), id: \.offset) { i, name in
                    Button(name) { tab = i }
                        .font(.system(size: 14, weight: tab == i ? .bold : .regular))
                        .foregroundStyle(tab == i ? Color(red:0.55,green:0.35,blue:0.85) : Color(red:0.45,green:0.45,blue:0.48))
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background {
                            if tab == i {
                                Capsule()
                                    .fill(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76).opacity(0.45),
                                                                 Color(red:0.65,green:0.55,blue:0.98).opacity(0.45)],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(Capsule().stroke(
                                        LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
                                    .shadow(color: Color(red:0.78,green:0.55,blue:0.86).opacity(0.35), radius: 8, y: 3)
                            }
                        }
                }
            }
            .padding(6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0.2), .white.opacity(0.6)],
                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
            .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.25), radius: 18, y: 8)
            .padding(.horizontal, 28).padding(.bottom, 10)
            if shake.fireworks {
                FireworksView().transition(.opacity)
            }
        }
        .background(WenYanBackground())
        .onAppear {
            shake.start()
            VoiceGreeter.shared.greetOnce()
            MusicPlayer.shared.autoStartIfNeeded()
            if let d = PeriodStore().daysUntilNext {
                UserDefaults(suiteName: "group.com.songjunliang.cacheassistant")?
                    .set(d, forKey: "periodDaysUntil")
            }
        }
    }
}

struct HomeView: View {
    @ObservedObject var store: Store
    @ObservedObject var tm = ThemeManager.shared
    @StateObject var posters = PosterFetcher.shared
    @State private var avatarItem: PhotosPickerItem?
    @State private var posterIdx = 0
    @State private var avatarImage: UIImage? = UserDefaults.standard.data(forKey: "avatarImage").flatMap(UIImage.init(data:))
    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        default: return "晚上好"
        }
    }
    var dateText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"; return f.string(from: Date())
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 顶行: 左问候+名字, 右音乐+头像
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(greeting) · \(dateText)").font(.system(size: 12.5)).foregroundStyle(kSub).lineLimit(1)
                    Text("燕宝宝").font(.custom("STXingkai", size: 34))
                        .foregroundStyle(LinearGradient(colors: tm.theme.nameGradient,
                                                       startPoint: .leading, endPoint: .trailing))
                }
                Spacer(minLength: 0)
                MusicToggleButton()
                PhotosPicker(selection: $avatarItem, matching: .images) {
                    if let ui = avatarImage {
                        Image(uiImage: ui).resizable().scaledToFill()
                            .frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.9), lineWidth: 1.5))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                              Color(red:0.65,green:0.55,blue:0.98)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 46, height: 46)
                            Text("👑").font(.system(size: 23))
                        }
                    }
                }
                .onChange(of: avatarItem) { item in
                    Task {
                        if let data = try? await item?.loadTransferable(type: Data.self),
                           let img = UIImage(data: data) {
                            let side: CGFloat = 180
                            let small = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
                                img.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
                            }
                            avatarImage = small
                            if let jpg = small.jpegData(compressionQuality: 0.85) {
                                UserDefaults.standard.set(jpg, forKey: "avatarImage")
                            }
                        }
                    }
                }
            }
            // 徽章行: 徽章左, 语音右
            HStack(spacing: 8) {
                SSVIPBadge()
                Spacer(minLength: 0)
                VoiceToggleButton()
            }
            // 主题+壁纸行
            HStack(spacing: 8) {
                ThemePicker()
                Spacer(minLength: 0)
                WallpaperButton()
            }
            DailyQuoteCard()
            // 追剧左大卡 与 右天气+经期 等高对齐
            HStack(alignment: .top, spacing: 10) {
                dramaCard
                    .frame(maxWidth: .infinity)
                VStack(spacing: 10) {
                    WeatherCard().frame(maxWidth: .infinity, maxHeight: .infinity)
                    periodCard.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity)
            }
            .frame(height: 186)
            NavigationLink { CleanView(store: store) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("清理缓存").font(.system(size: 17, weight: .bold)).foregroundStyle(kInk)
                        Text("扫描各 App 缓存，一键释放空间")
                            .font(.system(size: 12)).foregroundStyle(kSub).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Text("进入 ›").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).frame(height: 36)
                        .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                            Color(red:0.65,green:0.55,blue:0.98)],
                                                   startPoint: .leading, endPoint: .trailing),
                                    in: Capsule())
                }
                .padding(14)
                .glassCard(corner: 22, tint: [Color(red:0.85,green:0.95,blue:0.90).opacity(0.26),
                                              Color(red:0.88,green:0.92,blue:1).opacity(0.26)])
            }.buttonStyle(PressStyle())
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 72)
        .background(WenYanBackground())
        .toolbar(.hidden, for: .navigationBar)
        .task { posters.loadIfNeeded() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                posterIdx += 1
            }
        }
    }

    var dramaCard: some View {
        let item = posters.items.isEmpty ? nil : posters.items[posterIdx % posters.items.count]
        return NavigationLink { DramaView() } label: {
            ZStack(alignment: .bottomLeading) {
                // 封面裁切填满卡片, 绝不溢出
                GeometryReader { geo in
                    Group {
                        if let img = item?.image {
                            Image(uiImage: img).resizable().scaledToFill()
                        } else {
                            Image("poster\((posterIdx % 4) + 1)").resizable().scaledToFill()
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
                LinearGradient(colors: [.black.opacity(0.28), .clear, .black.opacity(0.55)],
                               startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("🎬 追剧").font(.system(size: 19, weight: .heavy)).foregroundStyle(.white)
                        Text("热播中").font(.system(size: 10.5, weight: .bold)).foregroundStyle(.white)
                            .padding(.horizontal, 7).frame(height: 19)
                            .background(Color(red:0.95,green:0.30,blue:0.45), in: Capsule())
                    }
                    Spacer(minLength: 0)
                    if let t = item?.title, !t.isEmpty {
                        Text(t).font(.system(size: 15, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                    }
                    Text("开始看 ›").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 14).frame(height: 30)
                        .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                            Color(red:0.65,green:0.55,blue:0.98)],
                                                   startPoint: .leading, endPoint: .trailing),
                                    in: Capsule())
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
            .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.22), radius: 14, y: 6)
            .contentShape(RoundedRectangle(cornerRadius: 22))
        }.buttonStyle(PressStyle())
    }

    var periodCard: some View {
        NavigationLink { PeriodView() } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("🌸 经期助手").font(.system(size: 16, weight: .bold)).foregroundStyle(kInk).lineLimit(1)
                    if let d = PeriodStore().daysUntilNext {
                        Text("\(d) 天后下次经期").font(.system(size: 12.5)).foregroundStyle(kSub).lineLimit(1)
                    } else {
                        Text("记录经期，自动预测").font(.system(size: 12.5)).foregroundStyle(kSub).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                if let d = PeriodStore().daysUntilNext {
                    ZStack {
                        Circle().stroke(Color(red:0.96,green:0.60,blue:0.76).opacity(0.25), lineWidth: 5)
                        Circle().trim(from: 0, to: max(0.05, 1 - Double(d) / Double(max(PeriodStore().cycleLength, 1))))
                            .stroke(Color(red:0.96,green:0.45,blue:0.65),
                                    style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(d)").font(.system(size: 17, weight: .heavy))
                            .foregroundStyle(Color(red:0.96,green:0.45,blue:0.65))
                    }.frame(width: 46, height: 46)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20).fill(.white.opacity(0.38))
                RoundedRectangle(cornerRadius: 20).fill(
                    LinearGradient(colors: [Color(red:1,green:0.72,blue:0.85).opacity(0.26),
                                            Color(red:1,green:0.88,blue:0.93).opacity(0.14)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
            .shadow(color: Color(red:0.90,green:0.60,blue:0.75).opacity(0.20), radius: 12, y: 5)
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(PressStyle())
    }
}


// 开屏只在 App 启动时播一次（挂在 ContentView 顶层，切栏目不重播）
struct SplashView: View {
    @ObservedObject var tm = ThemeManager.shared
    @State private var crownDrop = false
    var body: some View {
        ZStack {
            WenYanBackground()
            VStack(spacing: 14) {
                Text("👑").font(.system(size: 72))
                    .offset(y: crownDrop ? 0 : -160)
                    .opacity(crownDrop ? 1 : 0)
                Text("燕宝宝").font(.custom("STXingkai", size: 56))
                    .foregroundStyle(LinearGradient(colors: tm.theme.nameGradient,
                                                   startPoint: .leading, endPoint: .trailing))
                    .opacity(crownDrop ? 1 : 0)
                Text("✦ 超级 SSVIP 专属版 ✦")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red:0.54,green:0.43,blue:0.12))
                    .opacity(crownDrop ? 1 : 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.55)) { crownDrop = true }
        }
    }
}

struct CleanView: View {
    @ObservedObject var store: Store
    @State private var confirm = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if store.busy {
                    VStack(spacing: 12) {
                        ProgressView().scaleEffect(1.4)
                        Text("扫描中…").foregroundStyle(kSub)
                    }.frame(maxWidth: .infinity).padding(.vertical, 60)
                } else if !store.freedText.isEmpty && store.apps.isEmpty {
                    VStack(spacing: 8) {
                        Text("✨").font(.system(size: 44))
                        Text("清理完成").font(.system(size: 22, weight: .bold)).foregroundStyle(kInk)
                        Text("释放了 \(store.freedText)").foregroundStyle(kSub)
                    }.frame(maxWidth: .infinity).padding(.vertical, 40)
                    PrimaryButton(title: "再扫描一次") { store.freedText = ""; store.scan() }
                } else if store.apps.isEmpty {
                    Text("先扫描各 App 的缓存，看看能释放多少空间。只删缓存目录，不删聊天记录和资料。")
                        .foregroundStyle(kSub)
                    PrimaryButton(title: "开始扫描") { store.scan() }
                } else {
                    HStack {
                        Text("可清理 \(store.totalText)").font(.system(size: 20, weight: .bold)).foregroundStyle(kInk)
                        Spacer()
                        Text("\(store.apps.count) 个 App").foregroundStyle(kSub)
                    }
                    GroupCard {
                        ForEach(Array(store.apps.prefix(30).enumerated()), id: \.element.id) { i, app in
                            HStack {
                                Text(app.name).font(.system(size: 16)).foregroundStyle(kInk).lineLimit(1)
                                Spacer()
                                Text(app.cacheText).foregroundStyle(kSub)
                            }.padding(.horizontal, 16).frame(height: 48)
                            if i < min(30, store.apps.count) - 1 { Divider().padding(.leading, 16) }
                        }
                    }
                    PrimaryButton(title: "一键清理") { confirm = true }
                    SecondaryButton(title: "重新扫描") { store.scan() }
                }
                if !store.message.isEmpty {
                    Text(store.message).font(.footnote).foregroundStyle(kSub)
                }
                Color.clear.frame(height: 100)
            }.padding(16)
        }
        .background(WenYanBackground())
        .navigationTitle("清理缓存")
        .confirmationDialog("只删各 App 的缓存目录（Library/Caches 和 tmp），不删聊天记录和资料。确定清理？",
                            isPresented: $confirm, titleVisibility: .visible) {
            Button("确定清理", role: .destructive) { store.clean() }
            Button("取消", role: .cancel) {}
        }
    }
}

