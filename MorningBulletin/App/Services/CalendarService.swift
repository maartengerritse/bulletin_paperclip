import Foundation

// MARK: - Calendar Service
class CalendarService {
    private let authService: GoogleAuthService

    init(authService: GoogleAuthService) {
        self.authService = authService
    }

    // MARK: - Fetch Today's Events
    func fetchTodaysEvents() async throws -> [CalendarEvent] {
        guard let accessToken = await authService.getAccessToken() else {
            throw CalendarError.notAuthenticated
        }

        // Set time range for today
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!

        let timeMin = ISO8601DateFormatter().string(from: startOfDay)
        let timeMax = ISO8601DateFormatter().string(from: endOfDay)

        // Build URL
        var components = URLComponents(string: "https://www.googleapis.com/calendar/v3/calendars/primary/events")!
        components.queryItems = [
            URLQueryItem(name: "timeMin", value: timeMin),
            URLQueryItem(name: "timeMax", value: timeMax),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime"),
            URLQueryItem(name: "maxResults", value: "10")
        ]

        guard let url = components.url else {
            throw CalendarError.invalidURL
        }

        // Create request
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        // Execute request
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CalendarError.invalidResponse
        }

        // Check for authentication errors
        if httpResponse.statusCode == 401 {
            // Try to refresh token and retry
            try await authService.refreshTokenIfNeeded()
            return try await fetchTodaysEvents()
        }

        guard httpResponse.statusCode == 200 else {
            throw CalendarError.requestFailed(statusCode: httpResponse.statusCode)
        }

        // Parse response
        let calendarResponse = try JSONDecoder().decode(GoogleCalendarResponse.self, from: data)

        // Convert to our CalendarEvent model
        return calendarResponse.items.compactMap { item in
            guard let start = item.start.dateTime ?? item.start.date,
                  let end = item.end.dateTime ?? item.end.date else {
                return nil
            }

            return CalendarEvent(
                title: item.summary ?? "Untitled Event",
                startTime: start,
                endTime: end,
                location: item.location
            )
        }
    }

    // MARK: - Fetch Events for Date Range
    func fetchEvents(from startDate: Date, to endDate: Date) async throws -> [CalendarEvent] {
        guard let accessToken = await authService.getAccessToken() else {
            throw CalendarError.notAuthenticated
        }

        let timeMin = ISO8601DateFormatter().string(from: startDate)
        let timeMax = ISO8601DateFormatter().string(from: endDate)

        var components = URLComponents(string: "https://www.googleapis.com/calendar/v3/calendars/primary/events")!
        components.queryItems = [
            URLQueryItem(name: "timeMin", value: timeMin),
            URLQueryItem(name: "timeMax", value: timeMax),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime"),
            URLQueryItem(name: "maxResults", value: "50")
        ]

        guard let url = components.url else {
            throw CalendarError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CalendarError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            try await authService.refreshTokenIfNeeded()
            return try await fetchEvents(from: startDate, to: endDate)
        }

        guard httpResponse.statusCode == 200 else {
            throw CalendarError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let calendarResponse = try JSONDecoder().decode(GoogleCalendarResponse.self, from: data)

        return calendarResponse.items.compactMap { item in
            guard let start = item.start.dateTime ?? item.start.date,
                  let end = item.end.dateTime ?? item.end.date else {
                return nil
            }

            return CalendarEvent(
                title: item.summary ?? "Untitled Event",
                startTime: start,
                endTime: end,
                location: item.location
            )
        }
    }
}

// MARK: - Google Calendar Response Models
private struct GoogleCalendarResponse: Codable {
    let items: [GoogleCalendarEvent]
}

private struct GoogleCalendarEvent: Codable {
    let summary: String?
    let location: String?
    let start: GoogleEventDateTime
    let end: GoogleEventDateTime
}

private struct GoogleEventDateTime: Codable {
    let dateTime: Date?
    let date: Date?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Try to decode dateTime (for events with specific times)
        if let dateTimeString = try? container.decode(String.self, forKey: .dateTime) {
            let formatter = ISO8601DateFormatter()
            self.dateTime = formatter.date(from: dateTimeString)
            self.date = nil
        }
        // Try to decode date (for all-day events)
        else if let dateString = try? container.decode(String.self, forKey: .date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            self.date = formatter.date(from: dateString)
            self.dateTime = nil
        } else {
            self.dateTime = nil
            self.date = nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case dateTime, date
    }
}

// MARK: - Calendar Error
enum CalendarError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case invalidResponse
    case requestFailed(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated with Google"
        case .invalidURL:
            return "Invalid calendar URL"
        case .invalidResponse:
            return "Invalid response from calendar API"
        case .requestFailed(let statusCode):
            return "Calendar request failed with status code: \(statusCode)"
        }
    }
}
