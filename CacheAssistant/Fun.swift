import SwiftUI
import AVFoundation
import CoreMotion
import Photos

// MARK: - 主题换装 粉/紫/蓝/金
enum AppTheme: String, CaseIterable {
    case pink, purple, blue, gold
    var label: String {
        switch self {
        case .pink: return "粉"
        case .purple: return "紫"
        case .blue: return "蓝"
        case .gold: return "金"
        }
    }
    var glow: [Color] {
        switch self {
        case .pink:
            return [Color(red: 1, green: 0.72, blue: 0.84), Color(red: 0.66, green: 0.79, blue: 1), Color(red: 1, green: 0.88, blue: 0.66)]
        case .purple:
            return [Color(red: 0.78, green: 0.62, blue: 1), Color(red: 0.95, green: 0.65, blue: 0.95), Color(red: 0.62, green: 0.72, blue: 1)]
        case .blue:
            return [Color(red: 0.55, green: 0.78, blue: 1), Color(red: 0.62, green: 0.95, blue: 0.92), Color(red: 0.85, green: 0.75, blue: 1)]
        case .gold:
            return [Color(red: 1, green: 0.85, blue: 0.55), Color(red: 1, green: 0.72, blue: 0.62), Color(red: 0.98, green: 0.92, blue: 0.70)]
        }
    }
    var nameGradient: [Color] {
        switch self {
        case .pink:
            return [Color(red: 0.93, green: 0.45, blue: 0.65), Color(red: 0.58, green: 0.45, blue: 0.95)]
        case .purple:
            return [Color(red: 0.62, green: 0.38, blue: 0.95), Color(red: 0.90, green: 0.45, blue: 0.85)]
        case .blue:
            return [Color(red: 0.20, green: 0.55, blue: 0.95), Color(red: 0.25, green: 0.80, blue: 0.85)]
        case .gold:
            return [Color(red: 0.85, green: 0.62, blue: 0.15), Color(red: 0.95, green: 0.55, blue: 0.30)]
        }
    }
    var dot: Color { nameGradient[0] }
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    @Published var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "appTheme") }
    }
    private init() {
        theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: "appTheme") ?? "pink") ?? .pink
    }
}

struct ThemePicker: View {
    @ObservedObject var tm = ThemeManager.shared
    var body: some View {
        HStack(spacing: 8) {
            Text("主题").font(.system(size: 13, weight: .bold)).foregroundStyle(kSub)
            ForEach(AppTheme.allCases, id: \.self) { t in
                Button {
                    withAnimation(.spring(response: 0.39, dampingFraction: 0.6)) { tm.theme = t }
                } label: {
                    Circle().fill(LinearGradient(colors: t.nameGradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().stroke(.white, lineWidth: tm.theme == t ? 3 : 1.5))
                        .shadow(color: t.dot.opacity(0.45), radius: tm.theme == t ? 7 : 3, y: 2)
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.horizontal, 14).frame(height: 40)
        .background(.white.opacity(0.48), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 1.2))
    }
}

// MARK: - 点屏幕爱心雨
struct Heart: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var drift: CGFloat
    var emoji: String
    var born = Date()
}

final class HeartRain: ObservableObject {
    @Published var hearts: [Heart] = []
    private var lastSpawn = Date.distantPast
    func spawn(at p: CGPoint) {
        let now = Date()
        guard now.timeIntervalSince(lastSpawn) > 0.28 else { return }
        lastSpawn = now
        let emojis = ["💗", "💖", "💕", "🌸", "✨"]
        for _ in 0..<2 {
            hearts.append(Heart(x: p.x + CGFloat.random(in: -26...26),
                                y: p.y + CGFloat.random(in: -10...10),
                                size: CGFloat.random(in: 18...34),
                                drift: CGFloat.random(in: -50...50),
                                emoji: emojis.randomElement()!))
        }
        if hearts.count > 24 { hearts.removeFirst(hearts.count - 24) }
        let ids = Set(hearts.map(\.id))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            self?.hearts.removeAll { ids.contains($0.id) && Date().timeIntervalSince($0.born) > 1.7 }
        }
    }
}

