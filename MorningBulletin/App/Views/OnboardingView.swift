import SwiftUI
import UserNotifications

struct OnboardingView: View {
    @StateObject private var voiceService = VoiceService()
    @StateObject private var userSettings = UserSettings()
    @StateObject private var appSettings = AppSettings()
    @State private var currentPage = 0
    @State private var showOrangeGlow = false
    @State private var isGenerating = false
    @Environment(\.dismiss) var dismiss

    let totalPages = 7

    var body: some View {
        ZStack {
            userSettings.backgroundColor.color
                .ignoresSafeArea()

            TabView(selection: $currentPage) {
                // Page 1: Welcome
                WelcomeScreen()
                    .tag(0)

                // Page 2: Benefits
                BenefitsScreen()
                    .tag(1)

                // Page 3: Voice Selection - Host 1
                VoiceSelectionScreenHost1(voiceService: voiceService)
                    .tag(2)

                // Page 4: Voice Selection - Host 2
                VoiceSelectionScreenHost2(voiceService: voiceService)
                    .tag(3)

                // Page 5: Bulletin Customization
                BulletinCustomizationScreen(appSettings: appSettings, userSettings: userSettings)
                    .tag(4)

                // Page 6: Notification Setup
                NotificationSetupScreen()
                    .tag(5)

                // Page 7: All Set
                AllSetScreen(onGenerate: {
                    generateBulletin()
                }, isGenerating: $isGenerating)
                    .tag(6)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .disabled(isGenerating)

            // Orange glow overlay
            if showOrangeGlow {
                Color(red: 1.0, green: 0.282, blue: 0.0)
                    .opacity(0.7)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            // Page indicator and navigation
            if currentPage < 6 {
                VStack {
                    Spacer()

                    // Custom page indicator
                    HStack(spacing: 8) {
                        ForEach(0..<totalPages, id: \.self) { index in
                            Circle()
                                .fill(currentPage == index ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.gray.opacity(0.3))
                                .frame(width: 8, height: 8)
                                .animation(.spring(), value: currentPage)
                        }
                    }
                    .padding(.bottom, 16)

                    // Navigation buttons
                    HStack(spacing: 16) {
                        if currentPage > 0 {
                            Button(action: {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                withAnimation { currentPage -= 1 }
                            }) {
                                Text("Back")
                                    .font(.system(size: 16, weight: .medium, design: .rounded))
                                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 14)
                                    .background(Color.white)
                                    .cornerRadius(12)
                            }
                        }

                        Spacer()

                        Button(action: {
                            let impact = UIImpactFeedbackGenerator(style: .medium)
                            impact.impactOccurred()
                            withAnimation { currentPage += 1 }
                        }) {
                            Text(currentPage == 5 ? "Continue" : "Next")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 14)
                                .background(Color(red: 1.0, green: 0.282, blue: 0.0))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 32)
                }
            }
        }
    }

    private func generateBulletin() {
        isGenerating = true

        // Haptic feedback
        let impact = UIImpactFeedbackGenerator(style: .heavy)
        impact.impactOccurred()

        // Mark onboarding as complete
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")

        // Show orange glow after a brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeIn(duration: 0.5)) {
                showOrangeGlow = true
            }

            // Dismiss after glow animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                dismiss()
            }
        }
    }
}

// MARK: - Welcome Screen
struct WelcomeScreen: View {
    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Logo
            Image("BULLETIN")
                .resizable()
                .scaledToFit()
                .frame(height: 32)
                .padding(.bottom, 80)

            // Content
            VStack(spacing: 16) {
                Text("Welcome to your bulletin")
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)

                Text("Start each day informed and prepared with a personalized audio briefing delivered by two hosts.")
                    .font(.system(size: 17, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 40)
            }

            Spacer()
            Spacer()
        }
    }
}

