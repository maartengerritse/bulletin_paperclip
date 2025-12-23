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

        // No data for future dates
        if date > Date() {
            bulletinData = nil
            isLoading = false
            return
        }

        if useBackend {
            // Fetch from backend (supports any past date or today)
            await fetchBackendBulletinData(for: date)
        } else if useRealData && googleAuthService.isAuthenticated {
            // Legacy mode: only today
            let calendar = Calendar.current
            if calendar.isDateInToday(date) {
                await fetchRealBulletinData(for: date)
            } else {
                // Past dates with legacy mode: no data
                bulletinData = nil
                isLoading = false
            }
        } else {
            // No backend, no auth: no data available
            bulletinData = nil
            isLoading = false
        }
    }

    // MARK: - Fetch Backend Bulletin Data
    private func fetchBackendBulletinData(for date: Date) async {
        // Ensure we have a user ID
        guard let userId = userId, !userId.isEmpty else {
            bulletinData = nil
            errorMessage = "No user ID configured"
            isLoading = false
            return
        }

        do {
            // Try to fetch bulletin for the specified date
            if let bulletin = try await backendAPIService.fetchBulletinForDate(userId: userId, date: date) {
                // Parse the bulletin blocks to extract real data
                print("Fetched bulletin successfully from backend, parsing blocks...")
                bulletinData = parseBulletinBlocks(bulletin.blocks ?? [], for: date)
                print("✓ Parsed bulletin data with \(bulletinData?.calendarEvents.count ?? 0) events, \(bulletinData?.emailSummaries.count ?? 0) emails")
            } else {
                // No bulletin exists for this date
                print("No bulletin exists for \(date)")
                bulletinData = nil
            }
        } catch {
            print("Failed to fetch bulletin from backend: \(error)")
            errorMessage = "Failed to load bulletin: \(error.localizedDescription)"
            bulletinData = nil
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

        // Create multiple date formatters to handle different ISO8601 formats
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let dateFormatterNoFractional = ISO8601DateFormatter()
        dateFormatterNoFractional.formatOptions = [.withInternetDateTime]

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

                            // Try parsing with both formatters
                            let startTime = dateFormatter.date(from: startTimeStr)
                                         ?? dateFormatterNoFractional.date(from: startTimeStr)
                                         ?? Date()
                            let endTime = dateFormatter.date(from: endTimeStr)
                                       ?? dateFormatterNoFractional.date(from: endTimeStr)
                                       ?? Date()
                            let location = eventDict["location"] as? String

                            print("  📅 Parsing event: \(title)")
                            print("    Start time string: \(startTimeStr)")
                            print("    Parsed start time: \(startTime)")
                            print("    End time string: \(endTimeStr)")
                            print("    Parsed end time: \(endTime)")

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

                            let receivedDate = dateFormatter.date(from: receivedDateStr)
                                            ?? dateFormatterNoFractional.date(from: receivedDateStr)
                                            ?? Date()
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

                            let publishedDate = dateFormatter.date(from: publishedDateStr)
                                             ?? dateFormatterNoFractional.date(from: publishedDateStr)
                                             ?? Date()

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

        // Refresh bulletin data
        Task {
            await fetchBulletinData()
        }
    }
}
