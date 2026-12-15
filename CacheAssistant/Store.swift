import Foundation

struct AppInfo: Identifiable {
    var id: String { path }
    var name: String; var bundleID: String; var path: String; var cacheBytes: Int64
    var cacheText: String { Store.fmt(cacheBytes) }
}

@MainActor final class Store: ObservableObject {
    @Published var apps: [AppInfo] = []
    @Published var busy = false
    @Published var message = ""
    @Published var freedText = ""
    @Published var scanned = false
    var total: Int64 { apps.reduce(0) { $0 + $1.cacheBytes } }
    var totalText: String { Self.fmt(total) }
    nonisolated static func fmt(_ b: Int64) -> String {
        if b < 1024 { return "\(b) B" }
        if b < 1024 * 1024 { return String(format: "%.0f KB", Double(b) / 1024) }
        if b < 1024 * 1024 * 1024 { return String(format: "%.1f MB", Double(b) / 1048576) }
        return String(format: "%.2f GB", Double(b) / 1073741824)
    }
    var ratio: Double { min(1, Double(total) / 20_000_000_000) }
    let root = "/private/var/mobile/Containers/Data/Application"
    let fm = FileManager.default

    // hotd0g: 拿其他 App 容器的访问权 (GPLv3, github.com/lostfnm/hotd0g)
    var grantError = ""
    func grant() -> Bool {
        var errs: [String] = []
        let conn = hd_connect() as? [String: Any]
        if (conn?["ok"] as? Bool) != true { errs.append("connect: \(conn?["error"] ?? "?")") }
        let routes: [(String, (String) -> [String: Any]?)] = [
            ("photos", { hd_photos_grant($0) as? [String: Any] }),
            ("fid", { hd_fid_grant($0) as? [String: Any] }),
            ("direct", { hd_grant($0) as? [String: Any] }),
        ]
        for (name, fn) in routes {
            guard let r = fn(root) else { continue }
            if (r["ok"] as? Bool) == true { grantError = ""; return true }
            let stage = r["stage"] ?? r["state"] ?? "?"
            let detail = r["error"] ?? r["detail"] ?? ""
            errs.append("\(name)[\(stage)] \(detail)")
        }
        if fm.isReadableFile(atPath: root) { grantError = ""; return true }
        grantError = errs.joined(separator: " | ")
        return false
    }

    func scan() {
        busy = true; message = ""
        Task.detached { [root] in
            let ok = await self.grant()
            var list: [AppInfo] = []
            if ok, let dirs = try? FileManager.default.contentsOfDirectory(atPath: root) {
                for d in dirs {
                    let p = root + "/" + d
                    var bundle = d, name = d
                    let meta = p + "/.com.apple.mobile_container_manager.metadata.plist"
                    if let data = FileManager.default.contents(atPath: meta),
                       let obj = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                       let bid = obj["MCMMetadataIdentifier"] as? String {
                        bundle = bid; name = Self.friendly(bid)
                    }
                    let cache = Self.size(p + "/Library/Caches") + Self.size(p + "/tmp")
                    list.append(AppInfo(name: name, bundleID: bundle, path: p, cacheBytes: cache))
                }
            }
            let sorted = list.sorted { $0.cacheBytes > $1.cacheBytes }
            await MainActor.run {
                self.apps = sorted; self.busy = false; self.scanned = ok
                self.message = ok ? "扫描完成，共 \(sorted.count) 个 App"
                    : "通道没通。失败详情：\(self.grantError.isEmpty ? Sys.lastError : self.grantError)"
            }
        }
    }

    func clean() {  // 只删缓存目录
        busy = true
        Task.detached {
            var freed: Int64 = 0
            for app in await self.apps {
                for sub in ["/Library/Caches", "/tmp"] {
                    let p = app.path + sub
                    freed += Self.size(p)
                    if let items = try? FileManager.default.contentsOfDirectory(atPath: p) {
                        for it in items { try? FileManager.default.removeItem(atPath: p + "/" + it) }
                    }
                }
            }
            await MainActor.run {
                self.busy = false; self.apps = []; self.scanned = false
                self.freedText = Self.fmt(freed)
                self.message = "清理完成，释放 " + self.freedText
            }
        }
    }

    nonisolated static func size(_ path: String) -> Int64 {
        var total: Int64 = 0
        guard let en = FileManager.default.enumerator(atPath: path) else { return 0 }
        for case let f as String in en {
            let a = try? FileManager.default.attributesOfItem(atPath: path + "/" + f)
            total += (a?[.size] as? NSNumber)?.int64Value ?? 0
        }
        return total
    }
    nonisolated static func friendly(_ bid: String) -> String {
        ["com.tencent.xin": "微信", "com.ss.iphone.ugc.Aweme": "抖音",
         "com.meituan.imeituan": "美团", "com.sankuai.meituan.takeoutnew": "美团外卖",
         "com.taobao.taobao4iphone": "淘宝", "com.alipay.iphoneclient": "支付宝",
         "com.tencent.mqq": "QQ", "com.jingdong.app.iphone": "京东",
         "com.xunmeng.pinduoduo": "拼多多", "com.netease.cloudmusic": "网易云音乐",
         "tv.danmaku.bilianime": "哔哩哔哩", "com.autonavi.amap": "高德地图",
         "com.baidu.map": "百度地图", "com.apple.mobilesafari": "Safari",
         "com.apple.MobileSMS": "信息", "com.apple.mobileslideshow": "照片",
         "com.apple.camera": "相机", "com.apple.AppStore": "App Store"][bid]
            ?? (bid.split(separator: ".").last.map(String.init) ?? bid)
    }
}
