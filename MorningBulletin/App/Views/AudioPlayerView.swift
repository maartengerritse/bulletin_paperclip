import SwiftUI

struct AudioPlayerView: View {
    @ObservedObject var voiceService: VoiceService
    let bulletinData: BulletinData

    @State private var isPlaying = false

    var body: some View {
        VStack(spacing: 16) {
            // Host indicator
            HStack(spacing: 12) {
                HostPill(name: voiceService.host1Voice?.name ?? "Host 1", isActive: true)
                HostPill(name: voiceService.host2Voice?.name ?? "Host 2", isActive: false)
            }

            // Main play button
            Button(action: handlePlayButton) {
                HStack(spacing: 12) {
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 28))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(isPlaying ? "Playing Your Bulletin" : "Play Morning Bulletin")
                            .font(.system(size: 16, weight: .medium, design: .serif))

                        if voiceService.isGeneratingAudio {
                            Text("Generating audio...")
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        } else {
                            Text("\(voiceService.host1Voice?.name ?? "Host 1") & \(voiceService.host2Voice?.name ?? "Host 2")")
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        }
                    }

                    Spacer()
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(voiceService.isGeneratingAudio)
        }
    }

    private func handlePlayButton() {
        if voiceService.isGeneratingAudio {
            return
        }

        if isPlaying {
            // Stop playback
            isPlaying = false
        } else {
            // Generate and play audio
            isPlaying = true
            Task {
                await voiceService.generateBulletinAudio(from: bulletinData)
                // TODO: Start actual audio playback when TTS is integrated
            }
        }
    }
}

struct HostPill: View {
    let name: String
    let isActive: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isActive ? Color.green : Color.gray.opacity(0.3))
                .frame(width: 8, height: 8)

            Text(name)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.6))
        .cornerRadius(16)
    }
}
