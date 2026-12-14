import SwiftUI
import AVFoundation

// 内置轻音乐: 代码合成音乐盒风格循环 (免版权、离线可播), 默认开, 状态记住
final class MusicPlayer: ObservableObject {
    static let shared = MusicPlayer()
    @Published var isOn: Bool {
        didSet {
            UserDefaults.standard.set(isOn, forKey: "musicOn")
            if isOn { start() } else { stop() }
        }
    }
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private var started = false

    private init() {
        if UserDefaults.standard.object(forKey: "musicOn") == nil {
            isOn = true
        } else {
            isOn = UserDefaults.standard.bool(forKey: "musicOn")
        }
    }

    func autoStartIfNeeded() {
        if isOn { start() }
    }

    private func start() {
        guard !started else {
            if !engine.isRunning { try? engine.start() }
            if !node.isPlaying { node.play() }
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { return }
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.5
        guard let buffer = Self.makeLoop(format: format) else { return }
        do { try engine.start() } catch { return }
        node.scheduleBuffer(buffer, at: nil, options: .loops)
        node.play()
        started = true
    }

    private func stop() {
        node.pause()
        engine.pause()
    }

    // C–Am–F–G 和弦琶音 + 柔和低音, 16 秒无缝循环
    private static func makeLoop(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sr = 44100.0
        let seconds = 16.0
        let frames = AVAudioFrameCount(sr * seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let ch = buffer.floatChannelData else { return nil }
        buffer.frameLength = frames
        // 每小节 4 秒: [低音, 琶音音...] 频率 Hz
        let bars: [[Double]] = [
            [130.81, 261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 392.00], // C
            [110.00, 220.00, 261.63, 329.63, 440.00, 329.63, 261.63, 329.63], // Am
            [87.31, 174.61, 220.00, 261.63, 349.23, 261.63, 220.00, 261.63],  // F
            [98.00, 196.00, 246.94, 293.66, 392.00, 293.66, 246.94, 293.66],  // G
        ]
        let step = 0.5 // 每音 0.5 秒
        for (barIdx, bar) in bars.enumerated() {
            for (noteIdx, freq) in bar.enumerated() {
                let start = (Double(barIdx) * 4 + Double(noteIdx) * step) * sr
                let isBass = noteIdx == 0
                let dur = isBass ? 3.8 : 1.6
                let amp: Double = isBass ? 0.16 : 0.20
                let total = Int(dur * sr)
                for i in 0..<total {
                    let pos = Int(start) + i
                    if pos >= Int(frames) { break }
                    let t = Double(i) / sr
                    let env = exp(-t * (isBass ? 1.1 : 2.6))
                    var v = sin(2 * .pi * freq * t)
                    v += 0.35 * sin(2 * .pi * freq * 2 * t)
                    v += 0.12 * sin(2 * .pi * freq * 3 * t)
                    let sample = Float(v * amp * env)
                    ch[0][pos] += sample * (isBass ? 1.0 : 0.92)
                    ch[1][pos] += sample * (isBass ? 1.0 : 1.08)
                }
            }
        }
        // 首尾淡入淡出防爆音/断点
        let fade = Int(0.05 * sr)
        for i in 0..<fade {
            let g = Float(i) / Float(fade)
            ch[0][i] *= g; ch[1][i] *= g
            let j = Int(frames) - 1 - i
            ch[0][j] *= g; ch[1][j] *= g
        }
        return buffer
    }
}

struct MusicToggleButton: View {
    @ObservedObject var music = MusicPlayer.shared
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.39, dampingFraction: 0.6)) {
                music.isOn.toggle()
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: music.isOn ? "music.note" : "music.note.slash")
                    .font(.system(size: 13, weight: .bold))
                Text(music.isOn ? "音乐开" : "音乐关")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(music.isOn
                ? Color(red: 0.55, green: 0.35, blue: 0.85)
                : Color(red: 0.45, green: 0.45, blue: 0.48))
            .padding(.horizontal, 14).frame(height: 32)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.3)],
                               startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
            .shadow(color: Color(red: 0.71, green: 0.59, blue: 0.78).opacity(0.25), radius: 8, y: 3)
        }
        .buttonStyle(PressStyle())
        .onAppear { music.autoStartIfNeeded() }
    }
}
