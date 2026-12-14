import SwiftUI
import AVFoundation

// 内置轻音乐: 代码合成音乐盒风格循环 (免版权、离线可播), 多首可切换, 默认开, 状态记住
struct MusicTrack {
    var name: String
    var bars: [[Double]]   // 每小节 [低音, 琶音音...] 频率 Hz
    var step: Double       // 每音秒数
    var bright: Double     // 谐波亮度
}

final class MusicPlayer: ObservableObject {
    static let shared = MusicPlayer()
    static let tracks: [MusicTrack] = [
        MusicTrack(name: "星空音乐盒", bars: [
            [130.81, 261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 392.00], // C
            [110.00, 220.00, 261.63, 329.63, 440.00, 329.63, 261.63, 329.63], // Am
            [87.31, 174.61, 220.00, 261.63, 349.23, 261.63, 220.00, 261.63],  // F
            [98.00, 196.00, 246.94, 293.66, 392.00, 293.66, 246.94, 293.66],  // G
        ], step: 0.5, bright: 0.35),
        MusicTrack(name: "午后微风", bars: [
            [87.31, 174.61, 220.00, 261.63, 349.23, 261.63, 220.00, 261.63],  // F
            [98.00, 196.00, 246.94, 293.66, 392.00, 293.66, 246.94, 293.66],  // G
            [82.41, 164.81, 196.00, 246.94, 329.63, 246.94, 196.00, 246.94],  // Em
            [110.00, 220.00, 261.63, 329.63, 440.00, 329.63, 261.63, 329.63], // Am
        ], step: 0.42, bright: 0.28),
        MusicTrack(name: "海边晚风", bars: [
            [73.42, 146.83, 220.00, 293.66, 440.00, 293.66, 220.00, 293.66],  // D
            [82.41, 164.81, 246.94, 329.63, 493.88, 329.63, 246.94, 329.63],  // Em
            [87.31, 174.61, 261.63, 349.23, 523.25, 349.23, 261.63, 349.23],  // F
            [98.00, 196.00, 293.66, 392.00, 587.33, 392.00, 293.66, 392.00],  // G
        ], step: 0.58, bright: 0.22),
        MusicTrack(name: "樱花小径", bars: [
            [110.00, 220.00, 277.18, 329.63, 440.00, 329.63, 277.18, 329.63], // A
            [92.50, 185.00, 233.08, 277.18, 370.00, 277.18, 233.08, 277.18],  // F#
            [98.00, 196.00, 246.94, 293.66, 392.00, 293.66, 246.94, 293.66],  // G
            [82.41, 164.81, 220.00, 277.18, 329.63, 277.18, 220.00, 277.18],  // E
        ], step: 0.46, bright: 0.42),
    ]
    @Published var isOn: Bool {
        didSet {
            UserDefaults.standard.set(isOn, forKey: "musicOn")
            if isOn { start() } else { stop() }
        }
    }
    @Published var trackIndex: Int {
        didSet { UserDefaults.standard.set(trackIndex, forKey: "musicTrack") }
    }
    var trackName: String { Self.tracks[trackIndex].name }
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private var attached = false
    private var buffers: [Int: AVAudioPCMBuffer] = [:]
    private var loading = false

    private init() {
        if UserDefaults.standard.object(forKey: "musicOn") == nil {
            isOn = true
        } else {
            isOn = UserDefaults.standard.bool(forKey: "musicOn")
        }
        let saved = UserDefaults.standard.integer(forKey: "musicTrack")
        trackIndex = (saved >= 0 && saved < Self.tracks.count) ? saved : 0
    }

    func autoStartIfNeeded() {
        if isOn { start() }
    }
    func togglePlay() { isOn.toggle() }
    func next() { switchTo((trackIndex + 1) % Self.tracks.count) }
    func prev() { switchTo((trackIndex + Self.tracks.count - 1) % Self.tracks.count) }
    func switchTo(_ i: Int) {
        trackIndex = i
        if isOn { start(restart: true) }
    }

