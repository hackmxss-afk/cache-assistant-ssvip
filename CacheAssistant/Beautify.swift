import SwiftUI
import PhotosUI
import SQLite3

// 美化功能。思路参考 Facet (huami1314, GPLv3)，代码自写。
// 所有改系统文件的操作：改前自动备份 (Sys.backupOnce)，一键还原。
let kLib = "/private/var/mobile/Library"

struct BeautifyView: View {
    @ObservedObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("美化").font(.system(size: 30, weight: .heavy)).foregroundStyle(kInk)
                    .padding(.horizontal, 6)
                SSVIPBadge().padding(.horizontal, 6).padding(.top, 8)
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
                }.padding(.top, 18)
                Text("改系统文件的功能都会先自动备份，出问题一键还原。部分功能要注销桌面或重启才生效，页面里会写明。")
                    .font(.footnote).foregroundStyle(kSub).padding(.top, 14)
                Color.clear.frame(height: 80)
            }.padding(.horizontal, 16).padding(.top, 22)
        }.background(kGrayBg)
    }
}

// MARK: - 钱包卡面
struct WalletView: View {
    @State private var cards: [String] = []
    @State private var msg = ""
    @State private var picked: PhotosPickerItem?
    @State private var target = ""
    let dir = kLib + "/Passes/Cards"
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选一张卡，再选图片换卡面。原卡面自动备份。换完强制退出钱包再打开。")
                .foregroundStyle(kSub)
            List(cards, id: \.self) { c in
                Button(c) { target = c }.foregroundStyle(target == c ? kBlue : kInk)
                    .frame(minHeight: 40)
            }.listStyle(.plain).scrollContentBackground(.hidden)
            PhotosPicker(selection: $picked, matching: .images) {
                Text(target.isEmpty ? "先选卡" : "选图片换卡面").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 48)
                    .background(kBlue, in: RoundedRectangle(cornerRadius: 16))
            }
            SecondaryButton(title: "还原卡面") {
                msg = "处理中…"
                let t = target
                Sys.background({ Sys.restore(name: "wallet-" + t) }) { ok in
                    msg = ok ? "已还原，强退钱包重开" : "没有这张卡的备份"
                }
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
        }.padding(16).background(kGrayBg).navigationTitle("钱包卡面")
        .onAppear {
            msg = "处理中…"
            Sys.background({ Sys.grantTrees(); return Sys.listDir(dir).filter { $0.hasSuffix(".pkpass") } }) { r in
                cards = r; msg = r.isEmpty ? "没找到钱包卡（通道没通或钱包里没卡）" : ""
            }
        }
        .onChange(of: picked) { item in
            guard let item, !target.isEmpty else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let img = UIImage(data: data) else { msg = "图片读不出来"; return }
                msg = "处理中…"
                let ok = await Task.detached { applyCard(img) }.value
                msg = ok ? "换好了，强退钱包重开" : "这张卡没有可换的卡面文件"
            }
        }
    }
    func applyCard(_ img: UIImage) -> Bool {
        let cardDir = dir + "/" + target
        _ = Sys.grant(cardDir)
        let prefixes = ["cardBackgroundCombined", "background", "diffuse", "strip"]
        var done = false
        for f in Sys.listDir(cardDir) where f.hasSuffix(".png") && prefixes.contains(where: { f.hasPrefix($0) }) {
            let p = cardDir + "/" + f
            Sys.backupOnce(name: "wallet-" + target, path: p)
            let scale: CGFloat = f.contains("@3x") ? 3 : (f.contains("@2x") ? 2 : 1)
            let size = CGSize(width: 512 * scale, height: 323 * scale)
            let resized = UIGraphicsImageRenderer(size: size).image { _ in
                img.draw(in: CGRect(origin: .zero, size: size))
            }
            if let png = resized.pngData(), (try? png.write(to: URL(fileURLWithPath: p))) != nil { done = true }
        }
        // 让钱包缓存失效
        for ext in [".cache", ".pkcache"] {
            let cd = dir + "/" + String(target.dropLast(7)) + ext
            for f in Sys.listDir(cd) where ["FrontFace", "Preview", "PlaceHolder"].contains(where: { f.contains($0) }) {
                try? Data("corrupted".utf8).write(to: URL(fileURLWithPath: cd + "/" + f))
            }
        }
        return done
    }
}

