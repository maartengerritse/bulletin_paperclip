import SwiftUI

struct ImprovedSettingsView: View {
    @ObservedObject var voiceService: VoiceService
    @ObservedObject var userSettings: UserSettings
    @StateObject private var appSettings = AppSettings()
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0
    @State private var showOnboarding = false

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.98, green: 0.97, blue: 0.95)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Content area
                    TabView(selection: $selectedTab) {
                        GeneralTab(userSettings: userSettings, showOnboarding: $showOnboarding)
                            .tag(0)

                        VoiceTab(voiceService: voiceService)
                            .tag(1)

                        BulletinTab(appSettings: appSettings)
                            .tag(2)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))

                    // Bottom tab bar
                    HStack(spacing: 0) {
                        TabButton(icon: "gear", title: "General", isSelected: selectedTab == 0) {
                            selectedTab = 0
                        }
                        TabButton(icon: "person.2", title: "Voices", isSelected: selectedTab == 1) {
                            selectedTab = 1
                        }
                        TabButton(icon: "doc.text", title: "Bulletin", isSelected: selectedTab == 2) {
                            selectedTab = 2
                        }
                    }
                    .padding(.vertical, 12)
                    .background(Color.white)
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: -2)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        let impact = UIImpactFeedbackGenerator(style: .medium)
                        impact.impactOccurred()
                        userSettings.save()
                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                }
            }
            .sheet(isPresented: $showOnboarding) {
                OnboardingView()
            }
        }
    }
}

// MARK: - Tab Button
struct TabButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            action()
        }) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundColor(isSelected ? Color(red: 0.2, green: 0.2, blue: 0.2) : Color.gray)

                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular, design: .rounded))
                    .foregroundColor(isSelected ? Color(red: 0.2, green: 0.2, blue: 0.2) : Color.gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - General Tab
struct GeneralTab: View {
    @ObservedObject var userSettings: UserSettings
    @Binding var showOnboarding: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Onboarding button
                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    showOnboarding = true
                }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("View Onboarding")
                                .font(.system(size: 17, weight: .semibold, design: .serif))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                            Text("Learn how to use Morning Bulletin")
                                .font(.system(size: 14, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                }

                // User Settings Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Account")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    // Name
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Name")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        TextField("Your name", text: $userSettings.name)
                            .font(.system(size: 16, design: .serif))
                            .padding(14)
                            .background(Color.white)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                    }

                    // Email
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        TextField("email@example.com", text: $userSettings.email)
                            .font(.system(size: 16, design: .serif))
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .padding(14)
                            .background(Color.white)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                    }
                }

                // Preferences Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Preferences")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    // Temperature Unit
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Temperature Unit")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        Picker("", selection: $userSettings.preferredUnits) {
                            ForEach(UserSettings.TemperatureUnit.allCases, id: \.self) { unit in
                                Text(unit.rawValue).tag(unit)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Background Color
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Background Color")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        Picker("", selection: $userSettings.backgroundColor) {
                            ForEach(UserSettings.BackgroundColor.allCases, id: \.self) { color in
                                Text(color.rawValue).tag(color)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Daily Bulletin Time
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Daily Bulletin Time")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        DatePicker("", selection: $userSettings.dailyBulletinTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                    }

                    // Notifications
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Daily Notifications")
                                .font(.system(size: 16, weight: .medium, design: .serif))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                            Text("Receive your bulletin at the scheduled time")
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        }

                        Spacer()

                        Toggle("", isOn: $userSettings.notificationsEnabled)
                            .labelsHidden()
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(10)
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Voice Tab
struct VoiceTab: View {
    @ObservedObject var voiceService: VoiceService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Choose Your Hosts")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                // Host 1
                VStack(alignment: .leading, spacing: 12) {
                    Text("Host 1")
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Menu {
                        ForEach(voiceService.availableVoices) { voice in
                            Button(action: {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                voiceService.selectVoiceForHost1(voice)
                            }) {
                                HStack {
                                    Text("\(voice.name) • \(voice.gender.rawValue) • \(voice.accent.rawValue)")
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
                                Text(voiceService.host1Voice?.name ?? "Select")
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

                // Host 2
                VStack(alignment: .leading, spacing: 12) {
                    Text("Host 2")
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Menu {
                        ForEach(voiceService.availableVoices) { voice in
                            Button(action: {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                voiceService.selectVoiceForHost2(voice)
                            }) {
                                HStack {
                                    Text("\(voice.name) • \(voice.gender.rawValue) • \(voice.accent.rawValue)")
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
                                Text(voiceService.host2Voice?.name ?? "Select")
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

                InfoBox(text: "Choose different voices to create a dynamic, conversational bulletin experience.")
            }
            .padding(24)
        }
    }
}

// MARK: - Bulletin Tab (Combined Sources + Customization)
struct BulletinTab: View {
    @ObservedObject var appSettings: AppSettings
    @Environment(\.editMode) var editMode

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customize Your Bulletin")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Text("Drag to reorder • Connect sources to enable")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                // Draggable bulletin sections using List
                List {
                    ForEach(appSettings.bulletinSections.sorted(by: { $0.order < $1.order })) { section in
                        CombinedBulletinRow(section: section, appSettings: appSettings)
                            .listRowInsets(EdgeInsets(top: 8, leading: 24, bottom: 8, trailing: 24))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    .onMove(perform: moveSection)
                }
                .listStyle(.plain)
                .environment(\.editMode, .constant(.active))

                InfoBox(text: "Connect sources to add them to your bulletin. Drag to reorder sections as you prefer.")
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
            }
        }
    }

    private func moveSection(from source: IndexSet, to destination: Int) {
        appSettings.reorderSections(from: source, to: destination)
    }
}

// MARK: - Combined Bulletin Row (Sources + Toggle)
struct CombinedBulletinRow: View {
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

            // Connect/Toggle
            if needsConnection(for: section.type) {
                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    // Connect source
                    connectSource(for: section.type)
                }) {
                    Text("Connect")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(red: 1.0, green: 0.282, blue: 0.0), lineWidth: 1.5)
                        )
                }
            } else {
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
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func needsConnection(for sectionType: BulletinSection.SectionType) -> Bool {
        switch sectionType {
        case .weather:
            return appSettings.sourceConnections.first(where: { $0.type == .weather })?.isConnected == false
        case .calendar:
            return appSettings.sourceConnections.first(where: { $0.type == .googleCalendar })?.isConnected == false
        case .email:
            return appSettings.sourceConnections.first(where: { $0.type == .gmail })?.isConnected == false
        case .news:
            return appSettings.sourceConnections.first(where: { $0.type == .news })?.isConnected == false
        default:
            return false
        }
    }

    private func connectSource(for sectionType: BulletinSection.SectionType) {
        switch sectionType {
        case .weather:
            appSettings.toggleSource("openweather")
        case .calendar:
            appSettings.toggleSource("google_calendar")
        case .email:
            appSettings.toggleSource("gmail")
        case .news:
            appSettings.toggleSource("newsapi")
        default:
            break
        }
    }
}

// MARK: - Info Box
struct InfoBox: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 16))
                .foregroundColor(Color(red: 1.0, green: 0.282, blue: 0.0))

            Text(text)
                .font(.system(size: 13, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                .lineSpacing(4)
        }
        .padding(16)
        .background(Color(red: 1.0, green: 0.282, blue: 0.0).opacity(0.05))
        .cornerRadius(10)
    }
}