    private func start(restart: Bool = false) {
        if !attached {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch { return }
            let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 0.5
            attached = true
        }
        if node.isPlaying && !restart { return }
        let idx = trackIndex
        if let buffer = buffers[idx] {
            play(buffer)
            return
        }
        guard !loading else { return }
        loading = true
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        let track = Self.tracks[idx]
        // 合成放后台, 合成完回主线程开播, 不卡界面
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let buffer = Self.makeLoop(track: track, format: format)
            DispatchQueue.main.async {
                guard let self else { return }
                self.loading = false
                guard let buffer else { return }
                self.buffers[idx] = buffer
                if self.isOn && self.trackIndex == idx { self.play(buffer) }
            }
        }
    }

    private func play(_ buffer: AVAudioPCMBuffer) {
        node.stop()
        do { try engine.start() } catch { return }
        node.scheduleBuffer(buffer, at: nil, options: .loops)
        node.play()
    }

    private func stop() {
        node.pause()
        engine.pause()
    }

    private static func makeLoop(track: MusicTrack, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sr = 44100.0
        let barSeconds = track.step * 8
        let seconds = barSeconds * Double(track.bars.count)
        let frames = AVAudioFrameCount(sr * seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let ch = buffer.floatChannelData else { return nil }
        buffer.frameLength = frames
        for (barIdx, bar) in track.bars.enumerated() {
            for (noteIdx, freq) in bar.enumerated() {
                let start = (Double(barIdx) * barSeconds + Double(noteIdx) * track.step) * sr
                let isBass = noteIdx == 0
                let dur = isBass ? barSeconds * 0.95 : track.step * 3.2
                let amp: Double = isBass ? 0.16 : 0.20
                let total = Int(dur * sr)
                for i in 0..<total {
                    let pos = Int(start) + i
                    if pos >= Int(frames) { break }
                    let t = Double(i) / sr
                    let env = exp(-t * (isBass ? 1.1 : 2.6))
                    var v = sin(2 * .pi * freq * t)
                    v += track.bright * sin(2 * .pi * freq * 2 * t)
                    v += track.bright * 0.35 * sin(2 * .pi * freq * 3 * t)
                    let sample = Float(v * amp * env)
                    ch[0][pos] += sample * (isBass ? 1.0 : 0.92)
                    ch[1][pos] += sample * (isBass ? 1.0 : 1.08)
                }
            }
        }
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
    @State private var showControls = false
    var body: some View {
        Button { showControls = true } label: {
            HStack(spacing: 5) {
                Image(systemName: music.isOn ? "music.note" : "music.note.slash")
                    .font(.system(size: 13, weight: .bold))
                Text(music.isOn ? music.trackName : "音乐关")
                    .font(.system(size: 13, weight: .bold)).lineLimit(1)
            }
            .foregroundStyle(music.isOn
                ? Color(red: 0.55, green: 0.35, blue: 0.85)
                : Color(red: 0.45, green: 0.45, blue: 0.48))
            .padding(.horizontal, 14).frame(height: 32)
            .background(.white.opacity(0.48), in: Capsule())
            .overlay(Capsule().stroke(
                LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.3)],
                               startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
            .shadow(color: Color(red: 0.71, green: 0.59, blue: 0.78).opacity(0.25), radius: 8, y: 3)
        }
        .buttonStyle(PressStyle())
        .onAppear { music.autoStartIfNeeded() }
        .sheet(isPresented: $showControls) { MusicControlsView() }
    }
}

struct MusicControlsView: View {
    @ObservedObject var music = MusicPlayer.shared
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 18) {
            Text("🎵 背景音乐").font(.system(size: 20, weight: .bold)).foregroundStyle(kInk)
            Text(music.isOn ? "正在播放" : "已暂停").font(.system(size: 13)).foregroundStyle(kSub)
            Text(music.trackName)
                .font(.custom("STXingkai", size: 36))
                .foregroundStyle(LinearGradient(colors: [Color(red: 0.93, green: 0.45, blue: 0.65),
                                                         Color(red: 0.58, green: 0.45, blue: 0.95)],
                                                startPoint: .leading, endPoint: .trailing))
            HStack(spacing: 28) {
                Button { music.prev() } label: {
                    Image(systemName: "backward.fill").font(.system(size: 26, weight: .bold))
                }
                Button { music.togglePlay() } label: {
                    Image(systemName: music.isOn ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 58))
                }
                Button { music.next() } label: {
                    Image(systemName: "forward.fill").font(.system(size: 26, weight: .bold))
                }
            }
            .foregroundStyle(Color(red: 0.85, green: 0.45, blue: 0.65))
            VStack(spacing: 0) {
                ForEach(Array(MusicPlayer.tracks.enumerated()), id: \.offset) { i, t in
                    Button {
                        music.switchTo(i)
                        if !music.isOn { music.isOn = true }
                    } label: {
                        HStack {
                            Text(t.name).font(.system(size: 16, weight: music.trackIndex == i ? .bold : .regular))
                                .foregroundStyle(kInk)
                            Spacer()
                            if music.trackIndex == i {
                                Image(systemName: music.isOn ? "speaker.wave.2.fill" : "pause.fill")
                                    .foregroundStyle(Color(red: 0.85, green: 0.45, blue: 0.65))
                            }
                        }
                        .padding(.horizontal, 18).frame(height: 48).contentShape(Rectangle())
                    }
                    if i < MusicPlayer.tracks.count - 1 { Divider().padding(.leading, 18) }
                }
            }
            .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
            SecondaryButton(title: "完成") { dismiss() }
            Spacer()
        }
        .padding(20)
        .background(WenYanBackground())
        .presentationDetents([.medium, .large])
    }
}
