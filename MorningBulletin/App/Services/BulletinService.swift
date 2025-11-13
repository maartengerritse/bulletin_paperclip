import Foundation

class BulletinService: ObservableObject {
    @Published var bulletinData: BulletinData?
    @Published var isLoading = false
    @Published var errorMessage: String?

    // MARK: - Fetch Bulletin Data
    func fetchBulletinData() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }

        // Simulate network delay
        try? await Task.sleep(nanoseconds: 1_000_000_000)

        // For now, return placeholder data
        let data = createPlaceholderData()

        await MainActor.run {
            bulletinData = data
            isLoading = false
        }
    }

    // MARK: - Placeholder Data
    private func createPlaceholderData() -> BulletinData {
        let calendar = Calendar.current
        let now = Date()

        // Calendar Events
        let events = [
            CalendarEvent(
                title: "Team Standup",
                startTime: calendar.date(byAdding: .hour, value: 2, to: now)!,
                endTime: calendar.date(byAdding: .hour, value: 2, to: now)!.addingTimeInterval(1800),
                location: "Conference Room A"
            ),
            CalendarEvent(
                title: "Lunch with Sarah",
                startTime: calendar.date(byAdding: .hour, value: 5, to: now)!,
                endTime: calendar.date(byAdding: .hour, value: 6, to: now)!,
                location: "The Garden Café"
            ),
            CalendarEvent(
                title: "Product Review",
                startTime: calendar.date(byAdding: .hour, value: 7, to: now)!,
                endTime: calendar.date(byAdding: .hour, value: 8, to: now)!,
                location: nil
            )
        ]

        // Email Summaries
        let emails = [
            EmailSummary(
                from: "James Wilson",
                subject: "Q4 Budget Proposal",
                snippet: "Hi team, I've attached the revised budget proposal for Q4. Please review before our meeting tomorrow...",
                receivedDate: calendar.date(byAdding: .hour, value: -2, to: now)!,
                isImportant: true
            ),
            EmailSummary(
                from: "Marketing Team",
                subject: "Campaign Performance Update",
                snippet: "Great news! Our latest campaign exceeded expectations with a 34% increase in engagement...",
                receivedDate: calendar.date(byAdding: .hour, value: -5, to: now)!,
                isImportant: false
            ),
            EmailSummary(
                from: "Sarah Chen",
                subject: "Re: Project Timeline",
                snippet: "Thanks for the update. I think we can move the deadline to next Friday if needed...",
                receivedDate: calendar.date(byAdding: .hour, value: -8, to: now)!,
                isImportant: false
            )
        ]

        // News Articles
        let news = [
            NewsArticle(
                title: "Global Markets Show Strong Recovery",
                summary: "Stock markets across major economies posted significant gains following positive economic indicators and renewed investor confidence.",
                source: "Financial Times",
                publishedDate: calendar.date(byAdding: .hour, value: -3, to: now)!,
                category: "Business"
            ),
            NewsArticle(
                title: "New Climate Agreement Reached",
                summary: "World leaders have reached a landmark agreement on climate action, committing to ambitious emission reduction targets.",
                source: "BBC News",
                publishedDate: calendar.date(byAdding: .hour, value: -5, to: now)!,
                category: "World"
            ),
            NewsArticle(
                title: "Tech Innovation Breakthrough",
                summary: "Researchers announce a major breakthrough in quantum computing that could revolutionize data processing.",
                source: "The Guardian",
                publishedDate: calendar.date(byAdding: .hour, value: -7, to: now)!,
                category: "Technology"
            )
        ]

        // Weather
        let weather = WeatherInfo(
            temperature: 18.5,
            condition: "Partly Cloudy",
            high: 22.0,
            low: 15.0,
            humidity: 65,
            location: "London"
        )

        return BulletinData(
            date: now,
            calendarEvents: events,
            emailSummaries: emails,
            newsArticles: news,
            weather: weather
        )
    }
}
