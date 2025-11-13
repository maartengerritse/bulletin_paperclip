import SwiftUI

struct BulletinView: View {
    @StateObject private var bulletinService = BulletinService()
    @StateObject private var voiceService = VoiceService()
    @State private var showSettings = false
    @State private var selectedDate = Date()

    var body: some View {
        NavigationView {
            ZStack {
                // Background - clean, paper-like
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

                                // Date Navigator
                                DateNavigator(selectedDate: $selectedDate)
                                    .padding(.bottom, 16)

                                Divider()
                                    .background(Color(red: 0.2, green: 0.2, blue: 0.2))
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 16)

                                // Weather Section
                                WeatherSectionView(weather: bulletin.weather)
                                    .padding(.horizontal, 24)
                                    .padding(.bottom, 32)

                                // Calendar Section
                                if !bulletin.calendarEvents.isEmpty {
                                    CalendarSectionView(events: bulletin.calendarEvents)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }

                                // Email Section
                                if !bulletin.emailSummaries.isEmpty {
                                    EmailSectionView(emails: bulletin.emailSummaries)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }

                                // News Section
                                if !bulletin.newsArticles.isEmpty {
                                    NewsSectionView(articles: bulletin.newsArticles)
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 32)
                                }
                            }
                            .padding(.bottom, 140) // Space for floating player
                        }

                        // Floating audio player at bottom
                        FloatingAudioPlayer(voiceService: voiceService, bulletinData: bulletin)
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
                NewSettingsView(voiceService: voiceService, bulletinService: bulletinService)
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
}

// MARK: - Header View
struct HeaderView: View {
    let date: Date

    var body: some View {
        VStack(spacing: 8) {
            Text("MORNING BULLETIN")
                .font(.system(size: 14, weight: .medium, design: .serif))
                .tracking(3)
                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                .padding(.top, 24)

            Text(formattedDate)
                .font(.system(size: 32, weight: .light, design: .serif))
                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

            Text(formattedTime)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
        }
        .padding(.bottom, 24)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: date)
    }

    private var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Empty State
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 60))
                .foregroundColor(Color(red: 0.7, green: 0.7, blue: 0.7))

            Text("No bulletin available")
                .font(.system(size: 18, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
        }
    }
}

struct BulletinView_Previews: PreviewProvider {
    static var previews: some View {
        BulletinView()
    }
}
