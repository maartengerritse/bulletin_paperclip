import SwiftUI
import AuthenticationServices

struct ImprovedSettingsView: View {
    @ObservedObject var voiceService: VoiceService
    @ObservedObject var userSettings: UserSettings
    @ObservedObject var bulletinService: BulletinService
    @Binding var showOnboarding: Bool
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0

    init(voiceService: VoiceService, userSettings: UserSettings, bulletinService: BulletinService, showOnboarding: Binding<Bool>) {
        self.voiceService = voiceService
        self.userSettings = userSettings
        self.bulletinService = bulletinService
        self._showOnboarding = showOnboarding
    }

    var body: some View {
        NavigationView {
            ZStack {
                userSettings.backgroundColor.color
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Content area
                    TabView(selection: $selectedTab) {
                        GeneralTab(userSettings: userSettings, bulletinService: bulletinService, showOnboarding: $showOnboarding)
                            .tag(0)

                        VoiceTab(voiceService: voiceService)
                            .tag(1)

                        BulletinTab(userSettings: userSettings)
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

                        // Update backend with new name/email
                        if let userId = UserDefaults.standard.string(forKey: "backendUserId"),
                           !userId.isEmpty,
                           !userSettings.name.isEmpty {
                            Task {
                                do {
                                    try await bulletinService.backendAPIService.updateUserProfile(
                                        userId: userId,
                                        name: userSettings.name,
                                        email: userSettings.email
                                    )
                                    print("✓ Updated user profile on backend")
                                } catch {
                                    print("Failed to update user profile on backend: \(error)")
                                }
                            }
                        }

                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                }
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
    @ObservedObject var bulletinService: BulletinService
    @Binding var showOnboarding: Bool
    @StateObject private var locationManager = LocationManager()
    @State private var userIdInput: String = ""
    @State private var isGenerating = false
    @State private var generateMessage: String?
    @State private var userName: String = "there"
    @State private var bulletinScript: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Backend Settings Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Backend")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    // User ID
                    VStack(alignment: .leading, spacing: 8) {
                        Text("User ID")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                        TextField("Enter your backend user ID", text: $userIdInput)
                            .font(.system(size: 16, design: .monospaced))
                            .padding(14)
                            .background(Color.white)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .onChange(of: userIdInput) { newValue in
                                // Save user ID to UserDefaults
                                UserDefaults.standard.set(newValue, forKey: "backendUserId")
                            }
                    }

                    // Generate Bulletin Button
                    Button(action: {
                        generateBulletin()
                    }) {
                        HStack {
                            if isGenerating {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 16, weight: .semibold))
                            }

                            Text(isGenerating ? "Generating..." : "Generate Bulletin")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(userIdInput.isEmpty ? Color.gray : Color(red: 1.0, green: 0.282, blue: 0.0))
                        .cornerRadius(12)
                    }
                    .disabled(userIdInput.isEmpty || isGenerating)

                    // Status Message
                    if let message = generateMessage {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: message.contains("success") ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(message.contains("success") ? .green : .red)

                            Text(message)
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                        }
                        .padding(12)
                        .background(Color.white)
                        .cornerRadius(10)
                    }

                    // Bulletin Preview
                    if let script = bulletinScript {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Today's Generated Bulletin Script")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))

                            ScrollView {
                                Text(script)
                                    .font(.system(size: 13, weight: .regular, design: .serif))
                                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                                    .lineSpacing(4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .frame(maxHeight: 120)
                            .padding(14)
                            .background(Color.white)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                        }
                    }
                }

                // Onboarding Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Help")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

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
        .onAppear {
            // Load saved user ID
            if let savedUserId = UserDefaults.standard.string(forKey: "backendUserId") {
                userIdInput = savedUserId

                // Fetch user details to populate name and email
                Task {
                    do {
                        let userDetails = try await bulletinService.backendAPIService.fetchUserDetails(userId: savedUserId)
                        await MainActor.run {
                            userName = userDetails.name
                            userSettings.name = userDetails.name
                            userSettings.email = userDetails.email
                        }
                    } catch {
                        print("Failed to fetch user details: \(error)")
                    }
                }

                // Fetch today's bulletin script
                fetchTodaysBulletin()
            }
        }
        .onChange(of: userIdInput) { newValue in
            // Fetch bulletin and user details when user ID changes
            if !newValue.isEmpty {
                fetchTodaysBulletin()

                Task {
                    do {
                        let userDetails = try await bulletinService.backendAPIService.fetchUserDetails(userId: newValue)
                        await MainActor.run {
                            userName = userDetails.name
                            userSettings.name = userDetails.name
                            userSettings.email = userDetails.email
                        }
                    } catch {
                        print("Failed to fetch user details: \(error)")
                    }
                }
            }
        }
    }

