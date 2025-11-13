import SwiftUI

struct ImprovedFloatingPlayer: View {
    @ObservedObject var voiceService: VoiceService
    let bulletinData: BulletinData
    @State private var isPlaying = false
    @State private var currentProgress: Double = 0.0 // 0.0 to 1.0
    @State private var totalDuration: Double = 165.0 // 2:45 in seconds

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 12) {
                // Top section: Play button, info, and audio visualization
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
                    .disabled(voiceService.isGeneratingAudio)

                    // Info section
                    VStack(alignment: .leading, spacing: 6) {
                        Text(isPlaying ? "Playing Your Bulletin" : "Morning Bulletin")
                            .font(.system(size: 16, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                        HStack(spacing: 8) {
                            if voiceService.isGeneratingAudio {
                                ProgressView()
                                    .scaleEffect(0.7)
                                Text("Generating...")
                                    .font(.system(size: 13, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                            } else {
                                // Host indicators
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(isPlaying ? Color.green : Color.gray.opacity(0.3))
                                        .frame(width: 6, height: 6)
                                    Text(voiceService.host1Voice?.name ?? "Host 1")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                                }
                                Text("&")
                                    .font(.system(size: 12))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(width: 6, height: 6)
                                    Text(voiceService.host2Voice?.name ?? "Host 2")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                                }
                            }
                        }
                    }

                    Spacer()

                    // Audio visualization
                    if isPlaying {
                        AudioVisualization()
                            .frame(width: 60, height: 40)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Progress bar with time labels
                VStack(spacing: 8) {
                    // Draggable progress bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Background track
                            Rectangle()
                                .fill(Color(red: 0.9, green: 0.9, blue: 0.9))
                                .frame(height: 4)
                                .cornerRadius(2)

                            // Progress track
                            Rectangle()
                                .fill(Color(red: 0.3, green: 0.3, blue: 0.3))
                                .frame(width: geometry.size.width * CGFloat(currentProgress), height: 4)
                                .cornerRadius(2)

                            // Draggable thumb
                            Circle()
                                .fill(Color(red: 0.2, green: 0.2, blue: 0.2))
                                .frame(width: 16, height: 16)
                                .offset(x: geometry.size.width * CGFloat(currentProgress) - 8)
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let newProgress = max(0, min(1, value.location.x / geometry.size.width))
                                            currentProgress = newProgress
                                        }
                                )
                        }
                    }
                    .frame(height: 16)

                    // Time labels
                    HStack {
                        Text(formatTime(currentProgress * totalDuration))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        Spacer()

                        Text(formatTime(totalDuration))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.15), radius: 20, x: 0, y: -8)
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

    private func handlePlayButton() {
        if voiceService.isGeneratingAudio {
            return
        }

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

// Note: AudioVisualization moved to EnhancedFloatingPlayer.swift