struct HeartRainView: View {
    @ObservedObject var rain: HeartRain
    var body: some View {
        GeometryReader { _ in
            ZStack {
                ForEach(rain.hearts) { h in
                    HeartView(heart: h)
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

struct HeartView: View {
    let heart: Heart
    @State private var rise = false
    var body: some View {
        Text(heart.emoji)
            .font(.system(size: heart.size))
            .position(x: heart.x + (rise ? heart.drift : 0),
                      y: heart.y - (rise ? 170 : 0))
            .opacity(rise ? 0 : 1)
            .scaleEffect(rise ? 1.25 : 0.6)
            .onAppear {
                withAnimation(.easeOut(duration: 1.7)) { rise = true }
            }
    }
}

// MARK: - 摇一摇烟花
final class ShakeDetector: ObservableObject {
    @Published var fireworks = false
    private let motion = CMMotionManager()
    private var lastShake = Date.distantPast
    func start() {
        guard motion.isAccelerometerAvailable, !motion.isAccelerometerActive else { return }
        motion.accelerometerUpdateInterval = 0.08
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let a = data?.acceleration else { return }
            let g = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
            if g > 2.4, Date().timeIntervalSince(self.lastShake) > 3.5 {
                self.lastShake = Date()
                withAnimation(.easeIn(duration: 0.25)) { self.fireworks = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
                    withAnimation(.easeOut(duration: 0.6)) { self.fireworks = false }
                }
            }
        }
    }
}

struct FireworksView: View {
    @State private var burst = false
    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            ForEach(0..<70, id: \.self) { i in
                let angle = Double(i) * 2.39996
                let dist = CGFloat(60 + (i * 37) % 260)
                let colors: [Color] = [.pink, .yellow, .cyan, .purple, .orange, .green]
                Circle().fill(colors[i % colors.count])
                    .frame(width: CGFloat(5 + i % 6), height: CGFloat(5 + i % 6))
                    .offset(x: burst ? cos(angle) * dist : 0,
                            y: burst ? sin(angle) * dist - 60 : 40)
                    .opacity(burst ? 0 : 1)
            }
            VStack(spacing: 10) {
                Text("🎆").font(.system(size: 54))
                Text("燕宝宝").font(.custom("STXingkai", size: 64))
                    .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.75, blue: 0.85),
                                                             Color(red: 1, green: 0.88, blue: 0.55)],
                                                    startPoint: .leading, endPoint: .trailing))
                Text("✦ 超级 SSVIP 专属版 ✦")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(red: 1, green: 0.88, blue: 0.55))
            }
            .scaleEffect(burst ? 1 : 0.6)
            .opacity(burst ? 1 : 0)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 2.6)) { burst = true }
        }
    }
}

// MARK: - 开机专属语音
final class VoiceGreeter: ObservableObject {
    static let shared = VoiceGreeter()
    @Published var isOn: Bool {
        didSet { UserDefaults.standard.set(isOn, forKey: "voiceOn") }
    }
    private let synth = AVSpeechSynthesizer()
    private var greeted = false
    private init() {
        if UserDefaults.standard.object(forKey: "voiceOn") == nil {
            isOn = true
        } else {
            isOn = UserDefaults.standard.bool(forKey: "voiceOn")
        }
    }
    func greetOnce() {
        guard isOn, !greeted else { return }
        greeted = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) { [weak self] in
            guard let self, self.isOn else { return }
            let u = AVSpeechUtterance(string: "燕宝宝，欢迎回来")
            u.voice = AVSpeechSynthesisVoice(language: "zh-CN")
            u.rate = 0.46
            u.pitchMultiplier = 1.08
            self.synth.speak(u)
        }
    }
}

