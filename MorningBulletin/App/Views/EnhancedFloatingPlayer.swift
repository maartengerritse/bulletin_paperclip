import SwiftUI

struct EnhancedFloatingPlayer: View {
    @ObservedObject var voiceService: VoiceService
    @ObservedObject var userSettings: UserSettings
    let bulletinData: BulletinData
    let selectedDate: Date
    @State private var isPlaying = false
    @State private var currentTime: Double = 34 // Placeholder
    @State private var totalTime: Double = 168 // Placeholder (2:48 total)

    var body: some View {
        VStack {
            Spacer()

            // Main player card with new design
            VStack(spacing: 12) {
                // Top row: Title and Play button
                HStack(spacing: 16) {
                    // Left section: Title and hosts
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Today's Bulletin")
                            .font(.system(size: 17, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))

                        HStack(spacing: 8) {
                            // Host 1 with green dot
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 6, height: 6)
                                Text(voiceService.host1Voice?.name ?? "Emma")
                                    .font(.system(size: 13, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                            }

                            Circle()
                                .fill(Color(red: 0.4, green: 0.4, blue: 0.4))
                                .frame(width: 3, height: 3)

                            // Host 2 with green dot
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 6, height: 6)
                                Text(voiceService.host2Voice?.name ?? "James")
                                    .font(.system(size: 13, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                            }
                        }
                    }

                    Spacer()

                    // Play/Pause button (circular, orange FF4800)
                    Button(action: handlePlayButton) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 1.0, green: 0.282, blue: 0.0))
                                .frame(width: 56, height: 56)

                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(.white)
                                .offset(x: isPlaying ? 0 : 2)
                        }
                    }
                    .disabled(voiceService.isGeneratingAudio)
                }

                // Waveform visualization (scrubbable)
                WaveformView(
                    isPlaying: isPlaying,
                    progress: $currentTime,
                    totalTime: totalTime
                )
                .frame(height: 50)

                // Time indicators with monospaced font
                HStack {
                    Text(formatTime(currentTime))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                    Spacer()

                    Text("-\(formatTime(totalTime - currentTime))")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(
                ZStack {
                    // Base blur effect that blurs content behind
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.regularMaterial)

                    // Tint with user's preferred background color
                    RoundedRectangle(cornerRadius: 20)
                        .fill(userSettings.backgroundColor.color.opacity(0.2))

                    // Border stroke
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.95), lineWidth: 1.5)
                }
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .onReceive(Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()) { _ in
            if isPlaying && currentTime < totalTime {
                currentTime += 0.1
                if currentTime >= totalTime {
                    currentTime = totalTime
                    isPlaying = false
                }
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", minutes, secs)
    }

    private func handlePlayButton() {
        if voiceService.isGeneratingAudio {
            return
        }

        // Haptic feedback
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        if isPlaying {
            isPlaying = false
        } else {
            isPlaying = true
            if currentTime >= totalTime {
                currentTime = 0
            }
            Task {
                await voiceService.generateBulletinAudio(from: bulletinData)
            }
        }
    }
}

// MARK: - Waveform View
struct WaveformView: View {
    let isPlaying: Bool
    @Binding var progress: Double
    let totalTime: Double

    // Static waveform heights - never changes
    private static let staticWaveformBars: [Double] = {
        var bars: [Double] = []
        let seed: UInt64 = 12345 // Fixed seed for consistent pattern
        var generator = SeededRandomNumberGenerator(seed: seed)
        for _ in 0..<60 {
            bars.append(Double.random(in: 0.2...1.0, using: &generator))
        }
        return bars
    }()

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Waveform bars
                HStack(spacing: 2) {
                    ForEach(0..<Self.staticWaveformBars.count, id: \.self) { index in
                        let barProgress = Double(index) / Double(Self.staticWaveformBars.count)
                        let isBeforeProgress = barProgress <= (progress / totalTime)

                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(isBeforeProgress ?
                                  Color(red: 1.0, green: 0.282, blue: 0.0) :
                                  Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.2))
                            .frame(
                                width: max(2, (geometry.size.width - CGFloat(Self.staticWaveformBars.count) * 2) / CGFloat(Self.staticWaveformBars.count)),
                                height: geometry.size.height * Self.staticWaveformBars[index]
                            )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let newProgress = max(0, min(totalTime, (value.location.x / geometry.size.width) * totalTime))
                        progress = newProgress
                    }
                    .onEnded { _ in
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                    }
            )
        }
    }
}

// MARK: - Seeded Random Number Generator
struct SeededRandomNumberGenerator: RandomNumberGenerator {
    private var state: UInt64
    
    init(seed: UInt64) {
        state = seed
    }
    
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
