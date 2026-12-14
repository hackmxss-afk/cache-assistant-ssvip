import SwiftUI
import PhotosUI

// 缓存助手 · 燕宝宝专属超级 SSVIP 版
// 界面: Liquid Glass 规范; 沙盒逃逸 hotd0g (lostfnm) GPLv3; 美化思路参考 Facet (huami1314) GPLv3

struct ContentView: View {
    @StateObject var store = Store()
    @StateObject var hearts = HeartRain()
    @StateObject var shake = ShakeDetector()
    @State private var tab = 0
    @State private var splash = true
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0: NavigationStack { HomeView(store: store) }
                case 1: NavigationStack { BeautifyView(store: store) }
                case 2: NavigationStack { DesktopView(store: store) }
                default: NavigationStack { FilesView(store: store) }
                }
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
                ForEach(Array(["首页", "美化", "桌面", "文件"].enumerated()), id: \.offset) { i, name in
                    Button(name) { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { tab = i } }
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
            .padding(.horizontal, 16).padding(.bottom, 10)
            HeartRainView(rain: hearts)
            if shake.fireworks {
                FireworksView().transition(.opacity)
            }
        }
        .background(WenYanBackground())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in hearts.spawn(at: v.location) }
        )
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
    @State private var avatarItem: PhotosPickerItem?
    @State private var posterIdx = 1
    @State private var petalShift = false
    @State private var avatarData: Data? = UserDefaults.standard.data(forKey: "avatarImage")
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
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(greeting).font(.system(size: 15)).foregroundStyle(kSub)
                            Text("燕宝宝").font(.custom("STXingkai", size: 40))
                                .foregroundStyle(LinearGradient(colors: tm.theme.nameGradient,
                                                               startPoint: .leading, endPoint: .trailing))
                            Text("\(dateText) · 燕宝工具箱")
                                .font(.system(size: 13)).foregroundStyle(Color(red:0.60,green:0.54,blue:0.65))
                        }
                        Spacer()
                        PhotosPicker(selection: $avatarItem, matching: .images) {
                            if let data = avatarData, let ui = UIImage(data: data) {
                                Image(uiImage: ui).resizable().scaledToFill()
                                    .frame(width: 52, height: 52)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.9), lineWidth: 1.5))
                                    .shadow(color: Color(red:0.78,green:0.55,blue:0.86).opacity(0.35), radius: 10, y: 4)
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                                      Color(red:0.65,green:0.55,blue:0.98)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 52, height: 52)
                                        .shadow(color: Color(red:0.78,green:0.55,blue:0.86).opacity(0.35), radius: 10, y: 4)
                                    Text("👑").font(.system(size: 26))
                                }
                            }
                        }
                        .onChange(of: avatarItem) { item in
                            Task {
                                if let data = try? await item?.loadTransferable(type: Data.self) {
                                    avatarData = data
                                    UserDefaults.standard.set(data, forKey: "avatarImage")
                                }
                            }
                        }
                    }.padding(.horizontal, 6)
                    HStack(spacing: 8) {
                        SSVIPBadge()
                        Spacer()
                        VoiceToggleButton()
                        MusicToggleButton()
                    }.padding(.horizontal, 6)
                    HStack(spacing: 10) {
                        ThemePicker()
                        Spacer()
                        WallpaperButton()
                    }.padding(.horizontal, 6)
                    DailyQuoteCard()
                    HStack(alignment: .top, spacing: 12) {
                        NavigationLink { DramaView() } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("🎬").font(.system(size: 34))
                                Text("追剧").font(.system(size: 22, weight: .heavy)).foregroundStyle(kInk)
                                Text("搜剧看剧\n横屏播放").font(.system(size: 12.5)).foregroundStyle(kSub)
                                Spacer()
                                Text("开始看 ›").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 14).frame(height: 32)
                                    .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                                        Color(red:0.65,green:0.55,blue:0.98)],
                                                               startPoint: .leading, endPoint: .trailing),
                                                in: Capsule())
                            }
                            .frame(maxWidth: .infinity, minHeight: 196, alignment: .leading).padding(16)
                            .background {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 22).fill(.ultraThinMaterial)
                                    Image("poster\(posterIdx)").resizable().scaledToFill()
                                        .opacity(0.55)
                                        .animation(.easeInOut(duration: 0.8), value: posterIdx)
                                    LinearGradient(colors: [Color(red:0.98,green:0.85,blue:0.92).opacity(0.30),
                                                            Color(red:0.88,green:0.85,blue:1).opacity(0.45)],
                                                   startPoint: .top, endPoint: .bottom)
                                }.clipShape(RoundedRectangle(cornerRadius: 22))
                            }
                            .task {
                                while !Task.isCancelled {
                                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                                    withAnimation(.easeInOut(duration: 0.8)) {
                                        posterIdx = posterIdx % 4 + 1
                                    }
                                }
                            }
                            .overlay(RoundedRectangle(cornerRadius: 22).stroke(
                                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
                            .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.22), radius: 14, y: 6)
                        }.buttonStyle(PressStyle())
                        VStack(spacing: 12) {
                            WeatherCard()
                            NavigationLink { PeriodView() } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("🌸 经期助手").font(.system(size: 16, weight: .bold)).foregroundStyle(kInk)
                                    if let d = PeriodStore().daysUntilNext {
                                        HStack(spacing: 10) {
                                            ZStack {
                                                Circle().stroke(Color(red:0.96,green:0.60,blue:0.76).opacity(0.25), lineWidth: 5)
                                                Circle().trim(from: 0, to: max(0.05, 1 - Double(d) / Double(max(PeriodStore().cycleLength, 1))))
                                                    .stroke(Color(red:0.96,green:0.45,blue:0.65),
                                                            style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                                    .rotationEffect(.degrees(-90))
                                                Text("\(d)").font(.system(size: 20, weight: .heavy))
                                                    .foregroundStyle(Color(red:0.96,green:0.45,blue:0.65))
                                            }.frame(width: 52, height: 52)
                                            Text("天后\n下次经期").font(.system(size: 12.5)).foregroundStyle(kSub)
                                        }
                                    } else {
                                        Text("记录经期，自动预测").font(.system(size: 12.5)).foregroundStyle(kSub)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                                .background {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 20).fill(.ultraThinMaterial)
                                        RoundedRectangle(cornerRadius: 20).fill(
                                            LinearGradient(colors: [Color(red:1,green:0.72,blue:0.85).opacity(0.26),
                                                                    Color(red:1,green:0.88,blue:0.93).opacity(0.14)],
                                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                                        ForEach(0..<7, id: \.self) { i in
                                            Text("🌸").font(.system(size: 11))
                                                .offset(x: CGFloat(i * 26 - 70),
                                                        y: petalShift ? 36 : -36)
                                                .opacity(0.75)
                                        }
                                    }.clipShape(RoundedRectangle(cornerRadius: 20))
                                }
                                .onAppear { withAnimation(.linear(duration: 5).repeatForever(autoreverses: false)) { petalShift = true } }
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(
                                    LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
                                .shadow(color: Color(red:0.90,green:0.60,blue:0.75).opacity(0.20), radius: 12, y: 5)
                            }.buttonStyle(PressStyle())
                        }
                    }
                    NavigationLink { CleanView(store: store) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("清理缓存").font(.system(size: 19, weight: .bold)).foregroundStyle(kInk)
                                Text("扫描各 App 缓存，一键释放空间")
                                    .font(.system(size: 13)).foregroundStyle(kSub)
                            }
                            Spacer()
                            Text("进入 ›").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                                .padding(.horizontal, 18).frame(height: 40)
                                .background(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                                    Color(red:0.65,green:0.55,blue:0.98)],
                                                           startPoint: .leading, endPoint: .trailing),
                                            in: Capsule())
                        }
                        .padding(18)
                        .glassCard(corner: 22, tint: [Color(red:0.85,green:0.95,blue:0.90).opacity(0.26),
                                                      Color(red:0.88,green:0.92,blue:1).opacity(0.26)])
                    }.buttonStyle(PressStyle())
                    Color.clear.frame(height: 100)
                }.padding(.horizontal, 16).padding(.top, 12)
            }
            .background(WenYanBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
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

struct ExportView: View {
    @ObservedObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("把微信里的图片、视频、文件、语音批量复制到本 App 文档目录，再用「文件」App 或分享发出去。先在首页扫描一次。")
                .foregroundStyle(kInk)
            PrimaryButton(title: store.busy ? "导出中…" : "开始导出") { store.exportWeChat() }
            if !store.message.isEmpty { Text(store.message).font(.footnote).foregroundStyle(kSub) }
            Spacer()
        }.padding(16).background(WenYanBackground()).navigationTitle("微信资料导出")
    }
}