// MARK: - 图标与角标
struct IconBadgeView: View {
    @ObservedObject var store: Store
    @State private var picked: PhotosPickerItem?
    @State private var target: AppInfo?
    @State private var badgeText = ""
    @State private var msg = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选 App 后选图片换图标（生成快捷方式图标并隐藏原图标），或改它的角标。先在首页扫描。改完注销桌面生效。")
                .foregroundStyle(kSub)
            List(store.apps) { app in
                Button(app.name) { target = app }
                    .foregroundStyle(target?.id == app.id ? kBlue : kInk).frame(minHeight: 40)
            }.listStyle(.plain).scrollContentBackground(.hidden)
            PhotosPicker(selection: $picked, matching: .images) {
                Text(target == nil ? "先选 App" : "选图片换图标").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 48)
                    .background(kBlue, in: RoundedRectangle(cornerRadius: 16))
            }
            HStack(spacing: 8) {
                TextField("角标文字/数字，空=清除", text: $badgeText)
                    .padding(.horizontal, 14).frame(height: 48)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                Button("设置角标") {
                    guard let t = target else { msg = "先选 App"; return }
                    msg = "处理中…"
                    let v = badgeText
                    Sys.background({ Badge.set(bundleID: t.bundleID, value: v) }) { ok in
                        msg = ok ? "角标已改，注销桌面生效" : "角标改失败"
                    }
                }.frame(height: 48)
            }
            HStack(spacing: 8) {
                SecondaryButton(title: "还原图标布局") {
                    msg = "处理中…"
                    Sys.background({
                        let ok = Sys.restore(name: "iconstate")
                        _ = Sys.restore(name: "desirediconstate")
                        return ok
                    }) { ok in msg = ok ? "已还原，注销桌面生效" : "没有布局备份" }
                }
                SecondaryButton(title: "清除全部角标") {
                    msg = "处理中…"
                    Sys.background({ Badge.clearAll() }) { ok in
                        msg = ok ? "已清除，注销桌面生效" : "清除失败"
                    }
                }
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
            Color.clear.frame(height: 60)
        }.padding(16).background(kGrayBg).navigationTitle("App 图标与角标")
        .onAppear { if store.apps.isEmpty && !store.busy { store.scan() } }
        .onChange(of: picked) { item in
            guard let item, let t = target else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let img = UIImage(data: data) else { msg = "图片读不出来"; return }
                msg = "处理中…"
                let ok = await Task.detached { applyIcon(img, app: t) }.value
                msg = ok ? "图标换好了，注销桌面生效" : "换图标失败"
            }
        }
    }
    func applyIcon(_ img: UIImage, app: AppInfo) -> Bool {
        Sys.grantTrees()
        let id = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let clipDir = kLib + "/WebClips/" + id + ".webclip"
        try? FileManager.default.createDirectory(atPath: clipDir, withIntermediateDirectories: true)
        let size = CGSize(width: 180, height: 180)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in
            img.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let png = resized.pngData(),
              (try? png.write(to: URL(fileURLWithPath: clipDir + "/icon.png"))) != nil else { return false }
        let info: [String: Any] = [
            "ApplicationBundleIdentifier": app.bundleID, "Title": app.name,
            "FullScreen": true, "ClassicMode": false, "IconIsPrecomposed": true,
            "IconIsScreenShotBased": false, "RemovalDisallowed": false,
            "URL": "https://cacheassistant.local"]
        guard Sys.writePlist(name: "webclip-" + id, path: clipDir + "/Info.plist", dict: info, binary: true)
        else { return false }
        // 布局里原地替换 bundleID -> webclipID
        let statePath = kLib + "/SpringBoard/IconState.plist"
        guard var state = Sys.readPlist(statePath) else { return false }
        Sys.backupOnce(name: "iconstate", path: statePath)
        let desired = kLib + "/SpringBoard/DesiredIconState.plist"
        if FileManager.default.fileExists(atPath: desired) {
            Sys.backupOnce(name: "desirediconstate", path: desired)
        }
        func swap(_ v: Any) -> Any {
            if let s = v as? String { return s == app.bundleID ? id : s }
            if let a = v as? [Any] { return a.map(swap) }
            if var d = v as? [String: Any] {
                for k in d.keys { d[k] = swap(d[k]!) }
                return d
            }
            return v
        }
        state = swap(state) as! [String: Any]
        let ok = Sys.writePlist(name: "iconstate", path: statePath, dict: state, binary: true)
        if FileManager.default.fileExists(atPath: desired) {
            _ = Sys.writePlist(name: "desirediconstate", path: desired, dict: state, binary: true)
        }
        return ok
    }
}

