import SwiftUI

struct ImprovedBulletinView: View {
    @StateObject private var bulletinService = BulletinService()
    @StateObject private var voiceService = VoiceService()
    @StateObject private var userSettings = UserSettings()
    @State private var showSettings = false
    @State private var selectedDate = Date()
    @State private var showSplash = true
    @State private var showOnboarding = false
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack {
            if showSplash {
                SplashScreen(isShowing: $showSplash)
            } else {
                mainContent
            }
        }
        .onAppear {
            // Check if onboarding should be shown after view appears
            if !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") {
                // Delay slightly to avoid conflicts with splash screen
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showOnboarding = true
                }
            }
        }
    }

    private var mainContent: some View {
        NavigationView {
            ZStack {
                // Background
                userSettings.backgroundColor.color
                    .ignoresSafeArea()

                if bulletinService.isLoading {
                    ProgressView()
                        .scaleEffect(1.2)
                } else if let bulletin = bulletinService.bulletinData {
                    ZStack {
                        ScrollView {
                            VStack(spacing: 0) {
                                // BULLETIN Logo
                                Image("BULLETIN")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 32)
                                    .padding(.bottom, 4)
                                    .offset(y: -8)

                                // Improved Date Navigator with centered Today button
                                ImprovedDateNavigator(selectedDate: $selectedDate)
                                    .padding(.bottom, 8)

                                // Daily briefing summary
                                DailyBriefingSummary(bulletinData: bulletin)
                                    .padding(.horizontal, 24)
                                    .padding(.bottom, 20)

                                Divider()
                                    .background(Color(red: 0.2, green: 0.2, blue: 0.2))
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 16)

                                // Content sections
                                if let weather = bulletin.weather {
                                    WeatherSectionView(weather: weather)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }

                                if !bulletin.calendarEvents.isEmpty {
                                    CalendarSectionView(events: bulletin.calendarEvents)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }

                                if !bulletin.emailSummaries.isEmpty {
                                    EmailSectionView(emails: bulletin.emailSummaries)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }

                                if !bulletin.newsArticles.isEmpty {
                                    NewsSectionView(articles: bulletin.newsArticles)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }
                            }
                            .padding(.bottom, 160)
                        }
                        .offset(x: dragOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    dragOffset = value.translation.width
                                }
                                .onEnded { value in
                                    let threshold: CGFloat = 100
                                    if value.translation.width > threshold {
                                        // Swipe right - previous day
                                        let impact = UIImpactFeedbackGenerator(style: .light)
                                        impact.impactOccurred()
                                        changeDate(by: -1)
                                    } else if value.translation.width < -threshold {
                                        // Swipe left - next day
                                        let impact = UIImpactFeedbackGenerator(style: .light)
                                        impact.impactOccurred()
                                        changeDate(by: 1)
                                    }
                                    withAnimation(.spring(response: 0.3)) {
                                        dragOffset = 0
                                    }
                                }
                        )

                        // Enhanced floating player
                        EnhancedFloatingPlayer(voiceService: voiceService, userSettings: userSettings, bulletinData: bulletin, selectedDate: selectedDate)
                    }
                } else {
                    VStack(spacing: 0) {
                        // BULLETIN Logo
                        Image("BULLETIN")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 32)
                            .padding(.top, 8)
                            .padding(.bottom, 8)

                        // Improved Date Navigator with centered Today button
                        ImprovedDateNavigator(selectedDate: $selectedDate)
                            .padding(.bottom, 12)

                        Spacer()

                        // Contextual empty state
                        VStack(spacing: 12) {
                            Image(systemName: emptyStateIcon)
                                .font(.system(size: 48))
                                .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))

                            Text(emptyStateTitle)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                            Text(emptyStateMessage)
                                .font(.system(size: 15, weight: .regular, design: .serif))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 48)
                        }

                        Spacer()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        showSettings = true
                    }) {
                        Image(systemName: "gearshape")
                            .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                ImprovedSettingsView(voiceService: voiceService, userSettings: userSettings, bulletinService: bulletinService, showOnboarding: $showOnboarding)
            }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView(hasCompletedOnboarding: .constant(true))
            }
            .task {
                await bulletinService.fetchBulletinData(for: selectedDate)
            }
            .onChange(of: selectedDate) { _ in
                Task {
                    await bulletinService.fetchBulletinData(for: selectedDate)
                }
            }
        }
    }

    private func changeDate(by days: Int) {
        if let newDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
            // Haptic feedback
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()

            withAnimation(.spring(response: 0.3)) {
                selectedDate = newDate
            }
        }
    }

    // MARK: - Empty State Helpers
    private var emptyStateIcon: String {
        if selectedDate > Date() {
            return "calendar.badge.clock"
        } else if bulletinService.errorMessage != nil {
            return "exclamationmark.triangle"
        } else {
            return "doc.text.magnifyingglass"
        }
    }

    private var emptyStateTitle: String {
        if selectedDate > Date() {
            return "Future Date"
        } else if bulletinService.errorMessage != nil {
            return "Unable to Load"
        } else {
            return "No Bulletin"
        }
    }

    private var emptyStateMessage: String {
        if selectedDate > Date() {
            return "Bulletins are not available for future dates"
        }
        if let error = bulletinService.errorMessage {
            return error
        }
        if Calendar.current.isDateInToday(selectedDate) {
            return "No bulletin has been generated for today yet"
        }
        return "No bulletin was generated for this day"
    }
}