// MARK: - Benefits Screen
struct BenefitsScreen: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 40) {
                Text("Everything you need in one place")
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.top, 60)

                VStack(spacing: 16) {
                    BenefitCard(
                        icon: "calendar",
                        title: "Your Day Ahead",
                        description: "Never miss a meeting or appointment. Get a clear overview of your schedule each morning."
                    )

                    BenefitCard(
                        icon: "envelope.fill",
                        title: "Important Messages",
                        description: "Stay on top of what matters. Hear summaries of your most important emails."
                    )

                    BenefitCard(
                        icon: "newspaper.fill",
                        title: "Stay Informed",
                        description: "Catch up on the latest news and stories that matter to you, all in one briefing."
                    )

                    BenefitCard(
                        icon: "cloud.sun.fill",
                        title: "Plan Your Day",
                        description: "Know what to expect weather-wise so you can dress appropriately and plan ahead."
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 120)
            }
        }
    }
}

struct BenefitCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.1))
                    .frame(width: 56, height: 56)

                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text(description)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    .lineSpacing(4)
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Voice Selection Screen - Host 1
struct VoiceSelectionScreenHost1: View {
    @ObservedObject var voiceService: VoiceService
    @State private var playingVoiceId: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Text("Choose host 1")
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .padding(.top, 60)

                Text("Tap a voice to hear a preview")
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))

                VStack(alignment: .leading, spacing: 16) {
                    ForEach(voiceService.availableVoices) { voice in
                        VoiceOptionButton(
                            voice: voice,
                            isSelected: voiceService.host1Voice?.id == voice.id,
                            isPlaying: playingVoiceId == voice.id,
                            onTap: {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                voiceService.selectVoiceForHost1(voice)
                                playVoicePreview(voice)
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 120)
            }
        }
    }

    private func playVoicePreview(_ voice: VoiceOption) {
        playingVoiceId = voice.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            playingVoiceId = nil
        }
    }
}

// MARK: - Voice Selection Screen - Host 2
struct VoiceSelectionScreenHost2: View {
    @ObservedObject var voiceService: VoiceService
    @State private var playingVoiceId: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Text("Choose host 2")
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .padding(.top, 60)

                Text("Tap a voice to hear a preview, or choose to have only one host")
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                VStack(alignment: .leading, spacing: 16) {
                    // Option for no second host
                    Button(action: {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        voiceService.host2Voice = nil
                    }) {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(voiceService.host2Voice == nil ? Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.1) : Color.gray.opacity(0.1))
                                    .frame(width: 44, height: 44)

                                Image(systemName: voiceService.host2Voice == nil ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundColor(voiceService.host2Voice == nil ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.gray)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Only one host")
                                    .font(.system(size: 16, weight: .medium, design: .serif))
                                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                                Text("Continue with just one host")
                                    .font(.system(size: 13, weight: .regular, design: .rounded))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                            }

                            Spacer()
                        }
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(voiceService.host2Voice == nil ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.clear, lineWidth: 2)
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }

                    ForEach(voiceService.availableVoices) { voice in
                        VoiceOptionButton(
                            voice: voice,
                            isSelected: voiceService.host2Voice?.id == voice.id,
                            isPlaying: playingVoiceId == voice.id,
                            onTap: {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                voiceService.selectVoiceForHost2(voice)
                                playVoicePreview(voice)
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 120)
            }
        }
    }

    private func playVoicePreview(_ voice: VoiceOption) {
        playingVoiceId = voice.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            playingVoiceId = nil
        }
    }
}

struct VoiceOptionButton: View {
    let voice: VoiceOption
    let isSelected: Bool
    let isPlaying: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Play indicator
                ZStack {
                    Circle()
                        .fill(isSelected ? Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.1) : Color.gray.opacity(0.1))
                        .frame(width: 44, height: 44)

