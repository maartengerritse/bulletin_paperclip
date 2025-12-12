import Foundation

@MainActor
class BulletinService: ObservableObject {
    @Published var bulletinData: BulletinData?
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Services
    let backendAPIService: BackendAPIService

    // Legacy services (to be removed)
    let googleAuthService: GoogleAuthService
    let calendarService: CalendarService
    let gmailService: GmailService
    let newsService: NewsService
    let weatherService: WeatherService

    // Settings
    @Published var useRealData = false
    @Published var useBackend = true  // New: use backend by default
    @Published var defaultLocation = "London"

    // User ID for backend
    private var userId: String? {
        get { UserDefaults.standard.string(forKey: "backendUserId") }
        set { UserDefaults.standard.set(newValue, forKey: "backendUserId") }
    }

    init() {
        self.backendAPIService = BackendAPIService()

        // Legacy services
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
            if useBackend {
                // Fetch from backend
                await fetchBackendBulletinData(for: date)
            } else if useRealData && googleAuthService.isAuthenticated {
                // Legacy: Fetch real data from APIs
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

    // MARK: - Fetch Backend Bulletin Data
    private func fetchBackendBulletinData(for date: Date) async {
        // Ensure we have a user ID
        guard let userId = userId, !userId.isEmpty else {
            // No user ID set, show placeholder data
            print("No user ID set, using placeholder data")
            bulletinData = createPlaceholderData(for: date)
            isLoading = false
            return
        }

        do {
            // Try to fetch existing bulletin
            if let bulletin = try await backendAPIService.fetchTodayBulletin(userId: userId) {
                // Parse the bulletin blocks to extract real data
                print("Fetched bulletin successfully from backend, parsing blocks...")
                bulletinData = parseBulletinBlocks(bulletin.blocks ?? [], for: date)
                print("✓ Parsed bulletin data with \(bulletinData?.calendarEvents.count ?? 0) events, \(bulletinData?.emailSummaries.count ?? 0) emails")
            } else {
                // No bulletin exists, use placeholder
                print("No bulletin exists for today")
                bulletinData = createPlaceholderData(for: date)
            }
        } catch {
            print("Failed to fetch bulletin from backend: \(error)")
            errorMessage = "Failed to fetch bulletin: \(error.localizedDescription)"
            // Fallback to placeholder data
            bulletinData = createPlaceholderData(for: date)
        }

        isLoading = false
    }

    // MARK: - Parse Bulletin Blocks
    private func parseBulletinBlocks(_ blocks: [[String: Any]], for date: Date) -> BulletinData {
        print("🔍 Parsing \(blocks.count) blocks from bulletin")

        // Debug: print all block keys and types
        for (index, block) in blocks.enumerated() {
            print("  Block \(index): \(block.keys.joined(separator: ", "))")
            if let type = block["type"] as? String {
                print("    Type: \(type)")
                if let data = block["data"] as? [String: Any] {
                    print("    Data keys: \(data.keys.joined(separator: ", "))")
                    if type == "calendar", let events = data["events"] as? [[String: Any]] {
                        print("    📅 Found \(events.count) events in data")
                    }
                    if type == "email", let emails = data["emails"] as? [[String: Any]] {
                        print("    📧 Found \(emails.count) emails in data")
                    }
                } else {
                    print("    ⚠️ No data field or not a dictionary")
                }
            }
        }

        var calendarEvents: [CalendarEvent] = []
        var emailSummaries: [EmailSummary] = []
        var newsArticles: [NewsArticle] = []
        var weather: WeatherInfo?

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        for block in blocks {
            guard let type = block["type"] as? String,
                  let data = block["data"] as? [String: Any] else {
                print("  ⚠️ Skipping block without type or data")
                continue
            }

            switch type {
            case "calendar":
                if let events = data["events"] as? [[String: Any]] {
                    print("📅 Parsing \(events.count) calendar events from bulletin block")
                    for eventDict in events {
                        if let title = eventDict["title"] as? String,
                           let startTimeStr = eventDict["start_time"] as? String,
                           let endTimeStr = eventDict["end_time"] as? String {

                            let startTime = dateFormatter.date(from: startTimeStr) ?? Date()
                            let endTime = dateFormatter.date(from: endTimeStr) ?? Date()
                            let location = eventDict["location"] as? String

                            calendarEvents.append(CalendarEvent(
                                title: title,
                                startTime: startTime,
                                endTime: endTime,
                                location: location
                            ))
                            print("  ✓ Parsed event: \(title) at \(startTime)")
                        }
                    }
                }

            case "email":
                if let emails = data["emails"] as? [[String: Any]] {
                    print("📧 Parsing \(emails.count) emails from bulletin block")
                    for emailDict in emails {
                        if let from = emailDict["from"] as? String,
                           let subject = emailDict["subject"] as? String,
                           let snippet = emailDict["snippet"] as? String,
                           let receivedDateStr = emailDict["date"] as? String {

                            let receivedDate = dateFormatter.date(from: receivedDateStr) ?? Date()
                            let isImportant = emailDict["is_important"] as? Bool ?? false

                            emailSummaries.append(EmailSummary(
                                from: from,
                                subject: subject,
                                snippet: snippet,
                                receivedDate: receivedDate,
                                isImportant: isImportant
                            ))
                            print("  ✓ Parsed email from: \(from)")
                        }
                    }
                }

            case "news":
                if let articles = data["articles"] as? [[String: Any]] {
                    for articleDict in articles {
                        if let title = articleDict["title"] as? String,
                           let summary = articleDict["description"] as? String,
                           let source = articleDict["source"] as? String,
                           let publishedDateStr = articleDict["published_at"] as? String,
                           let category = articleDict["category"] as? String {

                            let publishedDate = dateFormatter.date(from: publishedDateStr) ?? Date()

                            newsArticles.append(NewsArticle(
                                title: title,
                                summary: summary,
                                source: source,
                                publishedDate: publishedDate,
                                category: category
                            ))
                        }
                    }
                }

            case "weather":
                // Weather data is nested under data["weather"]
                if let weatherData = data["weather"] as? [String: Any],
                   let temp = weatherData["temperature"] as? Double,
                   let condition = weatherData["condition"] as? String,
                   let high = weatherData["high"] as? Double,
                   let low = weatherData["low"] as? Double,
                   let humidity = weatherData["humidity"] as? Int,
                   let location = weatherData["location"] as? String {

                    print("🌤️ Parsing weather from bulletin block")
                    print("  Temperature: \(temp)°C")
                    print("  Condition: \(condition)")
                    print("  High: \(high)°C, Low: \(low)°C")
                    print("  Location: \(location)")

                    weather = WeatherInfo(
                        temperature: temp,
                        condition: condition,
                        high: high,
                        low: low,
                        humidity: humidity,
                        location: location
                    )
                }

            default:
                break
            }
        }

        // Only use weather if it was found in the bulletin data (no placeholder)
        return BulletinData(
            date: date,
            calendarEvents: calendarEvents,
            emailSummaries: emailSummaries,
            newsArticles: newsArticles,
            weather: weather
        )
    }

    // MARK: - Create Test User
    private func createTestUser() async throws -> String {
        // Create a test user with default settings
        let email = "test@example.com"
        let name = "Test User"
        let timezone = TimeZone.current.identifier
        let bulletinTime = "07:30"
        let tone = "neutral"
        let hosts: [[String: String]] = [
            ["id": "1", "name": "Emma", "role": "host1"],
            ["id": "2", "name": "James", "role": "host2"]
        ]
        let blocks: [[String: Any]] = [
            ["id": "greeting", "type": "greeting", "position": 0, "enabled": true],
            ["id": "weather", "type": "weather", "position": 1, "enabled": true],
            ["id": "calendar", "type": "calendar", "position": 2, "enabled": true],
            ["id": "email", "type": "email", "position": 3, "enabled": true],
            ["id": "news", "type": "news", "position": 4, "enabled": true]
        ]

        return try await backendAPIService.createUser(
            email: email,
            name: name,
            timezone: timezone,
            bulletinTime: bulletinTime,
            tone: tone,
            hosts: hosts,
            blocks: blocks
        )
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
                    // Don't set placeholder - leave weather as nil
                }
            }
        }

        // Use weather only if successfully fetched (no placeholder)
        let data = BulletinData(
            date: date,
            calendarEvents: calendarEvents,
            emailSummaries: emailSummaries,
            newsArticles: newsArticles,
            weather: weather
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

        // Don't include weather in placeholder data (no location available)
        return BulletinData(
            date: now,
            calendarEvents: events,
            emailSummaries: emails,
            newsArticles: news,
            weather: nil
        )
    }
}
