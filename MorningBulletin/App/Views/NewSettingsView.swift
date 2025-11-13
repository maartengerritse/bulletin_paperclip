import SwiftUI

struct NewSettingsView: View {
    @ObservedObject var voiceService: VoiceService
    @ObservedObject var bulletinService: BulletinService
    @StateObject private var appSettings = AppSettings()
    @Environment(\.dismiss) var dismiss

    @State private var selectedTab = 0
    @State private var showingAuthError = false
    @State private var authErrorMessage = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.98, green: 0.97, blue: 0.95)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Tab selector
                    Picker("Settings Section", selection: $selectedTab) {
                        Text("Voices").tag(0)
                        Text("Sources").tag(1)
                        Text("Bulletin").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding()

                    // Content based on selected tab
                    TabView(selection: $selectedTab) {
                        VoiceSettingsTab(voiceService: voiceService)
                            .tag(0)

                        SourcesSettingsTab(
                            appSettings: appSettings,
                            bulletinService: bulletinService,
                            showingAuthError: $showingAuthError,
                            authErrorMessage: $authErrorMessage
                        )
                            .tag(1)

                        BulletinSettingsTab(
                            appSettings: appSettings,
                            bulletinService: bulletinService,
                            showingAuthError: $showingAuthError,
                            authErrorMessage: $authErrorMessage
                        )
                            .tag(2)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                }
            }
            .alert("Authentication Error", isPresented: $showingAuthError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(authErrorMessage)
            }
        }
    }
}

// MARK: - Voice Settings Tab
struct VoiceSettingsTab: View {
    @ObservedObject var voiceService: VoiceService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Host 1 Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Host 1")
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Menu {
                        ForEach(voiceService.availableVoices) { voice in
                            Button(action: { voiceService.selectVoiceForHost1(voice) }) {
                                HStack {
                                    Text(voice.name)
                                    Text("•")
                                    Text(voice.gender.rawValue)
                                    Text("•")
                                    Text(voice.accent.rawValue)
                                    if voiceService.host1Voice?.id == voice.id {
                                        Spacer()
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(voiceService.host1Voice?.name ?? "Select Voice")
                                    .font(.system(size: 16, weight: .medium, design: .serif))
                                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                                if let voice = voiceService.host1Voice {
                                    Text("\(voice.gender.rawValue) • \(voice.age.rawValue) • \(voice.accent.rawValue)")
                                        .font(.system(size: 13, weight: .regular, design: .rounded))
                                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                }
                            }

                            Spacer()

                            Image(systemName: "chevron.down")
                                .font(.system(size: 14))
                                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                        }
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                }

                // Host 2 Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Host 2")
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Menu {
                        ForEach(voiceService.availableVoices) { voice in
                            Button(action: { voiceService.selectVoiceForHost2(voice) }) {
                                HStack {
                                    Text(voice.name)
                                    Text("•")
                                    Text(voice.gender.rawValue)
                                    Text("•")
                                    Text(voice.accent.rawValue)
                                    if voiceService.host2Voice?.id == voice.id {
                                        Spacer()
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(voiceService.host2Voice?.name ?? "Select Voice")
                                    .font(.system(size: 16, weight: .medium, design: .serif))
                                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                                if let voice = voiceService.host2Voice {
                                    Text("\(voice.gender.rawValue) • \(voice.age.rawValue) • \(voice.accent.rawValue)")
                                        .font(.system(size: 13, weight: .regular, design: .rounded))
                                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                }
                            }

                            Spacer()

                            Image(systemName: "chevron.down")
                                .font(.system(size: 14))
                                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                        }
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                }

                // Info
                InfoBox(text: "Choose different voices for each host to create a dynamic, conversational bulletin experience.")
            }
            .padding(24)
        }
    }
}

// MARK: - Sources Settings Tab
struct SourcesSettingsTab: View {
    @ObservedObject var appSettings: AppSettings
    @ObservedObject var bulletinService: BulletinService
    @Binding var showingAuthError: Bool
    @Binding var authErrorMessage: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Connected Sources")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .padding(.bottom, 8)

                // Google Account Section
                GoogleAccountSection(
                    bulletinService: bulletinService,
                    showingAuthError: $showingAuthError,
                    authErrorMessage: $authErrorMessage
                )

                ForEach(appSettings.sourceConnections.filter { $0.type != .googleCalendar && $0.type != .gmail }) { source in
                    SourceConnectionRow(source: source, appSettings: appSettings)
                }

                InfoBox(text: "Connect your accounts to personalize your morning bulletin with calendar events, emails, weather, and news.")
            }
            .padding(24)
        }
    }
}

// MARK: - Google Account Section
struct GoogleAccountSection: View {
    @ObservedObject var bulletinService: BulletinService
    @Binding var showingAuthError: Bool
    @Binding var authErrorMessage: String
    @State private var isAuthenticating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Google Account")
                .font(.system(size: 18, weight: .semibold, design: .serif))
                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

