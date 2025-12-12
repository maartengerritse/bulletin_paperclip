import Foundation

// MARK: - Source Connection
struct SourceConnection: Identifiable, Codable {
    let id: String
    let name: String
    let type: SourceType
    var isConnected: Bool
    var lastSync: Date?

    enum SourceType: String, Codable {
        case googleCalendar = "Google Calendar"
        case gmail = "Gmail"
        case weather = "Weather API"
        case news = "News API"
        case rss = "RSS Feed"
    }
}

// MARK: - Bulletin Section
struct BulletinSection: Identifiable, Codable, Equatable {
    let id: String
    let type: SectionType
    var isEnabled: Bool
    var order: Int

    enum SectionType: String, Codable, CaseIterable {
        case intro = "Intro"
        case calendar = "Calendar"
        case email = "Email"
        case weather = "Weather"
        case news = "News"
        case actionPoints = "Action Points"
        case outro = "Outro"
        // Legacy types for backward compatibility
        case greeting = "Greeting"

        var icon: String {
            switch self {
            case .intro, .greeting: return "hand.wave"
            case .calendar: return "calendar"
            case .email: return "envelope"
            case .weather: return "cloud.sun"
            case .news: return "newspaper"
            case .actionPoints: return "checkmark.circle"
            case .outro: return "sun.horizon"
            }
        }

        var description: String {
            switch self {
            case .intro, .greeting: return "Personalized morning introduction"
            case .calendar: return "Today's events and schedule"
            case .email: return "Recent email summaries"
            case .weather: return "Current weather and forecast"
            case .news: return "Latest headlines and stories"
            case .actionPoints: return "Key tasks and action items for today"
            case .outro: return "Daily recap and closing message"
            }
        }
    }
}

// MARK: - App Settings
class AppSettings: ObservableObject {
    @Published var sourceConnections: [SourceConnection]
    @Published var bulletinSections: [BulletinSection]

    init() {
        // Initialize default sources
        sourceConnections = [
            SourceConnection(id: "google_calendar", name: "Google Calendar", type: .googleCalendar, isConnected: false),
            SourceConnection(id: "gmail", name: "Gmail", type: .gmail, isConnected: false),
            SourceConnection(id: "openweather", name: "OpenWeather", type: .weather, isConnected: false),
            SourceConnection(id: "newsapi", name: "News API", type: .news, isConnected: false)
        ]

        // Initialize default bulletin sections in the required order
        bulletinSections = [
            BulletinSection(id: "intro", type: .intro, isEnabled: true, order: 0),
            BulletinSection(id: "calendar", type: .calendar, isEnabled: true, order: 1),
            BulletinSection(id: "email", type: .email, isEnabled: true, order: 2),
            BulletinSection(id: "weather", type: .weather, isEnabled: true, order: 3),
            BulletinSection(id: "news", type: .news, isEnabled: true, order: 4),
            BulletinSection(id: "action_points", type: .actionPoints, isEnabled: true, order: 5),
            BulletinSection(id: "outro", type: .outro, isEnabled: true, order: 6)
        ]
    }

    func toggleSource(_ sourceId: String) {
        if let index = sourceConnections.firstIndex(where: { $0.id == sourceId }) {
            sourceConnections[index].isConnected.toggle()
            if sourceConnections[index].isConnected {
                sourceConnections[index].lastSync = Date()
            }
        }
    }

    func toggleSection(_ sectionId: String) {
        if let index = bulletinSections.firstIndex(where: { $0.id == sectionId }) {
            bulletinSections[index].isEnabled.toggle()
        }
    }

    func reorderSections(from source: IndexSet, to destination: Int) {
        bulletinSections.move(fromOffsets: source, toOffset: destination)
        // Update order values
        for (index, _) in bulletinSections.enumerated() {
            bulletinSections[index].order = index
        }
    }
}
