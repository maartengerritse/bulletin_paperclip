import Foundation

@MainActor
class BulletinService: ObservableObject {
    @Published var bulletinData: BulletinData?
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Services
    let googleAuthService: GoogleAuthService
    let calendarService: CalendarService
    let gmailService: GmailService
    let newsService: NewsService
    let weatherService: WeatherService

    // Settings
    @Published var useRealData = false
    @Published var defaultLocation = "London"

    init() {
        self.googleAuthService = GoogleAuthService()
        self.calendarService = CalendarService(authService: googleAuthService)
        self.gmailService = GmailService(authService: googleAuthService)
        self.newsService = NewsService()
        self.weatherService = WeatherService()

        // Load saved authentication state
        googleAuthService.loadSavedToken()

        // Load user preference for real data
        self.useRealData = UserDefaults.standard.bool(forKey: "useRealData")
        self.defaultLocation = UserDefaults.standard.string(forKey: "defaultLocation") ?? "London"
    }

    // MARK: - Fetch Bulletin Data
    func fetchBulletinData(for date: Date = Date()) async {
        isLoading = true
        errorMessage = nil

        // Only show data for today and past days
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            if useRealData && googleAuthService.isAuthenticated {
                // Fetch real data from APIs
                await fetchRealBulletinData(for: date)
            } else {
                // Return placeholder data
                let data = createPlaceholderData(for: date)
                bulletinData = data
                isLoading = false
            }
        } else if date < Date() {
            // Past dates: show placeholder data
            let data = createPlaceholderData(for: date)
            bulletinData = data
            isLoading = false
        } else {
            // Future dates: no data available
            bulletinData = nil
            isLoading = false
        }
    }

    // MARK: - Fetch Real Bulletin Data
    private func fetchRealBulletinData(for date: Date) async {
        var calendarEvents: [CalendarEvent] = []
        var emailSummaries: [EmailSummary] = []
        var newsArticles: [NewsArticle] = []
        var weather: WeatherInfo?

        // Capture main actor values before task group
        let location = defaultLocation

        // Fetch data from all services concurrently
        await withTaskGroup(of: Void.self) { group in
            // Fetch calendar events
            group.addTask {
                do {
                    calendarEvents = try await self.calendarService.fetchTodaysEvents()
                } catch {
                    print("Failed to fetch calendar events: \(error)")
                }
            }

            // Fetch emails
            group.addTask {
                do {
                    emailSummaries = try await self.gmailService.fetchRecentEmails(maxResults: 5)
                } catch {
                    print("Failed to fetch emails: \(error)")
                }
            }

            // Fetch news
            group.addTask {
                do {
                    newsArticles = try await self.newsService.fetchTopHeadlines(maxResults: 5)
                } catch {
                    print("Failed to fetch news: \(error)")
                }
            }

            // Fetch weather
            group.addTask {
                do {
                    weather = try await self.weatherService.fetchWeather(city: location)
                } catch {
                    print("Failed to fetch weather: \(error)")
                    // Fallback to placeholder weather
                    weather = WeatherInfo(
                        temperature: 18.5,
                        condition: "Partly Cloudy",
                        high: 22.0,
                        low: 15.0,
                        humidity: 65,
                        location: location
                    )
                }
            }
        }

        // Use placeholder weather if fetch failed
        let finalWeather = weather ?? WeatherInfo(
            temperature: 18.5,
            condition: "Partly Cloudy",
            high: 22.0,
            low: 15.0,
            humidity: 65,
            location: location
        )

        let data = BulletinData(
            date: date,
            calendarEvents: calendarEvents,
            emailSummaries: emailSummaries,
            newsArticles: newsArticles,
            weather: finalWeather
        )

        self.bulletinData = data
        self.isLoading = false
    }

    // MARK: - Toggle Real Data
    func toggleRealData() {
        useRealData.toggle()
        UserDefaults.standard.set(useRealData, forKey: "useRealData")

        // Refresh data with new setting
        Task {
            await fetchBulletinData()
        }
    }

    // MARK: - Sign In to Google
    func signInToGoogle() async throws {
        try await googleAuthService.signIn()

        // Enable real data after successful sign in
        self.useRealData = true
        UserDefaults.standard.set(true, forKey: "useRealData")

        // Fetch data after sign in
        await fetchBulletinData()
    }

    // MARK: - Sign Out
    func signOut() {
        googleAuthService.signOut()
        useRealData = false
        UserDefaults.standard.set(false, forKey: "useRealData")

        // Refresh with placeholder data
        Task {
            await fetchBulletinData()
        }
    }

    // MARK: - Placeholder Data
    private func createPlaceholderData(for date: Date) -> BulletinData {
        let calendar = Calendar.current
        let now = date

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
