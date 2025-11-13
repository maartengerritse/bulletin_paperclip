import SwiftUI

struct ImprovedBulletinView: View {
    @StateObject private var bulletinService = BulletinService()
    @StateObject private var voiceService = VoiceService()
    @State private var showSettings = false
    @State private var selectedDate = Date()
    @State private var showSplash = true
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack {
            if showSplash {
                SplashScreen(isShowing: $showSplash)
            } else {
                mainContent
            }
        }
    }

    private var mainContent: some View {
        NavigationView {
            ZStack {
                // Background
                Color(red: 0.98, green: 0.97, blue: 0.95)
                    .ignoresSafeArea()

                if bulletinService.isLoading {
                    ProgressView()
                        .scaleEffect(1.2)
                } else if let bulletin = bulletinService.bulletinData {
                    ZStack {
                        ScrollView {
                            VStack(spacing: 0) {
                                // Header
                                HeaderView(date: selectedDate)

                                // Improved Date Navigator with centered Today button
                                ImprovedDateNavigator(selectedDate: $selectedDate)
                                    .padding(.bottom, 16)

                                Divider()
                                    .background(Color(red: 0.2, green: 0.2, blue: 0.2))
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 16)

                                // Content sections
                                WeatherSectionView(weather: bulletin.weather)
                                    .padding(.horizontal, 24)
                                    .padding(.bottom, 32)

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
                                        changeDate(by: -1)
                                    } else if value.translation.width < -threshold {
                                        // Swipe left - next day
                                        changeDate(by: 1)
                                    }
                                    withAnimation(.spring(response: 0.3)) {
                                        dragOffset = 0
                                    }
                                }
                        )

                        // Enhanced floating player
                        EnhancedFloatingPlayer(voiceService: voiceService, bulletinData: bulletin, selectedDate: selectedDate)
                    }
                } else {
                    EmptyStateView()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape")
                            .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                ImprovedSettingsView(voiceService: voiceService)
            }
            .task {
                await bulletinService.fetchBulletinData()
            }
            .onChange(of: selectedDate) { _ in
                Task {
                    await bulletinService.fetchBulletinData()
                }
            }
        }
    }

    private func changeDate(by days: Int) {
        if let newDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
            withAnimation(.spring(response: 0.3)) {
                selectedDate = newDate
            }
        }
    }
}

// MARK: - Improved Date Navigator
struct ImprovedDateNavigator: View {
    @Binding var selectedDate: Date

    var body: some View {
        VStack(spacing: 12) {
            // Date display with picker
            Menu {
                DatePicker(
                    "Select Date",
                    selection: $selectedDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "calendar")
                        .font(.system(size: 14))
                        .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(dateTitle)
                            .font(.system(size: 16, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                        Text(dateSubtitle)
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                    }

                    Image(systemName: "chevron.down")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
            }

            // Navigation controls centered
            HStack(spacing: 16) {
                // Previous day
                Button(action: { changeDate(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                        .frame(width: 44, height: 44)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                }

                // Today button (always centered)
                if !Calendar.current.isDateInToday(selectedDate) {
                    Button(action: { selectedDate = Date() }) {
                        Text("Today")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color(red: 0.2, green: 0.5, blue: 0.8))
                            .cornerRadius(10)
                            .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                    }
                } else {
                    Spacer()
                        .frame(width: 80)
                }

                // Next day
                Button(action: { changeDate(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                        .frame(width: 44, height: 44)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private var dateTitle: String {
        if Calendar.current.isDateInToday(selectedDate) {
            return "Today"
        } else if Calendar.current.isDateInYesterday(selectedDate) {
            return "Yesterday"
        } else if Calendar.current.isDateInTomorrow(selectedDate) {
            return "Tomorrow"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE"
            return formatter.string(from: selectedDate)
        }
    }

    private var dateSubtitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: selectedDate)
    }

    private func changeDate(by days: Int) {
        if let newDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
            withAnimation(.spring(response: 0.3)) {
                selectedDate = newDate
            }
        }
    }
}
