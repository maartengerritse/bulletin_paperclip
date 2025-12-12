import Foundation

// MARK: - Calendar Event
struct CalendarEvent: Identifiable, Codable {
    let id: UUID
    let title: String
    let startTime: Date
    let endTime: Date
    let location: String?

    init(id: UUID = UUID(), title: String, startTime: Date, endTime: Date, location: String? = nil) {
        self.id = id
        self.title = title
        self.startTime = startTime
        self.endTime = endTime
        self.location = location
    }
}

// MARK: - Email Summary
struct EmailSummary: Identifiable, Codable {
    let id: UUID
    let from: String
    let subject: String
    let snippet: String
    let receivedDate: Date
    let isImportant: Bool

    init(id: UUID = UUID(), from: String, subject: String, snippet: String, receivedDate: Date, isImportant: Bool = false) {
        self.id = id
        self.from = from
        self.subject = subject
        self.snippet = snippet
        self.receivedDate = receivedDate
        self.isImportant = isImportant
    }
}

// MARK: - News Article
struct NewsArticle: Identifiable, Codable {
    let id: UUID
    let title: String
    let summary: String
    let source: String
    let publishedDate: Date
    let category: String

    init(id: UUID = UUID(), title: String, summary: String, source: String, publishedDate: Date, category: String) {
        self.id = id
        self.title = title
        self.summary = summary
        self.source = source
        self.publishedDate = publishedDate
        self.category = category
    }
}

// MARK: - Weather Info
struct WeatherInfo: Codable {
    let temperature: Double
    let condition: String
    let high: Double
    let low: Double
    let humidity: Int
    let location: String

    init(temperature: Double, condition: String, high: Double, low: Double, humidity: Int, location: String) {
        self.temperature = temperature
        self.condition = condition
        self.high = high
        self.low = low
        self.humidity = humidity
        self.location = location
    }
}

// MARK: - Bulletin Data
struct BulletinData: Codable {
    let date: Date
    let calendarEvents: [CalendarEvent]
    let emailSummaries: [EmailSummary]
    let newsArticles: [NewsArticle]
    let weather: WeatherInfo?

    init(date: Date = Date(), calendarEvents: [CalendarEvent], emailSummaries: [EmailSummary], newsArticles: [NewsArticle], weather: WeatherInfo?) {
        self.date = date
        self.calendarEvents = calendarEvents
        self.emailSummaries = emailSummaries
        self.newsArticles = newsArticles
        self.weather = weather
    }
}

// MARK: - Voice Option
struct VoiceOption: Identifiable, Codable {
    let id: String
    let name: String
    let gender: Gender
    let age: AgeGroup
    let accent: Accent

    enum Gender: String, Codable, CaseIterable {
        case male = "Male"
        case female = "Female"
    }

    enum AgeGroup: String, Codable, CaseIterable {
        case young = "Young"
        case middle = "Middle-aged"
        case mature = "Mature"
    }

    enum Accent: String, Codable, CaseIterable {
        case us = "US English"
        case british = "British English"
    }
}
