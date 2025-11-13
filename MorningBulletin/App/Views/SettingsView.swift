import SwiftUI

struct SettingsView: View {
    @ObservedObject var voiceService: VoiceService
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.98, green: 0.97, blue: 0.95)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        // Host 1 Selection
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Host 1 Voice")
                                .font(.system(size: 18, weight: .regular, design: .serif))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                            VStack(spacing: 12) {
                                ForEach(voiceService.availableVoices) { voice in
                                    VoiceOptionRow(
                                        voice: voice,
                                        isSelected: voiceService.host1Voice?.id == voice.id,
                                        action: {
                                            voiceService.selectVoiceForHost1(voice)
                                        }
                                    )
                                }
                            }
                        }

                        Divider()
                            .background(Color(red: 0.8, green: 0.8, blue: 0.8))

                        // Host 2 Selection
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Host 2 Voice")
                                .font(.system(size: 18, weight: .regular, design: .serif))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                            VStack(spacing: 12) {
                                ForEach(voiceService.availableVoices) { voice in
                                    VoiceOptionRow(
                                        voice: voice,
                                        isSelected: voiceService.host2Voice?.id == voice.id,
                                        action: {
                                            voiceService.selectVoiceForHost2(voice)
                                        }
                                    )
                                }
                            }
                        }

                        // Info Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About Voice Selection")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                            Text("Choose different voices for each host to create a dynamic, conversational bulletin experience. Your selections are saved automatically.")
                                .font(.system(size: 13, weight: .regular, design: .serif))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                .lineSpacing(4)
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.6))
                        .cornerRadius(12)
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Voice Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                }
            }
        }
    }
}

struct VoiceOptionRow: View {
    let voice: VoiceOption
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(voice.name)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    HStack(spacing: 8) {
                        Text(voice.gender.rawValue)
                        Text("•")
                        Text(voice.age.rawValue)
                        Text("•")
                        Text(voice.accent.rawValue)
                    }
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(red: 0.2, green: 0.5, blue: 0.3))
                }
            }
            .padding(16)
            .background(isSelected ? Color.white : Color.white.opacity(0.4))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color(red: 0.2, green: 0.5, blue: 0.3) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView(voiceService: VoiceService())
    }
}