enum Badge {
    static let dbPath = kLib + "/FrontBoard/applicationState.db"
    static func open() -> OpaquePointer? {
        Sys.grantTrees()
        Sys.backupOnce(name: "badges-db", path: dbPath)
        var db: OpaquePointer?
        guard sqlite3_open(dbPath, &db) == SQLITE_OK else { return nil }
        sqlite3_busy_timeout(db, 3000)
        return db
    }
    static func exec(_ db: OpaquePointer, _ sql: String) -> Bool {
        sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK
    }
    static func set(bundleID: String, value: String) -> Bool {
        guard let db = open() else { return false }
        defer { sqlite3_exec(db, "PRAGMA wal_checkpoint(PASSIVE)", nil, nil, nil); sqlite3_close(db) }
        let bid = bundleID.replacingOccurrences(of: "'", with: "''")
        _ = exec(db, "INSERT OR IGNORE INTO application_identifier_tab(application_identifier) VALUES('\(bid)')")
        _ = exec(db, "INSERT OR IGNORE INTO key_tab(key) VALUES('SBApplicationBadgeKey')")
        let sel = """
        SELECT kvs.rowid FROM kvs
        JOIN application_identifier_tab a ON a.id=kvs.application_identifier_id
        JOIN key_tab k ON k.id=kvs.key_id
        WHERE a.application_identifier='\(bid)' AND k.key='SBApplicationBadgeKey'
        """
        var stmt: OpaquePointer?
        var rowid: Int64?
        if sqlite3_prepare_v2(db, sel, -1, &stmt, nil) == SQLITE_OK,
           sqlite3_step(stmt) == SQLITE_ROW { rowid = sqlite3_column_int64(stmt, 0) }
        sqlite3_finalize(stmt)
        if value.isEmpty || value == "0" {
            if let r = rowid { return exec(db, "DELETE FROM kvs WHERE rowid=\(r)") }
            return true
        }
        let isNum = Int(value) != nil
        let v = value.replacingOccurrences(of: "'", with: "''")
        let valSQL = isNum ? v : "'\(v)'"
        if let r = rowid { return exec(db, "UPDATE kvs SET value=\(valSQL) WHERE rowid=\(r)") }
        return exec(db, """
        INSERT INTO kvs(application_identifier_id,key_id,value)
        SELECT a.id,k.id,\(valSQL) FROM application_identifier_tab a,key_tab k
        WHERE a.application_identifier='\(bid)' AND k.key='SBApplicationBadgeKey'
        """)
    }
    static func clearAll() -> Bool {
        guard let db = open() else { return false }
        defer { sqlite3_exec(db, "PRAGMA wal_checkpoint(PASSIVE)", nil, nil, nil); sqlite3_close(db) }
        return exec(db, "DELETE FROM kvs WHERE key_id IN (SELECT id FROM key_tab WHERE key='SBApplicationBadgeKey')")
    }
}

