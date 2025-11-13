import Foundation

// MARK: - API Configuration
struct APIConfiguration {
    // MARK: - Google API
    static let googleClientID = "YOUR_GOOGLE_CLIENT_ID" // Replace with your Google OAuth Client ID
    static let googleRedirectURI = "com.googleusercontent.apps.YOUR_CLIENT_ID:/oauthredirect"

    // MARK: - News API
    // Get your free API key from https://newsapi.org/
    static let newsAPIKey = "463b0827c59c41ce914fdc0e37d8c326"
    static let newsAPIBaseURL = "https://newsapi.org/v2"

    // MARK: - Weather API
    // Get your free API key from https://openweathermap.org/api
    static let weatherAPIKey = "YOUR_OPENWEATHERMAP_API_KEY"
    static let weatherAPIBaseURL = "https://api.openweathermap.org/data/2.5"

    // MARK: - Google API Scopes
    static let googleCalendarScope = "https://www.googleapis.com/auth/calendar.readonly"
    static let gmailScope = "https://www.googleapis.com/auth/gmail.readonly"
}