    private func fetchTodaysBulletin() {
        guard !userIdInput.isEmpty else { return }

        Task {
            do {
                let bulletin = try await bulletinService.backendAPIService.fetchTodayBulletin(userId: userIdInput)

                await MainActor.run {
                    bulletinScript = bulletin?.script
                }
            } catch {
                print("Error fetching today's bulletin: \(error)")
                await MainActor.run {
                    bulletinScript = nil
                }
            }
        }
    }

    private func generateBulletin() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        isGenerating = true
        generateMessage = nil

        // Request location if permission not granted yet
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestLocationPermission()
        } else if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            locationManager.requestLocation()
        }

        Task {
            do {
                // Get coordinates if available
                let coordinates = locationManager.getCurrentCoordinates()

                let bulletin = try await bulletinService.backendAPIService.generateTodayBulletin(
                    userId: userIdInput,
                    latitude: coordinates?.latitude,
                    longitude: coordinates?.longitude
                )

                await MainActor.run {
                    isGenerating = false
                    generateMessage = "Bulletin generated successfully!"
                    bulletinScript = bulletin.script

                    // Trigger a refresh of the bulletin data
                    Task {
                        await bulletinService.fetchBulletinData()
                    }
                }
            } catch {
                await MainActor.run {
                    isGenerating = false
                    generateMessage = "Error: \(error.localizedDescription)"
                }
            }
        }
    }

    private func generatePreviewText(from bulletin: BulletinData) -> String {
        var preview = "Hello \(userName),\n\n"

        // Weather (only if available)
        if let weather = bulletin.weather {
            preview += "Weather: \(weather.condition), \(Int(weather.temperature))°\n\n"
        }

        // Calendar
        if !bulletin.calendarEvents.isEmpty {
            preview += "Today's Events:\n"
            for event in bulletin.calendarEvents.prefix(2) {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                let time = formatter.string(from: event.startTime)
                preview += "• \(event.title) at \(time)\n"
            }
            preview += "\n"
        }

        // Emails
        if !bulletin.emailSummaries.isEmpty {
            preview += "Recent Emails:\n"
            for email in bulletin.emailSummaries.prefix(2) {
                preview += "• From \(email.from): \(email.subject)\n"
            }
            preview += "\n"
        }

        // News
        if !bulletin.newsArticles.isEmpty {
            preview += "Top News:\n"
            for article in bulletin.newsArticles.prefix(2) {
                preview += "• \(article.title)\n"
            }
        }

        return preview.trimmingCharacters(in: .whitespacesAndNewlines)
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
    @ObservedObject var userSettings: UserSettings
    @State private var blocks: [BlockInfo] = []
    @State private var isLoadingBlocks = false
    @State private var oauthConnected = false
    @State private var oauthExpired = false
    @State private var authSession: ASWebAuthenticationSession?
    @State private var authContextProvider: WebAuthContextProvider?
    @StateObject private var locationManager = LocationManager()

    private let backendAPI = BackendAPIService()

    var body: some View {
        ZStack {
            userSettings.backgroundColor.color
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customize Your Bulletin")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Text("Connect sources to include the blocks in your daily Bulletin. You can always disable or disconnect a source to fully customise your Bulletin.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                // Loading indicator
                if isLoadingBlocks {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding()
                } else {
                    // Bulletin blocks using List
                    List {
                        ForEach(blocks.sorted(by: { $0.position < $1.position })) { block in
                            BackendBulletinRow(
                                block: block,
                                oauthConnected: oauthConnected,
                                oauthExpired: oauthExpired,
                                onConnectGoogle: {
                                    triggerGoogleOAuth(for: block.type)
                                },
                                onToggle: { enabled in
                                    toggleBlock(blockId: block.id, enabled: enabled)
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 8, leading: 24, bottom: 8, trailing: 24))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain)
                }

                InfoBox(text: "Enable or disable sources to customize which information appears in your daily bulletin.")
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
            }
        }
        .onAppear {
            fetchBlocks()
        }
    }

    private func fetchBlocks() {
        guard let userId = UserDefaults.standard.string(forKey: "backendUserId"),
              !userId.isEmpty else {
            print("No user ID found")
            return
        }

        isLoadingBlocks = true

        Task {
            do {
                let response = try await backendAPI.fetchUserBlocks(userId: userId)

                await MainActor.run {
                    blocks = response.blocks
                    oauthConnected = response.oauthConnected
                    oauthExpired = response.oauthExpired
                    isLoadingBlocks = false
                    print("✓ Fetched \(blocks.count) blocks from backend")
                }
            } catch {
                print("Error fetching blocks: \(error)")
                await MainActor.run {
                    isLoadingBlocks = false
                }
            }
        }
    }

    private func toggleBlock(blockId: String, enabled: Bool) {
        guard let userId = UserDefaults.standard.string(forKey: "backendUserId"),
              !userId.isEmpty else {
            print("No user ID found")
            return
        }

        // If enabling the weather block, request location permission first
        if enabled, let block = blocks.first(where: { $0.id == blockId }), block.type == "weather" {
            if locationManager.authorizationStatus == .notDetermined {
                print("Requesting location permission for weather block...")
                locationManager.requestLocationPermission()
            }
        }

        Task {
            do {
                try await backendAPI.updateBlockStatus(userId: userId, blockId: blockId, enabled: enabled)

                // Update local state
                await MainActor.run {
                    if let index = blocks.firstIndex(where: { $0.id == blockId }) {
                        var updatedBlock = blocks[index]
                        // Create a new BlockInfo with updated enabled state
                        blocks[index] = BlockInfo(
                            id: updatedBlock.id,
                            type: updatedBlock.type,
                            position: updatedBlock.position,
                            enabled: enabled,
                            prompt: updatedBlock.prompt,
                            status: enabled ? "connected_and_enabled" : "connected_but_disabled",
                            requiresConnection: updatedBlock.requiresConnection
                        )
                        print("✓ Toggled block \(blockId) to \(enabled)")
                    }
                }
            } catch {
                print("Error toggling block: \(error)")
            }
        }
    }

    private func triggerGoogleOAuth(for blockType: String) {
        guard let userId = UserDefaults.standard.string(forKey: "backendUserId"),
              !userId.isEmpty else {
            print("No user ID found")
            return
        }

        Task {
            do {
                // Call the appropriate OAuth method based on block type
                let authUrl: String
                switch blockType {
                case "email":
                    authUrl = try await backendAPI.startGoogleGmailOAuth(userId: userId)
                case "calendar":
                    authUrl = try await backendAPI.startGoogleCalendarOAuth(userId: userId)
                default:
                    // Fallback to combined OAuth for other block types
                    authUrl = try await backendAPI.startGoogleOAuth(userId: userId)
                }

                await MainActor.run {
                    // Use ASWebAuthenticationSession to open OAuth URL
                    guard let url = URL(string: authUrl) else {
                        print("❌ Invalid auth URL: \(authUrl)")
                        return
                    }

                    print("✅ Auth URL for \(blockType): \(url.absoluteString)")

                    authSession = ASWebAuthenticationSession(
                        url: url,
                        callbackURLScheme: "morningbulletin"
                    ) { callbackURL, error in
                        if let error = error {
                            print("❌ OAuth error: \(error.localizedDescription)")
                            return
                        }

                        if let callbackURL = callbackURL {
                            print("✅ OAuth callback: \(callbackURL)")
                            // Refresh blocks after OAuth success
                            fetchBlocks()
                        }

                        // Clear the session reference
                        self.authSession = nil
                    }

                    // Create and store the context provider
                    authContextProvider = WebAuthContextProvider()
                    authSession?.presentationContextProvider = authContextProvider
                    authSession?.prefersEphemeralWebBrowserSession = false

                    print("🚀 Starting OAuth session for \(blockType)...")
                    let started = authSession?.start() ?? false
                    print("Session started: \(started)")

                    if !started {
                        print("❌ Failed to start OAuth session")
                    }
                }
            } catch {
                print("Error starting OAuth for \(blockType): \(error)")
            }
        }
    }
}