// MARK: - 状态栏 (iOS 27 archive)
struct StatusBarView: View {
    @State private var carrier = ""
    @State private var network = "5G"
    @State private var bars = 4
    @State private var clock = ""
    @State private var battery = ""
    @State private var wifiBars = 3
    @State private var hideVPN = false
    @State private var msg = ""
    let path = kLib + "/SpringBoard/StatusBarOverrides.archive"
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("改运营商、网络字样、信号格、时钟、电量、Wi-Fi 格。应用后注销桌面生效；还原后要立即重启（不要先注销）。")
                    .foregroundStyle(kSub)
                field("运营商名字（空=不改）", $carrier)
                HStack(spacing: 8) {
                    Text("网络").foregroundStyle(kInk)
                    Picker("", selection: $network) {
                        ForEach(["5G", "5G+", "5GA", "4G", "LTE", "3G"], id: \.self) { Text($0) }
                    }.pickerStyle(.segmented)
                }.frame(height: 40)
                Stepper("信号格 \(bars)", value: $bars, in: 0...4).frame(height: 48)
                Stepper("Wi-Fi 格 \(wifiBars)", value: $wifiBars, in: 0...3).frame(height: 48)
                field("时钟文字（空=不改）", $clock)
                field("电量百分比数字（空=不改）", $battery)
                Toggle("隐藏 VPN 图标", isOn: $hideVPN).frame(height: 48).tint(kBlue)
                PrimaryButton(title: "应用状态栏") {
                    msg = "处理中…"
                    Sys.background({ apply() }) { ok in msg = ok ? "已应用，注销桌面生效" : "写入失败" }
                }
                SecondaryButton(title: "还原状态栏") {
                    msg = "处理中…"
                    let p = path
                    Sys.background({
                        Sys.grantTrees()
                        try? FileManager.default.removeItem(atPath: p)
                        try? FileManager.default.removeItem(atPath: kLib + "/SpringBoard/statusBarOverrides")
                        return true
                    }) { _ in msg = "已还原，请立即重启手机，不要先注销" }
                }
                if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
                Color.clear.frame(height: 70)
            }.padding(16)
        }.background(kGrayBg).navigationTitle("状态栏")
    }
    func field(_ ph: String, _ v: Binding<String>) -> some View {
        TextField(ph, text: v).padding(.horizontal, 14).frame(height: 48)
            .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
    func apply() -> Bool {
        Sys.grantTrees()
        Sys.backupOnce(name: "statusbar-archive", path: path)
        // NSKeyedArchiver 归档手工组装 (binary plist)
        var objects: [Any] = ["$null"]
        func add(_ o: Any) -> Int { objects.append(o); return objects.count - 1 }
        func uid(_ i: Int) -> [String: Any] { ["CF$UID": i] }
        let netType = ["5G": 10, "5G+": 11, "5GA": 15, "4G": 5, "LTE": 6, "3G": 4][network] ?? 10
        var dataEntries: [String: Any] = [:]
        // 蜂窝
        let carrierIdx = add(String(carrier.prefix(64)))
        let cellClass = add(["$classname": "STStatusBarDataCellularEntry",
                             "$classes": ["STStatusBarDataCellularEntry", "NSObject"]])
        let cell = add(["$class": uid(cellClass), "enabled": true, "status": 5,
                        "string": uid(carrierIdx), "crossfadeString": uid(carrierIdx),
                        "displayValue": bars, "rawValue": bars, "type": netType,
                        "badgeString": uid(0), "suffixString": uid(0),
                        "callForwardingEnabled": false, "lowDataModeActive": false,
                        "wifiCallingEnabled": false] as [String: Any])
        dataEntries["cellularEntry"] = uid(cell)
        // Wi-Fi
        let wifiClass = add(["$classname": "STStatusBarDataWifiEntry",
                             "$classes": ["STStatusBarDataWifiEntry", "NSObject"]])
        let wifi = add(["$class": uid(wifiClass), "enabled": true, "status": 5, "type": 0,
                        "displayValue": wifiBars, "rawValue": wifiBars] as [String: Any])
        dataEntries["wifiEntry"] = uid(wifi)
        if !clock.isEmpty {
            let sIdx = add(clock)
            let strClass = add(["$classname": "STStatusBarDataStringEntry",
                                "$classes": ["STStatusBarDataStringEntry", "NSObject"]])
            let s = add(["$class": uid(strClass), "enabled": true, "stringValue": uid(sIdx)] as [String: Any])
            dataEntries["timeEntry"] = uid(s)
            dataEntries["shortTimeEntry"] = uid(s)
        }
        if let b = Int(battery) {
            let batClass = add(["$classname": "STStatusBarDataBatteryEntry",
                                "$classes": ["STStatusBarDataBatteryEntry", "NSObject"]])
            let bat = add(["$class": uid(batClass), "enabled": true, "state": 0,
                           "capacity": max(0, min(100, b)), "detailString": uid(0)] as [String: Any])
            dataEntries["mainBatteryEntry"] = uid(bat)
        }
        if hideVPN {
            let vpnClass = add(["$classname": "STStatusBarDataEntry",
                                "$classes": ["STStatusBarDataEntry", "NSObject"]])
            let vpn = add(["$class": uid(vpnClass), "enabled": false] as [String: Any])
            dataEntries["vpnEntry"] = uid(vpn)
        }
        let dataClass = add(["$classname": "STStatusBarData", "$classes": ["STStatusBarData", "NSObject"]])
        dataEntries["$class"] = uid(dataClass)
        let dataIdx = add(dataEntries)
        let setClass = add(["$classname": "NSSet", "$classes": ["NSSet", "NSObject"]])
        let setIdx = add(["$class": uid(setClass), "NS.objects": [Any]()] as [String: Any])
        let rootClass = add(["$classname": "_SBSystemStatusStatusBarOverridesArchiveRecord",
                             "$classes": ["_SBSystemStatusStatusBarOverridesArchiveRecord", "NSObject"]])
        let rootIdx = add(["$class": uid(rootClass), "statusBarData": uid(dataIdx),
                           "suppressedBackgroundActivityIdentifiers": uid(setIdx)] as [String: Any])
        let archive: [String: Any] = ["$archiver": "NSKeyedArchiver", "$version": 100000,
                                      "$top": ["root": uid(rootIdx)], "$objects": objects]
        guard let data = try? PropertyListSerialization.data(fromPropertyList: archive, format: .binary, options: 0)
        else { return false }
        do { try data.write(to: URL(fileURLWithPath: path)); return true } catch { return false }
    }
}