struct BackupView: View {
    @ObservedObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("重签前备份 App 数据，重签后恢复。先在首页扫描，再选 App。恢复会覆盖现有数据。")
                .foregroundStyle(kSub)
            List(store.apps) { app in
                HStack {
                    Text(app.name).foregroundStyle(kInk); Spacer()
                    Button("备份") { store.backup(app) }.frame(height: 32)
                    Button("恢复") { store.restore(app) }.frame(height: 32)
                }
            }.listStyle(.plain).scrollContentBackground(.hidden)
            if !store.message.isEmpty { Text(store.message).font(.footnote).foregroundStyle(kSub) }
        }.padding(16).background(WenYanBackground()).navigationTitle("侧载数据备份")
    }
}

struct FilesView: View {
    @ObservedObject var store: Store
    @State private var path = "/private/var/mobile/Containers/Data/Application"
    @State private var items: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupCard {
                NavigationLink { ExportView(store: store) } label: {
                    FeatureRow(icon: "wechat", title: "微信资料导出", subtitle: "图片、视频、文件批量备份")
                }
                Divider().padding(.leading, 70)
                NavigationLink { BackupView(store: store) } label: {
                    FeatureRow(icon: "files", title: "侧载数据备份", subtitle: "重签不丢数据")
                }
            }.padding(.bottom, 8)
            Text(path).font(.caption).foregroundStyle(kSub).lineLimit(2)
            HStack(spacing: 8) {
                SecondaryButton(title: "上一级") {
                    path = (path as NSString).deletingLastPathComponent; reload()
                }
                SecondaryButton(title: "刷新") { reload() }
            }
            List(items, id: \.self) { name in
                Button(name) {
                    let p = path + "/" + name
                    var isDir: ObjCBool = false
                    if FileManager.default.fileExists(atPath: p, isDirectory: &isDir), isDir.boolValue {
                        path = p; reload()
                    }
                }.foregroundStyle(kInk).frame(minHeight: 40)
            }.listStyle(.plain).scrollContentBackground(.hidden)
            Color.clear.frame(height: 70)
        }.padding(16).background(WenYanBackground()).navigationTitle("文件")
        .onAppear { Sys.grantTrees(); reload() }
    }
    func reload() { items = Sys.listDir(path).sorted() }
}