struct VoiceToggleButton: View {
    @ObservedObject var voice = VoiceGreeter.shared
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.39, dampingFraction: 0.6)) { voice.isOn.toggle() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: voice.isOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: 13, weight: .bold))
                Text(voice.isOn ? "语音开" : "语音关")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(voice.isOn
                ? Color(red: 0.85, green: 0.45, blue: 0.60)
                : Color(red: 0.45, green: 0.45, blue: 0.48))
            .padding(.horizontal, 14).frame(height: 32)
            .background(.white.opacity(0.48), in: Capsule())
            .overlay(Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.3)],
                               startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
            .shadow(color: Color(red: 0.71, green: 0.59, blue: 0.78).opacity(0.25), radius: 8, y: 3)
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - 锁屏壁纸生成
enum WallpaperMaker {
    static func make(theme: AppTheme) -> UIImage {
        let size = CGSize(width: 1170, height: 2532)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let c = ctx.cgContext
            let colors = theme.glow.map { UIColor($0).cgColor }
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [UIColor(red: 0.99, green: 0.97, blue: 0.98, alpha: 1).cgColor,
                                           colors[0].copy(alpha: 0.55)!,
                                           colors[1].copy(alpha: 0.55)!,
                                           UIColor(red: 1, green: 0.98, blue: 0.94, alpha: 1).cgColor] as CFArray,
                                  locations: [0, 0.38, 0.68, 1])!
            c.drawLinearGradient(grad, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            // 光晕
            for (i, col) in colors.enumerated() {
                let center = CGPoint(x: size.width * [0.22, 0.82, 0.5][i],
                                     y: size.height * [0.20, 0.42, 0.82][i])
                let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                   colors: [col.copy(alpha: 0.55)!, col.copy(alpha: 0)!] as CFArray,
                                   locations: [0, 1])!
                c.drawRadialGradient(g, startCenter: center, startRadius: 0,
                                     endCenter: center, endRadius: 520, options: [])
            }
            func drawCentered(_ text: String, font: UIFont, color: UIColor, y: CGFloat) {
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let s = (text as NSString).size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: (size.width - s.width) / 2, y: y), withAttributes: attrs)
            }
            drawCentered("👑", font: .systemFont(ofSize: 300), color: .black, y: size.height * 0.34)
            let nameFont = UIFont(name: "STXingkai", size: 300) ?? .boldSystemFont(ofSize: 280)
            drawCentered("燕宝宝", font: nameFont,
                         color: UIColor(theme.nameGradient[0]), y: size.height * 0.50)
            drawCentered("✦ 超级 SSVIP 专属版 ✦", font: .boldSystemFont(ofSize: 62),
                         color: UIColor(red: 0.54, green: 0.43, blue: 0.12, alpha: 1), y: size.height * 0.635)
            drawCentered("燕宝工具箱", font: .systemFont(ofSize: 54),
                         color: UIColor(red: 0.60, green: 0.54, blue: 0.65, alpha: 1), y: size.height * 0.685)
        }
    }

    static func save(theme: AppTheme, completion: @escaping (Bool) -> Void) {
        // 壁纸生成(1170x2532 绘制)放后台, 不卡界面
        DispatchQueue.global(qos: .userInitiated).async {
            let image = make(theme: theme)
            saveImage(image, completion: completion)
        }
    }
    private static func saveImage(_ image: UIImage, completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { ok, _ in
                DispatchQueue.main.async { completion(ok) }
            }
        }
    }
}

struct WallpaperButton: View {
    @ObservedObject var tm = ThemeManager.shared
    @State private var saved: Bool?
    var body: some View {
        Button {
            WallpaperMaker.save(theme: tm.theme) { ok in
                withAnimation { saved = ok }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { saved = nil }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: saved == true ? "checkmark.circle.fill" : "photo.on.rectangle.angled")
                    .font(.system(size: 13, weight: .bold))
                Text(saved == true ? "已存相册" : saved == false ? "没存上·查权限" : "专属壁纸")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(Color(red: 0.45, green: 0.55, blue: 0.85))
            .padding(.horizontal, 14).frame(height: 40)
            .background(.white.opacity(0.48), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 1.2))
            .shadow(color: Color(red: 0.71, green: 0.59, blue: 0.78).opacity(0.25), radius: 8, y: 3)
        }
        .buttonStyle(PressStyle())
    }
}