                    if isPlaying {
                        Image(systemName: "waveform")
                            .font(.system(size: 18))
                            .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))
                    } else {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "play.circle")
                            .font(.system(size: 20))
                            .foregroundColor(isSelected ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.gray)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(voice.name)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Text("\(voice.gender.rawValue) • \(voice.age.rawValue) • \(voice.accent.rawValue)")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }

                Spacer()
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.clear, lineWidth: 2)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - Bulletin Customization Screen
struct BulletinCustomizationScreen: View {
    @ObservedObject var appSettings: AppSettings
    @ObservedObject var userSettings: UserSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Customize your bulletin")
                    .font(.system(size: 28, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .padding(.top, 60)

                Text("Enable sources to include in your daily briefing")
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
            }
            .padding(.horizontal, 24)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(appSettings.bulletinSections.sorted(by: { $0.order < $1.order })) { section in
                        OnboardingBulletinRow(section: section, appSettings: appSettings)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 120)
            }
        }
    }
}

struct OnboardingBulletinRow: View {
    let section: BulletinSection
    @ObservedObject var appSettings: AppSettings

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(section.isEnabled ? Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.2) : Color.gray.opacity(0.1))
                    .frame(width: 44, height: 44)

                Image(systemName: section.type.icon)
                    .font(.system(size: 20))
                    .foregroundColor(section.isEnabled ? Color(red: 1.0, green: 0.282, blue: 0.0) : Color.gray)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(section.type.rawValue)
                    .font(.system(size: 16, weight: .medium, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text(section.type.description)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
            }

            Spacer()

            // Toggle
            Toggle("", isOn: Binding(
                get: { section.isEnabled },
                set: { _ in
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    appSettings.toggleSection(section.id)
                }
            ))
            .labelsHidden()
            .tint(Color(red: 1.0, green: 0.282, blue: 0.0))
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Notification Setup Screen
struct NotificationSetupScreen: View {
    @State private var selectedTime = Date()
    @State private var hasAllowedNotifications = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.15))
                    .frame(width: 140, height: 140)

                Image(systemName: "bell.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))
            }
            .padding(.bottom, 48)

            VStack(spacing: 16) {
                Text("Get your daily bulletin")
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)

                Text("Choose what time you'd like to receive your morning briefing each day.")
                    .font(.system(size: 17, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 40)
            }
            .padding(.bottom, 48)

            // Time Picker
            DatePicker("", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.horizontal, 40)

            Spacer()

            // Allow Notifications Button
            Button(action: {
                requestNotificationPermission()
            }) {
                Text(hasAllowedNotifications ? "Notifications Enabled" : "Allow Notifications")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(hasAllowedNotifications ? Color.green : Color(red: 1.0, green: 0.282, blue: 0.0))
                    .cornerRadius(12)
            }
            .disabled(hasAllowedNotifications)
            .padding(.horizontal, 32)
            .padding(.bottom, 140)
        }
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                if granted {
                    hasAllowedNotifications = true
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                }
            }
        }
    }
}

// MARK: - All Set Screen
struct AllSetScreen: View {
    let onGenerate: () -> Void
    @Binding var isGenerating: Bool
    @State private var isPulsating = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.15))
                    .frame(width: 140, height: 140)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))
            }
            .padding(.bottom, 48)

            VStack(spacing: 16) {
                Text("You're All Set!")
                    .font(.system(size: 36, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)

                Text("We're excited to be part of your morning routine. Let's create your first bulletin and start the day together!")
                    .font(.system(size: 17, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 40)
            }

            Spacer()

            // Pulsating Button
            Button(action: {
                onGenerate()
            }) {
                Text("Generate Today's Bulletin")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Color(red: 1.0, green: 0.282, blue: 0.0))
                    .cornerRadius(16)
                    .shadow(color: Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.4), radius: isPulsating ? 20 : 10, x: 0, y: 0)
                    .scaleEffect(isPulsating ? 1.05 : 1.0)
            }
            .disabled(isGenerating)
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
            .onAppear {
                startPulsating()
            }
        }
    }

    private func startPulsating() {
        withAnimation(Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
            isPulsating = true
        }

        // Heartbeat haptics
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if !isGenerating {
                let impact = UIImpactFeedbackGenerator(style: .medium)
                impact.impactOccurred()

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    impact.impactOccurred()
                }
            } else {
                timer.invalidate()
            }
        }
    }
}