// MARK: - ASWebAuthenticationSession Presentation Context Provider
@MainActor
class WebAuthContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // Get the key window from the active window scene
        let windowScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })

        if let window = windowScene?.windows.first(where: { $0.isKeyWindow }) {
            print("✅ Found key window for OAuth presentation")
            return window
        }

        // Fallback: return any window from the first window scene
        if let window = windowScene?.windows.first {
            print("⚠️ Using first window as fallback")
            return window
        }

        // Last resort: return any available window
        if let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first {
            print("⚠️ Using any available window")
            return window
        }

        print("❌ No window found for OAuth presentation")
        // Return a new window as absolute last resort (should never happen)
        return UIWindow()
    }
}

// MARK: - Backend Bulletin Row
struct BackendBulletinRow: View {
    let block: BlockInfo
    let oauthConnected: Bool
    let oauthExpired: Bool
    let onConnectGoogle: () -> Void
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.2))
                    .frame(width: 44, height: 44)

                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(size: 16, weight: .medium, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text(displayDescription)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
            }

            Spacer()

            // Connect/Toggle based on status
            if block.status == "unconnected" {
                // Show Connect button
                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    onConnectGoogle()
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
                .buttonStyle(.plain)
            } else if block.status == "expired" {
                // Show Reconnect button
                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    onConnectGoogle()
                }) {
                    Text("Reconnect")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.orange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.orange, lineWidth: 1.5)
                        )
                }
                .buttonStyle(.plain)
            } else {
                // Show Toggle for enabled/disabled states
                Toggle("", isOn: Binding(
                    get: { block.enabled },
                    set: { newValue in
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        onToggle(newValue)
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

    private var iconName: String {
        switch block.type {
        case "intro": return "hand.wave"
        case "calendar": return "calendar"
        case "email": return "envelope"
        case "weather": return "cloud.sun"
        case "news": return "newspaper"
        case "action_points": return "checkmark.circle"
        case "outro": return "sun.horizon"
        default: return "circle"
        }
    }

    private var displayName: String {
        switch block.type {
        case "intro": return "Intro"
        case "calendar": return "Calendar"
        case "email": return "Email"
        case "weather": return "Weather"
        case "news": return "News"
        case "action_points": return "Action Points"
        case "outro": return "Outro"
        default: return block.type.capitalized
        }
    }

    private var displayDescription: String {
        switch block.type {
        case "intro": return "Personalized morning introduction"
        case "calendar": return "Today's events and schedule"
        case "email": return "Recent email summaries"
        case "weather": return "Current weather and forecast"
        case "news": return "Latest headlines and stories"
        case "action_points": return "Key tasks and action items for today"
        case "outro": return "Daily recap and closing message"
        default: return block.prompt ?? ""
        }
    }

    private var iconColor: Color {
        if block.enabled || block.status == "connected_and_enabled" {
            return Color(red: 1.0, green: 0.282, blue: 0.0)
        } else {
            return Color.gray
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
