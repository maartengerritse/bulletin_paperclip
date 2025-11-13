import SwiftUI

struct EnhancedFloatingPlayer: View {
    @ObservedObject var voiceService: VoiceService
    let bulletinData: BulletinData
    let selectedDate: Date
    @State private var isPlaying = false
    @State private var currentProgress: Double = 0.0
    @State private var totalDuration: Double = 165.0

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 0) {
                // Top bar with date tag
                HStack {
                    // Date tag
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.system(size: 11))
                        Text(dateLabel)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(red: 0.95, green: 0.95, blue: 0.95))
                    .cornerRadius(12)

                    Spacer()

                    // Duration
                    Text(formatTime(totalDuration))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)

                Divider()
                    .background(Color(red: 0.9, green: 0.9, blue: 0.9))

                // Main player section
                HStack(spacing: 16) {
                    // Play/Pause button
                    Button(action: handlePlayButton) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.2, green: 0.2, blue: 0.2))
                                .frame(width: 56, height: 56)

                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 24))
                                .foregroundColor(.white)
                        }
                    }

                    // Info and hosts
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Morning Bulletin")
                            .font(.system(size: 16, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                        // Speech bubbles with hosts
                        HStack(spacing: 8) {
                            // Host 1 speech bubble
                            HostSpeechBubble(
                                name: voiceService.host1Voice?.name ?? "Host 1",
                                isActive: isPlaying,
                                color: Color(red: 0.3, green: 0.5, blue: 0.8)
                            )

                            // Host 2 speech bubble
                            HostSpeechBubble(
                                name: voiceService.host2Voice?.name ?? "Host 2",
                                isActive: false,
                                color: Color(red: 0.4, green: 0.7, blue: 0.5)
                            )
                        }
                    }

                    Spacer()

                    // Audio visualization
                    if isPlaying {
                        AudioVisualization()
                            .frame(width: 50, height: 36)
                    } else {
                        Image(systemName: "waveform")
                            .font(.system(size: 28))
                            .foregroundColor(Color(red: 0.8, green: 0.8, blue: 0.8))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                // Progress section
                VStack(spacing: 8) {
                    // Draggable progress bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Background track
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(red: 0.92, green: 0.92, blue: 0.92))
                                .frame(height: 6)

                            // Progress track
                            RoundedRectangle(cornerRadius: 3)
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(red: 0.3, green: 0.5, blue: 0.8),
                                            Color(red: 0.2, green: 0.4, blue: 0.7)
                                        ]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geometry.size.width * CGFloat(currentProgress), height: 6)

                            // Draggable thumb
                            Circle()
                                .fill(Color.white)
                                .frame(width: 18, height: 18)
                                .shadow(color: Color.black.opacity(0.2), radius: 3, x: 0, y: 1)
                                .overlay(
                                    Circle()
                                        .stroke(Color(red: 0.3, green: 0.5, blue: 0.8), lineWidth: 2)
                                )
                                .offset(x: geometry.size.width * CGFloat(currentProgress) - 9)
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let newProgress = max(0, min(1, value.location.x / geometry.size.width))
                                            currentProgress = newProgress
                                        }
                                )
                        }
                    }
                    .frame(height: 18)

                    // Time labels
                    HStack {
                        Text(formatTime(currentProgress * totalDuration))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))

                        Spacer()

                        if isPlaying {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(Color.red)
                            }
                        }

                        Spacer()

                        Text("-\(formatTime(totalDuration - (currentProgress * totalDuration)))")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.12), radius: 24, x: 0, y: -8)
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .onReceive(Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()) { _ in
            if isPlaying && currentProgress < 1.0 {
                currentProgress += 0.1 / totalDuration
                if currentProgress >= 1.0 {
                    currentProgress = 1.0
                    isPlaying = false
                }
            }
        }
    }

    private var dateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDate) {
            return "Today"
        } else if calendar.isDateInYesterday(selectedDate) {
            return "Yesterday"
        } else if calendar.isDateInTomorrow(selectedDate) {
            return "Tomorrow"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: selectedDate)
        }
    }

    private func handlePlayButton() {
        if isPlaying {
            isPlaying = false
        } else {
            isPlaying = true
            if currentProgress >= 1.0 {
                currentProgress = 0.0
            }
            Task {
                await voiceService.generateBulletinAudio(from: bulletinData)
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Host Speech Bubble
struct HostSpeechBubble: View {
    let name: String
    let isActive: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            // Animated indicator
            ZStack {
                Circle()
                    .fill(isActive ? color : Color.gray.opacity(0.3))
                    .frame(width: 8, height: 8)

                if isActive {
                    Circle()
                        .stroke(color, lineWidth: 1.5)
                        .frame(width: 14, height: 14)
                        .opacity(0.6)
                        .scaleEffect(isActive ? 1.3 : 1.0)
                        .animation(
                            Animation.easeInOut(duration: 1.0)
                                .repeatForever(autoreverses: true),
                            value: isActive
                        )
                }
            }

            Text(name)
                .font(.system(size: 12, weight: isActive ? .semibold : .medium, design: .rounded))
                .foregroundColor(isActive ? color : Color(red: 0.5, green: 0.5, blue: 0.5))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isActive ? color.opacity(0.12) : Color(red: 0.96, green: 0.96, blue: 0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isActive ? color.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Audio Visualization
struct AudioVisualization: View {
    @State private var amplitudes: [CGFloat] = [0.3, 0.5, 0.7, 0.4, 0.6]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.3, green: 0.5, blue: 0.8),
                                Color(red: 0.2, green: 0.4, blue: 0.7)
                            ]),
                            startPoint: .bottom,
                            endPoint: .top
                        )
                    )
                    .frame(width: 4, height: max(6, 36 * amplitudes[index]))
                    .animation(
                        Animation.easeInOut(duration: 0.4)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.1),
                        value: amplitudes[index]
                    )
            }
        }
        .onAppear {
            animateWaves()
        }
    }

    private func animateWaves() {
        Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in
            withAnimation {
                for i in 0..<amplitudes.count {
                    amplitudes[i] = CGFloat.random(in: 0.3...0.95)
                }
            }
        }
    }
}