// MARK: - Improved Date Navigator
struct ImprovedDateNavigator: View {
    @Binding var selectedDate: Date

    var body: some View {
        HStack(spacing: 16) {
            // Previous day button
            Button(action: { changeDate(by: -1) }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                    .frame(width: 36, height: 36)
            }

            Spacer()

            // Date display (centered)
            VStack(alignment: .center, spacing: 6) {
                Text(dateTitle)
                    .font(.system(size: 18, weight: .bold, design: .default))
                    .tracking(2.0)
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text(dateSubtitle)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
            }

            Spacer()

            // Next day button
            Button(action: { changeDate(by: 1) }) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                    .frame(width: 36, height: 36)
            }
        }
        .padding(.horizontal, 24)
    }

    private var dateTitle: String {
        if Calendar.current.isDateInToday(selectedDate) {
            return "TODAY"
        } else if Calendar.current.isDateInYesterday(selectedDate) {
            return "YESTERDAY"
        } else if Calendar.current.isDateInTomorrow(selectedDate) {
            return "TOMORROW"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE"
            return formatter.string(from: selectedDate).uppercased()
        }
    }

    private var dateSubtitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        let dateString = formatter.string(from: selectedDate)

        // Add ordinal suffix (st, nd, rd, th)
        let calendar = Calendar.current
        let day = calendar.component(.day, from: selectedDate)
        let ordinalSuffix = getOrdinalSuffix(for: day)

        return dateString + ordinalSuffix
    }

    private func getOrdinalSuffix(for day: Int) -> String {
        switch day {
        case 1, 21, 31:
            return "st"
        case 2, 22:
            return "nd"
        case 3, 23:
            return "rd"
        default:
            return "th"
        }
    }

    private func changeDate(by days: Int) {
        if let newDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
            // Haptic feedback
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()

            withAnimation(.spring(response: 0.3)) {
                selectedDate = newDate
            }
        }
    }
}

// MARK: - Daily Briefing Summary
struct DailyBriefingSummary: View {
    let bulletinData: BulletinData

    var body: some View {
        Text(generateBriefing())
            .font(.system(size: 15, weight: .regular, design: .serif))
            .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
            .lineSpacing(6)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func generateBriefing() -> AttributedString {
        var parts: [String] = []

        // Greeting
        let greeting = "Good morning"
        parts.append(greeting)

        // Calendar events
        if !bulletinData.calendarEvents.isEmpty {
            let firstEvent = bulletinData.calendarEvents[0]
            let eventTime = formatEventTime(firstEvent.startTime)
            parts.append("you have **\(firstEvent.title)** at \(eventTime)")
        }

        // Emails
        if !bulletinData.emailSummaries.isEmpty {
            let emailCount = min(2, bulletinData.emailSummaries.count)
            for i in 0..<emailCount {
                let email = bulletinData.emailSummaries[i]
                let sender = email.from
                let subject = email.subject

                if i == 0 {
                    parts.append("**\(sender)** sent you a message about **\(subject)**")
                } else {
                    parts.append("also **\(sender)** reached out regarding **\(subject)**")
                }
            }
        }

        // Weather (only if available)
        if let weather = bulletinData.weather {
            let temp = weather.temperature
            parts.append("and it's **\(Int(temp))°** outside")
        }

        // Join all parts into a flowing sentence
        var briefingText = parts.joined(separator: ", ")

        // Clean up the sentence structure
        briefingText = briefingText.replacingOccurrences(of: ", and ", with: ", and ")
        briefingText = briefingText.replacingOccurrences(of: ", also ", with: ", and ")

        // Convert to AttributedString to support markdown
        do {
            return try AttributedString(markdown: briefingText)
        } catch {
            return AttributedString(briefingText)
        }
    }

    private func formatEventTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
