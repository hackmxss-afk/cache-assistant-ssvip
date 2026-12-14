import SwiftUI

// 缓存助手 · 文燕专属超级 SSVIP 版
// 界面: Liquid Glass 规范; 沙盒逃逸 hotd0g (lostfnm) GPLv3; 美化思路参考 Facet (huami1314) GPLv3

struct ContentView: View {
    @StateObject var store = Store()
    @State private var tab = 0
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
            HStack(spacing: 6) {
                ForEach(Array(["首页", "美化", "桌面", "文件"].enumerated()), id: \.offset) { i, name in
                    Button(name) { withAnimation(kPress) { tab = i } }
                        .font(.system(size: 14, weight: tab == i ? .bold : .regular))
                        .foregroundStyle(tab == i ? .white : Color(red:0.4,green:0.4,blue:0.4))
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(tab == i ? kInk : .clear, in: Capsule())
                }
            }
            .padding(6)
            .background(.white.opacity(0.75), in: Capsule())
            .overlay(Capsule().stroke(.black.opacity(0.05)))
            .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
            .padding(.horizontal, 16).padding(.bottom, 10)
        }
        .background(WenYanBackground())
    }
}

struct HomeView: View {
    @ObservedObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [Color(red:0.96,green:0.60,blue:0.76),
                                                          Color(red:0.65,green:0.55,blue:0.98)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 52, height: 52)
                            .shadow(color: Color(red:0.78,green:0.55,blue:0.86).opacity(0.35), radius: 10, y: 4)
                        Text("👑").font(.system(size: 26))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("缓存助手").font(.system(size: 24, weight: .heavy)).foregroundStyle(kInk)
                        Text("文燕的专属工具箱").font(.system(size: 13))
                            .foregroundStyle(Color(red:0.60,green:0.54,blue:0.65))
                    }
                }.padding(.horizontal, 6)
                SSVIPBadge().padding(.horizontal, 6).padding(.top, 16).padding(.bottom, 18)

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
                    .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
                    .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.18), radius: 14, y: 6)
                }.buttonStyle(PressStyle())

                HStack(spacing: 12) {
                    NavigationLink { PeriodView() } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("🌸 经期助手").font(.system(size: 17, weight: .bold)).foregroundStyle(kInk)
                            Text(PeriodStore().daysUntilNext.map { "距离下次还有 \($0) 天" } ?? "记录经期，自动预测")
                                .font(.system(size: 12.5)).foregroundStyle(kSub)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.9), lineWidth: 1))
                    }.buttonStyle(PressStyle())
                    NavigationLink { DramaView() } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("🎬 追剧").font(.system(size: 17, weight: .bold)).foregroundStyle(kInk)
                            Text("搜剧看剧，横屏播放")
                                .font(.system(size: 12.5)).foregroundStyle(kSub)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.9), lineWidth: 1))
                    }.buttonStyle(PressStyle())
                }.padding(.top, 12)

                SectionTitle(text: "常用")
                GroupCard {
                    NavigationLink { ExportView(store: store) } label: {
                        FeatureRow(icon: "wechat", title: "微信资料导出", subtitle: "图片、视频、文件批量备份")
                    }
                    Divider().padding(.leading, 70)
                    NavigationLink { BackupView(store: store) } label: {
                        FeatureRow(icon: "files", title: "侧载数据备份", subtitle: "重签不丢数据")
                    }
                    Divider().padding(.leading, 70)
                    NavigationLink { DesktopView(store: store) } label: {
                        FeatureRow(icon: "shortcuts", title: "AI 整理桌面", subtitle: "说句话，桌面排整齐")
                    }
                }

                SectionTitle(text: "美化")
                GroupCard {
                    NavigationLink { WalletView() } label: { FeatureRow(icon: "wallet", title: "钱包卡面") }
                    Divider().padding(.leading, 70)
                    NavigationLink { IconBadgeView(store: store) } label: { FeatureRow(icon: "photos", title: "App 图标与角标") }
                    Divider().padding(.leading, 70)
                    NavigationLink { StatusBarView() } label: {
                        FeatureRow(icon: "phone", title: "状态栏", subtitle: "运营商、信号、时间、电量")
                    }
                    Divider().padding(.leading, 70)
                    NavigationLink { TweaksView() } label: { FeatureRow(icon: "camera", title: "相机与系统开关") }
                    Divider().padding(.leading, 70)
                    NavigationLink { CallToneView() } label: { FeatureRow(icon: "voicememos", title: "通话录音提示音") }
                }
                Color.clear.frame(height: 100)
            }.padding(.horizontal, 16).padding(.top, 12)
        }
        .background(WenYanBackground())
        .toolbar(.hidden, for: .navigationBar)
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