            HStack(spacing: 16) {
                // Icon
                ZStack {
                    Circle()
                        .fill(bulletinService.googleAuthService.isAuthenticated ? Color.green.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: 44, height: 44)

                    Image(systemName: "person.circle")
                        .font(.system(size: 20))
                        .foregroundColor(bulletinService.googleAuthService.isAuthenticated ? Color.green : Color.gray)
                }

                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text("Calendar & Gmail")
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    if bulletinService.googleAuthService.isAuthenticated {
                        Text("Connected")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    } else {
                        Text("Not connected")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    }
                }

                Spacer()

                // Connect/Disconnect button
                if isAuthenticating {
                    ProgressView()
                        .padding(.horizontal, 16)
                } else {
                    Button(action: {
                        if bulletinService.googleAuthService.isAuthenticated {
                            bulletinService.signOut()
                        } else {
                            isAuthenticating = true
                            Task {
                                do {
                                    try await bulletinService.signInToGoogle()
                                } catch {
                                    authErrorMessage = error.localizedDescription
                                    showingAuthError = true
                                }
                                isAuthenticating = false
                            }
                        }
                    }) {
                        Text(bulletinService.googleAuthService.isAuthenticated ? "Disconnect" : "Connect")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(bulletinService.googleAuthService.isAuthenticated ? Color.red : Color.blue)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(bulletinService.googleAuthService.isAuthenticated ? Color.red : Color.blue, lineWidth: 1.5)
                            )
                    }
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
}

struct SourceConnectionRow: View {
    let source: SourceConnection
    @ObservedObject var appSettings: AppSettings

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(source.isConnected ? Color.green.opacity(0.2) : Color.gray.opacity(0.1))
                    .frame(width: 44, height: 44)

                Image(systemName: iconForSource(source.type))
                    .font(.system(size: 20))
                    .foregroundColor(source.isConnected ? Color.green : Color.gray)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(source.name)
                    .font(.system(size: 16, weight: .medium, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                if source.isConnected, let lastSync = source.lastSync {
                    Text("Last synced \(timeAgo(lastSync))")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                } else {
                    Text("Not connected")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
            }

            Spacer()

            // Connect/Disconnect button
            Button(action: { appSettings.toggleSource(source.id) }) {
                Text(source.isConnected ? "Disconnect" : "Connect")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(source.isConnected ? Color.red : Color.blue)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(source.isConnected ? Color.red : Color.blue, lineWidth: 1.5)
                    )
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func iconForSource(_ type: SourceConnection.SourceType) -> String {
        switch type {
        case .googleCalendar: return "calendar"
        case .gmail: return "envelope"
        case .weather: return "cloud.sun"
        case .news: return "newspaper"
        case .rss: return "antenna.radiowaves.left.and.right"
        }
    }

    private func timeAgo(_ date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        let minutes = Int(interval / 60)
        if minutes < 60 {
            return "\(minutes)m ago"
        } else {
            let hours = minutes / 60
            return "\(hours)h ago"
        }
    }
}

// MARK: - Bulletin Settings Tab
struct BulletinSettingsTab: View {
    @ObservedObject var appSettings: AppSettings
    @ObservedObject var bulletinService: BulletinService
    @Binding var showingAuthError: Bool
    @Binding var authErrorMessage: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Google Account Section
                Text("Connect Your Account")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .padding(.bottom, 8)

                GoogleAccountSection(
                    bulletinService: bulletinService,
                    showingAuthError: $showingAuthError,
                    authErrorMessage: $authErrorMessage
                )

                Divider()
                    .padding(.vertical, 8)

                // Bulletin Sections
                Text("Customize Your Bulletin")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .padding(.bottom, 8)

                Text("Drag to reorder sections")
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))

                // Reorderable list
                ForEach(appSettings.bulletinSections.sorted(by: { $0.order < $1.order })) { section in
                    BulletinSectionRow(section: section, appSettings: appSettings)
                }
                .onMove { source, destination in
                    appSettings.reorderSections(from: source, to: destination)
                }

                InfoBox(text: "Enable or disable sections, and drag to reorder how they appear in your morning bulletin.")
            }
            .padding(24)
        }
    }
}

struct BulletinSectionRow: View {
    let section: BulletinSection
    @ObservedObject var appSettings: AppSettings

    var body: some View {
        HStack(spacing: 16) {
            // Drag handle
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 16))
                .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))

            // Icon
            ZStack {
                Circle()
                    .fill(section.isEnabled ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
                    .frame(width: 40, height: 40)

                Image(systemName: section.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(section.isEnabled ? Color.blue : Color.gray)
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
                set: { _ in appSettings.toggleSection(section.id) }
            ))
            .labelsHidden()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Info Box
struct InfoBox: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 16))
                .foregroundColor(Color.blue)

            Text(text)
                .font(.system(size: 13, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                .lineSpacing(4)
        }
        .padding(16)
        .background(Color.blue.opacity(0.05))
        .cornerRadius(12)
    }
}
