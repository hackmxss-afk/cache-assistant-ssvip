import SwiftUI

// Liquid Glass 规范 (~/workspace/custom-skills/liquid-glass-ui/SKILL.md)
// 主色 #3291FF 正文 #1D1D1F 苹果灰 #EFEFF4 控件高 32/40/48 间隙>=8
// 按压弹簧 ω=16 ζ=0.6 -> response 0.39 damping 0.6
// 悬停 X ω=17 ζ=0.42 / Y ω=12 ζ=0.34
let kBlue = Color(red: 0x32/255, green: 0x91/255, blue: 1)
let kInk = Color(red: 0x1D/255, green: 0x1D/255, blue: 0x1F/255)
let kGrayBg = Color(red: 0xEF/255, green: 0xEF/255, blue: 0xF4/255)
let kSub = Color(red: 0x8A/255, green: 0x8A/255, blue: 0x8E/255)
let kPress = Animation.spring(response: 0.39, dampingFraction: 0.6)

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(kPress, value: configuration.isPressed)
    }
}

struct SSVIPBadge: View {
    @State private var shine = false
    var body: some View {
        Text("✦ 超级 SSVIP 专属版 ✦")
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(Color(red:0.54,green:0.43,blue:0.12))
            .padding(.horizontal, 14).frame(height: 32)
            .background(
                LinearGradient(colors: [Color(red:1,green:0.985,blue:0.92),
                                        Color(red:1,green:0.88,blue:0.59),
                                        Color(red:1,green:0.985,blue:0.92)],
                               startPoint: shine ? .trailing : .leading,
                               endPoint: shine ? .leading : .trailing),
                in: Capsule())
            .overlay(Capsule().stroke(Color(red:0.83,green:0.69,blue:0.22).opacity(0.55), lineWidth: 1))
            .onAppear { withAnimation(.linear(duration: 4).repeatForever(autoreverses: true)) { shine = true } }
    }
}

// 燕宝宝专属背景: 奶白→淡粉→淡蓝, 粉蓝金光晕缓慢流动, 超大淡水印
struct WenYanBackground: View {
    @ObservedObject var tm = ThemeManager.shared
    @State private var drift = false
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red:0.992,green:0.969,blue:0.980),
                                    Color(red:0.953,green:0.965,blue:0.992),
                                    Color(red:1,green:0.976,blue:0.941)],
                           startPoint: .top, endPoint: .bottom)
            Circle().fill(tm.theme.glow[0].opacity(0.50))
                .frame(width: 340, height: 340).blur(radius: 70)
                .offset(x: drift ? -90 : -140, y: drift ? -260 : -320)
            Circle().fill(tm.theme.glow[1].opacity(0.50))
                .frame(width: 360, height: 360).blur(radius: 75)
                .offset(x: drift ? 110 : 160, y: drift ? -140 : -200)
            Circle().fill(tm.theme.glow[2].opacity(0.45))
                .frame(width: 380, height: 380).blur(radius: 80)
                .offset(x: drift ? 40 : -20, y: drift ? 340 : 400)
            Text("燕宝宝")
                .font(.system(size: 110, weight: .heavy))
                .foregroundStyle(Color(red:0.75,green:0.55,blue:0.71).opacity(0.10))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .offset(x: 14, y: 90)
        }
        .ignoresSafeArea()
        .onAppear { withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drift = true } }
    }
}

struct GroupCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(.white.opacity(0.60), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
            .shadow(color: Color(red:0.71,green:0.59,blue:0.78).opacity(0.12), radius: 10, y: 3)
    }
}

struct FeatureRow: View {
    var icon: String        // Assets 里的真实 App 图标名
    var title: String
    var subtitle: String? = nil
    var body: some View {
        HStack(spacing: 14) {
            Image(icon).resizable().scaledToFill()
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 16, weight: .medium)).foregroundStyle(kInk)
                if let s = subtitle { Text(s).font(.system(size: 12.5)).foregroundStyle(kSub) }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(red:0.78,green:0.78,blue:0.80))
        }
        .padding(.horizontal, 16).frame(minHeight: 60)
        .contentShape(Rectangle())
    }
}

struct SectionTitle: View {
    var text: String
    var body: some View {
        Text(text).font(.system(size: 13, weight: .semibold)).foregroundStyle(kSub)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8).padding(.top, 18).padding(.bottom, 8)
    }
}

struct PrimaryButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(height: 48)
                .background(kBlue, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(PressStyle())
    }
}

struct SecondaryButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(kBlue)
                .frame(maxWidth: .infinity).frame(height: 40)
                .background(kBlue.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(PressStyle())
    }
}

// 透明玻璃卡: 毛玻璃材质 + 半透明色调 + 边缘高光, 背景透过来
extension View {
    func glassCard(corner: CGFloat = 22, tint: [Color]) -> some View {
        self
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: corner).fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: corner).fill(
                        LinearGradient(colors: tint, startPoint: .topLeading, endPoint: .bottomTrailing))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: corner).stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.65)],
                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
            .shadow(color: Color(red: 0.71, green: 0.59, blue: 0.78).opacity(0.20), radius: 14, y: 6)
    }
}