// MARK: - 相机与系统开关
struct TweaksView: View {
    @State private var msg = ""
    @State private var states: [String: Bool] = [:]
    struct Item: Identifiable {
        var id: String { domain + key }
        var title: String; var domain: String; var key: String
        var companion: [String] = []
        var falseMeansOn = false
    }
    let items: [Item] = [
        .init(title: "相机直方图", domain: "com.apple.camera", key: "CAMUserPreferenceEnableHistogram",
              companion: ["CAMFeatureDevelopmentEnableHistogram"]),
        .init(title: "长焦画中画", domain: "com.apple.camera", key: "CAMUserPreferenceEnableZoomPIP"),
        .init(title: "拍摄专业参数", domain: "com.apple.camera", key: "CAMUserPreferenceEnableCaptureIndicators",
              companion: ["CAMFeatureDevelopmentCaptureIndicatorsSupported"]),
        .init(title: "常显快门速度", domain: "com.apple.camera", key: "CAMUserPreferenceAlwaysShowExposureDurationIndicator"),
        .init(title: "常显白平衡", domain: "com.apple.camera", key: "CAMUserPreferenceAlwaysShowWhiteBalanceIndicator"),
        .init(title: "前后双摄视频", domain: "com.apple.camera", key: "CAMFeatureDevelopmentFrontRearSimultaneousVideo",
              companion: ["CAMUserPreferenceEnableFrontRearSimultaneousVideo"]),
        .init(title: "系统时间显示秒数", domain: ".GlobalPreferences", key: "__seconds__"),
        .init(title: "状态栏显示构建号", domain: ".GlobalPreferences", key: "UIStatusBarShowBuildVersion"),
        .init(title: "冻结时钟图标秒针", domain: ".GlobalPreferences", key: "SBDisableClockIconSecondsHand"),
        .init(title: "Safari 无限标签页", domain: "com.apple.mobilesafari", key: "DebugUnlimitedTabsEnabled"),
        .init(title: "Safari 网页自动深色", domain: "com.apple.mobilesafari", key: "WBSAutoDarkModeEnabled"),
        .init(title: "禁用通用剪贴板", domain: "com.apple.Pasteboard", key: "UseContinuity", falseMeansOn: true),
        .init(title: "粘贴时提醒", domain: "com.apple.Pasteboard", key: "AnnounceAllPastes"),
        .init(title: "隐藏轻点背面横幅", domain: "com.apple.Accessibility",
              key: "AXSBackTapConfirmationBannerEnabled", falseMeansOn: true),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("开关改完要立即重启手机才生效，不要先注销。每个键改前自动备份原值。")
                .font(.footnote).foregroundStyle(kSub)
            List(items) { item in
                Toggle(item.title, isOn: Binding(
                    get: { states[item.id] ?? false },
                    set: { v in states[item.id] = v; apply(item, v) }))
                .frame(height: 48).tint(kBlue)
            }.listStyle(.plain).scrollContentBackground(.hidden)
            SecondaryButton(title: "全部还原") {
                msg = "处理中…"
                Sys.background({ restoreAllWork() }) { r in msg = r; loadStates() }
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
            Color.clear.frame(height: 60)
        }.padding(16).background(kGrayBg).navigationTitle("相机与系统开关")
        .onAppear { loadStates() }
    }
    func path(_ domain: String) -> String { kLib + "/Preferences/" + domain + ".plist" }
    func loadStates() {
        msg = "处理中…"
        let list = items
        Sys.background({
            Sys.grantTrees()
            var out: [String: Bool] = [:]
            for item in list {
                let d = Sys.readPlist(kLib + "/Preferences/" + item.domain + ".plist") ?? [:]
                if item.key == "__seconds__" {
                    out[item.id] = d["AppleICUTimeFormatStrings"] != nil
                } else if item.falseMeansOn {
                    out[item.id] = (d[item.key] as? Bool) == false
                } else {
                    out[item.id] = (d[item.key] as? Bool) == true
                }
            }
            return out
        }) { r in states = r; msg = "" }
    }
    func apply(_ item: Item, _ on: Bool) {
        let p = path(item.domain)
        var keys: [String: Any?] = [:]
        if item.key == "__seconds__" {
            keys["AppleICUTimeFormatStrings"] = on ? ["1": "HH:mm:ss", "2": "HH:mm:ss"] : nil
        } else if item.falseMeansOn {
            keys[item.key] = on ? false : nil
        } else {
            keys[item.key] = on ? true : nil
            for c in item.companion { keys[c] = on ? true : nil }
        }
        msg = "处理中…"
        let name = "prefs-" + item.domain
        Sys.background({
            Sys.backupOnce(name: name, path: p)
            return Sys.setPlistKeys(name: name, path: p, keys: keys, binary: true)
        }) { ok in msg = ok ? "已写入，重启手机生效" : "写入失败" }
    }
    func restoreAllWork() -> String {
        var n = 0
        for domain in Set(items.map(\.domain)) {
            if Sys.restore(name: "prefs-" + domain) { n += 1 }
        }
        return n > 0 ? "已还原 \(n) 个偏好文件，重启手机生效" : "没有备份"
    }
}

