import Foundation

// 系统文件工具：所有改系统文件的功能都走这里，改前自动备份到文档目录 SysBackups/<名字>，
// 一键还原 = 把备份拷回去。访问权靠 hotd0g (GPLv3, github.com/lostfnm/hotd0g)。
enum Sys {
    static let fm = FileManager.default
    static var docs: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var backupRoot: URL { docs.appendingPathComponent("SysBackups") }

    // 通道授权只做一次并缓存: 每个路径授权成功后不再重复走 hotd0g, 避免卡界面
    // 最近一次授权失败的真实阶段/错误, 给界面显示定位用
    private(set) static var lastError = ""
    private static var grantedPaths = Set<String>()
    private static var treesGranted = false
    private static let grantLock = NSLock()

    @discardableResult
    static func grant(_ path: String) -> Bool {
        grantLock.lock()
        let cached = grantedPaths.contains(path)
        grantLock.unlock()
        if cached { return true }
        let conn = hd_connect() as? [String: Any]
        var ok = false
        var errs: [String] = []
        if (conn?["ok"] as? Bool) != true {
            errs.append("connect: \(conn?["error"] ?? "?")")
        }
        let routes: [(String, (String) -> [String: Any]?)] = [
            ("photos", { hd_photos_grant($0) as? [String: Any] }),
            ("fid", { hd_fid_grant($0) as? [String: Any] }),
            ("direct", { hd_grant($0) as? [String: Any] }),
        ]
        for (name, fn) in routes {
            guard let r = fn(path) else { continue }
            if (r["ok"] as? Bool) == true { ok = true; break }
            let stage = r["stage"] ?? r["state"] ?? "?"
            let detail = r["error"] ?? r["detail"] ?? ""
            errs.append("\(name)[\(stage)] \(detail)")
        }
        if !ok { ok = fm.isReadableFile(atPath: path) }
        lastError = ok ? "" : errs.joined(separator: " | ")
        if ok {
            grantLock.lock(); grantedPaths.insert(path); grantLock.unlock()
        }
        return ok
    }

    static func grantTrees() {
        grantLock.lock()
        let done = treesGranted
        grantLock.unlock()
        guard !done else { return }
        for p in ["/private/var/mobile/Containers", "/private/var/mobile/Media", "/private/var/mobile/Library"] {
            _ = grant(p)
        }
        grantLock.lock(); treesGranted = true; grantLock.unlock()
    }

    // 重活(读/改系统文件)放后台线程, 结果回主线程, 界面不卡
    static func background<T>(_ work: @escaping () -> T, done: @escaping (T) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let r = work()
            DispatchQueue.main.async { done(r) }
        }
    }

    // 备份单个文件/目录（只备份第一次，保留原始版）
    static func backupOnce(name: String, path: String) {
        let dst = backupRoot.appendingPathComponent(name)
        guard !fm.fileExists(atPath: dst.path), fm.fileExists(atPath: path) else { return }
        try? fm.createDirectory(at: backupRoot, withIntermediateDirectories: true)
        try? fm.copyItem(atPath: path, toPath: dst.path)
        // 记住原路径，还原时用
        try? path.write(to: backupRoot.appendingPathComponent(name + ".path"),
                        atomically: true, encoding: .utf8)
    }

    static func hasBackup(name: String) -> Bool {
        fm.fileExists(atPath: backupRoot.appendingPathComponent(name).path)
    }

    @discardableResult
    static func restore(name: String) -> Bool {
        let src = backupRoot.appendingPathComponent(name)
        guard let path = try? String(contentsOf: backupRoot.appendingPathComponent(name + ".path"),
                                     encoding: .utf8) else { return false }
        _ = grant((path as NSString).deletingLastPathComponent)
        try? fm.removeItem(atPath: path)
        do { try fm.copyItem(atPath: src.path, toPath: path); return true } catch { return false }
    }

    // plist 读写（自动备份）
    static func readPlist(_ path: String) -> [String: Any]? {
        _ = grant((path as NSString).deletingLastPathComponent)
        guard let data = fm.contents(atPath: path) else { return nil }
        return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
    }

    @discardableResult
    static func writePlist(name: String, path: String, dict: [String: Any], binary: Bool = false) -> Bool {
        backupOnce(name: name, path: path)
        _ = grant((path as NSString).deletingLastPathComponent)
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: dict, format: binary ? .binary : .xml, options: 0) else { return false }
        do { try data.write(to: URL(fileURLWithPath: path)); return true } catch { return false }
    }

    // 改 plist 里几个键（嵌套用点分隔，如 "a.b.c"）
    @discardableResult
    static func setPlistKeys(name: String, path: String, keys: [String: Any?], binary: Bool = false) -> Bool {
        var dict = readPlist(path) ?? [:]
        for (k, v) in keys {
            let parts = k.split(separator: ".").map(String.init)
            dict = setNested(dict, parts, v)
        }
        return writePlist(name: name, path: path, dict: dict, binary: binary)
    }

    private static func setNested(_ dict: [String: Any], _ parts: [String], _ v: Any?) -> [String: Any] {
        var d = dict
        guard let first = parts.first else { return d }
        if parts.count == 1 {
            if let v = v { d[first] = v } else { d.removeValue(forKey: first) }
        } else {
            let sub = (d[first] as? [String: Any]) ?? [:]
            d[first] = setNested(sub, Array(parts.dropFirst()), v)
        }
        return d
    }

    static func listDir(_ path: String) -> [String] {
        _ = grant(path)
        return (try? fm.contentsOfDirectory(atPath: path)) ?? []
    }
}
