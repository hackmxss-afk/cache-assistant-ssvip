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
    var body: some View {
        Text("👑 文燕专属超级 SSVIP 版 👑")
            .font(.system(size: 15, weight: .heavy))
            .tracking(1)
            .foregroundStyle(LinearGradient(colors: [Color(red:1,green:0.84,blue:0), Color(red:1,green:0.95,blue:0.6)],
                                            startPoint: .leading, endPoint: .trailing))
            .padding(.horizontal, 16).frame(height: 40)
            .background(LinearGradient(colors: [Color(red:0.10,green:0.10,blue:0.18),
                                                 Color(red:0.23,green:0.16,blue:0.35),
                                                 Color(red:0.72,green:0.53,blue:0.04)],
                                        startPoint: .leading, endPoint: .trailing),
                        in: Capsule())
            .overlay(Capsule().stroke(Color(red:1,green:0.84,blue:0).opacity(0.6), lineWidth: 1))
            .shadow(color: Color(red:0.23,green:0.16,blue:0.35).opacity(0.45), radius: 12, y: 5)
    }
}

struct GroupCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(.white, in: RoundedRectangle(cornerRadius: 22))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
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