// MARK: - 通话录音提示音
struct CallToneView: View {
    @State private var msg = ""
    let dir = kLib + "/CallServices/Greetings/default"
    let files = ["StartDisclosureWithTone.m4a", "StartDisclosure.caf", "StopDisclosure.caf"]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("把通话录音开始/结束的提示音换成静音。原文件自动备份，可还原。注意：有些地区录音告知是规定，静音前想清楚。")
                .foregroundStyle(kSub)
            PrimaryButton(title: "静音提示音") {
                msg = "处理中…"
                Sys.background({ silence() }) { r in msg = r }
            }
            SecondaryButton(title: "还原提示音") {
                msg = "处理中…"
                let list = files
                Sys.background({
                    var n = 0
                    for f in list where Sys.restore(name: "tone-" + f) { n += 1 }
                    return n
                }) { n in msg = n > 0 ? "已还原 \(n) 个文件" : "没有备份" }
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundStyle(kSub) }
            Spacer()
        }.padding(16).background(kGrayBg).navigationTitle("通话录音提示音")
    }
    func silence() -> String {
        Sys.grantTrees()
        guard FileManager.default.fileExists(atPath: dir + "/StartDisclosureWithTone.m4a") else {
            return "没找到提示音文件，这台机器可能没有通话录音"
        }
        // 生成 0.5 秒静音 m4a/caf 占位数据（AAC 静音帧不可靠时用最小静音 WAV 内容改名，
        // 系统读不出会跳过播放；已备份可还原）
        let silence = Self.silentCAF()
        var n = 0
        for f in files {
            let p = dir + "/" + f
            guard FileManager.default.fileExists(atPath: p) else { continue }
            Sys.backupOnce(name: "tone-" + f, path: p)
            if (try? silence.write(to: URL(fileURLWithPath: p))) != nil { n += 1 }
        }
        return n > 0 ? "已静音 \(n) 个文件，下次录音生效" : "写入失败"
    }
    static func silentCAF() -> Data {
        // 最小 CAF 头 + 静音 PCM (8000Hz 16bit 单声道 0.5s)
        var d = Data()
        func be32(_ v: UInt32) { var x = v.bigEndian; d.append(Data(bytes: &x, count: 4)) }
        func be64(_ v: UInt64) { var x = v.bigEndian; d.append(Data(bytes: &x, count: 8)) }
        func be16(_ v: UInt16) { var x = v.bigEndian; d.append(Data(bytes: &x, count: 2)) }
        d.append(Data("caff".utf8)); be16(1); be16(0)
        d.append(Data("desc".utf8)); be64(32)
        var rate = 8000.0; var bits = rate.bitPattern.bigEndian
        d.append(Data(bytes: &bits, count: 8))
        d.append(Data("lpcm".utf8)); be32(0); be32(2); be32(1); be32(16)
        d.append(Data("data".utf8)); be64(UInt64(4 + 8000))
        be32(0)
        d.append(Data(count: 8000))
        return d
    }
}
