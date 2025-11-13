import SwiftUI

struct FloatingAudioPlayer: View {
    @ObservedObject var voiceService: VoiceService
    let bulletinData: BulletinData
    @State private var isPlaying = false
    @State private var isExpanded = false

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 0) {
                // Main player card
                HStack(spacing: 12) {
                    // Play/Pause button
                    Button(action: handlePlayButton) {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    }
                    .disabled(voiceService.isGeneratingAudio)

                    // Info section
                    VStack(alignment: .leading, spacing: 4) {
                        Text(isPlaying ? "Playing Your Bulletin" : "Morning Bulletin")
                            .font(.system(size: 15, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                        if voiceService.isGeneratingAudio {
                            HStack(spacing: 4) {
                                ProgressView()
                                    .scaleEffect(0.7)
                                Text("Generating audio...")
                                    .font(.system(size: 12, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                            }
                        } else {
                            Text("\(voiceService.host1Voice?.name ?? "Host 1") & \(voiceService.host2Voice?.name ?? "Host 2")")
                                .font(.system(size: 12, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        }
                    }

                    Spacer()

                    // Expand/collapse button
                    Button(action: { withAnimation(.spring(response: 0.3)) { isExpanded.toggle() }}) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                // Expanded controls
                if isExpanded {
                    VStack(spacing: 12) {
                        Divider()
                            .background(Color(red: 0.85, green: 0.85, blue: 0.85))

                        // Host indicators
                        HStack(spacing: 12) {
                            HostIndicator(
                                name: voiceService.host1Voice?.name ?? "Host 1",
                                isActive: isPlaying,
                                color: .blue
                            )
                            HostIndicator(
                                name: voiceService.host2Voice?.name ?? "Host 2",
                                isActive: false,
                                color: .green
                            )
                        }
                        .padding(.horizontal, 20)

                        // Progress bar (placeholder for now)
                        VStack(spacing: 4) {
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Rectangle()
                                        .fill(Color(red: 0.9, green: 0.9, blue: 0.9))
                                        .frame(height: 3)

                                    Rectangle()
                                        .fill(Color(red: 0.3, green: 0.3, blue: 0.3))
                                        .frame(width: geometry.size.width * 0.3, height: 3)
                                }
                            }
                            .frame(height: 3)

                            HStack {
                                Text("0:00")
                                    .font(.system(size: 11, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                Spacer()
                                Text("2:45")
                                    .font(.system(size: 11, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 8)
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.15), radius: 16, x: 0, y: -4)
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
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
            Task {
                await voiceService.generateBulletinAudio(from: bulletinData)
            }
        }
    }
}

// MARK: - Host Indicator
struct HostIndicator: View {
    let name: String
    let isActive: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isActive ? color : Color.gray.opacity(0.3))
                .frame(width: 8, height: 8)

            Text(name)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.96, green: 0.96, blue: 0.96))
        )
    }
}
